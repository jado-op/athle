#!/bin/sh
# Runs the benchmark against the parser of any commit: sh run.sh <commit> <empty work dir> [--write]
# Needs git, node and Docker (swift:6.0). Production files are only read, through `git show`.
set -eu
REV=${1:?commit}; WORK=${2:?work dir}; HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(git -C "$HERE" rev-parse --show-toplevel)
mkdir -p "$WORK/Sources/tell"
for f in TellParser TellGuard TellSafety TellSpelling TellLexicon; do git -C "$ROOT" cat-file -e "$REV:app/Shared/Sources/$f.swift" 2>/dev/null || continue; git -C "$ROOT" show "$REV:app/Shared/Sources/$f.swift" > "$WORK/Sources/tell/$f.swift"; done
git -C "$ROOT" show "$REV:content/src/tell/lexicon.json" > "$WORK/lexicon.json"
{ echo 'enum TellLexiconBundled {'; echo "    static let base64 = \"$(base64 -w0 "$WORK/lexicon.json")\""; echo '}'; } > "$WORK/Sources/tell/TellLexiconBundled.swift"
cp "$HERE/main.swift" "$WORK/Sources/tell/main.swift"
# From the parser fix on, a moved competition is looked up in the athlete's list (`TellParser.moved`), as the app does.
FLAGS=""; [ -f "$WORK/Sources/tell/TellGuard.swift" ] && FLAGS="-Xswiftc -DMOVES"
cat > "$WORK/Package.swift" <<'P'
// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "tell", targets: [.executableTarget(name: "tell", path: "Sources/tell")])
P
node "$HERE/score.mjs" input > "$WORK/in.tsv"
docker run --rm -v "$WORK":/w -w /w swift:6.0 sh -c "swift build $FLAGS 2>&1 | tail -20 >&2 && .build/debug/tell < in.tsv > out.jsonl"
node "$HERE/score.mjs" score "$WORK/out.jsonl" "$REV" ${3:-}
