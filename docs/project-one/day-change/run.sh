#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0), python3 and built content packs. Rebuilds index.html.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); T=$WORK/Sources/daychange
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$T" copy
{ awk '/^\/\/ MARK: - Meta/{exit} {print} /var day = trainingDay\(s\)/{print "    day.context.minutes = s.availableMinutes   // told by the athlete, as in TodayEngine"}' "$REPO/devportal/engine/Sources/aos-engine/main.swift"; cat "$HERE/combos.swift"; } > "$T/main.swift"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "daychange", targets: [.executableTarget(name: "daychange", path: "Sources/daychange")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build 2>&1 | grep -E "error:|Build" | tail -30 >&2; .build/debug/daychange > combos.tsv'
python3 "$HERE/build.py" "$WORK/combos.tsv"
