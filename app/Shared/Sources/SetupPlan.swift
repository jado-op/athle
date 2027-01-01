import Foundation

// The setup's rules without a screen (#40, change 2; report canon section 2): seven pages, five questions, one of them on
// the birthday page. Foundation only (harness: `SetupPlanTests`).

/// Who gets the setup at all. Asked by the root view and tested on its own: somebody with a sport is never set up again,
/// and somebody whose backup is still on its way waits for it instead of answering questions that would overwrite it.
public enum SetupGate {
    public static func needsSetup(sports: Int, restorePending: Bool) -> Bool { sports == 0 && !restorePending }

    /// "Your first workout" is still open: the plan is saved and the page after it isn't left yet. Holds the day it was saved on,
    /// so tomorrow the app opens on Home. Only the setup itself writes it: nobody who trained before this version has it.
    public static let openKey = "onboarding.setupOpen"

    /// What the root view asks: the setup, or its last page after a closed app.
    public static func shows(sports: Int, restorePending: Bool, open: String?, today: String) -> Bool {
        guard !restorePending else { return false }
        return sports == 0 || (open?.isEmpty == false && open == today)
    }

    public static func open(on day: String, _ defaults: UserDefaults = .standard) { defaults.set(day, forKey: openKey) }
    public static func close(_ defaults: UserDefaults = .standard) { defaults.removeObject(forKey: openKey) }
}

/// The pages after the birthday, in their order. The raw value is what a draft remembers; an unknown one (another version's
/// page) opens the first page, with every answer that still fits.
public enum SetupPage: String, CaseIterable, Sendable {
    case sport, experience, place, week, join, first

    public static func resume(_ raw: String?) -> SetupPage {
        raw.flatMap(SetupPage.init(rawValue:)) ?? .sport
    }

    /// Opened again after midnight: a week with only yesterday in it has no answer any more, so it is asked before what comes after it.
    public func resumed(weekAnswered: Bool) -> SetupPage {
        switch self {
        case .sport, .week: self
        case .experience, .place, .join, .first: weekAnswered ? self : .week
        }
    }

    /// Which of the five questions this is (the birthday is the first); nil on a page that asks nothing about training.
    public var question: Int? {
        switch self {
        case .sport: 2
        case .experience: 3
        case .place: 4
        case .week: 5
        case .join, .first: nil
        }
    }

    public static let questions = 5
}

/// The answers `SetupDraft` has no field for. Beside it, same rules: this phone only, for one athlete, gone when the setup
/// is saved (`LocalWipe` takes it too).
public struct SetupWeekDraft: Codable, Equatable, Sendable {
    public var athleteID: String
    public var place: String?
    /// "No fixed days" was tapped: an answer, unlike an empty list.
    public var noFixedDays: Bool?
    public var game: String?
    /// "Pick from the full list" was opened, so the list itself is the answer.
    public var usesFullList: Bool?
    /// The page after the week was shown ("Join …"), so it isn't asked twice.
    public var joinAnswered: Bool?
    /// The game this setup put in, so going back and changing the day never leaves two.
    public var gameID: String?
    /// The Living Week's own answers (`LivingWeek.swift`); nil in the setup from before.
    public var living: LivingWeek?
    /// The competitions it put in, by day, and the days it wrote a word of their own for.
    public var livingGames: [String: String]?
    public var livingDays: [String]?
    /// The days off it put in: only those are ever taken out again.
    public var livingBusy: [String]?
    /// Typed and not confirmed yet: an app closed in between doesn't lose it.
    public var said: String?

    public init(athleteID: String) { self.athleteID = athleteID }

    static let key = "onboarding.setupWeek"

    public static func save(_ draft: SetupWeekDraft, _ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(draft), forKey: key)
    }

    public static func load(athleteID: String, _ defaults: UserDefaults = .standard) -> SetupWeekDraft? {
        guard let data = defaults.data(forKey: key), let draft = try? JSONDecoder().decode(SetupWeekDraft.self, from: data),
              draft.athleteID == athleteID else { return nil }
        return draft
    }

    public static func clear(_ defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }
}

