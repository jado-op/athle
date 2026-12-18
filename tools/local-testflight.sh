#!/bin/bash
# Build and upload a TestFlight build from your own Mac (Apple silicon: ~5–10 min
# instead of ~50 on the GitHub runner).
#
# Needs, once:
#   - the newest Xcode, signed in under Xcode → Settings → Accounts with the team's
#     Apple ID (Admin or App Manager), so automatic signing can make profiles;
#   - brew install xcodegen node gh   (gh logged in: gh auth login)
#   - your team ID in ~/.config/athleteos/apple-team-id (never in this repo).
#
# CI signs manually with its own profiles (project.yml); here Xcode signs automatically
# with your account and re-signs for the App Store on export.
#
# Run from the repo root on an up-to-date master:  sh tools/local-testflight.sh
#
# GitHub reads the next whole number from Apple before archive and rechecks before upload.
# BUILD, if provided, must match that number. This is a check, not a reservation.
set -euo pipefail

cd "$(dirname "$0")/.."
[ "$(uname)" = Darwin ] || { echo "Run this on a Mac."; exit 1; }
TEAM=$(cat "$HOME/.config/athleteos/apple-team-id" 2>/dev/null || true)
echo "$TEAM" | grep -qE '^[A-Z0-9]{10}$' || { echo "~/.config/athleteos/apple-team-id must hold the 10-character team ID (developer.apple.com → Account → Membership details), not an email."; exit 1; }
for tool in xcodegen node npm gh xcodebuild uuidgen python3; do command -v $tool >/dev/null || { echo "Missing: $tool"; exit 1; }; done

# The Mac signs with Xcode. Only the read-only workflow needs App Store Connect API credentials.
REPO=jado-op/athle
WORKFLOW=next-build-number.yml
OUT="$(mktemp -d)"
die() { echo "$*" >&2; exit 1; }
integer() { [[ "$1" =~ ^[1-9][0-9]*$ ]]; }
if [ -n "${BUILD:-}" ]; then
  integer "$BUILD" || die "BUILD must be a positive whole number. Omit it for automatic allocation."
fi

check_source() {
  local remote active jobs
  remote=$(gh api "repos/$REPO/commits/master" --jq .sha) || die "Cannot check master."
  [ "$remote" = "$HEAD_SHA" ] || die "Master changed. Pull and test again."
  # #37: one historical run has stayed queued without jobs since Dec 7. Only
  # discount that exact unchanged record, never another run or a fresh attempt.
  active=$(gh run list -R "$REPO" -w testflight.yml -L 100 --json status,databaseId,updatedAt,attempt \
    --jq '.[] | select(.status != "completed") | [.databaseId,.status,.updatedAt,.attempt] | @tsv') || die "Cannot check TestFlight runs."
  if [ "$active" = $'47900015294\tqueued\t2026-12-07T19:19:05Z\t1' ]; then
    jobs=$(gh api "repos/$REPO/actions/runs/47900015294/jobs" --jq .total_count) || die "Cannot check queued jobs."
    [ "$jobs" = 0 ] || die "A queued TestFlight run now has jobs."
  elif [ -n "$active" ]; then
    die "A TestFlight workflow is pending or active. Wait for it to finish."
  fi
}

next_number() {
  local request run result dir n
  request=$(uuidgen) || die "Could not identify number request."
  [[ "$request" =~ ^[a-fA-F0-9-]+$ ]] || die "Bad request ID."
  dir="$OUT/$request"
  gh workflow run "$WORKFLOW" -R "$REPO" --ref master -f "request=$request" >&2 || die "Could not request build number."
  for ((i=0; i<90; i++)); do
    run=$(gh run list -R "$REPO" -w "$WORKFLOW" -b master -L 30 --json displayTitle,headSha,databaseId,status,conclusion \
      --jq ".[] | select(.displayTitle == \"ATHLE number $request\" and .headSha == \"$HEAD_SHA\" and .status == \"completed\") | [.databaseId,.conclusion] | @tsv") || die "Cannot read number request."
    if [ -n "$run" ]; then
      result=${run#*$'\t'}
      run=${run%%$'\t'*}
      integer "$run" && [ "$result" = success ] || die "Number request $run failed. Check GitHub Actions."
      gh run download "$run" -R "$REPO" -n build-number -D "$dir" >&2 || die "Cannot read build number."
      n=$(cat "$dir/number.txt") || die "Missing build number."
      integer "$n" || die "Invalid build number."
      printf '%s\n' "$n"
      return
    fi
    sleep 5
  done
  die "Number request timed out. Check master and GitHub Actions."
}

HEAD_SHA=$(git rev-parse HEAD)
check_source
# Food logging is off by default; FOOD_LOGGING=1 builds with it (it always stays in the code; owner, 2026-12-11).
if [ "${FOOD_LOGGING:-0}" = "1" ]; then FOOD_FLAG=YES; echo "Food logging: on"; else FOOD_FLAG=NO; echo "Food logging: off"; fi

(cd content && npm ci --silent && npm run build --silent)
(cd app && xcodegen generate --spec project.yml --quiet)

echo "Checking the next whole build number with Apple…"
NEXT=$(next_number)
[ -z "${BUILD:-}" ] || [ "$BUILD" = "$NEXT" ] || die "Apple expects $NEXT. Omit BUILD and try again."
BUILD=$NEXT
echo "Build number $BUILD"
xcodebuild archive \
  -project app/ATHLE.xcodeproj -scheme ATHLE -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$OUT/ATHLE.xcarchive" \
  -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM" CURRENT_PROJECT_VERSION="$BUILD" FOOD_LOGGING_ENABLED="$FOOD_FLAG" \
  CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" PROVISIONING_PROFILE_SPECIFIER= \
  > "$OUT/archive.log" 2>&1 || {
    grep -E "error:" "$OUT/archive.log" | sort -u | head -40
    echo "Archive failed — full log: $OUT/archive.log"; exit 65; }
echo "Archived."


cat > "$OUT/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>teamID</key><string>$TEAM</string>
  <key>signingStyle</key><string>automatic</string>
  <key>destination</key><string>upload</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST

python3 - "$OUT/ATHLE.xcarchive/Products/Applications" "$BUILD" <<'PYTHON'
import pathlib, plistlib, sys
root = pathlib.Path(sys.argv[1])
apps = list(root.glob("*.app"))
if len(apps) != 1:
    sys.exit("Expected one archived iPhone app.")
for bundle in apps + list(root.rglob("*.appex")) + list(apps[0].rglob("*.app")):
    with (bundle / "Info.plist").open("rb") as f:
        version = plistlib.load(f).get("CFBundleVersion")
    if version != sys.argv[2]:
        sys.exit(f"Unexpected build number for {bundle.name}: {version}")
PYTHON

echo "Rechecking build $BUILD before upload…"
LATEST=$(next_number)
[ "$LATEST" = "$BUILD" ] || die "Apple now expects $LATEST. Rebuild before uploading."
check_source
xcodebuild -exportArchive -archivePath "$OUT/ATHLE.xcarchive" \
  -exportOptionsPlist "$OUT/ExportOptions.plist" -exportPath "$OUT/export" \
  -allowProvisioningUpdates
echo "Uploaded build $BUILD. Apple processes it for up to an hour before it shows in TestFlight."
