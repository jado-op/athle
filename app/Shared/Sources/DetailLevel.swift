import Foundation

/// Detail (#40, canon conflict 7, decision 4): Short says it in words, Full shows every number beside its word and opens
/// "How this works" right away. One setting for the whole app; the plan, the questions, the Watch and the widgets never
/// read it. Stored under its own small group (`detail.`), so a tap on an old iPad can't overwrite newer goals.
public enum DetailLevel: String, Sendable, CaseIterable {
    case short, full

    public static let key = "detail.level"

    public var title: String { self == .short ? "Short" : "Full" }
    /// The line under the control.
    public static let explanation = "Full shows numbers and explanations right away."

    /// Missing or unknown reads as Short.
    public static func current(_ defaults: UserDefaults = .standard) -> DetailLevel {
        defaults.string(forKey: key).flatMap(DetailLevel.init(rawValue:)) ?? .short
    }

    public static func set(_ level: DetailLevel, _ defaults: UserDefaults = .standard) { defaults.set(level.rawValue, forKey: key) }

    /// Lit from the start after the update: Full with 14 or more mornings (one-tap ones too) or 10 finished workouts.
    public static func suggested(mornings: Int, finishedWorkouts: Int) -> DetailLevel {
        mornings >= 14 || finishedWorkouts >= 10 ? .full : .short
    }

    /// Decided once, silently, when nothing is stored. `known` is false between signing in and the first successful read
    /// of the backup: unknown is not new, so nothing is written then.
    @discardableResult
    public static func settle(mornings: Int, finishedWorkouts: Int, known: Bool, _ defaults: UserDefaults = .standard) -> DetailLevel {
        guard known, defaults.string(forKey: key) == nil else { return current(defaults) }
        let level = suggested(mornings: mornings, finishedWorkouts: finishedWorkouts)
        set(level, defaults)
        return level
    }
}
