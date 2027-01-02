import Foundation

/// ATHLE in five steps: PREPARE (morning check-in) → PERFORM (practice
/// and workout) → LEARN (Campus) → REFLECT (evening) → ADAPT (tomorrow's
/// plan). This file is the "adapt" logic that ties them together: today's
/// readiness from the check-in, reported pain and last night's reflection,
/// and the one-sentence reason for today's plan. No scores, no diagnosis.

// MARK: - Pain

public enum PainArea: String, Codable, Sendable, CaseIterable, Identifiable {
    case head, neck, shoulder, chest, arm, back, core, hip, leg, knee, ankle, other
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .head: "Head"
        case .neck: "Neck"
        case .shoulder: "Shoulder"
        case .chest: "Chest"
        case .arm: "Arm / wrist"
        case .back: "Back"
        case .core: "Stomach / sides"
        case .hip: "Hip / groin"
        case .leg: "Thigh / calf"
        case .knee: "Knee"
        case .ankle: "Ankle / foot"
        case .other: "Somewhere else"
        }
    }
}

public enum PainLevel: String, Codable, Sendable, CaseIterable, Identifiable {
    case little, some, lot
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .little: "A little"
        case .some: "Quite a bit"
        case .lot: "A lot"
        }
    }
}

/// Pain or discomfort reported on a day. The app never says what it is —
/// only that training is reduced because of it.
public struct PainReport: Codable, Sendable, Equatable {
    public var day: String
    public var areas: [PainArea]
    public var level: PainLevel

    public init(day: String, areas: [PainArea], level: PainLevel) {
        self.day = day
        self.areas = areas
        self.level = level
    }

    /// A head injury isn't trained through at all.
    public var involvesHead: Bool { areas.contains(.head) }

    /// A new answer joined with what was already said that day: every area,
    /// the higher level (said twice is never said less).
    public static func joining(_ existing: PainReport?, day: String, areas: Set<PainArea>, level: PainLevel) -> PainReport {
        let all = PainArea.allCases.filter { areas.contains($0) || (existing?.areas.contains($0) ?? false) }
        let levels = PainLevel.allCases
        let higher = max(levels.firstIndex(of: level) ?? 0, existing.flatMap { levels.firstIndex(of: $0.level) } ?? 0)
        return PainReport(day: day, areas: all, level: levels[higher])
    }
}

public enum PainStore {
    static let key = "safety.pain"

    public static func all(_ defaults: UserDefaults = .standard) -> [PainReport] {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([PainReport].self, from: $0) } ?? []
    }

    public static func report(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> PainReport? {
        let day = DayKey.of(date, calendar: calendar)
        return all(defaults).first { $0.day == day }
    }

    /// Records (or replaces) the day's report; nil clears it. Keeps 60 days.
    public static func set(_ report: PainReport?, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        let day = DayKey.of(date, calendar: calendar)
        var reports = all(defaults).filter { $0.day != day }
        if let report { reports.append(report) }
        reports = Array(reports.sorted { $0.day < $1.day }.suffix(60))
        defaults.set(try? JSONEncoder().encode(reports), forKey: key)
    }

    static let clearedKey = "safety.painCleared"

    /// Pain said gone the same day it was reported: kept so the area still eases back in (`PainReturn`).
    public static func cleared(_ defaults: UserDefaults = .standard) -> [PainReport] {
        defaults.data(forKey: clearedKey).flatMap { try? JSONDecoder().decode([PainReport].self, from: $0) } ?? []
    }

    /// The athlete says today's pain is gone: today no longer holds those areas out and they come back over the
    /// ten-day ramp from today (day 1). Only today's areas: pain from an earlier day stays open until the athlete
    /// says that area is gone too (a better shoulder never closes the knee). Never from time, readiness or a good
    /// feeling: only this answer.
    public static func clearToday(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        guard let today = report(on: date, calendar: calendar, defaults) else { return }
        let kept = (cleared(defaults).filter { $0.day != today.day } + [today]).sorted { $0.day < $1.day }.suffix(60)
        defaults.set(try? JSONEncoder().encode(Array(kept)), forKey: clearedKey)
        set(nil, on: date, calendar: calendar, defaults)
        PainFollowUp.markResolved(areas: Set(today.areas), on: date, calendar: calendar, defaults)
    }
}

