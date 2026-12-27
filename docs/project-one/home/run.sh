#!/bin/sh
# sh run.sh <checkout of claude/ux-fixes, content built> <empty work dir>. Needs Docker (swift:6.0) and python3. Rebuilds home.html and first.html.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); T=$WORK/Sources/home
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$T" copy
python3 - "$REPO/devportal/engine/Sources/aos-engine/main.swift" "$HERE/states.swift" "$T/main.swift" <<'P'
import sys
s = open(sys.argv[1]).read().split("// MARK: - Meta")[0]
line = "    var day = trainingDay(s)\n"; assert s.count(line) == 1
# A time and a place the athlete said for today are told, as in TodayEngine.
s = s.replace(line, line + "    day.context.minutes = s.availableMinutes\n    day.availableMinutes = nil\n    if noGymToday { day.context.equipment = equipmentPresets[\"bodyweight\"] }\n")
open(sys.argv[3], "w").write(s + "nonisolated(unsafe) var noGymToday = false\n" + open(sys.argv[2]).read())
P
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "home", targets: [.executableTarget(name: "home", path: "Sources/home")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build 2>&1 | grep -E "error:|Build" | tail -30 >&2; .build/debug/home > home.json'
python3 "$HERE/build.py" "$WORK/home.json"
