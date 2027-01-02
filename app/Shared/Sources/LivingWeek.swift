import Foundation

// The week while it is being filled in (Project 2C, "The Living Week"): what the athlete says about their next seven days,
// before anything is saved. Foundation only (harness: `LivingWeekTests`).
//
// It is not a second schedule. Every answer here ends in a place the planner already reads: weekly practice in
// `PracticeSchedule`, one day's practice in `PracticeOverride`, competitions as competitions. What has no such place (a day
// the athlete isn't sure about) stays a question and is shown as one.

public struct LivingWeek: Codable, Equatable, Sendable {
    /// What was said about practice on one day.
    public enum Practice: String, Codable, CaseIterable, Sendable {
        /// Every week on this weekday.
        case weekly
        /// Only on this one day.
        case once
        /// Maybe. Never counted as a practice and never shown as one.
        case unsure
        /// Usually, but not on this one day.
        case off
    }

    /// What a finger puts into a day.
    public enum Brush: String, Codable, CaseIterable, Sendable { case practice, game }

    /// Calendar weekdays (1 = Sunday … 7 = Saturday) with practice every week.
    public var weekly: Set<Int> = []
    /// Days that differ from it, by `DayKey`: `.once`, `.unsure` or `.off`.
    public var days: [String: Practice] = [:]
    /// Days with a competition, by `DayKey`; also later ones.
    public var games: Set<String> = []
    /// Days the athlete can't train, by `DayKey`: said in words, kept where "Can't train" is kept everywhere (`BusyDays`).
    public var busy: Set<String> = []
    /// "No fixed days": an answer, unlike an empty week.
    public var noFixedDays = false
    /// "Not sure yet": the practice days stay a question.
    public var notSure = false
    /// The calendar the athlete already keeps this in: its days are read, never typed.
    public var linked: LivingCalendar?

    public init() {}

    // MARK: Reading a day

    /// Days that come back every week, Monday first: the page starts today, but nobody says "every week: Fri, Mon and Wed".
    public static func inWeekOrder(_ dates: [Date], calendar: Calendar = .current) -> [Date] {
        dates.sorted { (calendar.component(.weekday, from: $0) + 5) % 7 < (calendar.component(.weekday, from: $1) + 5) % 7 }
    }

