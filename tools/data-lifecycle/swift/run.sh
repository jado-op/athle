#!/bin/sh
# Runs the app's REAL CloudSync.swift and SyncQueue.swift on Linux, without Xcode: SwiftData, CryptoKit, the Keychain and the
# server are small stand-ins (Stubs/), everything about backup and merging is the app's own file. Needs Docker.
#
#   tools/data-lifecycle/swift/run.sh <own empty dir> [app/Shared/Sources of another checkout]
#
# It proves the rules, not iOS: no real SwiftData, no real Keychain, no compile of any screen.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=${2:-$(cd "$HERE/../../../app/Shared/Sources" && pwd)}
W=$1
mkdir -p "$W/Sources/App" "$W/Sources/SwiftData" "$W/Sources/CryptoKit" "$W/Tests/AppTests"
rm -f "$W"/Sources/App/* "$W"/Tests/AppTests/*
for f in CloudSync SyncQueue HealthOutbox GuestMerge BackupDictionaries TwinDeletionKept BackupHealth SignInAgain DayStatusBackup SyncBase ThreeWayMerge ResetNumbers; do
  [ -f "$SRC/$f.swift" ] && cp "$SRC/$f.swift" "$W/Sources/App/"
done
# Linux's #Predicate can't read these key paths: the same condition as a closure.
sed -i 's/#Predicate {/{/' "$W/Sources/App/SyncQueue.swift"
# Code from before the corrections has no `leftOut`: it never knew.
grep -q 'var leftOut' "$SRC/CloudSync.swift" || echo 'extension CloudSync { static var leftOut: Set<String> { [] } }' > "$W/Sources/App/Before.swift"
# The Keychain half of CloudSeal is replaced (Stubs/App.swift), the sealing half is the app's.
{ grep -v '^import Security' "$SRC/CloudSeal.swift" | awk '/MARK: - The key/{exit} {print}'; echo '}'; } > "$W/Sources/App/CloudSeal.swift"
cp "$HERE/Stubs/App.swift" "$W/Sources/App/"
cp "$HERE/Stubs/SwiftData.swift" "$W/Sources/SwiftData/"
cp "$HERE/Stubs/CryptoKit.swift" "$W/Sources/CryptoKit/"
cp "$HERE/RealSyncTests.swift" "$W/Tests/AppTests/"
cat > "$W/Package.swift" <<'EOF'
// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "App", targets: [
  .target(name: "SwiftData"), .target(name: "CryptoKit"),
  .target(name: "App", dependencies: ["SwiftData", "CryptoKit"], swiftSettings: [.unsafeFlags(["-strict-concurrency=complete"])]),
  .testTarget(name: "AppTests", dependencies: ["App"]),
])
EOF
status=0
# TEST_FILTER=name runs only those tests. An interrupted run takes its container along.
NAME="athle-sync-$$"
trap 'docker kill "$NAME" > /dev/null 2>&1 || true' EXIT INT TERM
nice docker run --rm --name "$NAME" -v "$W:/w" -w /w swift:6.0 swift test ${TEST_FILTER:+--filter "$TEST_FILTER"} > "$W/log" 2>&1 || status=$?
grep -E "error:|Test Case.*(passed|failed)|Executed .* tests" "$W/log" | sort -u || true
[ "$status" -eq 0 ] || { echo "FAILED (exit $status), full log: $W/log"; exit "$status"; }