// MARK: - Page 2: birthday

/// Three number fields instead of a wheel that opens on today.
public struct BirthdayEntry: Equatable, Sendable {
    public enum Field: Hashable, Sendable { case day, month, year }

    public enum Check: Equatable, Sendable {
        /// Something is still empty.
        case incomplete
        /// The 31st of February, or a day that hasn't come yet.
        case impossible
        case date(Date)
    }

    public var day = ""
    public var month = ""
    public var year = ""

    public init() {}

    /// A birthday is always a Gregorian date, whatever calendar the phone shows.
    public static func gregorian(_ zone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    public init(date: Date, calendar: Calendar = BirthdayEntry.gregorian()) {
        let parts = calendar.dateComponents([.day, .month, .year], from: date)
        day = parts.day.map(String.init) ?? ""
        month = parts.month.map(String.init) ?? ""
        year = parts.year.map(String.init) ?? ""
    }

    /// The order this region writes a date in: March 4, 2010 · 4. März 2010 · 2010年3月4日.
    public static func order(locale: Locale = .current) -> [Field] {
        let pattern = DateFormatter.dateFormat(fromTemplate: "yMd", options: 0, locale: locale) ?? "MdY"
        var order: [Field] = []
        for letter in pattern {
            let field: Field? = switch letter {
            case "d": .day
            case "M", "L": .month
            case "y", "Y", "u", "r": .year
            default: nil
            }
            if let field, !order.contains(field) { order.append(field) }
        }
        return order.count == 3 ? order : [.month, .day, .year]
    }

    public subscript(field: Field) -> String {
        get {
            switch field {
            case .day: day
            case .month: month
            case .year: year
            }
        }
        set {
            // Only digits, and no more than the field holds (a pasted date doesn't end up in one box).
            let digits = newValue.compactMap(\.wholeNumberValue).map(String.init).joined()
            switch field {
            case .day: day = String(digits.prefix(2))
            case .month: month = String(digits.prefix(2))
            case .year: year = String(digits.prefix(4))
            }
        }
    }

    /// Whether nothing more can be typed here, so the cursor moves on by itself: "4" can only be April, "1" may be December.
    public func isFull(_ field: Field) -> Bool {
        let text = self[field]
        switch field {
        case .day: return text.count == 2 || (Int(text) ?? 0) > 3
        case .month: return text.count == 2 || (Int(text) ?? 0) > 1
        case .year: return text.count == 4
        }
    }

    public func check(now: Date = .now, calendar: Calendar = BirthdayEntry.gregorian()) -> Check {
        guard let d = Int(day), let m = Int(month), let y = Int(year), year.count == 4 else { return .incomplete }
        let parts = DateComponents(year: y, month: m, day: d)
        guard y >= 1900, (1...12).contains(m), (1...31).contains(d), let date = calendar.date(from: parts),
              calendar.dateComponents([.year, .month, .day], from: date) == parts, date <= now else { return .impossible }
        return .date(date)
    }
}

// MARK: - Page 3: sport

public enum SetupSports {
    /// The eight tiles. The list for the region is our choice, not a ranking we measured.
    public static func tiles(region: String?) -> [String] {
        switch region?.uppercased() {
        case "US", nil:
            ["soccer", "football", "basketball", "volleyball", "track-and-field", "swimming-diving", "tennis", "baseball"]
        case "DE", "AT", "CH":
            ["soccer", "team-handball", "basketball", "volleyball", "tennis", "track-and-field", "swimming-diving", "gymnastics"]
        default:
            ["soccer", "rugby", "basketball", "volleyball", "track-and-field", "swimming-diving", "tennis", "badminton"]
        }
    }

    /// "Running" is no sport's name here, but two sports are running. Shown first, each with what it means.
    static let runningWords: Set<String> = [
        "run", "running", "runner", "jogging", "laufen", "läufer", "joggen", "rennen", "correr", "carrera", "atletismo",
        "courir", "course", "course à pied", "corrida", "corsa", "correre", "ランニング", "走る",
    ]

