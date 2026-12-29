import Foundation

/// "Today" under Home's card (#40, home-final 2.4): what is planned and what is done, in the order of the day. What the
/// card already offers with a button isn't repeated. ATHLE ticks only what it knows: a practice whose time has passed
/// stays open until the athlete answers. No counts, no "missed". Foundation only (harness: `HomeListTests`).
public struct HomeRow: Sendable, Equatable, Identifiable {
    public enum Kind: Sendable, Equatable, Hashable {
        case checkIn, practice, game(String), coach, workout
        /// A finished workout, by its session.
        case finished(String)
        case skill(String), easyMovement, lesson(String), read(String), questions, practiceDays, season, evening
    }

    public let kind: Kind
    public let done: Bool
    public let title: String
    public let value: String?

    public var id: Kind { kind }

    /// Part of the day itself. Only these stand there with an open circle; a check-in, a lesson or the evening questions
    /// are offers and never look like something left undone.
    public var isPlanned: Bool {
        switch kind {
        case .practice, .game, .coach, .workout: true
        default: false
        }
    }

    init(_ kind: Kind, done: Bool = false, _ title: String, _ value: String? = nil) {
        self.kind = kind
        self.done = done
        self.title = title
        self.value = value
    }
}

/// What the list needs beyond `DayFacts`, already read from the stores.
public struct HomeExtras: Sendable, Equatable {
    public struct Item: Sendable, Equatable {
        public var id: String
        public var title: String
        public var minutes: Int?
        public init(id: String, title: String, minutes: Int? = nil) {
            self.id = id
            self.title = title
            self.minutes = minutes
        }
    }

    /// Finished today, first to last.
    public var finished: [Item] = []
    /// "Normal" or "Hard", when the athlete said it with one tap.
    public var practiceWord: String?
    /// Results by game ("Won 3–1").
    public var results: [String: String] = [:]
    public var skills: [Item] = []
    /// The one lesson Campus recommends too, else the long read.
    public var lesson: Item?
    public var read: Item?
    /// Read today: stays ticked.
    public var learned: Item?
    public var questionsOpen = 0
    /// Days since the athlete joined (0: today).
    public var daysHere = 0
    public var practiceDaysUnknown = false
    public var seasonDue = false

    public init() {}
}

public struct HomeList: Sendable, Equatable {
    /// Check-in, practice, game, workouts: always shown.
    public var day: [HomeRow] = []
    /// The optional rows, in their order; `shown` of them stand there, the rest behind "2 more".
    public var optional: [HomeRow] = []
    public var shown = 2
    /// Last, because it is the evening's.
    public var evening: HomeRow?

    public var isEmpty: Bool { day.isEmpty && optional.isEmpty && evening == nil }
    public var hidden: Int { max(0, optional.count - shown) }

    public func rows(open: Bool) -> [HomeRow] {
        day + (open ? optional : Array(optional.prefix(shown))) + (evening.map { [$0] } ?? [])
    }

    public static func make(_ f: DayFacts, card: NowCard, extras: HomeExtras) -> HomeList {
        var list = HomeList()
        // Nothing to do while sick or paused, and nothing before the morning: an answer at 1:00 would count for the new day (B064).
        guard !f.isPaused, !f.isResting, f.minute >= NowCard.nightEnd else { return list }
        list.shown = extras.daysHere < 7 ? 1 : 2
        let offered = Set(([card.link].compactMap { $0 } + card.buttons).map(\.action))

        // The check-in: today's answers stay one tap away.
        if f.checkedIn {
            list.day.append(HomeRow(.checkIn, done: true, "Check-in", AppLanguage.t("Change")))
        } else if !f.isFirstDay, card.state != .checkIn {
            list.day.append(HomeRow(.checkIn, "Check-in", AppLanguage.t("Open")))
        }

        list.day += fixed(f, card: card, extras: extras)

        if !f.isHeld {
            if let coach = f.coach, card.state != .coachWorkout {
                list.day.append(HomeRow(.coach, coach.title, coach.blocked ? AppLanguage.t("Not today") : tr("\(coach.minutes) min")))
            }
            if let workout = NowCard.pending(f), !offered.contains(.start), !offered.contains(.seeExercises), f.open == nil {
                // On a day with a coach's workout ATHLE's own stands behind it.
                list.day.append(HomeRow(.workout, AppLanguage.t(workout.title), f.coach != nil ? AppLanguage.t("Optional today") : tr("\(workout.minutes) min")))
            }
        }
        list.day += extras.finished.map { HomeRow(.finished($0.id), done: true, AppLanguage.t($0.title), $0.minutes.map { tr("\($0) min") }) }

        list.optional = optionalRows(f, offered: offered, extras: extras)
        if let learned = extras.learned { list.day.append(HomeRow(.lesson(learned.id), done: true, learned.title)) }

        if f.eveningAnswered {
            list.evening = HomeRow(.evening, done: true, "How was today?", AppLanguage.t("Change"))
        } else if !f.isFirstDay, card.state != .evening {
            list.evening = HomeRow(.evening, "How was today?", AppLanguage.t(f.minute >= NowCard.evening ? "Open" : "Tonight"))
        }
        return list
    }

