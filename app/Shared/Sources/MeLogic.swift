import Foundation

/// The rules behind the Me page and its Settings page (#40, package 12), Foundation-only so the harness tests them.
/// Nothing here is stored; every input is read by the view that asks.
public enum MeLogic {
    // MARK: Header

    /// Day-one athletes see no streak line: it shows from day 3 (F231).
    public static func showsStreak(_ days: Int) -> Bool { days >= 3 }

    // MARK: "Your plan uses this"

    /// The one answer that changes training and is still missing, in this order: experience, week, equipment, goals (F231).
    public enum Missing: String, Sendable, CaseIterable { case experience, week, equipment, goals }

    public static func firstMissing(experienceAnswered: Bool, weekSet: Bool, equipmentSet: Bool, goalsSet: Bool) -> Missing? {
        if !experienceAnswered { return .experience }
        if !weekSet { return .week }
        if !equipmentSet { return .equipment }
        if !goalsSet { return .goals }
        return nil
    }

    /// What the equipment row says: a real value of a few words, never a description (F232).
    public enum EquipmentValue: Equatable, Sendable {
        case notSet, nothing, items(Int)
    }

    /// `picked` = the athlete's own items without the room-to-move confirmations; `everAnswered` = the page was saved once.
    public static func equipmentValue(picked: Int, everAnswered: Bool) -> EquipmentValue {
        if picked > 0 { return .items(picked) }
        return everAnswered ? .nothing : .notSet
    }

    // MARK: Backup row

    public enum Backup: Equatable, Sendable {
        case onlyOnPhone, allSaved, waiting(Int)
    }

    /// A guest has no backup, so nothing is "waiting" for ever (B187). Only finished sessions count, and pending check-ins.
    public static func backup(isGuest: Bool, unsyncedFinishedSessions: Int, unsyncedCheckIns: Int) -> Backup {
        if isGuest { return .onlyOnPhone }
        let n = max(0, unsyncedFinishedSessions) + max(0, unsyncedCheckIns)
        return n == 0 ? .allSaved : .waiting(n)
    }

    // MARK: Parent and team rows (F263)

    public enum ParentSlot: Equatable, Sendable { case afterTeam, last }

    /// Under 18 the parent row is second (right after the team); from 18 it sits last. No row is removed.
    public static func parentSlot(age: Int) -> ParentSlot { age < 18 ? .afterTeam : .last }

    // MARK: Sign-in provider (B173)

    public enum Provider: Equatable, Sendable { case apple, google }

    /// Account keys: Apple's user id as is, Google's as `google:<sub>`.
    public static func provider(accountKey: String?) -> Provider {
        (accountKey ?? "").hasPrefix("google:") ? .google : .apple
    }

    // MARK: Language row (B176)

    /// The iPhone's own first language from the global domain's `AppleLanguages` (e.g. "de-DE" → "de"); nil when unreadable.
    public static func iPhoneLanguageCode(globalLanguages: [String]?) -> String? {
        guard let first = globalLanguages?.first, !first.isEmpty else { return nil }
        let code = first.split(separator: "-").first.map(String.init) ?? first
        return code.isEmpty ? nil : code
    }

    // MARK: Search (F333)

    /// Words from before the renames, so a search for the old name still lands on the new place.
    public static func oldNames(for englishTitle: String) -> [String] {
        switch englishTitle {
        case "Settings": return ["me", "profile", "account", "units", "weight units", "language", "dark mode", "winter icon", "my data", "about", "privacy", "terms", "contact"]
        case "Twin": return ["academy", "digital twin", "twin"]
        case "Short lessons": return ["campus", "academy"]
        case "Parent summary": return ["for parents", "parent", "weekly"]
        case "Coach mode": return ["i'm a coach", "coach"]
        case "Reminders": return ["notifications", "smart timing", "fit my day"]
        case "Gym experience": return ["training experience", "lifting experience"]
        case "Your week": return ["practice schedule", "practice days"]
        case "Safety & help": return ["safety center", "pain", "hurt", "injury", "emergency"]
        default: return []
        }
    }

    /// Where the last picks go: newest first, no repeats, at most three (empty search page).
    public static func remember(_ id: String, in recent: [String], limit: Int = 3) -> [String] {
        Array(([id] + recent.filter { $0 != id }).prefix(limit))
    }
}

/// Library shelves and the equipment filter (F337): pure rules.
public enum LibraryShelves {
    /// The equipment filter offers what the athlete said they have; when nothing is said it offers everything.
    public static func offeredEquipment(all: [String], own: [String]) -> [String] {
        let have = Set(own)
        guard !have.isEmpty else { return all }
        return all.filter { have.contains($0) }
    }

    /// While the catalogue is still loading the page says "Loading", never "0 exercises" or "Nothing downloaded yet".
    public enum Status: Equatable, Sendable { case loading, empty, ready(Int) }

    public static func status(loaded: Bool, count: Int) -> Status {
        guard loaded else { return .loading }
        return count == 0 ? .empty : .ready(count)
    }
}

/// Which equipment names belong to one sport only (N006, F237): a soccer player is not offered a puck. Names are the tags
/// the catalogue uses; an unknown sport has no own gear.
public enum SportKit {
    static let byFamily: [(slugs: [String], tags: [String])] = [
        (["baseball", "softball", "beep-baseball"], ["bat"]),
        (["ice-hockey", "inline-hockey", "adapted-floor-hockey", "field-hockey"], ["puck", "stick", "goal"]),
        (["ice-hockey", "speed-skating", "figure-skating"], ["skates"]),
        (["tennis", "badminton", "squash", "pickleball", "table-tennis"], ["racket"]),
        (["lacrosse", "lacrosse-box"], ["stick", "goal"]),
        (["soccer", "futsal", "football", "flag-football"], ["goal"]),
        (["track-and-field", "indoor-track-and-field", "unified-track", "para-track"], ["blocks", "hurdle"]),
    ]

    /// Every tag that belongs to some sport.
    public static var sportOnly: Set<String> { Set(byFamily.flatMap(\.tags)) }

    /// The sport's own gear.
    public static func own(sportSlug: String?) -> Set<String> {
        guard let sportSlug else { return [] }
        return Set(byFamily.filter { $0.slugs.contains(sportSlug) }.flatMap(\.tags))
    }

    /// Other sports' gear: left out of the main list, kept under "Other sports".
    public static func others(sportSlug: String?) -> Set<String> {
        sportOnly.subtracting(own(sportSlug: sportSlug))
    }
}