    public static func meansRunning(_ query: String) -> Bool {
        runningWords.contains(query.trimmingCharacters(in: .whitespaces).lowercased())
    }

    public static func runningHint(_ slug: String) -> String? {
        switch slug {
        case "cross-country": "long runs, trails"
        case "track-and-field": "sprints, laps, jumps, throws"
        default: nil
        }
    }

    /// Going back and choosing the same sport again keeps the position and the format; another sport starts without them (B047).
    public static func keepsRole(configured: String?, picked: String?) -> Bool { configured != nil && configured == picked }
}

// MARK: - Page 5: place

public enum SetupPlace: String, CaseIterable, Sendable {
    case gym, home, none

    /// What a usual gym has. Bike and rower too: nobody without a gym gets one offered (canon 0, 15).
    static let gymKit: Set<String> = [
        "barbell", "rack", "weight-plate", "bumper-plates", "dumbbell", "kettlebell", "cable-machine", "lat-pulldown", "bench", "box",
        "pull-up-bar", "med-ball", "band", "foam-roller", "bike", "rowing-machine",
    ]

    /// "Got any of these?" under At home and No equipment.
    public static let extras = ["pull-up-bar", "band", "dumbbell", "bench", "kettlebell", "jump-rope"]

    /// The equipment after picking this place. Room to sprint, jump or throw is never assumed.
    public var kit: Set<String> { self == .gym ? Self.gymKit : [] }
}

// MARK: - Page 6: week

public enum SetupGame: String, CaseIterable, Sendable {
    case no, today, tomorrow

    public func date(from now: Date, calendar: Calendar) -> Date? {
        let start = calendar.startOfDay(for: now)
        switch self {
        case .no: return nil
        // Midnight = "time not set" everywhere in the app (`GameTime`).
        case .today: return start
        case .tomorrow: return calendar.date(byAdding: .day, value: 1, to: start)
        }
    }
}

public enum SetupWeek {
    /// The seven days as the region starts its week (1 = Sunday … 7 = Saturday).
    public static func weekdays(calendar: Calendar) -> [Int] { (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 } }

    /// "Game day", "Race day": the title on a day like that. Whole phrases, for the same reason as `gameQuestion`.
    public static func eventDay(_ language: SportLanguage) -> String {
        switch language.event {
        case "game": "Game day"
        case "match": "Match day"
        case "race": "Race day"
        case "meet": "Meet day"
        case "tournament": "Tournament day"
        case "regatta": "Regatta day"
        case "show": "Show day"
        case "round": "Round today"
        default: "Competition day"
        }
    }

    public static func eventTomorrow(_ language: SportLanguage) -> String {
        switch language.event {
        case "game": "Game tomorrow"
        case "match": "Match tomorrow"
        case "race": "Race tomorrow"
        case "meet": "Meet tomorrow"
        case "tournament": "Tournament tomorrow"
        case "regatta": "Regatta tomorrow"
        case "show": "Show tomorrow"
        case "round": "Round tomorrow"
        default: "Competition tomorrow"
        }
    }

    /// The page's question. A team practices; a runner runs; everybody else trains for their sport.
    public static func question(sportSlug: String?, language: SportLanguage) -> String {
        if let sportSlug, ["cross-country", "track-and-field", "indoor-track-and-field"].contains(sportSlug) {
            return tr("Which days do you run or train?")
        }
        return language.team ? tr("When do you practice?") : tr("Which days do you train for your sport?")
    }

