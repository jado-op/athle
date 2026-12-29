// swift-tools-version:6.0
import PackageDescription
let package = Package(name: "athle", targets: [
  .executableTarget(name: "athle", path: "Sources/athle", swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-Osize"])],
    linkerSettings: [.unsafeFlags(["-Xclang-linker", "-mexec-model=reactor", "-Xlinker", "--strip-all", "-Xlinker", "--gc-sections"])]),
])
