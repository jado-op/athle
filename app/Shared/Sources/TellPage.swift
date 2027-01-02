import Foundation

/// The Tell ATHLE page without its drawing: the tiles, what an answer changes, which changes are shown (and why one isn't),
/// and the words of every row. Foundation only, so the harness reads the same sentences the athlete does.
public enum TellPage {
    // MARK: Tiles

    /// One tap instead of typing. The first six are on the page, the rest in the "More" line.
    public enum Tile: String, CaseIterable, Sendable, Identifiable {
        case workout, practice, tired, game, pain, cannotTrain, sick, noGym, exams, result
        public var id: String { rawValue }
    }

    /// The order on the page: a game evening starts with its result, a practice day with how practice was. "Something hurts"
    /// is always among the first six.
    public static func tiles(gameToRate: Bool, practiceToday: Bool) -> (first: [Tile], more: [Tile]) {
        var first: [Tile] = [.workout, .practice, .tired, .game, .pain, .cannotTrain]
        var more: [Tile] = [.sick, .noGym, .exams, .result]
        if gameToRate {
            first = [.result, .workout, .practice, .tired, .pain, .cannotTrain]
            more = [.game, .sick, .noGym, .exams]
        } else if practiceToday {
            first = [.practice, .workout, .tired, .game, .pain, .cannotTrain]
        }
        return (first, more)
    }

    /// Words ATHLE can't read ("the bus is late", in any language): the athlete says with one tap what they change.
    public enum Meaning: String, CaseIterable, Sendable, Identifiable {
        case lessTime, noGym, cannotTrain, pain, nothing
        public var id: String { rawValue }
        /// The tile that asks the same: not shown twice.
        public var tile: Tile? {
            switch self {
            case .noGym: .noGym
            case .cannotTrain: .cannotTrain
            case .pain: .pain
            case .lessTime, .nothing: nil
            }
        }
    }

    /// "I joined a gym" and nothing else: read in full, so nothing is left to guess at.
    public static func isOnlyLasting(_ read: TellParser.Result) -> Bool {
        let lasting = read.notes.contains { if case .lasting = $0 { true } else { false } }
        return lasting && read.unread.isEmpty && read.proposals.isEmpty && read.questions.isEmpty
    }

    /// The day of a competition that is over, saved in the app and still without how it went: one tap to add it.
    public static func stillToRate(_ read: TellParser.Result, world: World, calendar: Calendar = .current) -> Date? {
        for case .competitionBefore(let days) in read.notes {
            for day in days.reversed() where !world.gameRated.contains(calendar.startOfDay(for: day)) {
                if world.games.contains(where: { calendar.isDate($0.date, inSameDayAs: day) }) { return day }
            }
        }
        return nil
    }

    /// The day of a competition whose result is saved, when nothing else about it is left to do: one tap to change it.
    public static func alreadyRated(_ read: TellParser.Result, world: World, calendar: Calendar = .current) -> Date? {
        guard stillToRate(read, world: world, calendar: calendar) == nil else { return nil }
        var days: [Date] = []
        for case .competitionBefore(let said) in read.notes { days += said }
        for case .competitionOff(let day) in read.proposals { days.append(day) }
        return days.last { day in
            world.gameRated.contains(calendar.startOfDay(for: day)) && world.games.contains { calendar.isDate($0.date, inSameDayAs: day) }
        }
    }

    /// One short lesson that is already there; for a setback none, because a lesson isn't what helps then.
    public static func lesson(for feeling: TellParser.Feeling) -> String? {
        switch feeling {
        case .nervous: "ps-nerves-excitement"
        case .stressed: "ps-emotions"
        case .badGame: "ps-bad-games"
        case .coach: "coach"
        case .setback: nil
        }
    }

    /// Only what can change something: less time needs a workout today, and while training stays closed only pain is asked.
    public static func meanings(workoutToday: Bool, closed: Bool) -> [Meaning] {
        if closed { return [.pain, .nothing] }
        return Meaning.allCases.filter { $0 != .lessTime || workoutToday }
    }

    // MARK: Answers

