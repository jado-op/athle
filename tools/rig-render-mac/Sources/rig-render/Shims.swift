import SwiftUI

/// The patterns in use (the app's AnimationLibrary): set once from animations.json.
nonisolated(unsafe) var posePatternsBySlug: [String: PosePatternInfo] = [:]

extension Color {
    init(hex: String) {
        let v = UInt32(hex.drop { $0 == "#" }, radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
    }
}
