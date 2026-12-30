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
    /// "No fixed days": an answer, unlike an empty week.
    public var noFixedDays = false
    /// "Not sure yet": the practice days stay a question.
    public var notSure = false

    public init() {}

    // MARK: Reading a day

    /// Today and the next six days: every weekday once.
    public static func dates(from now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    public func practice(on date: Date, calendar: Calendar = .current) -> Practice? {
        days[DayKey.of(date, calendar: calendar)] ?? (weekly.contains(calendar.component(.weekday, from: date)) ? .weekly : nil)
    }

    public func hasGame(on date: Date, calendar: Calendar = .current) -> Bool { games.contains(DayKey.of(date, calendar: calendar)) }

    public func has(_ brush: Brush, on date: Date, calendar: Calendar = .current) -> Bool {
        switch brush {
        case .practice: [.weekly, .once].contains(practice(on: date, calendar: calendar))
        case .game: hasGame(on: date, calendar: calendar)
        }
    }

    public var isEmpty: Bool { weekly.isEmpty && days.isEmpty && games.isEmpty }

    /// The practice days are known: some were named, or there are none.
    public var knowsPractice: Bool { noFixedDays || !weekly.isEmpty || days.values.contains { $0 != .unsure } }

    /// Something was said, even if it is "not sure yet".
    public var isAnswered: Bool { !isEmpty || noFixedDays || notSure }

    // MARK: Changing it

    public mutating func setPractice(_ practice: Practice?, on date: Date, calendar: Calendar = .current) {
        let key = DayKey.of(date, calendar: calendar), weekday = calendar.component(.weekday, from: date)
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

    public mutating func setGame(_ on: Bool, on date: Date, calendar: Calendar = .current) {
        let key = DayKey.of(date, calendar: calendar)
        if on { games.insert(key) } else { games.remove(key) }
        if on { notSure = false }
    }

    /// Practice comes back every week and a game doesn't, until the athlete says otherwise.
    public mutating func set(_ brush: Brush, _ on: Bool, on date: Date, calendar: Calendar = .current) {
        switch brush {
        case .practice:
            // A day drawn over again keeps what was already said about it.
            if on, has(.practice, on: date, calendar: calendar) { return }
            setPractice(on ? .weekly : nil, on: date, calendar: calendar)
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
        noFixedDays = true
        notSure = false
    }

    public mutating func answerNotSure() {
        weekly = []
        days = [:]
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
        return games.filter { $0 > week }.sorted().compactMap { Self.date($0, calendar: calendar) }
    }

    public static func date(_ key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

// MARK: - Said in the athlete's own words

/// What Tell ATHLE's reader understood about the week, before the athlete said it is right. It is drawn hollow and counts
/// for nothing until then.
public struct LivingReading: Equatable, Sendable {
    /// Days with practice, days without the usual one, days with a competition (`DayKey`).
    public var practice: Set<String> = []
    public var off: Set<String> = []
    public var games: Set<String> = []
    /// "Every Tuesday": the words said it, so it isn't asked.
    public var saidWeekly = false
    /// Pain or a knock to the head: shown above everything, and never dropped.
    public var mustNotBeLost: [TellParser.Proposal] = []
    public var safety: String?
    /// Some words weren't understood as part of the week.
    public var leftSomething = false

    public var isEmpty: Bool { practice.isEmpty && off.isEmpty && games.isEmpty }

    public init() {}

    public static func read(_ text: String, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current) -> LivingReading {
        of(TellParser.parse(WeekdayList.written(text), now: now, calendar: calendar, locale: locale), now: now, calendar: calendar)
    }

    static func of(_ result: TellParser.Result, now: Date, calendar: Calendar) -> LivingReading {
        var out = LivingReading()
        let week = LivingWeek.dates(from: now, calendar: calendar), today = calendar.startOfDay(for: now)
        out.safety = result.emergency ? TellSafety.emergency : result.safety
        out.leftSomething = !result.unread.isEmpty || !result.asks.isEmpty || !result.needs.isEmpty || !result.moves.isEmpty || !result.off.isEmpty
        for proposal in result.proposals {
            switch proposal {
            case .practiceDays(let weekdays):
                out.saidWeekly = true
                for day in week where weekdays.contains(calendar.component(.weekday, from: day)) { out.practice.insert(DayKey.of(day, calendar: calendar)) }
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
            default:
                // Goals, equipment, a busy day: nothing this page asks for. Said so instead of dropped.
                out.leftSomething = true
            }
        }
        return out
    }

    /// The practice days need one more word: every week, or only this once?
    public var asksHowOften: Bool { !practice.isEmpty && !saidWeekly }

    /// The week once the athlete said the reading is right.
    public func added(to week: LivingWeek, everyWeek: Bool, calendar: Calendar = .current) -> LivingWeek {
        var out = week
        for key in practice.sorted() {
            guard let date = LivingWeek.date(key, calendar: calendar) else { continue }
            out.setPractice(everyWeek || saidWeekly ? .weekly : .once, on: date, calendar: calendar)
        }
        for key in off { if let date = LivingWeek.date(key, calendar: calendar) { out.setPractice(.off, on: date, calendar: calendar) } }
        for key in games { if let date = LivingWeek.date(key, calendar: calendar) { out.setGame(true, on: date, calendar: calendar) } }
        return out
    }
}

/// The shortest way to say it: "Mon Wed Fri", "Mo Mi Fr", "Monday through Thursday". The reader wants whole names joined by
/// "and", so a list or a span is written out for it. The page asks for practice days: days alone mean practice, and what was
/// read is confirmed before it counts.
enum WeekdayList {
    /// Weekday (1 = Sunday) by the lowercase word, English and German.
    private static let names: [String: Int] = [
        "sunday": 1, "sundays": 1, "sun": 1, "sonntag": 1, "sonntags": 1, "monday": 2, "mondays": 2, "mon": 2, "montag": 2, "montags": 2,
        "tuesday": 3, "tuesdays": 3, "tue": 3, "tues": 3, "dienstag": 3, "dienstags": 3, "wednesday": 4, "wednesdays": 4, "wed": 4, "weds": 4,
        "mittwoch": 4, "mittwochs": 4, "thursday": 5, "thursdays": 5, "thu": 5, "thur": 5, "thurs": 5, "donnerstag": 5, "donnerstags": 5,
        "friday": 6, "fridays": 6, "fri": 6, "freitag": 6, "freitags": 6, "saturday": 7, "saturdays": 7, "sat": 7, "samstag": 7, "samstags": 7,
    ]
    /// Two letters are words too ("do", "so"): only with a capital, and only beside another day.
    private static let short = ["So": 1, "Mo": 2, "Di": 3, "Mi": 4, "Do": 5, "Fr": 6, "Sa": 7]
    private static let german: Set<String> = ["sonntag", "montag", "dienstag", "mittwoch", "donnerstag", "freitag", "samstag"]
    private static let english = ["", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private static let deutsch = ["", "Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
    private static let joins: Set<String> = ["and", "und", "&", "+", ","]
    private static let spans: Set<String> = ["to", "through", "thru", "till", "until", "bis", "-", "–"]

    private static func day(_ word: String) -> Int? { names[word.lowercased()] ?? short[word] }

    static func written(_ text: String) -> String {
        var spaced = text
        for mark in [",", "&", "+", "–", "/"] { spaced = spaced.replacingOccurrences(of: mark, with: mark == "/" ? " , " : " \(mark) ") }
        // "Mon-Thu", but not "off-season".
        let words = spaced.split(whereSeparator: \.isWhitespace).flatMap { word -> [String] in
            let parts = word.split(separator: "-").map(String.init)
            return parts.count == 2 && parts.allSatisfy { day($0) != nil } ? [parts[0], "-", parts[1]] : [String(word)]
        }
        var out: [String] = [], index = 0, wroteList = false, onlyDays = true
        while index < words.count {
            guard let first = day(words[index]) else {
                if !joins.contains(words[index].lowercased()) { onlyDays = false }
                out.append(words[index]); index += 1
                continue
            }
            var found = [first], end = index + 1, isGerman = short[words[index]] != nil || words[index].lowercased().hasSuffix("tag") || words[index].lowercased().hasPrefix("mittwoch")
            while end < words.count {
                var next = end
                let word = words[next].lowercased()
                let isSpan = spans.contains(word)
                if isSpan || joins.contains(word) { next += 1 }
                // ", and"
                if !isSpan, next > end, next < words.count, joins.contains(words[next].lowercased()) { next += 1 }
                guard next < words.count, let other = day(words[next]) else { break }
                if isSpan, var step = found.last {
                    for _ in 0..<7 where step != other { step = step % 7 + 1; found.append(step) }
                } else { found.append(other) }
                if german.contains(words[next].lowercased()) { isGerman = true }
                end = next + 1
            }
            if found.count == 1 {
                // A two-letter word alone is a word, not a day.
                if names[words[index].lowercased()] == nil { onlyDays = false }
                out.append(words[index])
            } else {
                var seen = Set<Int>()
                let list = found.filter { seen.insert($0).inserted }.map { isGerman ? deutsch[$0] : english[$0] }
                let practiceFollows = end < words.count && ["practice", "training", "practices", "trainings"].contains(words[end].lowercased())
                if practiceFollows { out.append(words[end]); end += 1 }
                out.append(isGerman ? "am" : "on")
                out.append(list.joined(separator: isGerman ? " und " : " and "))
                wroteList = true
            }
            index = end
        }
        guard onlyDays, !out.isEmpty else { return wroteList ? out.joined(separator: " ").replacingOccurrences(of: " ,", with: ",") : text }
        return "practice " + (wroteList ? "" : "on ") + out.joined(separator: " ")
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

        public init(title: String, minutes: Int?, done: Bool = false, because: String? = nil) {
            self.title = title
            self.minutes = minutes
            self.done = done
            self.because = because
        }
    }

    /// Why a later workout may still change.
    public enum Open: Equatable, Sendable {
        /// The athlete doesn't know yet whether there is practice.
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
            day.readsPractice = day.practice != .yes && (reading?.practice.contains(key) ?? false)
            day.readsGame = !day.game && (reading?.games.contains(key) ?? false)
            return day
        }
    }

    /// From the saved plan (`PlanStore`): nothing is worked out here.
    /// `unsure`: days whose practice is still a question. `hurts`: something hurts that isn't answered "gone".
    public static func week(_ planned: [PlannedDay], unsure: Set<String> = [], hurts: Bool = false, now: Date = .now, calendar: Calendar = .current) -> [LivingDay] {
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
                if date > today, hurts { day.open = .pain } else if day.practice == .maybe { day.open = .practice }
            }
            return day
        }
    }
}

/// Days the athlete wasn't sure about in the setup ("maybe Thursday"), kept on this phone so the question isn't forgotten
/// and isn't asked twice. A day leaves by itself: once it is over, or once anything else says whether there is practice.
public enum UnsurePractice {
    static let key = "schedule.unsureDays"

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