    /// Today and the next six days: every weekday once.
    public static func dates(from now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    /// The athlete's own word about the day, then their calendar, then the weekly days: the order the planner reads them in
    /// (`PracticeSchedule.hasPractice`). A practice from the calendar counts for its day and promises nothing about other weeks.
    public func practice(on date: Date, calendar: Calendar = .current) -> Practice? {
        let key = DayKey.of(date, calendar: calendar)
        if let said = days[key] { return said }
        if let there = linked?.practice[key] { return there ? .once : nil }
        return weekly.contains(calendar.component(.weekday, from: date)) ? .weekly : nil
    }

    /// What the day is without the athlete's word about it.
    private func usually(on date: Date, calendar: Calendar) -> Bool {
        linked?.practice[DayKey.of(date, calendar: calendar)] ?? weekly.contains(calendar.component(.weekday, from: date))
    }

    /// The calendar speaks for this day, whether it has a practice on it or not.
    public func isCovered(_ date: Date, calendar: Calendar = .current) -> Bool { linked?.practice[DayKey.of(date, calendar: calendar)] != nil }

    /// This practice was read from the calendar, and nothing else was said about it.
    public func isFromCalendar(_ date: Date, calendar: Calendar = .current) -> Bool {
        let key = DayKey.of(date, calendar: calendar)
        return days[key] == nil && linked?.practice[key] == true
    }

    public func hasGame(on date: Date, calendar: Calendar = .current) -> Bool { allGames.contains(DayKey.of(date, calendar: calendar)) }

    /// The athlete's own competitions and the calendar's.
    public var allGames: Set<String> { games.union(linked?.shownGames ?? []) }

    /// The weekly days as an answer to save; nil when they aren't known, or when a calendar says it and no weekday was named.
    public var weeklyAnswer: Set<Int>? {
        !knowsPractice || weekly.isEmpty && !noFixedDays && linked?.hasPractice == true ? nil : weekly
    }

    public func has(_ brush: Brush, on date: Date, calendar: Calendar = .current) -> Bool {
        switch brush {
        case .practice: [.weekly, .once].contains(practice(on: date, calendar: calendar))
        case .game: hasGame(on: date, calendar: calendar)
        }
    }

    public var isEmpty: Bool { weekly.isEmpty && days.isEmpty && games.isEmpty && busy.isEmpty && linked == nil }

    /// The practice days are known: some were named, or there are none.
    /// One day answered while trying a change doesn't answer the others: "not sure yet" stays until the week is filled in.
    public var knowsPractice: Bool { noFixedDays || linked?.hasPractice == true || !notSure && (!weekly.isEmpty || days.values.contains { $0 != .unsure }) }

    /// Something was said, even if it is "not sure yet".
    public var isAnswered: Bool { !isEmpty || noFixedDays || notSure }

    /// Practice has an answer, "maybe" and "not sure yet" included. A competition alone says nothing about it.
    public var practiceAnswered: Bool { noFixedDays || notSure || linked?.hasPractice == true || !weekly.isEmpty || !days.isEmpty }

    // MARK: Changing it

    public mutating func setPractice(_ practice: Practice?, on date: Date, calendar: Calendar = .current) {
        let key = DayKey.of(date, calendar: calendar), weekday = calendar.component(.weekday, from: date)
        defer { settle(key) }
        if let there = linked?.practice[key] {
            // The calendar speaks for this day: only what differs from it is written down.
            if practice == .weekly { weekly.insert(weekday) }
            let on = practice == .weekly || practice == .once
            // "Maybe" about a practice the calendar has takes nothing away from it.
            days[key] = practice == .unsure ? there ? nil : .unsure : on == there ? nil : on ? .once : .off
            if practice != nil { said() }
            return
        }
        switch practice {
        case nil:
            days[key] = nil
            weekly.remove(weekday)
        case .weekly?:
            days[key] = nil
            weekly.insert(weekday)
        case .once?, .unsure?:
            days[key] = practice
            weekly.remove(weekday)
        case .off?:
            days[key] = .off
            weekly.insert(weekday)
        }
        if practice != nil { said() }
    }

    /// "Practice on Friday", only this once. A practice that is there every week stays, and is on again if it was off.
    public mutating func addOnce(on date: Date, calendar: Calendar = .current) {
        let usual = usually(on: date, calendar: calendar)
        days[DayKey.of(date, calendar: calendar)] = usual ? nil : .once
        settle(DayKey.of(date, calendar: calendar))
        said()
    }

    /// "No practice on Friday". It takes out what was there for that day, and never makes Friday a practice day.
    public mutating func skip(on date: Date, calendar: Calendar = .current) {
        let usual = usually(on: date, calendar: calendar)
        days[DayKey.of(date, calendar: calendar)] = usual ? .off : nil
        settle(DayKey.of(date, calendar: calendar))
    }

    /// A change that was tried on the plan and kept is an answer too: without this the next save would write the old one back.
    /// `practice`: what is saved for that one day, nil when only the weekly days count. `competitions`: the days that have one.
    /// `busy`: days off that are still there. One that came from somewhere else (an emergency today) is never taken over here:
    /// then this page could take it out.
    public mutating func learn(practice: (String) -> Bool?, competitions: Set<String>, busy: (String) -> Bool = { _ in true }, now: Date = .now, calendar: Calendar = .current) {
        for date in Self.dates(from: now, calendar: calendar) {
            let key = DayKey.of(date, calendar: calendar), usual = usually(on: date, calendar: calendar)
            let said = practice(key)
            defer { if said != nil { settle(key) } }
            switch said {
            case true?: days[key] = usual ? nil : .once
            case false?: days[key] = usual ? .off : nil
            case nil: if days[key] != .unsure { days[key] = nil }
            }
            if competitions.contains(key), linked?.games.contains(key) != true { games.insert(key) }
        }
        games.formIntersection(competitions)
        // One from the calendar that was taken out while trying stays out, one that was put back is back.
        if let there = linked?.games { linked?.skipped = there.subtracting(competitions) }
        self.busy = self.busy.filter(busy)
    }

    public mutating func setGame(_ on: Bool, on date: Date, calendar: Calendar = .current) {
        let key = DayKey.of(date, calendar: calendar)
        if linked?.games.contains(key) == true {
            // It is in the calendar already: never a second one, and taking it out leaves the calendar as it is.
            if on { linked?.skipped.remove(key) } else { linked?.skipped.insert(key) }
            games.remove(key)
        } else if on { games.insert(key) } else {
            games.remove(key)
            linked?.before.games.remove(key)
        }
    }

    /// Practice comes back every week and a game doesn't, until the athlete says otherwise.
    public mutating func set(_ brush: Brush, _ on: Bool, on date: Date, calendar: Calendar = .current) {
        switch brush {
        case .practice:
            // A day drawn over again keeps what was already said about it.
            if on, has(.practice, on: date, calendar: calendar) { return }
            setPractice(on ? isCovered(date, calendar: calendar) ? .once : .weekly : nil, on: date, calendar: calendar)
        case .game: setGame(on, on: date, calendar: calendar)
        }
    }

    public mutating func toggle(_ brush: Brush, on date: Date, calendar: Calendar = .current) {
        set(brush, !has(brush, on: date, calendar: calendar), on: date, calendar: calendar)
    }

    /// "No fixed days" and "Not sure yet" are about practice: competitions stay.
    public mutating func answerNoFixedDays() {
        weekly = []
        days = [:]
        linked?.before.days = [:]
        noFixedDays = true
        notSure = false
    }

    public mutating func answerNotSure() {
        weekly = []
        days = [:]
        linked?.before.days = [:]
        noFixedDays = false
        notSure = true
    }

    private mutating func said() {
        noFixedDays = false
        notSure = false
    }

    /// Opened again on another day: what was said about a day that is over goes, the weekly days stay.
    public mutating func forgetPast(now: Date, calendar: Calendar = .current) {
        let today = DayKey.of(now, calendar: calendar)
        days = days.filter { $0.key >= today }
        games = games.filter { $0 >= today }
        busy = busy.filter { $0 >= today }
        linked?.forgetPast(today: today)
    }

    // MARK: The calendar the athlete already has

    /// Its days are in the week from now on. What was drawn before and says the same is let go, so no competition is there
    /// twice; a day off or an extra practice the athlete named for one day stays theirs. What is let go is remembered: taking
    /// the calendar out again gives it back.
    public mutating func link(_ new: LivingCalendar, calendar: Calendar = .current) {
        var new = new
        let isAgain = linked?.feedID == new.feedID
        if !isAgain { unlink(calendar: calendar) }
        if let old = linked {
            new.skipped = old.skipped.intersection(new.games)
            new.before = old.before
            new.before.games.subtract(old.skipped)
            // A day it doesn't speak for any more is the athlete's again. A competition or a practice that was cancelled in it
            // stays cancelled: that is what it is connected for.
            for (key, said) in new.before.days where new.practice[key] == nil {
                if days[key] == nil { days[key] = said }
                new.before.days[key] = nil
            }
        }
        for (key, there) in new.practice {
            switch days[key] {
            // "Not sure" from before is answered by the calendar; said beside it, it stays a question.
            case .once? where there, .off? where !there, .unsure? where there || !isAgain:
                new.before.days[key] = days[key]
                days[key] = nil
            default: break
            }
        }
        new.before.games.formUnion(games.intersection(new.games))
        games.subtract(new.games)
        if new.hasPractice {
            if noFixedDays || notSure { (new.before.noFixedDays, new.before.notSure) = (noFixedDays, notSure) }
            said()
        }
        let left = Set(linked?.practice.keys.map { $0 } ?? []).subtracting(new.practice.keys)
        linked = new
        tidy(left, calendar: calendar)
    }

    /// Without it again: its days go, what the athlete said themselves stays, and what they said before it came is back.
    public mutating func unlink(calendar: Calendar = .current) {
        guard let old = linked else { return }
        linked = nil
        for (key, said) in old.before.days where days[key] == nil { days[key] = said }
        tidy(Set(old.practice.keys).union(old.before.days.keys), calendar: calendar)
        games.formUnion(old.before.games.subtracting(old.skipped))
        // "No fixed days" or "not sure yet" from before, unless a day was named since.
        if weekly.isEmpty, days.isEmpty, !noFixedDays, !notSure { (noFixedDays, notSure) = (old.before.noFixedDays, old.before.notSure) }
    }

    /// The calendar doesn't speak for these days any more: "not on Friday" where there is no usual practice only answered it,
    /// and says nothing without it.
    private mutating func tidy(_ keys: Set<String>, calendar: Calendar) {
        for key in keys {
            guard let said = days[key], let date = Self.date(key, calendar: calendar) else { continue }
            let usual = weekly.contains(calendar.component(.weekday, from: date))
            if said == .off && !usual || said == .once && usual { days[key] = nil }
        }
    }

    /// The athlete just agreed with the calendar about this day: what they had said before, if it was the opposite, is over.
    private mutating func settle(_ key: String) {
        guard days[key] == nil, let there = linked?.practice[key] else { return }
        switch linked?.before.days[key] {
        case .once? where !there, .off? where there: linked?.before.days[key] = nil
        default: break
        }
    }

    // MARK: Drawing

    /// A finger on its way over the days. The first day decides whether the stroke fills or clears, and coming back takes
    /// the days gone over by mistake out again: the week is always worked out from the one the stroke started on.
    public struct Stroke: Equatable, Sendable {
        public let brush: Brush
        public let first: Int
        public let fills: Bool
        private let before: LivingWeek
        private let dates: [Date]

        public init?(_ brush: Brush, from index: Int, in week: LivingWeek, dates: [Date], calendar: Calendar = .current) {
            guard dates.indices.contains(index) else { return nil }
            self.brush = brush
            first = index
            before = week
            self.dates = dates
            fills = !week.has(brush, on: dates[index], calendar: calendar)
        }

        public func week(to index: Int, calendar: Calendar = .current) -> LivingWeek {
            var out = before
            let last = min(max(index, 0), dates.count - 1)
            for i in min(first, last)...max(first, last) { out.set(brush, fills, on: dates[i], calendar: calendar) }
            return out
        }
    }

    // MARK: Competitions after this week

    /// The same weekday in the next weeks, this one included: real dates the athlete sees and can take out again.
    /// ATHLE keeps competitions one by one; "every Saturday for ever" is nothing it could keep honestly.
    public static func repeats(of date: Date, weeks: Int, calendar: Calendar = .current) -> [Date] {
        (0..<max(1, weeks)).compactMap { calendar.date(byAdding: .day, value: 7 * $0, to: calendar.startOfDay(for: date)) }
    }

    public func laterGames(after now: Date, calendar: Calendar = .current) -> [Date] {
        guard let last = Self.dates(from: now, calendar: calendar).last else { return [] }
        let week = DayKey.of(last, calendar: calendar)
        return allGames.filter { $0 > week }.sorted().compactMap { Self.date($0, calendar: calendar) }
    }

    public static func date(_ key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

extension LivingWeek {
    /// A half-finished setup from before an answer existed opens with the answers it has, instead of being lost.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        weekly = try c.decodeIfPresent(Set<Int>.self, forKey: .weekly) ?? []
        days = try c.decodeIfPresent([String: Practice].self, forKey: .days) ?? [:]
        games = try c.decodeIfPresent(Set<String>.self, forKey: .games) ?? []
        busy = try c.decodeIfPresent(Set<String>.self, forKey: .busy) ?? []
        noFixedDays = try c.decodeIfPresent(Bool.self, forKey: .noFixedDays) ?? false
        notSure = try c.decodeIfPresent(Bool.self, forKey: .notSure) ?? false
        linked = try c.decodeIfPresent(LivingCalendar.self, forKey: .linked)
    }
}

/// What a calendar the athlete already keeps says about the next days. Only days and a name are here; the events themselves
/// stay where every calendar's do (`ScheduleStore`), and nothing is connected before the plan is built.
public struct LivingCalendar: Codable, Equatable, Sendable {
    public var feedID: String
    public var name: String
    /// The days it speaks for: practice or none. A week without any practice in it isn't covered, as in the plan.
    public var practice: [String: Bool]
    /// Every coming day with a competition.
    public var games: Set<String>
    /// Competitions the athlete took out: they stay out, also after the next download.
    public var skipped: Set<String> = []
    /// What the athlete had said themselves about the same days before the calendar came.
    var before = Before()

    struct Before: Codable, Equatable, Sendable {
        var days: [String: LivingWeek.Practice] = [:]
        var games: Set<String> = []
        var noFixedDays = false
        var notSure = false
    }

    public init(feedID: String, name: String, games: [Date], now: Date = .now, calendar: Calendar = .current, practice: (Date) -> Bool?) {
        self.feedID = feedID
        self.name = name
        var covered: [String: Bool] = [:]
        for date in LivingWeek.dates(from: now, calendar: calendar) { covered[DayKey.of(date, calendar: calendar)] = practice(date) }
        self.practice = covered
        let today = calendar.startOfDay(for: now)
        self.games = Set(games.filter { $0 >= today }.map { DayKey.of($0, calendar: calendar) })
    }

    public var hasPractice: Bool { practice.values.contains(true) }
    public var shownGames: Set<String> { games.subtracting(skipped) }

    mutating func forgetPast(today: String) {
        practice = practice.filter { $0.key >= today }
        games = games.filter { $0 >= today }
        skipped = skipped.filter { $0 >= today }
        before.days = before.days.filter { $0.key >= today }
        before.games = before.games.filter { $0 >= today }
    }
}

extension LivingCalendar {
    /// Tolerant like the week it is in.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        feedID = try c.decode(String.self, forKey: .feedID)
        name = try c.decode(String.self, forKey: .name)
        practice = try c.decodeIfPresent([String: Bool].self, forKey: .practice) ?? [:]
        games = try c.decodeIfPresent(Set<String>.self, forKey: .games) ?? []
        skipped = try c.decodeIfPresent(Set<String>.self, forKey: .skipped) ?? []
        before = try c.decodeIfPresent(Before.self, forKey: .before) ?? Before()
    }
}

// MARK: - Saving it

/// What the week writes into the places the planner reads. Worked out here, so going back, changing a day and coming again
/// can be tested: it never leaves a second competition, and never a day nobody said.
public struct LivingSave: Equatable, Sendable {
    /// Nil: the practice days aren't known, so the schedule stays unanswered and ATHLE asks again later.
    public var weekly: Set<Int>?
    /// One day's own word, by `DayKey`.
    public var overrides: [String: Bool] = [:]
    public var unsure: Set<String> = []
    public var games: Set<String> = []
    public var busy: Set<String> = []
    private let today: String

