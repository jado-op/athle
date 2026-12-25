#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0), python3 and the built content packs (content/dist).
# Changes nothing in the app: the engine's files and the lab's runner are copied, and three files from here are added.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); SRC=$WORK/Sources/zero
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$SRC" copy
cp "$REPO/devportal/engine/Sources/aos-engine/Simulation.swift" "$HERE/messages.swift" "$HERE/read.swift" "$HERE/restrictions.swift" "$SRC/"
# The lab's runner, with a door for this test and the catalogue passed through the (normally empty) rule.
sed -e 's/^let catalogue = CatalogueLoader.load(\(.*\))$/let fullCatalogue = CatalogueLoader.load(\1)\nlet catalogue = ruled(fullCatalogue)/' \
    -e 's/^case "meta":/case "messages": readMessages()\ncase "restrictions": testRestrictions(fullCatalogue)\ncase "meta":/' \
    "$REPO/devportal/engine/Sources/aos-engine/main.swift" > "$SRC/main.swift"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "zero", targets: [.executableTarget(name: "zero", path: "Sources/zero")])\n' > "$WORK/Package.swift"
python3 "$HERE/week.py" requests "$WORK/requests"; mkdir -p "$WORK/out"
SWIFT="docker run --rm -v $WORK:/w -v $REPO/content/dist:/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0"
$SWIFT bash -c 'swift build -c release 2>&1 | grep -E "error|Complete" >&2; Z=.build/release/zero
  $Z messages > messages.md; $Z restrictions > restrictions.md; time $Z simulate < requests/base.json > out/base.json'
python3 "$HERE/week.py" skip "$WORK/out" "$WORK/requests"
$SWIFT sh -c 'for f in game-sunday extra-practice exam-week trip second-game skip-gym preseason; do .build/release/zero simulate < requests/$f.json > out/$f.json; done
  AOS_RULE="no jumping" .build/release/zero simulate < requests/no-jumping.json > out/no-jumping.json
  AOS_RULE="no jumping" .build/release/zero simulate < requests/preseason-no-jumping.json > out/preseason-no-jumping.json
  AOS_RULE="no running" .build/release/zero simulate < requests/no-running.json > out/no-running.json'
python3 "$HERE/week.py" collect "$WORK/out" "$HERE/prototype-data.json" > "$WORK/week.md"
{ printf '# Results\n\nMade by `run.sh`. All people, messages and weeks are invented.\n\n## 1 · Bring the message\n\n'; cat "$WORK/messages.md"
  printf '\n## 2 · Try it first\n\n'; cat "$WORK/week.md"; printf '\n## 3 · Rules from people you trust\n\n'; cat "$WORK/restrictions.md"; } > "$HERE/results.md"