    /// Practice and games, by their time.
    private static func fixed(_ f: DayFacts, card: NowCard, extras: HomeExtras) -> [HomeRow] {
        var rows: [(start: Int, row: HomeRow)] = []
        // The evening's card asks about the whole day: the rows below it don't ask the same again.
        let asks = card.state != .evening
        let onPractice: Set<NowCard.State> = [.practiceSoon, .practiceAhead, .practiceOver]
        if let practice = f.practice, !(onPractice.contains(card.state) && practice.start != nil), card.state != .practiceOver {
            let value: String? = practice.answered ? extras.practiceWord.map { AppLanguage.t($0) }
                : practiceIsOver(f) && asks ? AppLanguage.t("How was it?")
                : practice.start.map(NowCard.time) ?? AppLanguage.t("Add time")
            rows.append((practice.start ?? NowCard.evening, HomeRow(.practice, done: practice.answered, AppLanguage.t(f.words.Practice), value)))
        }
        let onGame: Set<NowCard.State> = [.gameSoon, .gameLater, .gameOver]
        for game in f.games where !(onGame.contains(card.state) && f.games.count == 1) {
            let over = NowCard.isOver(game, at: f.minute)
            let value: String? = extras.results[game.id]
                ?? (over && !game.rated && asks ? AppLanguage.t("How was it?") : over ? nil : game.start.map(NowCard.time) ?? AppLanguage.t("Add time"))
            rows.append((game.start ?? NowCard.evening, HomeRow(.game(game.id), done: over && game.rated, AppLanguage.t(f.words.Event), value)))
        }
        return rows.sorted { $0.start < $1.start }.map(\.row)
    }

    static func practiceIsOver(_ f: DayFacts) -> Bool {
        guard let practice = f.practice else { return false }
        return f.minute >= (practice.start == nil ? NowCard.evening : NowCard.end(practice))
    }

    /// Never more than two at once, one in the first week. A lesson never leads (K7).
    private static func optionalRows(_ f: DayFacts, offered: Set<NowCard.Action>, extras: HomeExtras) -> [HomeRow] {
        var rows: [HomeRow] = []
        if extras.practiceDaysUnknown { rows.append(HomeRow(.practiceDays, "When do you practice?", AppLanguage.t("Add"))) }
        guard !f.isFirstDay else { return rows }
        if extras.questionsOpen > 0, extras.daysHere >= 2, f.games.isEmpty {
            let title = extras.questionsOpen == 1 ? tr("1 question about you") : tr("\(extras.questionsOpen) questions about you")
            rows.append(HomeRow(.questions, title, tr("\(1) min")))
        }
        let mayMove = !f.isHeld && !f.isJustBack && !f.cantTrain
        if mayMove {
            rows += extras.skills.map { HomeRow(.skill($0.id), $0.title, $0.minutes.map { tr("\($0) min") }) }
        }
        if extras.seasonDue { rows.append(HomeRow(.season, "Your season", tr("\(3) min"))) }
        if let lesson = extras.lesson {
            rows.append(HomeRow(.lesson(lesson.id), lesson.title, lesson.minutes.map { tr("\($0) min") }))
        } else if let read = extras.read {
            rows.append(HomeRow(.read(read.id), read.title, read.minutes.map { tr("\($0) min") }))
        }
        // Today's own workout can be easy movement already: not a second one with other minutes.
        if mayMove, f.workout?.isEasy != true, let minutes = f.easyMinutes, !offered.contains(.easyMovement) {
            rows.append(HomeRow(.easyMovement, "Easy movement", tr("\(minutes) min")))
        }
        return rows
    }
}