    public init(_ week: LivingWeek, now: Date = .now, calendar: Calendar = .current) {
        var week = week
        week.forgetPast(now: now, calendar: calendar)
        today = DayKey.of(now, calendar: calendar)
        weekly = week.weeklyAnswer
        for (day, practice) in week.days {
            switch practice {
            case .once: overrides[day] = true
            case .off: overrides[day] = false
            case .unsure: unsure.insert(day)
            case .weekly: break
            }
        }
        games = week.games
        busy = week.busy
    }

    /// `written`: the days off this setup put in. `there`: every day off there is. One from somewhere else is never removed.
    public func busyChanges(written: [String], there: (String) -> Bool) -> (add: [String], remove: [String]) {
        (busy.filter { !there($0) }.sorted(), written.filter { $0 >= today && !busy.contains($0) && there($0) }.sorted())
    }

    /// `written`: the competitions this setup put in (day → id). `there`: days that already have one from somewhere else.
    /// A day that is over is no answer any more: yesterday's competition stays, even when the setup goes on after midnight.
    public func gameChanges(written: [String: String], there: Set<String>) -> (add: [String], remove: [String]) {
        (games.subtracting(written.keys).subtracting(there).sorted(), written.filter { $0.key >= today && !games.contains($0.key) }.map(\.value).sorted())
    }

