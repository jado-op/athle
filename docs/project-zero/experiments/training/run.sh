#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0).
# weight-rule: PROGRAM=weight-rule sh run.sh <repo> <empty work dir>
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd)
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$WORK/Sources/training" copy
cp "$HERE/${PROGRAM:+$PROGRAM/}main.swift" "$WORK/Sources/training/"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "training", targets: [.executableTarget(name: "training", path: "Sources/training")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -w /w swift:6.0 sh -c 'swift build -c release 2>&1 | grep -E "error|Complete" >&2; .build/release/training'