/// After reported pain: the time since pain can't say what is safe (Backend
/// Knowledge System §12–13), so training stays lighter until the athlete says
/// in a check-in that the pain is gone ("No" to "Any pain or discomfort?").
/// Only then does the area come back, and over ten days (`PainReturn`), never
/// all at once. A head injury isn't handled here — the concussion steps and a
/// doctor decide.
public enum PainFollowUp {
    static let resolvedKey = "safety.painResolved"

    /// Pain not yet said gone (before today), without the head: that's the concussion steps' (a head
    /// report never hides a knee said with it or before it). Every report after the athlete's last
    /// "no pain" stays open, joined into one (every area, the higher level, the newest day) — however
    /// long ago it was: time is never clearance, and a newer report never hides an older one.
    public static func pending(reports: [PainReport], resolvedDays: [String], today: Date, calendar: Calendar = .current,
                               resolvedAreas: [PainReturn.Report] = []) -> PainReport? {
        PainReturn.stillOpen(reports: reports, resolvedDays: resolvedDays, today: today, calendar: calendar, resolvedAreas: resolvedAreas)
    }

    /// The open pain from the stores (before today), every area said gone on its own counted.
    public static func pending(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> PainReport? {
        pending(reports: PainStore.all(defaults), resolvedDays: resolvedDays(defaults), today: date, calendar: calendar,
                resolvedAreas: resolvedAreas(defaults))
    }

    public static func resolvedDays(_ defaults: UserDefaults = .standard) -> [String] {
        defaults.stringArray(forKey: resolvedKey) ?? []
    }

    static let resolvedAreasKey = "safety.painResolvedAreas"

    /// Areas the athlete said are gone, one by one, with the day.
    public static func resolvedAreas(_ defaults: UserDefaults = .standard) -> [PainReturn.Report] {
        defaults.data(forKey: resolvedAreasKey).flatMap { try? JSONDecoder().decode([PainReturn.Report].self, from: $0) } ?? []
    }

    /// "No pain" in today's check-in with nothing open from before: every area is gone. With open pain the
    /// check-in asks about each open area on its own and calls `markResolved(areas:)` instead.
    public static func markResolved(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        let day = DayKey.of(date, calendar: calendar)
        let days = (resolvedDays(defaults).filter { $0 != day } + [day]).sorted().suffix(30)
        defaults.set(Array(days), forKey: resolvedKey)
    }

    /// These areas are gone (said one by one); every other open area stays open.
    public static func markResolved(areas: Set<PainArea>, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        guard !areas.isEmpty else { return }
        let day = DayKey.of(date, calendar: calendar)
        var all = resolvedAreas(defaults)
        if let index = all.firstIndex(where: { $0.day == day }) { all[index].areas.formUnion(areas) } else { all.append(.init(day: day, areas: areas)) }
        // Kept as long as the reports (60): an old "gone" must keep closing its old report.
        defaults.set(try? JSONEncoder().encode(Array(all.sorted { $0.day < $1.day }.suffix(60))), forKey: resolvedAreasKey)
    }

    /// Areas easing back in on `date` after the athlete said their pain is gone
    /// (`PainReturn`: ten days, lighter first), with their ramp day.
    public static func returning(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> [PainArea: Int] {
        PainReturn.days(reports: PainStore.all(defaults).map { PainReturn.Report(day: $0.day, areas: Set($0.areas)) },
                        resolvedDays: resolvedDays(defaults), today: date, calendar: calendar,
                        clearedSameDay: PainStore.cleared(defaults).map { PainReturn.Report(day: $0.day, areas: Set($0.areas)) },
                        resolvedAreas: resolvedAreas(defaults))
    }

    public static func reason(_ report: PainReport) -> String { ReadinessRule.painFollowUpReason(report) }
}

// MARK: - The morning answers

/// One answer of the morning check-in and the value it's stored as (the
/// check-in keeps 1–5 scales, so the athlete's own normal still works).
public struct CheckInOption: Hashable, Sendable {
    public let title: String
    public let value: Double

    public init(_ title: String, _ value: Double) {
        self.title = title
        self.value = value
    }

    public var scale: Int { Int(value) }
}

public enum CheckInOptions {
    public static let sleepHours = [
        CheckInOption("Under 6 h", 5.5), CheckInOption("6–7 h", 6.5), CheckInOption("7–8 h", 7.5),
        CheckInOption("8–9 h", 8.5), CheckInOption("9 h or more", 9.5),
        // Unknown is a fine answer (§22); stored as no hours, never guessed.
        CheckInOption("Not sure", 0),
    ]
    public static let sleepQuality = [CheckInOption("Poor", 1), CheckInOption("Okay", 3), CheckInOption("Good", 4), CheckInOption("Great", 5)]
    public static let energy = [CheckInOption("Low", 1), CheckInOption("Okay", 3), CheckInOption("Good", 4), CheckInOption("Great", 5)]
    /// 5 is high soreness.
    public static let soreness = [CheckInOption("None", 1), CheckInOption("Mild", 2), CheckInOption("Moderate", 3), CheckInOption("High", 5)]
    /// Stored as stress: 5 is very stressed.
    public static let mood = [CheckInOption("Calm", 1), CheckInOption("Okay", 2), CheckInOption("Stressed", 4), CheckInOption("Very stressed", 5)]

    /// The answer that shows a stored value (an earlier check-in, or hours
    /// from Apple Health).
    public static func nearest(_ value: Double?, in options: [CheckInOption]) -> CheckInOption? {
        guard let value else { return nil }
        // "Not sure" (0) only ever matches an unknown, never a real number.
        return options.filter { $0.value > 0 || value == 0 }.min { abs($0.value - value) < abs($1.value - value) }
    }
}

// MARK: - Schedule confirmation

/// "Practice today?" answered in the check-in when the plan got it wrong
/// (a cancelled or an extra practice). Only that day changes.
public enum PracticeOverride {
    static let key = "schedule.dayOverrides"

    /// nil: no override, the schedule decides.
    public static func hasPractice(on day: String, _ defaults: UserDefaults = .day) -> Bool? {
        let entries = defaults.stringArray(forKey: key) ?? []
        guard let entry = entries.last(where: { $0.hasPrefix(day + "=") }) else { return nil }
        return entry.hasSuffix("=1")
    }

    public static func set(_ hasPractice: Bool?, on day: String, _ defaults: UserDefaults = .day) {
        var entries = (defaults.stringArray(forKey: key) ?? []).filter { !$0.hasPrefix(day + "=") }
        if let hasPractice { entries.append("\(day)=\(hasPractice ? 1 : 0)") }
        defaults.set(Array(entries.sorted().suffix(60)), forKey: key)
    }
}

// MARK: - The day, done

/// PREPARE → PERFORM → LEARN → REFLECT: what's done today.
public struct DayCompletion: Sendable, Equatable {
    public var checkedIn: Bool
    public var trained: Bool
    public var learned: Bool
    public var reflected: Bool

    public init(checkedIn: Bool, trained: Bool, learned: Bool, reflected: Bool) {
        self.checkedIn = checkedIn
        self.trained = trained
        self.learned = learned
        self.reflected = reflected
    }

    public enum Kind: String, Sendable, Hashable {
        case checkIn, training, lesson, reflection
    }

    public struct Item: Sendable, Hashable, Identifiable {
        public let kind: Kind
        public let title: String
        public let done: Bool
        public var id: String { kind.rawValue }
    }

    public var items: [Item] {
        [Item(kind: .checkIn, title: "Morning check-in", done: checkedIn), Item(kind: .training, title: "Training", done: trained),
         Item(kind: .lesson, title: "Read or learn", done: learned), Item(kind: .reflection, title: "Evening reflection", done: reflected)]
    }

    /// The first thing still to do today (nil: all done).
    public var nextToDo: Kind? { items.first { !$0.done }?.kind }

    public var doneCount: Int { items.filter(\.done).count }
}

// MARK: - Readiness

/// Last night's reflection, as far as tomorrow's plan cares.
public struct EveningSignal: Sendable, Equatable {
    /// 1 easy … 4 very hard.
    public var hardness: Int?
    /// 1 good, 2 tired, 3 very tired, 4 something hurt.
    public var body: Int?

    public init(hardness: Int?, body: Int?) {
        self.hardness = hardness
        self.body = body
    }
}

public enum DailyLoop {
    /// Today's readiness and the one reason that decided it (the rule lives in `ReadinessRule`, shared with the simulator).
    public static func readiness(
        answers: MorningAnswers?, personalBand: ReadinessBand?, pain: PainReport?, yesterday: EveningSignal?,
        painFollowUp: PainReport? = nil, wearable: String? = nil, measuredSleep: MeasuredSleep? = nil
    ) -> (level: TodayReadiness, reason: String)? {
        ReadinessRule.readiness(answers: answers, personalBand: personalBand, pain: pain, yesterday: yesterday,
                                painFollowUp: painFollowUp, wearable: wearable, measuredSleep: measuredSleep)
    }

    /// Why today's plan looks the way it does, in one sentence.
    public static func whyThisPlan(
        status: DayStatus, mode: WorkoutMode?, practiceToday: Bool, gameToday: Bool, daysToNextGame: Int?,
        readiness: (level: TodayReadiness, reason: String)?, eventWord: String = "Game"
    ) -> String {
        switch status {
        case .sick: return "You're resting today, so there's no training."
        case .concussion: return "Training is paused until a doctor clears you."
        case .travel: return "A short workout you can do anywhere — only if you feel like it."
        case .holiday: return "Your plan is paused. A light workout is optional."
        case .active: break
        }
        if gameToday { return tr("\(eventWord) day: no workout — save your energy for the \(eventWord.lowercased()).") }
        if let readiness, readiness.level > .normal { return readiness.reason }
        if let days = daysToNextGame, days <= 2, mode == .gymDay || mode == .afterPractice {
            return days == 1 ? tr("\(eventWord) in 1 day, so today stays short and sharp.")
                : tr("\(eventWord) in \(days) days, so today stays short and sharp.")
        }
        switch mode {
        case .afterPractice?: return "You have practice today, so the gym work is short and complements it."
        case .gymDay?: return "No team practice today, so this is your main strength session."
        case .mobility?: return "A rest day: a few minutes of movement keeps you fresh."
        case .travel?: return "A short workout you can do anywhere."
        case nil: return practiceToday ? "Practice is today's training." : "A rest day — recovery is part of the plan."
        }
    }
}

/// Days checked in with one tap ("Feeling normal, no pain"): saved as the
/// athlete's usual answers, so the readiness spread and the twin's patterns
/// leave them out. Answering the check-in that day clears the mark.
public enum OneTapCheckIns {
    /// Under `safety.`: backed up sealed with the athlete's other check-in
    /// context, so a restored phone still knows which days were one tap.
    static let key = "safety.oneTapDays"

    public static var days: [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }

    /// "Something's different" saves the questions the athlete didn't open as
    /// their usual — per item (sleepQuality, energy, soreness, mood).
    static let itemsKey = "safety.assumedItems"
    public static let itemNames = ["sleepQuality", "energy", "soreness", "mood"]

    /// The whole check-in was one tap ("Feeling normal").
    public static func isWholeDay(_ date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Bool {
        (defaults.stringArray(forKey: key) ?? []).contains(DayKey.of(date, calendar: calendar))
    }

    /// The items saved as the usual on that day (empty: all answered, or a whole one-tap day).
    public static func items(on date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Set<String> {
        let all = defaults.dictionary(forKey: itemsKey) as? [String: [String]] ?? [:]
        return Set(all[DayKey.of(date, calendar: calendar)] ?? [])
    }

    public static func setItems(_ items: Set<String>, on date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        var all = defaults.dictionary(forKey: itemsKey) as? [String: [String]] ?? [:]
        let day = DayKey.of(date, calendar: calendar)
        all[day] = items.isEmpty ? nil : items.sorted()
        for old in all.keys.sorted().dropLast(120) { all.removeValue(forKey: old) }
        defaults.set(all, forKey: itemsKey)
    }

    /// Anything on that day assumed (a one-tap day or any item): the
    /// conservative test — readiness history, the usual, low energy and the mind
    /// trend leave the whole day out.
    public static func contains(_ date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Bool {
        isWholeDay(date, calendar: calendar, defaults) || !items(on: date, calendar: calendar, defaults).isEmpty
    }

    public static func set(_ oneTap: Bool, on date: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        let day = DayKey.of(date, calendar: calendar)
        var days = (defaults.stringArray(forKey: key) ?? []).filter { $0 != day }
        if oneTap { days.append(day) }
        defaults.set(Array(days.sorted().suffix(120)), forKey: key)
    }
}