/// Everything Home may want to say below "Next", most important first (home-final 2.6). One at a time; health always shows.
public enum HomeMessage: String, Sendable, CaseIterable {
    case watchWorkout, lowEnergy, coachNote, parentAnswer, planChanged, liftWeight, nextSeason, yesterdayPractice, firstWeek, weekReview, learned
    case practicePattern, optionalSessions, reminder, season, watch, account, moveWorkout, widget, winterIcon

    public var isHealth: Bool { self == .watchWorkout || self == .lowEnergy }
    /// An offer, not news: at most one a day.
    public var isOffer: Bool {
        switch self {
        case .reminder, .season, .watch, .account, .moveWorkout, .widget, .winterIcon: true
        default: false
        }
    }

    public struct Shown: Sendable, Equatable {
        public var now: [HomeMessage]
        /// Behind "2 more".
        public var more: [HomeMessage]
    }

    /// `offeredToday`: the offer already shown today, so a second one waits for tomorrow.
    public static func arrange(_ waiting: Set<HomeMessage>, offeredToday: HomeMessage?) -> Shown {
        let offer = offeredToday ?? allCases.first { $0.isOffer && waiting.contains($0) }
        let line = allCases.filter { waiting.contains($0) && (!$0.isOffer || $0 == offer) }
        let rest = line.filter { !$0.isHealth }
        return Shown(now: line.filter(\.isHealth) + rest.prefix(1), more: Array(rest.dropFirst()))
    }

    static let offerKey = "ui.homeOffer"

    public static func offered(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> HomeMessage? {
        let parts = (defaults.string(forKey: offerKey) ?? "").split(separator: "=").map(String.init)
        guard parts.count == 2, parts[0] == DayKey.of(date, calendar: calendar) else { return nil }
        return HomeMessage(rawValue: parts[1])
    }

    public static func noteOffer(_ message: HomeMessage, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        guard message.isOffer else { return }
        let entry = DayKey.of(date, calendar: calendar) + "=" + message.rawValue
        defaults.set(entry, forKey: offerKey)
        let seen = defaults.stringArray(forKey: offerDaysKey) ?? []
        if !seen.contains(entry) { defaults.set(Array((seen + [entry]).suffix(60)), forKey: offerDaysKey) }
    }

    static let offerDaysKey = "ui.homeOfferDays"
    static let answeredKey = "ui.homeAnswered"

    /// Answered, or shown on two earlier days without a tap: that says no too, and it never comes back by itself.
    public static func isOver(_ message: HomeMessage, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Bool {
        if (defaults.stringArray(forKey: answeredKey) ?? []).contains(message.rawValue) { return true }
        guard message.isOffer else { return false }
        let today = DayKey.of(date, calendar: calendar)
        let earlier = (defaults.stringArray(forKey: offerDaysKey) ?? []).filter { $0.hasSuffix("=" + message.rawValue) && !$0.hasPrefix(today + "=") }
        return earlier.count >= 2
    }

    /// Its question is settled for good.
    public static func answer(_ message: HomeMessage, _ defaults: UserDefaults = .standard) {
        let kept = (defaults.stringArray(forKey: answeredKey) ?? []).filter { $0 != message.rawValue }
        defaults.set(kept + [message.rawValue], forKey: answeredKey)
    }
}

/// What an answer changed, said once under the card (B025, N030): after the check-in always, also when nothing changed;
/// after any other answer only when today's workout is another one now.
public enum HomeNote {
    public static func line(before: DayFacts, after: DayFacts) -> String? {
        guard !after.isHeld, !after.workoutDone else { return nil }
        let was = NowCard.pending(before), now = NowCard.pending(after)
        if !before.checkedIn, after.checkedIn {
            if let was, let now, was.title != now.title { return tr("Changed: \(was.title) → \(now.title)") }
            // The card names what comes first (practice, a game): minutes only when there is a workout today.
            return NowCard.afterCheckIn(minutesBefore: was?.minutes ?? now?.minutes, minutesNow: now?.minutes,
                                        reason: now.flatMap { NowCard.reasonLine($0, words: after.words) })
        }
        guard before.checkedIn == after.checkedIn, let was, let now else { return nil }
        if was.title != now.title { return tr("Changed: \(was.title) → \(now.title)") }
        return was.minutes == now.minutes ? nil : tr("Changed: \(now.minutes) min now.")
    }
}