    /// One whole sentence per kind of event, so no language has to bend a noun into it.
    public static func gameQuestion(_ language: SportLanguage) -> String {
        switch language.event {
        case "game": tr("Game today or tomorrow?")
        case "match": tr("Match today or tomorrow?")
        case "race": tr("Race today or tomorrow?")
        case "meet": tr("Meet today or tomorrow?")
        case "tournament": tr("Tournament today or tomorrow?")
        case "competition": tr("Competition today or tomorrow?")
        case "contest": tr("Contest today or tomorrow?")
        case "regatta": tr("Regatta today or tomorrow?")
        case "round": tr("Round today or tomorrow?")
        case "show": tr("Show today or tomorrow?")
        default: tr("Anything on today or tomorrow?")
        }
    }
}

// MARK: - Page 7: your first workout

/// What page 7 says, from the saved plan alone. Every case names a real day and the engine's own minutes.
public struct FirstWorkoutPage: Equatable, Sendable {
    public struct Facts: Equatable, Sendable {
        public var hour: Int
        public var experience: TrainingExperience
        public var place: SetupPlace
        public var gameToday = false
        public var gameTomorrow = false
        public var practiceToday = false
        /// "I can't train today", or a day off after an emergency: nothing is offered, easy movement included.
        public var cantTrain = false
        /// Built for today: the workout, or the one after practice.
        public var workout: Workout?
        /// The other length ("At the gym right now?"), nil when it isn't there (offline).
        public var otherMinutes: Int?
        public var easyMinutes: Int?
        /// The first workout on a later day: the weekday in the app's language, and its title.
        public var next: (day: String, title: String)?
        public var offline = false
        /// The sport's words for a game day and the day before.
        public var gameDayTitle = "Game day"
        public var gameTomorrowTitle = "Game tomorrow"
        /// The sport says "training", not "practice".
        public var saysTraining = false
        /// Something hurts and isn't answered "gone": the page says what that does to the plan.
        public var hurts = false

        public init(hour: Int, experience: TrainingExperience, place: SetupPlace) {
            self.hour = hour
            self.experience = experience
            self.place = place
        }

        public static func == (a: Facts, b: Facts) -> Bool {
            a.hour == b.hour && a.experience == b.experience && a.place == b.place && a.gameToday == b.gameToday
                && a.gameTomorrow == b.gameTomorrow && a.practiceToday == b.practiceToday && a.cantTrain == b.cantTrain && a.workout == b.workout
                && a.otherMinutes == b.otherMinutes && a.easyMinutes == b.easyMinutes && a.next?.day == b.next?.day
                && a.next?.title == b.next?.title && a.offline == b.offline && a.gameDayTitle == b.gameDayTitle
                && a.gameTomorrowTitle == b.gameTomorrowTitle && a.saysTraining == b.saysTraining && a.hurts == b.hurts
        }
    }

    public struct Workout: Equatable, Sendable {
        public var title: String
        public var minutes: Int
        /// The 15 minutes that need no gym.
        public var rightHere: Bool

        public init(title: String, minutes: Int, rightHere: Bool) {
            self.title = title
            self.minutes = minutes
            self.rightHere = rightHere
        }
    }

    public enum Action: Equatable, Sendable { case start, easy, home }

    /// Already in the athlete's language, all of them.
    public var title: String
    public var line: String
    /// "Full body · 15 min" above the exercises; nil when the page shows none.
    public var card: String?
    public var button: String
    public var action: Action
    public var link: String?
    /// Where the quiet link leads: Home, except on a practice day, where the workout waits behind it.
    public var linkAction: Action = .home
    /// "At the gym right now? 30 min".
    public var otherRow: String?

