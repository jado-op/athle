#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir> [fault]. Needs Docker (swift:6.0), python3 and the built content (cd content && npm run build).
# Changes nothing in the app: its files are copied, and the files of this folder are added. 
# A debug build: about two minutes, then half a minute a run. It is built once per work dir: take a new one after changing a .swift file.
# A fault (moment, identity, lastday, importance, proposed, inlist) breaks the prototype on purpose; "faults" runs all six.
set -eu
REPO=$1; WORK=$2; FAULT=${3:-}; HERE=$(cd "$(dirname "$0")" && pwd); S=$REPO/app/Shared/Sources; SRC=$WORK/Sources/ev
if [ ! -x "$WORK/.build/debug/ev" ]; then
  AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$SRC" copy
  cp "$REPO/devportal/engine/Sources/aos-engine/Simulation.swift" "$HERE"/*.swift "$SRC/"
  # The lab's runner, with a door for this test.
  sed 's/^case "meta":/case "checks": await runChecks(to: CommandLine.arguments[2])\ncase "journeys": writeJourneys(season: CommandLine.arguments[2], lab: CommandLine.arguments[3], to: CommandLine.arguments[4])\ncase "meta":/' \
    "$REPO/devportal/engine/Sources/aos-engine/main.swift" > "$SRC/main.swift"
  # App files that mix this code with database or download code: only the parts named here, unchanged.
  awk '/Downloads and reads the calendar/{skip=1} skip&&/^}/{skip=0} !skip{print}' "$S/CalendarImport.swift" > "$SRC/CalendarImport.swift"
  awk '/Returns whether anything was downloaded/{skip=1} /Imported games become/{skip=0} !skip&&!/^import (CryptoKit|SwiftData)/{print}' "$S/CalendarSync.swift" > "$SRC/CalendarSync.swift"
  { echo "import Foundation"; awk '/^public enum DayKey/,/^}/' "$S/ProgressModels.swift"
    awk '/^public enum CompetitionKind/,/^}/' "$S/AthleteModels.swift"
    awk '/^public final class Competition /,/^}/' "$S/AthleteModels.swift" | sed 's/@Attribute(.unique) //'; } > "$SRC/AppModels.swift"
  { echo "import Foundation"; echo "enum CloudDocs {"; awk '/struct CompetitionDoc: Codable/,/^    }/' "$S/CloudSync.swift"
    echo "static func exportCompetitions(_ athlete: Athlete) -> Data {"; awk '/case "competitions":/{n++; next} n==1&&/case "skillBlocks":/{exit} n==1{print}' "$S/CloudSync.swift"; echo "}"
    echo "static func importCompetitions(_ json: Data, athlete: Athlete, context: ModelContext, decoder: JSONDecoder) {"
    awk '/case "competitions":/{n++; next} n==2&&/case "skillBlocks":/{exit} n==2{print}' "$S/CloudSync.swift"; echo "}"
    awk '/private static func encode<T: Encodable>/,/^    }/' "$S/CloudSync.swift"; echo "}"
    echo "enum CloudSettings {"; for f in 'static func settingGroup' 'static func exportSettings' 'static func applySettings' 'enum SettingValue'; do awk "/^    $f/,/^    }/" "$S/CloudSync.swift"; done | sed 's/if CFGetTypeID(number) == CFBooleanGetTypeID()/if object is Bool/'
    awk '/static let settingsKeys/,/^    \]/' "$S/CloudSync.swift"; grep -E '^    static let (settingsPrefixes|retiredKeys)' "$S/CloudSync.swift"; echo "static let phoneOnlyKeys: Set<String> = []"; echo "}"
    echo "enum SportRemoval { static func remove(_ sport: AthleteSport, athlete: Athlete, modelContext: ModelContext) {"
    awk '/for game in athlete.competitions where game.sportSlug == sport.sportSlug/,/}/' "$S/SportsViews.swift"; echo "} }"; } > "$SRC/AppLines.swift"
  printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "ev", targets: [.executableTarget(name: "ev", path: "Sources/ev")])\n' > "$WORK/Package.swift"
  docker run --rm -v "$WORK":/w -w /w swift:6.0 bash -c 'set -o pipefail; swift build 2>&1 | grep -E "error|Compiling|Complete" | tail -n 30 >&2'
fi
one() { # <out dir> <fault>
  rm -rf "$1"; mkdir -p "$1/in" "$1/out"; python3 "$HERE/../season/journeys.py" "$1/season" 2>/dev/null
  docker run --rm -v "$WORK":/w -v "$1":/o -v "$REPO/content/dist":/packs:ro -v "$REPO/devportal/sim/scenarios":/lab:ro -e AOS_CONTENT_DIST=/packs -e EV_BREAK="$2" -w /w swift:6.0 sh -c '
    EV=.build/debug/ev; $EV checks /o/checks.tsv > /o/checks.md; $EV journeys /o/season /lab /o/in
    ls /o/in/*.json | xargs -P "$(nproc)" -I{} sh -c "$EV simulate < {} > /o/out/\$(basename {})"'
}
case $FAULT in
  "") one "$WORK/run" ""; python3 "$HERE/report.py" "$WORK/run" > "$HERE/results.md" && s=0 || s=$?; grep -A9 '^## Checks' "$HERE/results.md"; exit $s ;;
  faults) for f in moment identity lastday importance proposed inlist; do one "$WORK/run-$f" $f; echo "== $f"; python3 "$HERE/report.py" "$WORK/run-$f" failures || true; done ;;
  *) one "$WORK/run-$FAULT" "$FAULT"; python3 "$HERE/report.py" "$WORK/run-$FAULT" failures ;;
esac
