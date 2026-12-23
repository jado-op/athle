import Foundation

/// One line inside the thing it explains, instead of the tour (#40, onboarding-final 2.15, adaptation-final 2.6). A hint
/// ends when the thing was done, after three showings, or on its x; never by days. One at a time, outside a workout at
/// most one new one a day, never on a page about pain, illness, consent or a price. The tour stays in Help.
/// Foundation only (harness: `HintsTests`). Kept under `tip.` (backed up): a new phone doesn't start over.
public enum Hint: String, Sendable, CaseIterable {
    case firstReps, firstHold, firstRest, swapEquipment, firstWeight, readings, tellFaster

    public var text: String {
        switch self {
        case .firstReps: "Do it, then tap Done."
        case .firstHold: "Hold until the clock shows 0."
        case .firstRest: "Catch your breath. The next set comes up by itself."
        case .swapEquipment: "Don't have this? Swap it."
        case .firstWeight: "Pick one you could lift 4 more times. Not sure? Go lighter."
        case .readings: "Tap a reading to see more."
        case .tellFaster: "Faster next time: write \u{201C}game on Saturday\u{201D}."
        }
    }

    public var inWorkout: Bool {
        switch self {
        case .firstReps, .firstHold, .firstRest, .swapEquipment, .firstWeight: true
        case .readings, .tellFaster: false
        }
    }

    /// Off for "I train regularly", from 14 on (under 14 the starting level applies, and its help with it).
    var forNewcomersOnly: Bool {
        switch self {
        case .firstReps, .firstHold, .firstRest, .firstWeight: true
        case .swapEquipment, .readings, .tellFaster: false
        }
    }
}

public enum Hints {
    static let prefix = "tip.hint."
    static let dayKey = "tip.hintDay"
    static let settledKey = "tip.hintsSettled"
    public static let showings = 3
    /// The stored value of a finished hint (smaller numbers count showings).
    static let finished = 99
    /// The longer label "Something hurts? Stop and tap here." is for the first workouts; the button never leaves.
    public static let longPainLabelWorkouts = 3

    static func count(_ hint: Hint, _ defaults: UserDefaults) -> Int { defaults.integer(forKey: prefix + hint.rawValue) }

    public static func isDone(_ hint: Hint, _ defaults: UserDefaults = .standard) -> Bool { count(hint, defaults) >= showings }

    /// Whether it may show now. `regular`: "I train regularly" at 14 or older. `showing`: another hint is on screen.
    public static func mayShow(_ hint: Hint, regular: Bool, showing: Hint? = nil, on date: Date = .now, calendar: Calendar = .current,
                               _ defaults: UserDefaults = .standard) -> Bool {
        // Until it is known whether this athlete is new, nobody is treated as new.
        guard defaults.bool(forKey: settledKey), !isDone(hint, defaults), showing == nil || showing == hint else { return false }
        if hint.forNewcomersOnly, regular { return false }
        if hint.inWorkout { return true }
        // Outside a workout one new hint a day; the one already met today may stay.
        guard let last = defaults.string(forKey: dayKey) else { return true }
        let parts = last.split(separator: "=", maxSplits: 1).map(String.init)
        return parts.first != DayKey.of(date, calendar: calendar) || parts.last == hint.rawValue
    }

    /// It was on screen.
    public static func shown(_ hint: Hint, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        guard !isDone(hint, defaults) else { return }
        defaults.set(count(hint, defaults) + 1, forKey: prefix + hint.rawValue)
        if !hint.inWorkout { defaults.set(DayKey.of(date, calendar: calendar) + "=" + hint.rawValue, forKey: dayKey) }
    }

    /// The athlete did it, or closed the line.
    public static func done(_ hint: Hint, _ defaults: UserDefaults = .standard) { defaults.set(finished, forKey: prefix + hint.rawValue) }

    /// Once per athlete: whoever checked in or trained before this version has met the app, so every hint counts as
    /// done. `known` is false until a signed-in athlete's backup was read.
    public static func settle(hasHistory: Bool, known: Bool, _ defaults: UserDefaults = .standard) {
        guard known, !defaults.bool(forKey: settledKey) else { return }
        if hasHistory { Hint.allCases.forEach { done($0, defaults) } }
        defaults.set(true, forKey: settledKey)
    }

    /// Help → "Show hints again".
    public static func reset(_ defaults: UserDefaults = .standard) {
        Hint.allCases.forEach { defaults.removeObject(forKey: prefix + $0.rawValue) }
        defaults.removeObject(forKey: dayKey)
        defaults.set(true, forKey: settledKey)
    }
}