    public static func decide(_ f: Facts) -> FirstWorkoutPage {
        // Too late for a first workout: nobody starts at eleven at night because an app said so.
        if f.hour >= StarterRules.lastStartHour || f.hour < 5 { return allSet(f) }
        if f.cantTrain {
            var page = allSet(f)
            page.title = tr("No workout today")
            return page
        }
        if f.gameToday {
            return easy(f, title: AppLanguage.t(f.gameDayTitle),
                        line: f.hurts ? tr("Tell your coach what hurts before you start.") : f.next.map { tr("Save your energy. First workout: \($0.day).") } ?? tr("Save your energy."))
        }
        if f.gameTomorrow {
            // What the planner chose for today is what Home shows next: the same one here, never a second idea beside it.
            if let workout = f.workout, !f.hurts {
                return FirstWorkoutPage(title: AppLanguage.t(f.gameTomorrowTitle), line: f.next.map { tr("Just a little today. First workout: \($0.day).") } ?? tr("Just a little today."),
                                        card: tr("\(AppLanguage.t(workout.title)) · \(workout.minutes) min"), button: tr("Start"), action: .start, link: tr("Look around first"), otherRow: nil)
            }
            return easy(f, title: AppLanguage.t(f.gameTomorrowTitle),
                        line: f.hurts ? tr("Something hurts, so your next workouts can still change.")
                            : f.next.map { tr("Just a little today. First workout: \($0.day).") } ?? tr("Just a little today."))
        }
        if f.practiceToday {
            // A new lifter never gets a workout on top of practice.
            if let workout = f.workout, f.experience != .beginner {
                let after = f.saysTraining ? tr("\(workout.minutes) min. Do it after training.") : tr("\(workout.minutes) min. Do it after practice.")
                return FirstWorkoutPage(title: AppLanguage.t(workout.title), line: f.hurts ? after + " " + tr("It leaves out what hurts.") : after, card: nil,
                                        button: tr("Go to Home"), action: .home,
                                        link: f.saysTraining ? tr("Training is over? Start now") : tr("Practice is over? Start now"), linkAction: .start, otherRow: nil)
            }
            let title = f.saysTraining ? tr("Training today") : tr("Practice today")
            if f.hurts { return easy(f, title: title, line: tr("Tell your coach what hurts before you start.")) }
            if f.saysTraining {
                return easy(f, title: title, line: f.next.map { tr("That's enough for today. First workout: \($0.day).") } ?? tr("That's enough for today."))
            }
            return easy(f, title: title,
                        line: f.next.map { tr("Practice is your training today. First workout: \($0.day).") } ?? tr("Practice is your training today."))
        }
        // No weekday is promised while something hurts: the days after today are decided when they come.
        if f.workout == nil, f.hurts { return easy(f, title: tr("No workout today"), line: tr("Something hurts, so your next workouts can still change.")) }
        guard let workout = f.workout else { return f.next == nil && f.easyMinutes != nil ? easy(f, title: tr("You're all set"), line: tr("Start with a little movement.")) : allSet(f) }
        let name = AppLanguage.t(workout.title), minutes = workout.minutes
        return FirstWorkoutPage(title: tr("Your first workout"), line: line(f, workout), card: tr("\(name) · \(minutes) min"),
                                button: tr("Start"), action: .start, link: tr("Look around first"),
                                otherRow: f.offline ? nil : f.otherMinutes.flatMap { other(f, workout, minutes: $0) })
    }

    private static func line(_ f: Facts, _ workout: Workout) -> String {
        if f.hurts { return tr("It leaves out what hurts.") }
        if f.offline { return tr("You're offline. This one works anyway.") }
        guard workout.rightHere else { return tr("Built for your sport, with your equipment.") }
        return f.experience == .beginner ? tr("Right here, no equipment. It starts light.") : tr("Right here, no equipment. A bit of everything.")
    }

    /// Without a gym or equipment the other version is only about time: two minutes more or less is no choice.
    private static func other(_ f: Facts, _ workout: Workout, minutes: Int) -> String? {
        if f.place == .none, (workout.rightHere ? minutes - workout.minutes : workout.minutes - minutes) < 5 { return nil }
        if workout.rightHere {
            switch f.place {
            case .gym: return tr("At the gym right now? \(minutes) min")
            case .home: return tr("Got your equipment there? \(minutes) min")
            case .none: return tr("More time? \(minutes) min")
            }
        }
        return f.place == .none ? tr("Less time? \(minutes) min") : tr("Not there right now? \(minutes) min, no equipment")
    }

    private static func easy(_ f: Facts, title: String, line: String) -> FirstWorkoutPage {
        guard let minutes = f.easyMinutes else {
            return FirstWorkoutPage(title: title, line: line, card: nil, button: tr("Go to Home"), action: .home, link: nil, otherRow: nil)
        }
        return FirstWorkoutPage(title: title, line: line, card: nil, button: tr("Easy movement · \(minutes) min"), action: .easy,
                                link: tr("Go to Home"), otherRow: nil)
    }

