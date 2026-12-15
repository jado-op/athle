// swift-tools-version:5.9
import PackageDescription

// Contact sheets of the exercise figure, drawn by the app's own code on the Mac:
//   swift run -c release rig-render --patterns squat-bodyweight,push-up --out ~/athle-renders
// The sources are links to app/Shared/Sources, so what this draws is what the app shows.
let package = Package(
    name: "rig-render",
    platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "rig-render", path: "Sources/rig-render")]
)
