#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0) and python3; content packs built (npm run build in content/).
# Writes results.md next to this file.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); S=$REPO/app/Shared/Sources; T=$WORK/Sources/checkin
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$T" copy
cp "$S/ReadinessEngine.swift" "$T/"
# The lab's own runner up to its overview, then this experiment.
{ awk '/^\/\/ MARK: - Meta/{exit} {print}' "$REPO/devportal/engine/Sources/aos-engine/main.swift"; cat "$HERE/checkin.swift"; } > "$T/main.swift"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "checkin", targets: [.executableTarget(name: "checkin", path: "Sources/checkin")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build 2>&1 | grep -E "error|Compiling|Build" | tail -30 >&2
  for run in a b; do for i in 0 1 2 3; do .build/debug/checkin $i 4 > $run$i.tsv & done; wait; done
  cat a0.tsv a1.tsv a2.tsv a3.tsv > a.tsv; cat b0.tsv b1.tsv b2.tsv b3.tsv > b.tsv'
python3 "$HERE/report.py" "$WORK/a.tsv" "$WORK/b.tsv" > "$HERE/results.md"
