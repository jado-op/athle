import Foundation

/// The winter icon is offered once, as a normal notice on Home, from the third day (#40, F320, decision 16). It never
/// changes by itself: iOS shows its own alert on every icon change, and on a first launch that was the first thing a
/// newcomer saw. Foundation only (harness: `WinterIconOfferTests`). Stored keys are new and additive.
public enum WinterIconOffer {
    /// `true` = the athlete answered the notice (yes or no thanks); never offered again.
    public static let answeredKey = "ui.winterIcon.offerAnswered"
    /// When the offer was first looked at: day 1.
    public static let firstSeenKey = "ui.winterIcon.firstSeen"
    /// Day 3 = two days after day 1.
    public static let daysBefore = 2

    public enum Decision: Equatable, Sendable {
        case offer
        case notYet
        case never
    }

    /// `choice`: the athlete's own switch in Me (nil = never touched). `firstSeen`: nil = first look, remember it.
    public static func decide(isWinter: Bool, choice: Bool?, answered: Bool, firstSeen: Date?, now: Date,
                              calendar: Calendar = .current) -> Decision {
        if choice != nil || answered { return .never }
        guard isWinter else { return .notYet }
        guard let firstSeen else { return .notYet }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: firstSeen), to: calendar.startOfDay(for: now)).day ?? 0
        return days >= daysBefore ? .offer : .notYet
    }

    /// With the stored values: remembers day 1 on the first look.
    public static func decide(now: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Decision {
        let first = defaults.object(forKey: firstSeenKey) as? Date
        if first == nil { defaults.set(now, forKey: firstSeenKey) }
        let month = calendar.component(.month, from: now)
        return decide(isWinter: [12, 1, 2].contains(month), choice: defaults.object(forKey: "ui.winterIcon") as? Bool,
                      answered: defaults.bool(forKey: answeredKey), firstSeen: first, now: now, calendar: calendar)
    }

    /// "Use it" = the switch in Me on; "No thanks" = left off. Either way the notice is done.
    public static func answer(use: Bool, _ defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: answeredKey)
        if use { defaults.set(true, forKey: "ui.winterIcon") }
    }

    public static let title = "Snow on your ATHLE icon?"
    public static let useIt = "Use it"
    public static let noThanks = "No thanks"
}