    /// The one-day words this setup wrote before and nobody says any more. Days that are over keep theirs.
    public func cleared(written: [String]) -> [String] { written.filter { $0 >= today && overrides[$0] == nil } }
}

// MARK: - Said in the athlete's own words

/// What Tell ATHLE's reader understood about the week, before the athlete said it is right. It is drawn hollow and counts
/// for nothing until then.
public struct LivingReading: Equatable, Sendable {
    /// Days with practice, days without the usual one, days with a competition (`DayKey`).
    public var practice: Set<String> = []
    public var off: Set<String> = []
    public var games: Set<String> = []
    /// "I can't train Friday".
    public var busy: Set<String> = []
    /// "Maybe practice on Friday".
    public var maybe: Set<String> = []
    /// "It depends on my coach", "I don't know yet": the practice days stay a question.
    public var notSure = false
    /// "Every Tuesday": the words said it, so it isn't asked.
    public var saidWeekly = false
    /// Pain, a knock to the head, being ill, no training today after fainting: shown above everything, and never dropped.
    public var mustNotBeLost: [TellParser.Proposal] = []
    /// "It hurts" without a place, a headache: asked before the days, in the questions Tell ATHLE asks.
    public var asks: [TellParser.Ask] = []
    /// Words about self-harm: help is offered, whatever else was said.
    public var support = false
    public var safety: String?
    /// Some words weren't understood as part of the week.
    public var leftSomething = false

