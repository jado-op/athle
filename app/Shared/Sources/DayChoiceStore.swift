import Foundation

/// The athlete's "What's on today?" answers, one per day (the last 60 days).
/// Under "schedule." so it is backed up with the practice days (CloudSync's
/// settings prefixes; not a sealed group — it holds no private words).
public enum DayChoiceStore {
    static let key = "schedule.dayChoices"

    /// The answer for that day (nil: none given, the schedule decides).
    public static func answer(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .day) -> DayAnswer? {
        answer(forDay: DayKey.of(date, calendar: calendar), defaults)
    }

    public static func answer(forDay day: String, _ defaults: UserDefaults = .day) -> DayAnswer? {
        let entries = defaults.stringArray(forKey: key) ?? []
        guard let entry = entries.last(where: { $0.hasPrefix(day + "=") }) else { return nil }
        return DayAnswer(encoded: String(entry.dropFirst(day.count + 1)))
    }

    /// Stores the answer for that day ("let ATHLE decide" or nil clears
    /// it). Team practice said or not said also becomes that day's practice
    /// override (PracticeOverride), so every screen that asks "practice
    /// today?" follows the athlete's word, not only the planner.
    public static func set(_ answer: DayAnswer?, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .day) {
        let day = DayKey.of(date, calendar: calendar)
        let saidBefore = Self.answer(forDay: day, defaults).map { !$0.isAuto } ?? false
        var entries = (defaults.stringArray(forKey: key) ?? []).filter { !$0.hasPrefix(day + "=") }
        if let answer, !answer.isAuto { entries.append("\(day)=\(answer.encoded)") }
        defaults.set(Array(entries.sorted().suffix(60)), forKey: key)

        // Only a day that differs from the schedule is remembered as an override. "Let ATHLE decide" says nothing about
        // practice: it takes back what an earlier answer here said, never what the athlete told elsewhere ("practice is
        // cancelled" in Tell the evening before used to come back with the morning's check-in, Project Zero A4).
        let decides = answer.map { !$0.isAuto } ?? false
        if decides || saidBefore { PracticeOverride.set(nil, on: day, defaults) }
        if let answer, decides {
            let wantsPractice = answer.choices.contains(.practice)
            if wantsPractice != PracticeSchedule.hasPractice(on: date, calendar: calendar) {
                PracticeOverride.set(wantsPractice, on: day, defaults)
            }
        }
    }

    /// Takes the answer itself back and leaves the day's practice as it was told: for a change told after the check-in
    /// that leaves nothing of it ("practice is off" on a practice-only day).
    public static func forget(on date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .day) {
        let day = DayKey.of(date, calendar: calendar)
        defaults.set((defaults.stringArray(forKey: key) ?? []).filter { !$0.hasPrefix(day + "=") }, forKey: key)
    }

    /// The check-in's "What's on today?" answer for that day, kept in step with what was told after it (the engine reads
    /// that answer first): practice on or off, how hard it was, a game. Nothing when the day has no answer.
    public static func told(_ date: Date, practice: Bool? = nil, intensity: PracticeIntensity? = nil, game: Bool = false) {
        guard let said = answer(on: date), !said.isAuto else { return }
        var choices = said.choices
        if let practice { if practice { choices.insert(.practice) } else { choices.remove(.practice) } }
        if game { choices.insert(.game) }
        if practice == true || game { choices.subtract(DayChoice.allCases.filter(\.standsAlone)) }
        guard !choices.isEmpty else {
            // The practice override just told stays; only the emptied answer goes.
            forget(on: date)
            return
        }
        let level = choices.contains(.practice) ? (intensity ?? said.practice ?? .normal) : nil
        set(DayAnswer(choices: choices, practice: level), on: date)
    }

    /// Puts back what was stored for that day before a change (undo), and nothing else: practice has its own undo.
    static func restore(_ encoded: String?, forDay day: String, _ defaults: UserDefaults = .day) {
        var entries = (defaults.stringArray(forKey: key) ?? []).filter { !$0.hasPrefix(day + "=") }
        if let encoded { entries.append("\(day)=\(encoded)") }
        defaults.set(Array(entries.sorted().suffix(60)), forKey: key)
    }

    /// A game that day was removed: an answer that said "game" no longer does, or the day would stay a game day.
    public static func gameRemoved(on date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .day) {
        guard var said = answer(on: date, calendar: calendar, defaults), said.choices.contains(.game) else { return }
        said.choices.remove(.game)
        if said.choices.isEmpty { forget(on: date, calendar: calendar, defaults) } else { set(said, on: date, calendar: calendar, defaults) }
    }

    /// A game was added that day after it was answered: the answer now says "game" too, or the plan would keep treating the
    /// day as it was. Nothing when the day has no answer (the schedule decides).
    public static func gameAdded(on date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .day) {
        guard let said = answer(on: date, calendar: calendar, defaults), !said.isAuto, !said.choices.contains(.game) else { return }
        set(said.toggling(.game), on: date, calendar: calendar, defaults)
    }

    /// The athlete's word on a game today: nil when they left it to the
    /// schedule (then the competitions list decides).
    public static func saysGame(on date: Date = .now, calendar: Calendar = .current) -> Bool? {
        guard let answer = answer(on: date, calendar: calendar), !answer.isAuto else { return nil }
        return answer.choices.contains(.game)
    }
}
