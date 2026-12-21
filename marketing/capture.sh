#!/bin/bash
# ATHLE marketing capture — native-resolution screenshots and screen recordings of the real app
# with the "Alex" demo athlete, for the ATHLE-Films project.
#
# Isolated: builds a throwaway copy of the app source (a git worktree of SOURCE_REF, default
# origin/master) in a temp folder, adds the Alex demo seed and the recording flows to that copy
# only, and never commits, pushes, uploads or changes the checkout you run it from.
#
#   marketing/capture.sh                 # everything, into ./ATHLE-Marketing-Assets
#   OUT=~/Desktop/ATHLE-Marketing-Assets marketing/capture.sh
#   ONLY=screens marketing/capture.sh    # screenshots only (screens | recordings | all)
#
# Needs: macOS with Xcode (iOS 26 SDK or newer, an "iPhone 17 Pro Max" or "iPhone 16 Pro Max"
# simulator — both 1320 × 2868), Node 20+, XcodeGen (brew install xcodegen). ffmpeg is optional
# (only for the constant-60-fps ProRes copies of the recordings).
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/.." && pwd)
SOURCE_REF=${SOURCE_REF:-origin/master}
ONLY=${ONLY:-all}
OUT=${OUT:-$PWD/ATHLE-Marketing-Assets}
VERSION=${VERSION:-v01}
WORK=${WORK:-$(mktemp -d /tmp/athle-marketing.XXXXXX)}
BUNDLE=com.studentathlete.app
SRC="$WORK/src"

log() { printf '\n== %s\n' "$*"; }

# ---------------------------------------------------------------- 1. isolated source copy
log "Source: $SOURCE_REF → $SRC"
git -C "$REPO" fetch -q origin master 2>/dev/null || true
git -C "$REPO" worktree add --detach "$SRC" "$SOURCE_REF" >/dev/null
trap 'git -C "$REPO" worktree remove --force "$SRC" >/dev/null 2>&1 || true' EXIT
COMMIT=$(git -C "$SRC" rev-parse --short HEAD)

cp "$HERE/alex/DemoAlex.swift" "$SRC/app/Shared/Sources/DemoAlex.swift"
cp "$HERE/alex/MarketingFlowsUITests.swift" "$SRC/app/ATHLEUITests/MarketingFlowsUITests.swift"
python3 - "$SRC/app/Shared/Sources/DemoData.swift" <<'PY'
import sys, re
p = sys.argv[1]; s = open(p).read()
anchor = "    public static func seedIfNeeded(context: ModelContext, now: Date = .now) {\n"
assert anchor in s, "DemoData.seedIfNeeded changed — update marketing/capture.sh"
s = s.replace(anchor, anchor + "        if DemoAlex.isRequested { DemoAlex.seedIfNeeded(context: context, now: now); return }\n", 1)
open(p, "w").write(s)
PY

# ---------------------------------------------------------------- 2. build
log "Content packs"
(cd "$SRC/content" && npm ci --silent && npm run build --silent >/dev/null)
log "XcodeGen + build ($COMMIT)"
(cd "$SRC/app" && xcodegen generate --spec project.yml --quiet)

pick() { xcrun simctl list devices available | grep -E "$1" | head -1 | grep -oE '[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}' || true; }
UDID=${UDID:-$(pick "iPhone 17 Pro Max \(")}
[ -n "$UDID" ] || UDID=$(pick "iPhone 16 Pro Max \(")
[ -n "$UDID" ] || { echo "No iPhone 17/16 Pro Max simulator. Add one in Xcode → Window → Devices and Simulators."; exit 1; }
DEVICE=$(xcrun simctl list devices | grep "$UDID" | sed -E 's/^ *(.*) \(.*/\1/' | head -1)
log "Simulator: $DEVICE ($UDID)"

(cd "$SRC/app" && set -o pipefail && xcodebuild build-for-testing -quiet \
  -project ATHLE.xcodeproj -scheme ATHLE -destination "id=$UDID" \
  -derivedDataPath "$WORK/build" CODE_SIGNING_ALLOWED=NO)
APP=$(find "$WORK/build/Build/Products" -maxdepth 2 -name 'ATHLE.app' -path '*iphonesimulator*' | head -1)
rm -rf "$APP/PlugIns" "$APP/Watch"   # unsigned extensions can't be installed on a simulator