    private static func allSet(_ f: Facts) -> FirstWorkoutPage {
        FirstWorkoutPage(title: tr("You're all set"), line: f.hurts ? tr("Something hurts, so your next workouts can still change.") : f.next.map { next in
            let title = inSentence(next.title)
            return tr("First workout: \(next.day), \(title).")
        } ?? tr("Your plan is ready."),
                         card: nil, button: tr("Go to Home"), action: .home, link: nil, otherRow: nil)
    }

    /// "full body" inside an English sentence; other languages keep their own capitals.
    private static func inSentence(_ title: String) -> String {
        let shown = AppLanguage.t(title)
        guard AppLanguage.current == "en", let first = shown.first else { return shown }
        return first.lowercased() + shown.dropFirst()
    }
}

// MARK: - Asked on day 2: the season

/// "Is your season on right now?" with one month instead of two dates.
public enum SeasonAsk {
    /// The first day of each of the next twelve months, this one included.
    public static func months(now: Date = .now, calendar: Calendar = .current) -> [Date] {
        guard let first = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
        return (0..<12).compactMap { calendar.date(byAdding: .month, value: $0, to: first) }
    }

    /// "Yes, until October": from the usual start when that is behind us, else from this month, to the end of the month picked.
    public static func on(untilMonth month: Date, usual: (start: Date, end: Date)?, now: Date = .now, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let today = calendar.startOfDay(for: now)
        let thisMonth = calendar.dateInterval(of: .month, for: now)?.start ?? today
        let end = calendar.dateInterval(of: .month, for: month).flatMap { calendar.date(byAdding: .day, value: -1, to: $0.end) } ?? today
        let start = usual.map(\.start).flatMap { $0 <= today && today <= (usual?.end ?? today) ? $0 : nil } ?? thisMonth
        return (start, max(end, today))
    }

    /// "Not yet, starts in March": as long as the sport's usual season, three months when that isn't known.
    public static func later(fromMonth month: Date, usual: (start: Date, end: Date)?, now: Date = .now, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let start = calendar.dateInterval(of: .month, for: month)?.start ?? calendar.startOfDay(for: now)
        let days = usual.flatMap { calendar.dateComponents([.day], from: $0.start, to: $0.end).day }.flatMap { $0 > 0 ? $0 : nil } ?? 90
        return (start, calendar.date(byAdding: .day, value: days, to: start) ?? start)
    }

    /// The stored months are US school seasons: only a US phone gets one filled in.
    public static func prefills(region: String?) -> Bool { region?.uppercased() == "US" }
}

// MARK: - Asked later, on Home

/// What the setup no longer asks and Home asks once, when it helps (canon section 2, "Asked later"). Home shows at most one
/// offer a day; these only say whether one is due. "Not now" closes it for good: Me keeps both.
public enum LaterAsk: String, CaseIterable, Sendable {
    /// From day 2, after the check-in: "Is your season on right now?"
    case season
    /// From day 5, with something to lose: "Save your progress."
    case saveProgress

    static let prefix = "ui.laterAsk."

    public static func isClosed(_ ask: LaterAsk, _ defaults: UserDefaults = .standard) -> Bool { defaults.bool(forKey: prefix + ask.rawValue) }
    public static func close(_ ask: LaterAsk, _ defaults: UserDefaults = .standard) { defaults.set(true, forKey: prefix + ask.rawValue) }

    /// `daysSinceJoining`: 0 on the first day.
    public static func seasonIsDue(seasonUnknown: Bool, daysSinceJoining: Int, checkedInToday: Bool, closed: Bool) -> Bool {
        seasonUnknown && daysSinceJoining >= 1 && checkedInToday && !closed
    }

    public static func saveIsDue(isGuest: Bool, daysSinceJoining: Int, workouts: Int, checkIns: Int, closed: Bool) -> Bool {
        isGuest && daysSinceJoining >= 4 && (workouts >= 2 || checkIns >= 3) && !closed
    }
}