    public var isEmpty: Bool { practice.isEmpty && off.isEmpty && games.isEmpty && busy.isEmpty && maybe.isEmpty && !notSure }

    /// What the week already knows isn't asked back: a maybe never takes a day away that was said.
    public func beside(_ week: LivingWeek, calendar: Calendar = .current) -> LivingReading {
        var out = self
        if week.practiceAnswered { out.notSure = false }
        out.maybe = maybe.filter { key in LivingWeek.date(key, calendar: calendar).map { week.practice(on: $0, calendar: calendar) == nil } ?? false }
        return out
    }

    /// Something is still to be answered or to be read.
    public var isOpen: Bool { !isEmpty || !mustNotBeLost.isEmpty || !asks.isEmpty || safety != nil || support }

    public init() {}

    /// Saved, or "not right". An emergency stays on the page until the athlete closes it.
    public mutating func settle() {
        mustNotBeLost = []
        if safety != TellSafety.emergency, asks.isEmpty { safety = nil }
    }

    /// The first question was answered or skipped. What the answer needs to say now stays on the page.
    public mutating func answered(headKnock: Bool = false, emergency: Bool = false) {
        if !asks.isEmpty { asks.removeFirst() }
        if emergency { safety = TellSafety.emergency }
        else if safety != TellSafety.emergency { safety = headKnock ? TellSafety.head : asks.isEmpty ? nil : safety }
    }

    public static func read(_ text: String, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current) -> LivingReading {
        func reading(_ words: String) -> LivingReading {
            of(TellParser.parse(words, now: now, calendar: calendar, locale: locale), now: now, calendar: calendar)
        }
        let (unsure, rest) = unsureDays(text, now: now, calendar: calendar)
        if !unsure.isEmpty {
            var out = rest.isEmpty ? LivingReading() : read(rest, now: now, calendar: calendar, locale: locale)
            out.maybe.formUnion(unsure.subtracting(out.practice).subtracting(out.off))
            return out
        }
        let written = WeekdayList.written(text)
        var plain = reading(written)
        if !plain.isOpen, saysNotSure(text) { (plain.notSure, plain.leftSomething) = (true, false) }
        guard written == text, let english = WeekdayList.inEnglish(text) else { return plain }
        // Another language: its days become English first, or only the first of "lundi et mercredi" is found. What was read from
        // the athlete's own words about pain, a head knock or an emergency always stays.
        var out = reading(WeekdayList.written(english))
        guard out.count >= plain.count else { return plain }
        for item in plain.mustNotBeLost where !out.mustNotBeLost.contains(item) { out.mustNotBeLost.append(item) }
        for ask in plain.asks where !out.asks.contains(ask) { out.asks.append(ask) }
        out.support = out.support || plain.support
        if out.safety != TellSafety.emergency { out.safety = plain.safety ?? out.safety }
        return out
    }

    /// The practice days aren't known, in the seven languages. With a day or a number in it the words mean something else.
    private static func saysNotSure(_ text: String) -> Bool {
        let words = " " + text.lowercased().replacingOccurrences(of: "’", with: "'") + " "
        guard words.rangeOfCharacter(from: .decimalDigits) == nil, WeekdayList.inEnglish(text) == nil, !WeekdayList.namesADay(words) else { return false }
        return words.range(of: notSureWords, options: .regularExpression) != nil
    }

