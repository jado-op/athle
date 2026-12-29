swift sdk list 2>/dev/null | grep -q 6.2.4 || swift sdk install /sdk/swift-6.2.4-RELEASE_wasm.artifactbundle.tar.gz
swift sdk list
swift build -c release --swift-sdk swift-6.2.4-RELEASE_wasm 2>&1 | grep -E "error|warning: unre|Compiling|Build|unable" | head -40
ls -la .build/release/*.wasm