# ---------------------------------------------------------------- 3. simulator
# The app reads the real clock: launch it in a time zone where it is about 9–10 in the morning,
# so it greets "Good morning" and the status bar's 9:41 matches. simctl passes SIMCTL_CHILD_*
# to the app; the recording flows pass the same TZ through TEST_RUNNER_MKT_TZ.
H=$(date -u +%H); OFF=$(( (9 - 10#$H + 24) % 24 )); [ "$OFF" -gt 12 ] && OFF=$((OFF - 24))
if [ "$OFF" -ge 0 ]; then TZNAME="Etc/GMT-$OFF"; else TZNAME="Etc/GMT+$((-OFF))"; fi
export SIMCTL_CHILD_TZ="$TZNAME" TEST_RUNNER_MKT_TZ="$TZNAME"
LANGARGS=(-AppleLanguages "(en)" -AppleLocale en_US)

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
for key in DidShowContinuousPathIntroduction DidShowGestureKeyboardIntroduction; do
  xcrun simctl spawn "$UDID" defaults write com.apple.Preferences "$key" -bool true || true
done
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 || true

# Fresh install with the real content packs in the app container (catalogue, Campus, figures).
fresh() {
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl uninstall "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl install "$UDID" "$APP"
  local data; data=$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)
  mkdir -p "$data/Library/Application Support/packs"
  cp "$SRC"/content/dist/*.json "$data/Library/Application Support/packs/"
}
launch() { xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
           xcrun simctl launch "$UDID" "$BUNDLE" -demoData -demoAthlete alex "${LANGARGS[@]}" "$@" >/dev/null; }

mkdir -p "$OUT/screenshots" "$OUT/recordings" "$OUT/_source"
shot() { # name, wait, launch args…
  local name=$1 wait=$2; shift 2
  launch "$@"; sleep "$wait"
  xcrun simctl io "$UDID" screenshot --type=png "$OUT/screenshots/SCR-${name}_alex_${VERSION}.png" >/dev/null
  echo "  SCR-${name}_alex_${VERSION}.png"
}

# A fresh simulator posts its own banners in the first minute; let them pass once.
fresh
launch; sleep "${SETTLE:-60}"

if [ "$ONLY" = all ] || [ "$ONLY" = screens ]; then
  log "Screenshots → $OUT/screenshots"
  shot HOME 9 -tab today
  shot WORKOUT 9 -tab workout
  shot TWIN 12 -tab academy
  shot CAMPUS 9 -tab campus
  # "Why this plan?" needs a tap: a UI-test flow opens it and signals, then the simulator is captured as above.
  rm -f /tmp/athle-marketing/ShotWhy.ready
  (cd "$SRC/app" && TEST_RUNNER_MKT_FLOWS=1 xcodebuild test-without-building \
    -project ATHLE.xcodeproj -scheme ATHLE -destination "id=$UDID" -derivedDataPath "$WORK/build" \
    -only-testing:"ATHLEUITests/MarketingFlowsUITests/testShotWhy" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/_source/shot-why.log" 2>&1) &
  TESTPID=$!
  for _ in $(seq 1 120); do [ -f /tmp/athle-marketing/ShotWhy.ready ] && break; sleep 1; done
  if [ -f /tmp/athle-marketing/ShotWhy.ready ]; then
    sleep 1.5; xcrun simctl io "$UDID" screenshot --type=png "$OUT/screenshots/SCR-WHY_alex_${VERSION}.png" >/dev/null
    echo "  SCR-WHY_alex_${VERSION}.png"
  else echo "  ! WHY: the flow never opened the explanation (see _source/shot-why.log)"; fi
  wait $TESTPID || true
  # The check-in is shown the way an athlete meets it in the morning: before today's answers.
  fresh; launch -demoAlexMorning; sleep 6
  shot CHECKIN 8 -demoAlexMorning -tab today -sheet checkIn
  fresh; launch; sleep 6
fi

if [ "$ONLY" = all ] || [ "$ONLY" = recordings ]; then
  log "Recordings → $OUT/recordings"
  for flow in Why Twin HowTo Campus; do
    name=$(echo "$flow" | tr '[:lower:]' '[:upper:]')
    mov="$OUT/recordings/REC-${name}_alex_${VERSION}.raw.mov"
    xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
    xcrun simctl io "$UDID" recordVideo --codec h264 --force "$mov" >/dev/null 2>&1 &
    REC=$!; sleep 1.5
    (cd "$SRC/app" && TEST_RUNNER_MKT_FLOWS=1 xcodebuild test-without-building \
      -project ATHLE.xcodeproj -scheme ATHLE -destination "id=$UDID" -derivedDataPath "$WORK/build" \
      -only-testing:"ATHLEUITests/MarketingFlowsUITests/testFlow$flow" CODE_SIGNING_ALLOWED=NO \
      > "$OUT/_source/rec-$flow.log" 2>&1) || echo "  ! $flow flow reported a failure (see _source/rec-$flow.log)"
    # The recording's last frame is the moment it stops: trim.py lines the flow's clock up from there (the file's
    # creation time is earlier than its first frame by several seconds).
    sleep 1; python3 -c 'import time; print(time.time())' > "$OUT/_source/rec-$flow.stop"; kill -INT $REC; wait $REC 2>/dev/null || true
    [ -f "/tmp/athle-marketing/$flow.json" ] && cp "/tmp/athle-marketing/$flow.json" "$OUT/_source/rec-$flow.json"
    echo "  $(basename "$mov")"
  done
  python3 "$HERE/trim.py" "$OUT" "$VERSION" || echo "  ! trimming skipped (needs ffmpeg/ffprobe)"
fi

xcrun simctl status_bar "$UDID" clear || true
cat > "$OUT/_source/MANIFEST.txt" <<M
ATHLE marketing assets ($VERSION)
App source: $SOURCE_REF @ $COMMIT (unchanged, plus marketing/alex/DemoAlex.swift seed and recording flows in a throwaway copy)
Simulator:  $DEVICE, iOS $(xcrun simctl list runtimes | grep -m1 iOS | sed -E 's/.*iOS ([0-9.]+).*/\1/')
App time zone: $TZNAME   Status bar: 9:41 override   Appearance: light   Language: English (en_US)
Captured:   $(date -u +%Y-%m-%dT%H:%MZ)
M
(cd "$OUT/screenshots" && for f in *.png; do echo "$f $(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixel/{printf "%s ", $2}')"; done) >> "$OUT/_source/MANIFEST.txt" 2>/dev/null || true
log "Done: $OUT"