    /// "I don't know about Friday", "Friday depends", "practice Monday, not sure about Thursday": those days are a maybe, and what
    /// else was said is read on its own. Only when the part says nothing more: "not sure about Friday, my knee hurts" keeps the knee.
    private static func unsureDays(_ text: String, now: Date, calendar: Calendar) -> (days: Set<String>, rest: String) {
        let breaks = #"[,;!?]+|\.(?=\s|$)|\b(but|aber)\b|\b(and|und)\b(?= (i'm|im|i|not|ich|bei|am)\b)"#
        let whole = (WeekdayList.inEnglish(text) ?? text).replacingOccurrences(of: "’", with: "'")
        let parts = whole.replacingOccurrences(of: breaks, with: "\n", options: [.regularExpression, .caseInsensitive])
            .split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var days = Set<String>(), rest: [String] = []
        for part in parts {
            let words = part.lowercased()
            var found: [Date] = []
            let onlyThat = words.range(of: notSureWords, options: .regularExpression).map { range in
                func named(_ side: Substring) -> [Date] { tokens(side).flatMap { WeekdayList.dates($0, from: now, calendar: calendar) } }
                let before = named(words[..<range.lowerBound]), after = named(words[range.upperBound...])
                found = before + after
                // "Practice Monday not sure about Friday": two facts in one breath, left to the reader.
                return before.isEmpty != after.isEmpty && (tokens(words[..<range.lowerBound]) + tokens(words[range.upperBound...]))
                    .allSatisfy { $0.range(of: aroundNotSure, options: .regularExpression) != nil || !WeekdayList.dates($0, from: now, calendar: calendar).isEmpty }
            } ?? false
            if onlyThat { days.formUnion(found.map { DayKey.of($0, calendar: calendar) }) } else { rest.append(part) }
        }
        return (days, rest.joined(separator: ", "))
    }

    private static func tokens(_ text: Substring) -> [String] {
        text.split { !$0.isLetter && $0 != "'" }.map(String.init)
    }

    /// Words that add nothing to "not sure about Friday".
    private static let aroundNotSure = [
        #"^(i|i'm|im|am|about|on|for|if|whether|yet|still|really|just|have|there's|there|is|it|we|got|practice|training)$"#,
        #"^(or|and|the|my|coach|with|this|next|well|so|honestly|as|ich|bin|mir|ob|noch|für|den|das|der|es)$"#,
        #"^(bei|habe|hab|ist|wir|haben|oder|und|vom|von|trainer|ab|ganz|da|el|le|il|na|no|de|para|por)$"#,
        #"^(pour|per|sobre|si|je|ne|se|todavía|aún|encore|ainda|ancora)$"#,
    ].joined(separator: "|")

    private static let notSureWords = [
        #"\b(it |that |this )?(all )?(depends|varies)\b|\b(not|never) (really |quite )?sure\b|\bunsure\b|\bno idea\b|\bi?dk\b|\b(don't|dont|do not) (really )?know\b|\bno clue\b"#,
        #"\b(changes|different|differs) (every|each|from) week\b|\b(every|each) week (is|looks|'s) different\b"#,
        #"\bkommt (es )?(ganz )?(drauf|darauf) an\b|\bhängt (davon|vom|von)\b|\bweiß (ich )?(es )?(noch )?nicht\b|\bweiss (ich )?(es )?(noch )?nicht\b|\bnicht sicher\b|\bkeine ahnung\b|\bjede woche anders\b|\bunterschiedlich\b"#,
        #"\bdepende\b|\bno (lo )?sé\b|\bno estoy segur[oa]\b|\bni idea\b|\bcada semana (es )?(distint[oa]|diferente)\b"#,
        #"\bça dépend\b|\bcela dépend\b|\bsais pas\b|\bpas sûre?\b|\baucune idée\b"#,
        #"\bnão sei\b|\bnão tenho certeza\b|\bsem ideia\b|\btoda semana (é )?diferente\b"#,
        #"\bdipende\b|\bnon (lo )?so\b|\bnon sono sicur[oa]\b|\bogni settimana (è )?divers[oa]\b"#,
        "わからない|分からない|わかりません|分かりません|未定|決まっていない|次第",
    ].joined(separator: "|")

    private var count: Int { practice.count + off.count + games.count + busy.count }

