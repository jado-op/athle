#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0), python3 and built content packs. Rebuilds index.html.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); S=$REPO/app/Shared/Sources; T=$WORK/Sources/checkin
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$T" copy
cp "$S/ReadinessEngine.swift" "$T/"
{ awk '/^\/\/ MARK: - Meta/{exit} {print}' "$REPO/devportal/engine/Sources/aos-engine/main.swift"
  awk '/^\/\/ MARK: the answers/{exit} {print}' "$REPO/docs/project-zero/experiments/check-in-value/checkin.swift"
  grep '^func painful\|^let contexts' "$REPO/docs/project-zero/experiments/check-in-value/checkin.swift" | sed 's/^let contexts = \[$/let contexts = [Context(name: "usual known", history: "steady")]/'
  cat "$HERE/mornings.swift" "$HERE/combos.swift"; } > "$T/main.swift"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "checkin", targets: [.executableTarget(name: "checkin", path: "Sources/checkin")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build 2>&1 | grep -E "error:|Build" | tail -30 >&2
  for i in 0 1 2 3; do .build/debug/checkin $i 4 > s$i.tsv & done; wait; cat s0.tsv s1.tsv s2.tsv s3.tsv > all.tsv'
grep "^P" "$WORK/all.tsv" > "$WORK/combos.tsv"; grep -v "^P" "$WORK/all.tsv" > "$WORK/mornings.tsv" || true
python3 "$HERE/build.py" "$WORK/combos.tsv"