    /// What a workout trained, as one tap. The same words and patterns the reader gives "I did legs".
    public enum Part: String, CaseIterable, Sendable, Identifiable {
        case legs, upperBody, core, fullBody, cardio
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .legs: "Legs"
            case .upperBody: "Upper body"
            case .core: "Core"
            case .fullBody: "Full body"
            case .cardio: "Cardio"
            }
        }
        var reading: (patterns: [String], qualities: [String], names: [String]) {
            switch self {
            case .legs: (["squat"], ["lowerStrength"], ["legs"])
            case .upperBody: (["push", "pull"], ["upperStrength"], ["upper body"])
            case .core: ([], ["core"], ["core"])
            case .fullBody: (["squat", "push", "pull"], ["lowerStrength", "upperStrength", "core"], ["full body"])
            case .cardio: ([], ["conditioning"], ["cardio"])
            }
        }
    }

    /// "I don't feel like training": what can be picked. No option is better than another, and none is chosen beforehand.
    public enum Less: Hashable, Sendable {
        case short(Int), dayOff, keep

        public var title: String {
            switch self {
            case .short(let minutes): tr("Only \(minutes) min")
            case .dayOff: "Day off"
            case .keep: "Keep my plan"
            }
        }

        /// nil: the plan stays.
        public func proposal(day: Date) -> TellParser.Proposal? {
            switch self {
            case .short(let minutes): .time(day: day, minutes: minutes)
            case .dayOff: .busy(from: day, days: 1)
            case .keep: nil
            }
        }
    }

    /// A short version is offered only where it is clearly shorter than the plan (`planned`: its minutes, nil when unknown).
    public static func lessChoices(planned: Int?) -> [Less] {
        (planned.map { $0 > 20 } ?? true ? [.short(15)] : []) + [.dayOff, .keep]
    }

    /// The same for one day of the plan. Practice alone has no short version, its length is the coach's; a day without either
    /// has nothing to choose, so nothing is asked.
    public static func lessChoices(on day: Date, planned: Int?, world: World, calendar: Calendar = .current) -> [Less] {
        let day = calendar.startOfDay(for: day)
        guard world.noWorkout.contains(day) else { return lessChoices(planned: planned) }
        return world.practiceAhead.contains(day) ? [.dayOff, .keep] : []
    }

    /// Today's planned workout as one answer to "What did you train?": ATHLE knows what it planned, so nobody has to say it again.
    public struct PlannedWorkout: Equatable, Sendable {
        public var parts: [Part]
        public var minutes: Int?

        /// nil when nothing in it is one of the answers (easy movement, stretching).
        public init?(regions: Set<GymRegion>, cardio: Bool, minutes: Int?) {
            let strength: [Part] = regions.count == GymRegion.allCases.count ? [.fullBody]
                : (regions.contains(.lower) ? [.legs] : []) + (regions.contains(.upper) ? [.upperBody] : []) + (regions.contains(.core) ? [.core] : [])
            parts = strength + (cardio ? [.cardio] : [])
            self.minutes = minutes
            if parts.isEmpty { return nil }
        }
    }

    public static func workout(day: Date, parts: [Part], level: Int, minutes: Int?) -> TellParser.Proposal {
        var draft = TellParser.WorkoutDraft(day: day)
        for part in Part.allCases where parts.contains(part) { draft.add(part.reading) }
        draft.level = level
        draft.whole = minutes
        return draft.proposal
    }

    /// "How was it?" for practice, with what there was a lot of.
    public static func practice(day: Date, level: Int, running: Bool, jumping: Bool) -> TellParser.Proposal {
        .training(day: day, qualities: (running ? ["conditioning"] : []) + (jumping ? ["jumping"] : []), level: level)
    }

    public static func game(day: Date, kind: TellParser.CompetitionWord, note: String?, hour: Int?, minute: Int?, calendar: Calendar = .current) -> TellParser.Proposal {
        let timed = hour.flatMap { calendar.date(bySettingHour: $0, minute: minute ?? 0, second: 0, of: day) }
        return .competition(date: timed ?? calendar.startOfDay(for: day), kind: kind, note: note, hasTime: timed != nil)
    }

    /// The level of a row that was only guessed ("Practice was good"), changed by a tap.
    public static func withLevel(_ level: Int, _ proposal: TellParser.Proposal) -> TellParser.Proposal {
        switch proposal {
        case .training(let day, let qualities, _): .training(day: day, qualities: qualities, level: level)
        case .gameReport(let day, let qualities, _): .gameReport(day: day, qualities: qualities, level: level)
        case .workout(let day, let patterns, let qualities, let names, _, let minutes):
            .workout(day: day, patterns: patterns, qualities: qualities, names: names, level: level, minutes: minutes)
        default: proposal
        }
    }

    public static func level(of proposal: TellParser.Proposal) -> Int? {
        switch proposal {
        case .training(_, _, let level), .gameReport(_, _, let level), .workout(_, _, _, _, let level, _): level
        default: nil
        }
    }

    // MARK: What is shown

    /// What the app already holds, for telling "nothing to change" from "not understood".
    public struct World: Sendable {
        public var now: Date
        public var games: [TellParser.Known]
        /// Days already off (day keys start of day).
        public var busy: Set<Date>
        /// Days whose check-in said "game" although none is saved.
        public var saidGame: Set<Date>
        public var practiceWeekdays: Set<Int>
        /// Weekdays the team lifts already (`PracticeSchedule.liftWeekdays`).
        public var liftWeekdays: Set<Int> = []
        public var sick: Bool
        public var paused: Bool
        public var openPain: Bool
        /// Days the plan knows and has no workout of ATHLE's still to come on.
        public var noWorkout: Set<Date> = []
        /// Days with a practice still to come and not called off.
        public var practiceAhead: Set<Date> = []
        /// Of the last days: those with a practice in the plan that nothing was said about, and those with one in the practice log.
        public var practiceBehind: Set<Date> = [], practiceLogged: Set<Date> = []
        /// Days with a game whose result or rating is saved.
        public var gameRated: Set<Date> = []
        /// This morning's check-in is saved.
        public var checkedIn = false
        /// Days in a week marked as an exam week, and days in a week with exams in the calendar.
        public var examWeek: Set<Date> = [], calendarExams: Set<Date> = []
        /// On holiday or travelling today.
        public var away = false
        public init(now: Date = .now, games: [TellParser.Known] = [], busy: Set<Date> = [], saidGame: Set<Date> = [], practiceWeekdays: Set<Int> = [],
                    sick: Bool = false, paused: Bool = false, openPain: Bool = false) {
            self.now = now; self.games = games; self.busy = busy; self.saidGame = saidGame; self.practiceWeekdays = practiceWeekdays
            self.sick = sick; self.paused = paused; self.openPain = openPain
        }
    }

    public struct Changes: Sendable, Equatable {
        public var rows: [TellParser.Proposal] = []
        /// One quiet line for each thing that was understood and changes nothing.
        public var reasons: [String] = []
    }

    /// The answer to a question about the athlete's own plan, in the plan's own words: nothing is worked out here.
    public struct PlanAnswer: Sendable, Equatable {
        public struct Row: Sendable, Equatable, Identifiable {
            public var id: Date
            public var day: String
            public var plan: String
        }
        public enum Page: Sendable, Equatable { case workout, games, practiceDays }
        /// "Today", the day's plan, and why.
        public var day: String?
        public var plan: String
        public var lines: [String] = []
        /// A week, one row a day.
        public var rows: [Row] = []
        public var page: Page?
    }

    /// A competition as the athlete's list has it: `title` in the sport's words ("Match · Home · Central").
    public struct Coming: Sendable {
        public var date: Date, title: String, hasTime: Bool
        public init(date: Date, title: String, hasTime: Bool) { self.date = date; self.title = title; self.hasTime = hasTime }
    }

    /// nil: the plan doesn't know the day (no plan yet, or one from another day).
    public static func answer(_ question: TellParser.PlanQuestion, record: PlanRecord?, games: [Coming], reasons: [String] = [], practiceOver: Bool = false,
                              words: Words) -> PlanAnswer? {
        let calendar = words.calendar, today = calendar.startOfDay(for: words.now)
        let plan = record.flatMap { calendar.isDate($0.builtAt, inSameDayAs: words.now) ? $0 : nil }
        func said(_ day: PlannedDay) -> String { TrainingCalendar.line(day.isDayOff ? day.items.filter { $0.kind == .off || $0.kind == .game } : day.items) }
        func away(_ date: Date, time: String?) -> String {
            let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: date)).day ?? 0
            let style = Date.FormatStyle(locale: AppLanguage.locale, calendar: calendar, timeZone: calendar.timeZone)
            return GameLine.whenLine(weekday: date.formatted(days < 7 ? style.weekday(.wide) : style.weekday(.wide).month(.wide).day()), days: days, time: time)
        }
        switch question {
        case .day(let date):
            guard let day = plan?.day(on: date, calendar: calendar) else { return nil }
            let ahead = day.items.filter { $0.state == .planned }, done = day.items.filter { $0.state == .done }
            let hasWorkout = calendar.isDate(date, inSameDayAs: today) && !day.isDayOff && ahead.contains { $0.kind == .workout }
            if !done.isEmpty {
                let was = TrainingCalendar.line(done)
                return PlanAnswer(day: words.When(date), plan: ahead.isEmpty ? was : TrainingCalendar.line(ahead),
                                  lines: [ahead.isEmpty ? "Done for today. Nothing else is planned." : tr("Done today: \(was)")], page: hasWorkout ? .workout : nil)
            }
            return PlanAnswer(day: words.When(date), plan: said(day), lines: [day.because].compactMap { $0 }, page: hasWorkout ? .workout : nil)
        case .why:
            guard var out = answer(.day(today), record: record, games: games, words: words) else { return nil }
            if !reasons.isEmpty, out.page == .workout { out.lines = reasons }
            return out
        case .week:
            guard let plan else { return nil }
            let style = Date.FormatStyle(locale: AppLanguage.locale, calendar: calendar, timeZone: calendar.timeZone).weekday(.wide)
            let rows = plan.days.filter { $0.date >= today }.prefix(7).map { day in
                PlanAnswer.Row(id: day.date, day: day.date == today || calendar.isDate(day.date, inSameDayAs: today) ? words.When(day.date) : day.date.formatted(style), plan: said(day))
            }
            return PlanAnswer(plan: "Your next seven days", rows: Array(rows))
        case .next(.game):
            guard let next = games.filter({ $0.hasTime ? $0.date >= words.now : calendar.startOfDay(for: $0.date) >= today }).min(by: { $0.date < $1.date }) else {
                return PlanAnswer(plan: "Nothing planned yet. Add one and the plan works around it.", page: .games)
            }
            let style = Date.FormatStyle(locale: AppLanguage.locale, calendar: calendar, timeZone: calendar.timeZone).hour().minute()
            return PlanAnswer(plan: next.title, lines: [away(next.date, time: next.hasTime ? next.date.formatted(style) : nil)], page: .games)
        case .next(let kind):
            guard let plan else { return nil }
            let from = kind == .practice && practiceOver ? calendar.date(byAdding: .day, value: 1, to: today) ?? today : today
            guard let day = plan.days.first(where: { day in !day.isDayOff && day.date >= from && day.items.contains { $0.kind == kind && $0.state == .planned } }),
                  let item = day.items.first(where: { $0.kind == kind && $0.state == .planned }) else {
                return PlanAnswer(plan: kind == .practice ? "No practice in the next seven days." : "No workout in the next seven days.", page: kind == .practice ? .practiceDays : nil)
            }
            return PlanAnswer(plan: TrainingCalendar.line([item]), lines: [away(day.date, time: nil)], page: kind == .workout && calendar.isDate(day.date, inSameDayAs: today) ? .workout : nil)
        }
    }

    /// The rows of a message: moves looked up in the athlete's own games, a span as one row a day (any single day can be
    /// unticked), the head first and pain next. A change that is already so isn't a row, it says why.
    public static func changes(_ result: TellParser.Result, world: World, words: Words, calendar: Calendar = .current) -> Changes {
        var out = Changes()
        func say(_ line: String) { if !out.reasons.contains(line) { out.reasons.append(line) } }
        func days(_ from: Date, _ count: Int) -> [Date] {
            (0..<max(1, min(count, 14))).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: from)) }
        }
        var all: [TellParser.Proposal] = []
        for move in result.moves {
            let moved = TellParser.moved(move, known: world.games, now: world.now, calendar: calendar)
            if moved.isEmpty { say(tr("You have no \(words.event) saved, so there is nothing to change.")) }
            all += moved
        }
        // "The game is cancelled" without a day: the next one in their list, which the row names.
        let known = world.games.map { (date: $0.date, kind: $0.kind ?? .game) }
        for off in result.off {
            if let gone = TellParser.calledOff(off, known: known, now: world.now, calendar: calendar) { all.append(gone) } else { say(tr("You have no \(words.event) saved, so there is nothing to change.")) }
        }
        // "I don't feel like training" on a day without a workout or practice: nothing to shorten, so nothing is asked. The words hold for a
        // rest day and after a finished workout, and can't be read as ATHLE having just cancelled one.
        for case .lessToday(let day) in result.asks where lessChoices(on: day, planned: nil, world: world, calendar: calendar).isEmpty {
            say(calendar.isDate(day, inSameDayAs: world.now) ? "Your plan has no workout to do today, so nothing changes." : "Your plan has no workout that day, so nothing changes.")
        }
        all += result.proposals
        for proposal in all {
            switch proposal {
            case .dayStatus(let status, let from, let count) where count <= 14:
                out.rows += days(from, count).map { .dayStatus(status, from: $0, days: 1) }
            case .noGym(let from, let count) where count <= 14:
                out.rows += days(from, count).map { .noGym(from: $0, days: 1) }
            // "I missed practice on Monday": only a practice the plan counted can stop counting, and a logged one is never taken out here.
            case .practice(let from, _, _) where isPracticeBehind(proposal, now: world.now, calendar: calendar):
                let day = calendar.startOfDay(for: from)
                if world.practiceLogged.contains(day) { say("You logged that practice. To change or delete it, tap the day in your training calendar.") }
                else if world.practiceBehind.contains(day) { out.rows.append(proposal) }
                else { say("Your plan had no practice that day. Nothing to change.") }
            case .practice(let from, let count, let happening) where count <= 14:
                out.rows += days(from, count).map { .practice(from: $0, days: 1, happening: happening) }
            case .busy(let from, let count):
                for day in days(from, count) {
                    if world.busy.contains(day) { say(tr("\(words.When(day)) is already a day off.")) } else { out.rows.append(.busy(from: day, days: 1)) }
                }
            // Nothing planned that day: there is nothing to train instead.
            case .focus(let day, _) where world.noWorkout.contains(calendar.startOfDay(for: day)): say("Your plan has no workout to do today, so nothing changes.")
            case .wellAgain where world.paused, .backHome where world.paused:
                say("Training stays paused until a doctor clears you")
            case .examsOver(let date) where world.calendarExams.contains(calendar.startOfDay(for: date)):
                say("Your calendar has exams that week, so it stays lighter.")
            case .examsOver(let date) where !world.examWeek.contains(calendar.startOfDay(for: date)):
                say("That week isn't marked as an exam week. Nothing to change.")
            case .backHome where world.sick:
                say("You're marked as sick. Once you're well, tap “I feel better” on Home.")
            case .backHome where !world.away:
                say("You're not marked as away. Nothing to change.")
            case .wellAgain where !world.sick:
                say("You're not marked as sick. Nothing to change.")
            case .competitionOff(let date) where !world.games.contains(where: { calendar.isDate($0.date, inSameDayAs: date) }) && !world.saidGame.contains(calendar.startOfDay(for: date)):
                say(tr("There is no \(words.event) saved for \(words.when(date))."))
            // What they wrote about that day is never thrown away by a sentence.
            case .competitionOff(let date) where world.gameRated.contains(calendar.startOfDay(for: date)):
                say(tr("You already saved how that \(words.event) went. You can change it here."))
            case .practiceDays(let weekdays) where Set(weekdays).isSubset(of: world.practiceWeekdays):
                say("Those practice days are already in your plan.")
            case .teamLifts(let weekdays) where Set(weekdays).isSubset(of: world.liftWeekdays):
                say("Those team lifts are already in your plan.")
            default:
                out.rows.append(proposal)
            }
        }
        for note in result.notes {
            switch note {
            // "I missed practice yesterday because I was sick": the practice is the change, so "nothing to change" would be wrong beside it.
            case .sickBefore where out.rows.contains { isPracticeBehind($0, now: world.now, calendar: calendar) || isCompetitionBehind($0, now: world.now, calendar: calendar) }: break
            case .sickBefore: say("You were sick before today. Nothing to change.")
            case .clearedElsewhere: say("A pause after a head injury ends in the Safety Center, once a doctor cleared you.")
            case .asPlanned: say("It stays in your plan. Nothing to change.")
            case .painOver: say(world.openPain ? "Good. Say it's gone in your check-in too. Training then comes back step by step." : "Good. Nothing to change.")
            case .focusLater(let day) where world.noWorkout.contains(calendar.startOfDay(for: day)): say("Your plan has no workout that day, so nothing changes.")
            case .missedBefore: say("There's nothing to catch up on. Your plan only counts what you did.")
            case .easyMovement: say("Good. Easy movement like that fits any day, so your plan stays as it is.")
            case .over where !out.rows.isEmpty: break
            case .over: say("That's over, so nothing ahead changes.")
            case .competitionBefore(let days):
                let saved = days.map { calendar.startOfDay(for: $0) }.filter { day in world.games.contains { calendar.isDate($0.date, inSameDayAs: day) } }
                if saved.isEmpty {
                    if days.count == 1 { say(tr("There is no \(words.event) saved for \(words.when(days[0])).")) }
                    say("Tell ATHLE how it went, like “I won” or “we lost”, and it's saved.")
                } else if saved.allSatisfy(world.gameRated.contains) {
                    say(tr("You already saved how that \(words.event) went. You can change it here."))
                } else {
                    say(tr("That \(words.event) is over. You can still save how it went."))
                }
            case .feeling(.nervous): say("Nerves are normal. They mean you care.")
            case .feeling: say("That sounds hard.")
            case .focusLater: say("ATHLE picks what you train on the day itself. Say it again that day.")
            case .lasting(.exercises): say("You can swap or take out any exercise in the workout itself.")
            case .lasting(.teamLift): say("Open the day your team lifts and pick “Team lift”. Your plan then adds no gym work there.")
            case .lasting: say("That stays, so it has its own page. Look it over and save it there.")
            case .slept: say(world.checkedIn ? "Your sleep counts through this morning's check-in. You can change it there." : "Your sleep counts through the morning check-in.")
            }
        }
        var seen: [TellParser.Proposal] = []
        for row in out.rows where !seen.contains(row) { seen.append(row) }
        out.rows = seen.filter { $0 == .headKnock } + seen.filter(isPain) + seen.filter { $0 != .headKnock && !isPain($0) }
        return out
    }

    public static func isPain(_ proposal: TellParser.Proposal) -> Bool { if case .pain = proposal { true } else { false } }

    /// Pain and a head knock are never lost by closing the page.
    public static func mustNotBeLost(_ proposals: [TellParser.Proposal]) -> Bool { proposals.contains { $0 == .headKnock || isPain($0) } }

    // MARK: The day's own page

    /// Whether the message opens "See what changes" (`DayChangeView`): only when all of it is about the day (practice, time,
    /// gym, equipment, a day off, a game). Never while `held` (`DayChanges.staysClosed`: sick, paused, a head injury, strong
    /// or chest pain), and never when the message itself says something like that: it is then saved the ordinary way.
    public static func opensDayPage(_ rows: [TellParser.Proposal], reading: TellParser.Result, held: Bool) -> Bool {
        func unwell(_ proposal: TellParser.Proposal) -> Bool {
            switch proposal {
            case .pain, .headKnock, .dayStatus: true
            default: false
            }
        }
        guard !held, !rows.isEmpty, !reading.emergency, !reading.support, reading.safety == nil, !reading.proposals.contains(where: unwell) else { return false }
        return rows.allSatisfy { row in
            switch row {
            case .practice, .time, .noGym, .busy, .competition, .competitionOff, .focus: true
            case .equipment(_, let days, _): days == 1
            default: false
            }
        }
    }

    /// Whether "Did we get this right?" is left out: one plain thing about one day, all of it understood, and the next page shows it
    /// again beside the workout and saves nothing by itself. Everything that page is there for keeps it: several things, a sentence
    /// that wasn't used, a competition (its date and time), the kit, days without a gym still ahead (reminders), a reason to read.
    public static func needsNoConfirming(_ changes: Changes, reading: TellParser.Result, now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard changes.rows.count == 1, changes.reasons.isEmpty, reading.unread.isEmpty, reading.conflicts.isEmpty, reading.questions.isEmpty,
              reading.maybes.isEmpty, reading.moves.isEmpty, reading.off.isEmpty, reading.notes.isEmpty, reading.redirect == nil, !reading.undo,
              reading.safety == nil, !reading.emergency, !reading.support else { return false }
        return switch changes.rows[0] {
        case .practice: !isPracticeBehind(changes.rows[0], now: now, calendar: calendar)
        case .time, .busy, .focus: true
        case .noGym(_, let days): days == 1 && !isRemindable(changes.rows[0], now: now, calendar: calendar)
        default: false
        }
    }

    /// A practice of a day that is over and didn't happen for the athlete: looked at and saved here, never on the day's own page.
    public static func isPracticeBehind(_ proposal: TellParser.Proposal, now: Date = .now, calendar: Calendar = .current) -> Bool {
        if case .practice(let from, 1, false) = proposal { return from < calendar.startOfDay(for: now) }
        return false
    }

    /// A competition of a day that is over, taken off because the athlete wasn't in it or it never happened.
    static func isCompetitionBehind(_ proposal: TellParser.Proposal, now: Date, calendar: Calendar) -> Bool {
        if case .competitionOff(let date) = proposal { return date < calendar.startOfDay(for: now) }
        return false
    }

    /// Days away or without a gym that a reminder can still help with: at least one is after today. Nobody needs to be reminded of
    /// the day they are talking about, and the phone isn't asked for notifications for it.
    public static func isRemindable(_ proposal: TellParser.Proposal, now: Date = .now, calendar: Calendar = .current) -> Bool {
        let from: Date, days: Int
        switch proposal {
        case .dayStatus(let status, let day, let count) where status == "holiday" || status == "travel": (from, days) = (day, count)
        case .noGym(let day, let count): (from, days) = (day, count)
        default: return false
        }
        guard let last = calendar.date(byAdding: .day, value: max(1, days) - 1, to: calendar.startOfDay(for: from)),
              let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else { return false }
        return last >= tomorrow
    }

    /// "Practice might be cancelled today", alone in the message: the day that would differ from the plan, to look at before anybody
    /// knows. With practice in the plan that is the day without it, and the other way round. nil: nothing certain enough to show.
    public static func justInCase(_ reading: TellParser.Result, games: [Date], hasPractice: (Date) -> Bool, calendar: Calendar = .current) -> TellParser.Proposal? {
        guard reading.maybes.count == 1, reading.unread.count == 1, let maybe = reading.maybes.first, reading.proposals.isEmpty, reading.moves.isEmpty,
              reading.off.isEmpty, reading.asks.isEmpty, reading.needs.isEmpty, reading.safety == nil, !reading.emergency, !reading.support else { return nil }
        switch maybe {
        case .practice(let day, 1, _): return .practice(from: day, days: 1, happening: !hasPractice(day))
        case .competition(let day, _, _, _), .competitionOff(let day):
            if games.contains(where: { calendar.isDate($0, inSameDayAs: day) }) { return .competitionOff(date: calendar.startOfDay(for: day)) }
            if case .competition = maybe { return maybe }
            return nil
        case .noGym(_, 1), .busy(_, 1), .time: return maybe
        default: return nil
        }
    }

    // MARK: Words

    /// Every sentence of the page's rows, in the sport's own words. A row is a fact and one short line; no sentence is built
    /// from pieces a language would order differently.
    public struct Words: Sendable {
        /// "game", "race", "match": the sport's word (translated when shown).
        public var event: String
        public var now: Date
        public var calendar: Calendar
        public var goalTitle: @Sendable (String) -> String
        public init(event: String = "game", now: Date = .now, calendar: Calendar = .current, goalTitle: @escaping @Sendable (String) -> String = { $0 }) {
            self.event = event; self.now = now; self.calendar = calendar; self.goalTitle = goalTitle
        }

        var Event: String { capital(event) }
        private func capital(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

        /// "Sat, Dec 12", with the time when it is known.
        public func day(_ date: Date, time: Bool = false) -> String {
            var style = Date.FormatStyle(locale: AppLanguage.locale, calendar: calendar, timeZone: calendar.timeZone).weekday(.abbreviated).month(.abbreviated).day()
            if time { style = style.hour().minute() }
            return date.formatted(style)
        }

        /// "today", "yesterday", "tomorrow", else the date.
        public func when(_ date: Date, time: Bool = false) -> String {
            let today = calendar.startOfDay(for: now)
            let offset = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: date)).day ?? 0
            if !time {
                switch offset {
                case 0: return AppLanguage.t("today")
                case -1: return AppLanguage.t("yesterday")
                case 1: return AppLanguage.t("tomorrow")
                default: break
                }
            }
            return day(date, time: time)
        }

        /// The same at the start of a sentence.
        public func When(_ date: Date) -> String { capital(when(date)) }

        public func kindWord(_ kind: TellParser.CompetitionWord) -> String { self.kind(kind) }
        func kind(_ kind: TellParser.CompetitionWord) -> String {
            switch kind {
            case .game: event
            case .tournament: "tournament"
            case .meet: event == "game" ? "meet" : event
            }
        }

        func levelWord(_ level: Int) -> String { word(level >= 3 ? "hard" : level <= 1 ? "easy" : "normal") }

        func list(_ words: [String]) -> String { words.map(word).joined(separator: ", ") }

        /// Single small words look like code to the translation tool; written out here it finds them.
        func word(_ word: String) -> String {
            switch word {
            case "barbell": AppLanguage.t("barbell")
            case "bench": AppLanguage.t("bench")
            case "box": AppLanguage.t("box")
            case "cables": AppLanguage.t("cables")
            case "bands": AppLanguage.t("bands")
            case "kettlebells": AppLanguage.t("kettlebells")
            case "machines": AppLanguage.t("machines")
            case "dumbbells": AppLanguage.t("dumbbells")
            case "bodyweight": AppLanguage.t("bodyweight")
            case "hard": AppLanguage.t("hard")
            case "easy": AppLanguage.t("easy")
            case "normal": AppLanguage.t("normal")
            case "Easy": AppLanguage.t("Easy")
            case "legs": AppLanguage.t("legs")
            case "calves": AppLanguage.t("calves")
            case "hamstrings": AppLanguage.t("hamstrings")
            case "quads": AppLanguage.t("quads")
            case "hips": AppLanguage.t("hips")
            case "shoulders": AppLanguage.t("shoulders")
            case "arms": AppLanguage.t("arms")
            case "chest": AppLanguage.t("chest")
            case "back": AppLanguage.t("back")
            case "core": AppLanguage.t("core")
            case "abs": AppLanguage.t("abs")
            case "sprinting": AppLanguage.t("sprinting")
            case "conditioning": AppLanguage.t("conditioning")
            case "jumping": AppLanguage.t("jumping")
            case "cardio": AppLanguage.t("cardio")
            case "squats": AppLanguage.t("squats")
            default: AppLanguage.t(word)
            }
        }

        func regions(_ raw: [String]) -> String { list(raw.compactMap(ContextRegion.init(rawValue:)).map { $0 == .wholeBody ? "whole body" : String($0.phrase.dropFirst(5)) }) }

        func qualities(_ raw: [String]) -> String {
            list(raw.compactMap(ContextQuality.init(rawValue:)).filter { $0 != .skill || raw.count == 1 }.map(\.title))
        }

        func equipment(_ tags: [String]) -> String {
            let names: [String: String] = ["dumbbell": "dumbbells", "barbell": "barbell", "bench": "bench", "cable-machine": "cables",
                                           "band": "bands", "kettlebell": "kettlebells", "pull-up-bar": "pull-up bar", "box": "box",
                                           "med-ball": "med ball", "lat-pulldown": "machines"]
            var out: [String] = []
            for tag in tags { if let name = names[tag], !out.contains(name) { out.append(name) } }
            return list(out.isEmpty ? ["bodyweight"] : out)
        }

        /// The fact without its day: what "ATHLE remembers" keeps, so a stored "today" is never wrong tomorrow.
        private func isThisWeek(_ date: Date) -> Bool { calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear) }

        public func fact(_ proposal: TellParser.Proposal) -> String {
            switch proposal {
            case .competition(_, let word, let note, _): return note.map { tr("\(capital(kind(word))) \($0)") } ?? AppLanguage.t(capital(kind(word)))
            case .pain(let areas, let level):
                let names = list(areas.compactMap { PainArea(rawValue: $0)?.title })
                return tr("Pain: \(names) · \((PainLevel(rawValue: level) ?? .some).title)")
            case .headKnock: return "Pause training — possible head injury"
            case .examWeek: return "Exams"
            case .dayStatus(let status, _, _): return status == "sick" ? "Sick" : status == "travel" ? "Travel" : "Holiday"
            case .noGym: return "No gym"
            case .practice(_, _, let happening): return happening ? "Practice" : "No practice"
            case .practiceDays: return "Practice every week"
            case .teamLifts: return "Team lift every week"
            case .teamLift: return "Team lift"
            case .practiceAhead(_, let hard): return hard ? "Hard practice" : "Light practice"
            case .goals(let goals): return tr("Goals: \(list(goals.map(goalTitle)))")
            case .season(let part, _): return part == "pre" ? "Pre-season starts" : part == "end" ? "Season ends" : "Season starts"
            case .fatigue(_, let raw, let level):
                let names = regions(raw)
                return level >= 3 ? tr("Very tired: \(names)") : level == 2 ? tr("Tired: \(names)") : tr("A little tired: \(names)")
            case .fatigueOver(let raw): return tr("Not tired anymore: \(regions(raw))")
            case .training(_, let raw, let level):
                let what = qualities(raw)
                return what.isEmpty ? tr("Practice · \(levelWord(level))") : level >= 3 ? tr("Practice · \(levelWord(level)), a lot of \(what)") : tr("Practice · \(levelWord(level)), \(what)")
            case .gameReport(_, let raw, let level):
                let what = qualities(raw)
                return what.isEmpty ? tr("\(Event) · \(levelWord(level))") : tr("\(Event) · \(levelWord(level)), \(what)")
            case .workout(_, _, _, let names, let level, let minutes):
                let what = names.isEmpty ? levelWord(level) : list(names) + ", " + levelWord(level)
                guard let minutes, minutes > 0 else { return tr("Workout · \(what)") }
                return tr("Workout · \(what), \(minutes) min")
            case .equipment(_, _, let tags): return tr("Only \(equipment(tags))")
            case .time(_, let minutes): return minutes >= 90 ? "Plenty of time" : tr("\(minutes) minutes")
            case .result(_, let outcome, let score, let placement, let rating):
                return CompetitionResult(id: "", outcome: CompetitionResult.Outcome(rawValue: outcome) ?? .win, placement: placement, score: score, rating: rating ?? 0).summary
            case .busy: return "Day off"
            case .focus(_, let focus): return focus.title
            case .pushUps(_, let count): return tr("\(count) push-ups")
            case .competitionOff: return tr("Remove: \(Event)")
            case .wellAgain: return "Feeling better"
            case .backHome: return "Back home"
            case .examsOver(let date): return isThisWeek(date) ? "Exams are over" : "No exams"
            }
        }

        /// The day a row is about.
        func days(_ proposal: TellParser.Proposal) -> String? {
            func span(_ from: Date, _ count: Int) -> String {
                guard count > 1, let last = calendar.date(byAdding: .day, value: count - 1, to: from) else { return when(from) }
                return tr("\(day(from)) to \(day(last))")
            }
            switch proposal {
            case .competition(let date, _, _, let time): return when(date, time: time)
            case .examsOver(let date) where isThisWeek(date): return nil
            case .examWeek(let date), .examsOver(let date):
                // The Monday in the calendar's own week, as the exam week is saved: where weeks begin on Sunday it comes after that Sunday.
                let start = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
                let monday = calendar.date(byAdding: .day, value: (9 - calendar.component(.weekday, from: start)) % 7, to: start) ?? start
                return tr("week of \(day(monday))")
            case .dayStatus(_, let from, let count), .noGym(let from, let count), .practice(let from, let count, _), .equipment(let from, let count, _), .busy(let from, let count): return span(from, count)
            case .season(_, let date), .fatigue(let date, _, _), .training(let date, _, _), .gameReport(let date, _, _), .workout(let date, _, _, _, _, _), .time(let date, _),
                 .result(let date, _, _, _, _), .pushUps(let date, _), .competitionOff(let date), .focus(let date, _), .teamLift(let date), .practiceAhead(let date, _): return when(date)
            case .practiceDays(let weekdays), .teamLifts(let weekdays):
                let symbols = calendarSymbols
                return weekdays.sorted { ($0 + 5) % 7 < ($1 + 5) % 7 }.compactMap { symbols.indices.contains($0 - 1) ? symbols[$0 - 1] : nil }.joined(separator: ", ")
            case .pain, .headKnock, .goals, .fatigueOver, .wellAgain, .backHome: return nil
            }
        }

        private var calendarSymbols: [String] {
            var named = calendar
            named.locale = AppLanguage.locale
            return named.standaloneWeekdaySymbols
        }

        /// The row's fact, with its day: "Game vs. Central · Sat, Dec 12, 4:00 PM".
        public func title(_ proposal: TellParser.Proposal) -> String {
            let fact = AppLanguage.t(fact(proposal))
            return days(proposal).map { fact + " · " + $0 } ?? fact
        }

        /// What happens, in eight words or fewer — pain, head and illness in full.
        public func line(_ proposal: TellParser.Proposal) -> String {
            switch proposal {
            case .competition: return "Easier training before it."
            case .pain: return "Today's training leaves it alone. Sharp or getting worse: stop and get it checked."
            case .headKnock: return "No training until a doctor clears you. Tell a parent or coach today."
            case .examWeek: return "Fewer, shorter workouts that week."
            case .dayStatus(let status, _, _): return status == "sick" ? "No training. Rest up." : "Short workouts without equipment, if you like."
            case .noGym: return "Workouts without equipment."
            case .practice(let from, _, false) where from < calendar.startOfDay(for: now): return "Your plan no longer counts it as training."
            case .practice(_, _, let happening): return happening ? "Your workout gets shorter that day." : "Your plan uses the free day."
            case .practiceDays: return "Your workouts go around it."
            case .teamLifts: return "It counts as your gym work that day."
            case .teamLift: return "It counts as your gym work that day."
            case .practiceAhead(_, let hard): return hard ? "Any workout of your own that day is shorter and easy on your legs." : "It leaves a little more room for your own workout than a normal practice."
            case .goals: return "More of this in your training."
            case .season(let part, _):
                return part == "pre" ? "Strength and speed for the season from then." : part == "end" ? "A few easy weeks, then you build again." : "Shorter workouts, so you're fresh to compete."
            case .fatigue: return "Easier work there. We ask again tomorrow."
            case .fatigueOver: return "They train normally again."
            case .training, .gameReport: return "Your next workout doesn't repeat it."
            case .workout: return "Saved to your workouts."
            case .equipment: return "Just for that time."
            case .time(_, let minutes): return minutes >= 90 ? "Room for the full workout." : "Your workout fits that time."
            case .result: return tr("Saved with your \(event) results.")
            case .busy: return "Workouts move to other days."
            case .focus: return "What your workout trains today."
            case .pushUps: return "Added to your push-ups."
            case .competitionOff(let date) where date < calendar.startOfDay(for: now): return "Your plan no longer counts it as training."
            case .competitionOff: return "The days around it train normally again."
            case .wellAgain: return "Easy first days. Still feeling off? Rest longer."
            case .backHome: return "Your normal workouts are back from today."
            case .examsOver(let date): return isThisWeek(date) ? "Your normal workouts are back from today." : "Your normal workouts that week."
            }
        }
    }

    /// Facts saved before the day was left out of them ("Hard practice · today"): the old ending comes off when shown.
    public static func withoutDay(_ text: String) -> String {
        for ending in ["today", "yesterday", "tomorrow", AppLanguage.t("today"), AppLanguage.t("yesterday"), AppLanguage.t("tomorrow")] where text.hasSuffix(" · " + ending) {
            return String(text.dropLast(ending.count + 3))
        }
        return text
    }

    // MARK: A told workout and the watch

    /// Whether what was told is the workout the watch already saved: the same kind of work, or nothing that says otherwise.
    public static func sameWorkout(toldRegions: Set<String>, toldCardio: Bool, savedRegions: Set<String>, savedCardio: Bool) -> Bool {
        if toldRegions.isEmpty && !toldCardio { return true }
        if savedRegions.isEmpty && !savedCardio { return true }
        return !toldRegions.isDisjoint(with: savedRegions) || toldCardio && savedCardio
    }

    // MARK: Draft

    /// Unsent words stay for the day they were typed, on this phone only (no backed-up prefix).
    public static func draft(_ defaults: UserDefaults = .standard, now: Date = .now, calendar: Calendar = .current) -> String? {
        guard let text = defaults.string(forKey: "tell.draft"), !text.isEmpty, let at = defaults.object(forKey: "tell.draftAt") as? Date,
              calendar.isDate(at, inSameDayAs: now) else { return nil }
        return text
    }

    public static func keepDraft(_ text: String, _ defaults: UserDefaults = .standard, now: Date = .now) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            defaults.removeObject(forKey: "tell.draft")
            defaults.removeObject(forKey: "tell.draftAt")
        } else {
            defaults.set(clean, forKey: "tell.draft")
            defaults.set(now, forKey: "tell.draftAt")
        }
    }

    /// Sentences opened from search that are only a beginning: the matching question opens instead of an error.
    public static func starter(_ text: String) -> Starter? {
        switch text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "i did a workout:", "did a workout today:": .workout
        case "extra practice on": .extraPractice
        default: nil
        }
    }
    public enum Starter: Sendable { case workout, extraPractice }
}