    static func of(_ result: TellParser.Result, now: Date, calendar: Calendar) -> LivingReading {
        var out = LivingReading()
        let week = LivingWeek.dates(from: now, calendar: calendar), today = calendar.startOfDay(for: now)
        out.safety = result.emergency ? TellSafety.emergency : result.safety
        out.support = result.support
        out.asks = result.asks.filter {
            switch $0 {
            case .painPlace, .headHit: true
            case .tiredPlace, .gameDay, .finals, .seasonDay, .lessToday: false
            }
        }
        let maybes = result.maybes.filter { if case .practice = $0 { true } else { false } }.count
        out.leftSomething = result.unread.count > maybes || out.asks.count < result.asks.count || !result.needs.isEmpty || !result.moves.isEmpty || !result.off.isEmpty
        for case .practice(let from, let days, _) in result.maybes {
            for offset in 0..<max(1, min(days, 31)) {
                guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)), day >= today else { continue }
                out.maybe.insert(DayKey.of(day, calendar: calendar))
            }
        }
        for proposal in result.proposals {
            switch proposal {
            case .practiceDays(let weekdays):
                out.saidWeekly = true
                for day in week where weekdays.contains(calendar.component(.weekday, from: day)) { out.practice.insert(DayKey.of(day, calendar: calendar)) }
            case .teamLifts(let weekdays):
                // The day is taken; that it is a lift is said in the schedule.
                (out.saidWeekly, out.leftSomething) = (true, true)
                for day in week where weekdays.contains(calendar.component(.weekday, from: day)) { out.practice.insert(DayKey.of(day, calendar: calendar)) }
            case .teamLift(let day), .practiceAhead(let day, _):
                out.leftSomething = true
                if day >= today { out.practice.insert(DayKey.of(day, calendar: calendar)) }
            case .practice(let from, let days, let happening):
                for offset in 0..<max(1, min(days, 31)) {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)), day >= today else { continue }
                    let key = DayKey.of(day, calendar: calendar)
                    if happening { out.practice.insert(key) } else { out.off.insert(key) }
                }
            case .competition(let date, _, _, _):
                if date >= today { out.games.insert(DayKey.of(date, calendar: calendar)) }
            case .pain, .headKnock:
                out.mustNotBeLost.append(proposal)
                out.safety = out.safety ?? (proposal == .headKnock ? TellSafety.head : TellSafety.pain)
            case .dayStatus("sick", _, _):
                out.mustNotBeLost.append(proposal)
            case .busy(let from, let days) where result.emergency && calendar.isDate(from, inSameDayAs: now):
                // Today is kept with the emergency; the days after it are asked about like any other.
                out.mustNotBeLost.append(.busy(from: today, days: 1))
                out.addBusy(from: from, days: days, after: today, calendar: calendar)
            case .busy(let from, let days):
                out.addBusy(from: from, days: days, after: nil, calendar: calendar)
                out.busy = out.busy.filter { $0 >= DayKey.of(today, calendar: calendar) }
            default:
                // Goals, equipment: nothing this page asks for. Said so instead of dropped.
                out.leftSomething = true
            }
        }
        return out
    }

    private mutating func addBusy(from: Date, days: Int, after: Date?, calendar: Calendar) {
        for offset in 0..<max(1, min(days, 31)) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) else { continue }
            if let after, day <= after { continue }
            busy.insert(DayKey.of(day, calendar: calendar))
        }
    }

    /// The practice days need one more word: every week, or only this once?
    public var asksHowOften: Bool { !practice.isEmpty && !saidWeekly }

    /// The week once the athlete said the reading is right.
    public func added(to week: LivingWeek, everyWeek: Bool, calendar: Calendar = .current) -> LivingWeek {
        var out = week
        for key in practice.sorted() {
            guard let date = LivingWeek.date(key, calendar: calendar) else { continue }
            if everyWeek || saidWeekly { out.setPractice(.weekly, on: date, calendar: calendar) } else { out.addOnce(on: date, calendar: calendar) }
        }
        for key in off { if let date = LivingWeek.date(key, calendar: calendar) { out.skip(on: date, calendar: calendar) } }
        for key in games { if let date = LivingWeek.date(key, calendar: calendar) { out.setGame(true, on: date, calendar: calendar) } }
        for key in maybe where !practice.contains(key) && !off.contains(key) {
            if let date = LivingWeek.date(key, calendar: calendar), out.practice(on: date, calendar: calendar) == nil { out.setPractice(.unsure, on: date, calendar: calendar) }
        }
        if notSure { out.answerNotSure() }
        out.busy.formUnion(busy)
        return out
    }
}

// MARK: - One day as it is drawn

/// One day of the week the athlete sees, the same in the setup, in the first plan and on Home. What the athlete said and
/// what ATHLE suggests are kept apart here, so no screen can mix them up.
public struct LivingDay: Equatable, Identifiable, Sendable {
    public enum Practice: Equatable, Sendable { case yes, maybe }

    public struct Workout: Equatable, Sendable {
        public var title: String
        public var minutes: Int?
        public var done: Bool
        /// Why this workout, in the planner's words.
        public var because: String?

        /// Easy movement and stretching: something for a rest day, never drawn or counted like a workout.
        public var isEasy: Bool { Self.easy.contains(title) }
        private static let easy: Set<String> = Set([SessionType.recovery, .mobility].map(\.title) + [MobilityPurpose.targeted, .recovery, .eveningDownshift].map(\.title))

        public init(title: String, minutes: Int?, done: Bool = false, because: String? = nil) {
            self.title = title
            self.minutes = minutes
            self.done = done
            self.because = because
        }
    }

    /// Why a later workout may still change.
    public enum Open: Equatable, Sendable {
        /// The athlete doesn't know yet whether there is practice: on that day, or on any day.
        case practice
        /// Something hurts: later days are planned as if it were gone, so they can't be promised.
        case pain
    }

