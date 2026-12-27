#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>: writes <work dir>/sweep.tsv and prints the summary. Needs Docker (swift:6.0), python3, built content packs.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); T=$WORK/Sources/sweep
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$T" copy
{ awk '/^\/\/ MARK: - Meta/{exit} {print} /var day = trainingDay\(s\)/{print "    day.context.minutes = s.availableMinutes   // told by the athlete, as in TodayEngine"; print "    day.availableMinutes = nil"}' "$REPO/devportal/engine/Sources/aos-engine/main.swift"; cat "$HERE/sweep.swift"; } > "$T/main.swift"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "sweep", targets: [.executableTarget(name: "sweep", path: "Sources/sweep")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build -c release 2>&1 | grep -E "error:|Build|Compiling" | tail -30 >&2; .build/release/sweep > sweep.tsv'
python3 "$HERE/summary.py" "$WORK/sweep.tsv"
