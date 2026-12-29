#!/bin/sh
# EXPERIMENTAL, internal. Builds ATHLE's planner for the browser from a checkout of the app, always from its real source files.
#   sh tools/browser-planner/build.sh <work folder> <page folder>
# Needs Docker, Node, the app's content built (`npm run build` in content/) and, in <work folder>/sdk, Swift's WebAssembly SDK:
#   https://download.swift.org/swift-6.2.4-release/wasm-sdk/swift-6.2.4-RELEASE/swift-6.2.4-RELEASE_wasm.artifactbundle.tar.gz
# WASM_OPT=<path to binaryen's wasm-opt> makes the download smaller; without it the planner works the same.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd); APP=${AOS_REPO:-$(cd "$HERE/../.." && pwd)}
mkdir -p "$1" "$2"; WORK=$(cd "$1" && pwd); PAGE=$(cd "$2" && pwd)
STAMP=$(date -u +%Y%m%d%H%M%S)
SRC="$WORK/src-$STAMP/Sources/athle"
AOS_REPO="$APP" "$APP/tools/engine-sources.sh" "$SRC" copy
node "$HERE/adjust.mjs" "$SRC" "$APP"
cp "$HERE/Bridge.swift" "$HERE/main.swift" "$SRC/"; cp "$HERE/Package.swift" "$WORK/src-$STAMP/"
# One build folder, so only changed files are compiled again.
mkdir -p "$WORK/pkg/Sources/athle"
for f in "$WORK"/pkg/Sources/athle/*.swift; do [ ! -e "$f" ] || [ -e "$SRC/$(basename "$f")" ] || rm "$f"; done
for f in "$SRC"/*.swift; do cmp -s "$f" "$WORK/pkg/Sources/athle/$(basename "$f")" || cp "$f" "$WORK/pkg/Sources/athle/"; done
cp "$HERE/Package.swift" "$WORK/pkg/"
run() { docker run --rm -v "$WORK/pkg":/w -v "$WORK/sdk":/sdk:ro -v athle-sdks:/root/.swiftpm -w /w swift:6.2 sh -c "$1"; }
run 'swift sdk list 2>/dev/null | grep -q 6.2.4 || swift sdk install /sdk/swift-6.2.4-RELEASE_wasm.artifactbundle.tar.gz
     swift build -c release --swift-sdk swift-6.2.4-RELEASE_wasm --scratch-path .wasm && swift build -c release --scratch-path .linux && mkdir -p .linux/release/lib && cp -L /usr/lib/swift/linux/*.so .linux/release/lib/' # Swift's own libraries, so the Linux build also runs outside Docker
WASM="$WORK/pkg/.wasm/release/athle.wasm"
if [ -n "${WASM_OPT:-}" ]; then "$WASM_OPT" --all-features --disable-compact-imports -Oz "$WASM" -o "$WORK/small.wasm"; WASM="$WORK/small.wasm"; fi
node "$HERE/pack-engine.mjs" "$WASM" "$PAGE/engine"
node "$HERE/data.mjs" "$APP" "$PAGE/data"
node "$HERE/about.mjs" "$APP" "$PAGE/engine/about.json"