    /// Start of the day.
    public var date: Date
    public var practice: Practice?
    public var game = false
    /// Read from the athlete's words and not confirmed.
    public var readsPractice = false
    public var readsGame = false
    public var workout: Workout?
    public var open: Open?
    /// Sick, away, can't train: the plan's own word for it.
    public var off: String?

    public var id: Date { date }
    public var isEmpty: Bool { practice == nil && !game && !readsPractice && !readsGame && workout == nil && off == nil }

    public init(date: Date) { self.date = date }

    /// While the week is being filled in.
    public static func week(_ week: LivingWeek, reading: LivingReading? = nil, now: Date = .now, calendar: Calendar = .current) -> [LivingDay] {
        LivingWeek.dates(from: now, calendar: calendar).map { date in
            var day = LivingDay(date: date)
            let key = DayKey.of(date, calendar: calendar)
            switch week.practice(on: date, calendar: calendar) {
            case .weekly?, .once?: day.practice = .yes
            case .unsure?: day.practice = .maybe
            case .off?, nil: day.practice = nil
            }
            day.game = week.hasGame(on: date, calendar: calendar)
            if week.busy.contains(key) { day.off = PlanRecord.dayOff }
            day.readsPractice = day.practice != .yes && (reading?.practice.contains(key) ?? false)
            day.readsGame = !day.game && (reading?.games.contains(key) ?? false)
            return day
        }
    }

    /// From the saved plan (`PlanStore`): nothing is worked out here.
    /// `unsure`: days whose practice is still a question. `notSure`: the practice days aren't known at all, so no later workout is
    /// settled. `hurts`: something hurts that isn't answered "gone".
    public static func week(_ planned: [PlannedDay], unsure: Set<String> = [], notSure: Bool = false, hurts: Bool = false, now: Date = .now, calendar: Calendar = .current) -> [LivingDay] {
        let today = calendar.startOfDay(for: now)
        return LivingWeek.dates(from: now, calendar: calendar).map { date in
            var day = LivingDay(date: date)
            guard let plan = planned.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) else { return day }
            day.game = plan.items.contains { $0.kind == .game }
            if plan.isDayOff { day.off = plan.main?.title }
            if plan.items.contains(where: { $0.kind == .practice }), !plan.isDayOff { day.practice = .yes }
            else if unsure.contains(DayKey.of(date, calendar: calendar)) { day.practice = .maybe }
            if let item = plan.items.first(where: { $0.kind == .workout }) {
                day.workout = Workout(title: item.title, minutes: item.state == .done ? nil : plan.minutes, done: item.state == .done, because: plan.because)
            }
            if let workout = day.workout, !workout.done {
                if date > today, hurts { day.open = .pain } else if day.practice == .maybe || notSure && date > today && day.practice == nil { day.open = .practice }
            }
            return day
        }
    }
}

/// Days the athlete wasn't sure about in the setup ("maybe Thursday"), kept on this phone so the question isn't forgotten
/// and isn't asked twice. A day leaves by itself: once it is over, or once anything else says whether there is practice.
/// Not in the "schedule." group on purpose: that one is backed up in a form the server can read, and a maybe is nobody's fact.
public enum UnsurePractice {
    static let key = "week.unsureDays"

    public static func save(_ days: Set<String>, _ defaults: UserDefaults = .standard) {
        if days.isEmpty { defaults.removeObject(forKey: key) } else { defaults.set(days.sorted(), forKey: key) }
    }

    /// `answered`: the schedule, a calendar or the athlete says by now what that day is.
    public static func days(today: String, _ defaults: UserDefaults = .standard, answered: (String) -> Bool) -> Set<String> {
        Set((defaults.stringArray(forKey: key) ?? []).filter { $0 >= today && !answered($0) })
    }
}

/// Which setup a new athlete gets. The Living Week is being tried out: the setup from before stays whole and is what every
/// build shows unless it was made with LIVING_WEEK_ENABLED=YES, or started with `-onboarding.livingWeek YES` (tests and pictures).
public enum LivingWeekFeature {
    public static let key = "onboarding.livingWeek"

    public static var isEnabled: Bool { isEnabled(.standard, info: Bundle.main.object(forInfoDictionaryKey: "LivingWeekEnabled")) }

    static func isEnabled(_ defaults: UserDefaults, info: Any?) -> Bool {
        if defaults.object(forKey: key) != nil { return defaults.bool(forKey: key) }
        return ["YES", "1", "TRUE"].contains((info as? String)?.uppercased() ?? "")
    }
}

// MARK: - The sport's own word on the page

/// The example in the empty field and the step that is missing. An example the page can't read would be a promise it breaks:
/// `LivingWeekTests` reads every one of them in every language.
public enum LivingExample {
    public static func text(for language: SportLanguage) -> String {
        switch language.practice {
        case "practice": "Practice Mon and Wed"
        case "training": "Training Mon and Wed"
        default: "Mon and Wed"
        }
    }

    public static func daysFirst(_ language: SportLanguage) -> String {
        language.practice == "training" ? "Your training days first" : "Your practice days first"
    }
}
