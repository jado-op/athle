#!/bin/bash
# Exercise the release script without Apple, GitHub, a signing identity or a network.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
export HOME=$root TMPDIR=$root PATH="$root/bin:$PATH"
mkdir -p "$root"/{app,content,bin,tools,.config/athleteos}
cp "$(dirname "$0")/local-testflight.sh" "$root/tools/"
cd "$root"
echo ABCDE12345 > .config/athleteos/apple-team-id
cat > bin/mock <<'MOCK'
#!/bin/bash
set -eu
case "${0##*/}" in
  uname) echo Darwin ;;
  git) echo abc ;;
  npm|node|xcodegen) exit 0 ;;
  uuidgen) echo ABC-123 ;;
  sleep) exit 1 ;;
  gh)
    case "$1 $2" in
      api*jobs) echo "${JOBS:-0}" ;;
      api*) echo abc ;;
      'workflow run') echo request >> "$HOME/requests" ;;
      'run list')
        if [[ "$*" == *testflight.yml* ]]; then echo "${ACTIVE:-}"
        elif [[ "$*" == *'ATHLE number ABC-123'* ]] && [[ "$*" == *'abc'* ]]; then
          printf '91\t%s\n' "${RESULT:-success}"
        else exit 2
        fi ;;
      'run download')
        [ "$3" = 91 ]
        dir="${!#}"
        mkdir -p "$dir"
        if [ "$(wc -l < "$HOME/requests")" -eq 1 ]; then echo "${FIRST:-283}"
        else echo "${SECOND:-283}"
        fi > "$dir/number.txt" ;;
      *) exit 2 ;;
    esac ;;
  xcodebuild)
    echo "$*" >> "$HOME/actions"
    if [ "$1" = archive ]; then
      while [ "$1" != -archivePath ]; do shift; done
      app="$2/Products/Applications/ATHLE.app"
      widget="$app/PlugIns/Widget.appex"
      mkdir -p "$widget"
      for b in "$app" "$widget"; do
        v=283
        if [ "$b" = "$widget" ]; then v=${WIDGET:-283}; fi
        printf '<plist version="1.0"><dict><key>CFBundleVersion</key><string>%s</string></dict></plist>' "$v" > "$b/Info.plist"
      done
    fi ;;
  *) exit 2 ;;
esac
MOCK
chmod +x bin/mock
for name in gh git uname uuidgen sleep node npm xcodegen xcodebuild; do ln -s mock "bin/$name"; done
unset BUILD ACTIVE RESULT FIRST SECOND WIDGET JOBS
run_case() {
  local expected=$1
  shift
  : > actions
  : > requests
  if env "$@" bash tools/local-testflight.sh > output 2>&1; then
    [ "$expected" = success ] || { cat output; exit 1; }
    grep -q 'CURRENT_PROJECT_VERSION=283 ' actions
    grep -q '^-exportArchive ' actions
    [ "$(wc -l < requests)" -eq 2 ]
  else
    [ "$expected" = failure ] || { cat output; exit 1; }
    if grep -q '^-exportArchive ' actions; then exit 1; fi
  fi
  echo "PASS: $expected $*"
}
run_case success
run_case success BUILD=283
run_case failure BUILD=282.1
run_case failure BUILD=0
run_case failure BUILD=282
run_case failure FIRST=282.1
run_case failure SECOND=284
run_case failure RESULT=failure
run_case failure ACTIVE=1
run_case failure WIDGET=282.1
stale=$'47900015294\tqueued\t2026-12-07T19:19:05Z\t1'
run_case success ACTIVE="$stale"
run_case failure ACTIVE="$stale" JOBS=1
run_case failure ACTIVE="$stale"$'\n92\tin_progress'
run_case failure ACTIVE="${stale%1}2"
