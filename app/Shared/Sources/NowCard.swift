import Foundation

/// Home's and Workout's one card (#40, home-final 2.2 and 2.3 with canon 3.1): which of the day's states wins, and its
/// title, line, buttons and what each button does, together in one value. A button without an action can't be built, so
/// the dead "Check in" can't come back (B001). The card decides no training: it words what `TodayEngine.todaysPick`
/// and `TrainingGate` decided, from one `DayFacts`. Foundation only (harness: `NowCardTests`).
public struct NowCard: Sendable, Equatable {
    /// Every state, first match wins: the order of the cases is the order of the decision.
    public enum State: String, Sendable, CaseIterable {
        case paused, night, sick, strongPain, workoutOpen, notTraining, gameSoon, gameOver, practiceSoon, checkIn, gameLater
        case practiceAhead, practiceOver, easyDays, coachWorkout, workout, evening, done, restDay
    }

    /// The card's colour, by job (V9): lemon for training, green for games, lilac for the morning, coral for the evening.
    public enum Tone: String, Sendable { case training, game, body, mind, calm }

    /// What a button does. Each opens or saves something; none only moves the view.
    public enum Action: String, Sendable, CaseIterable {
        case checkIn, normalDay, somethingDifferent, skipCheckIn
        case start, seeExercises, enoughForToday, wantMore
        case startCoach, seeCoachWorkout
        case continueWorkout, endWorkout, finishWorkout
        case practiceNormal, practiceHard, practiceMissed, practiceLater, noPracticeToday
        case getReady, addGameTime, rateGame, rateLater
        case evening, eveningLater, yesterdayEvening
        case feelBetter, whenToGetHelp, headInjury
        case easyMovement, travelTips, backToNormal, trainAfterAll
        case loadExercises, seeWeek, seeTrained
    }

    public struct Choice: Sendable, Equatable {
        public let label: String
        public let action: Action
        init(_ label: String, _ action: Action) {
            self.label = label
            self.action = action
        }
    }

    public let state: State
    public let tone: Tone
    public let title: String
    /// One or two whole sentences.
    public let line: String
    /// The black button; after practice the three answers, equal in weight. Empty: nothing to do.
    public let buttons: [Choice]
    /// At most one quiet link.
    public let link: Choice?

    /// Changes only when the card says or does something else (animate and announce by it).
    public var key: String {
        ([state.rawValue, title, line] + buttons.map(\.action.rawValue) + [link?.action.rawValue ?? ""]).joined(separator: "|")
    }

    // MARK: Switches

    /// The 3-page check-in ships (F055). Off, the card says "8 short questions" (canon 3.1): the promise must be true.
    public static let shortCheckInShips = false

    // MARK: The day's clock, in minutes after midnight

    public static let nightEnd = TodayPlan.nightEnd
    public static let evening = TodayPlan.eveningStart
    public static let workoutEnd = TodayPlan.workoutCutoff
    static let lead = 60
    static let gameLength = 120
    static let practiceLength = 90

    // MARK: Decide

    public static func decide(_ f: DayFacts) -> NowCard {
        for state in State.allCases {
            if let card = card(state, f) { return card }
        }
        return rest(f)
    }

    /// The card of one state, or nil when it isn't true now.
    static func card(_ state: State, _ f: DayFacts) -> NowCard? {
        let now = f.minute
        switch state {
        case .paused:
            guard f.isPaused else { return nil }
            return NowCard(state, .calm, tr("Training is paused"), tr("Until a doctor clears you."), [Choice(tr("What to do now"), .headInjury)])

        case .night:
            guard now < nightEnd else { return nil }
            // A workout interrupted at night keeps its way back, quietly: the night still says sleep.
            let goOn = f.open?.nothingLeft == false && !f.isHeld
            return NowCard(state, .calm, tr("Sleep well"), tr("Everything else can wait."), [],
                           goOn ? Choice(tr("Finish your workout"), .continueWorkout)
                               : f.yesterdayOpen && !f.isResting ? Choice(tr("Answer about yesterday"), .yesterdayEvening) : nil)

        case .sick:
            guard f.isResting else { return nil }
            return NowCard(state, .calm, tr("Rest up"), tr("No training until you feel better. Told to rest? Wait until you're cleared."),
                           [Choice(tr("I feel better"), .feelBetter)], help)

        case .strongPain:
            // The chest first: it is never only "a lot of pain".
            if f.pain.chest {
                return NowCard(state, .calm, tr("No training today"), tr("Chest pain needs checking. Tell an adult now."), [help])
            }
            guard f.pain.strong else { return nil }
            return NowCard(state, .calm, tr("No training today"),
                           tr("You reported a lot of pain. Tell a coach, athletic trainer or parent."), [], help)

        case .workoutOpen:
            guard let open = f.open else { return nil }
            if open.nothingLeft {
                return NowCard(state, .calm, tr("Stop here for today"), tr("What you did is saved."), [Choice(tr("Finish"), .finishWorkout)], help)
            }
            let line = open.partLoadsPain ? tr("We took out what loads the sore spot.")
                : tr("\(open.title), \(open.done) of \(open.total) exercises done.")
            return NowCard(state, .training, tr("Finish your workout"), line,
                           [Choice(tr("Continue"), .continueWorkout)], Choice(tr("End it here"), .endWorkout))

        case .notTraining:
            if f.cantTrain {
                let line = f.movedTo.map { tr("OK. Moved to \(weekday($0.date)): \($0.title).") } ?? tr("OK. Your week goes on tomorrow.")
                return NowCard(state, .calm, tr("No workout today"), line, [], Choice(tr("I can train after all"), .trainAfterAll))
            }
            guard f.status == .travel || f.status == .holiday, let workout = pending(f), !f.isJustBack else { return nil }
            var line = workout.noEquipment ? tr("\(workout.minutes) min, no equipment.") : tr("\(workout.minutes) min.")
            if f.pain.any {
                line = joined(line, tr("It leaves out what hurts."))
            } else if f.status == .holiday {
                line = joined(line, tr("Or just enjoy it."))
            }
            return NowCard(state, .training, tr("Training is optional"), line, [Choice(tr("Start"), .start)],
                           f.status == .travel ? Choice(tr("Travel tips"), .travelTips) : Choice(tr("I'm back"), .backToNormal))

        case .gameSoon:
            guard let game = f.games.first(where: { isNow($0, at: now) }), let start = game.start else { return nil }
            if now >= start {
                return NowCard(state, .game, tr("\(f.words.Event) time"), tr("Good luck."), [], f.pain.any || f.isJustBack ? help : nil)
            }
            if f.games.contains(where: { isOver($0, at: now) }) {
                return withCare(f, state, .game, tr("Next \(inside(f.words.Event)) at \(time(start))"), tr("Rest a bit. Drink. Eat if you're hungry."),
                                [Choice(tr("Get ready, 2 min"), .getReady)], nil)
            }
            return gameCard(f, game, state)

        case .gameOver:
            guard !f.games.contains(where: { !isOver($0, at: now) }),
                  f.games.contains(where: { isOver($0, at: now) && !$0.rated && !$0.putOff }) else { return nil }
            return NowCard(state, .mind, sentence(tr("How was the \(inside(f.words.Event))?")), tr("A few quick questions."),
                           [Choice(tr("Answer"), .rateGame)], Choice(tr("Later"), .rateLater))

        case .practiceSoon:
            guard let practice = f.practice, !practice.answered, let start = practice.start, now >= start - lead, now < end(practice) else { return nil }
            if now >= start {
                // It can end early: the athlete says so, never the clock.
                let next = pending(f)
                return withCare(f, state, .calm, f.words.Practice, joined(tr("Have a good one."), next.map { tr("Your \($0.minutes)-min workout comes after.") } ?? ""), [],
                                next == nil ? nil : Choice(tr("Practice is over? Start now"), .start))
            }
            return practiceCard(f, state, start: start)

        case .checkIn:
            guard !f.checkedIn, !f.checkInSkipped, !f.isFirstDay, now < evening else { return nil }
            return checkInCard(f)

        case .gameLater:
            guard let game = f.games.first(where: { !isOver($0, at: now) }) else { return nil }
            return gameCard(f, game, state)

        case .practiceAhead:
            guard let practice = f.practice, !practice.answered, let start = practice.start, now < start - lead else { return nil }
            return practiceCard(f, state, start: start)

        case .practiceOver:
            guard let practice = f.practice, !practice.answered, !practice.putOff, pending(f) != nil,
                  now >= (practice.start == nil ? evening : end(practice)) else { return nil }
            return NowCard(state, .mind, sentence(tr("How was \(inside(f.words.Practice))?")), tr("One tap, so your plan knows."),
                           [Choice(tr("Normal"), .practiceNormal), Choice(tr("Hard"), .practiceHard), Choice(tr("Didn't go"), .practiceMissed)],
                           Choice(tr("Not yet"), .practiceLater))

        case .easyDays:
            guard !f.workoutDone, now < workoutEnd else { return nil }
            if f.isJustBack {
                return NowCard(state, .calm, tr("Take it slow"), tr("Light movement only. Fever or feeling worse? Stop and rest."),
                               f.easyMinutes.map { [Choice(tr("Easy movement, \($0) min"), .easyMovement)] } ?? [], help)
            }
            guard f.noWorkoutBecauseOfPain, f.workout == nil else { return nil }
            return NowCard(state, .calm, tr("No workout today"), tr("Give it time."), [], help)

        case .coachWorkout:
            guard let coach = f.coach, !coach.blocked, now < workoutEnd else { return nil }
            if coach.partLoadsPain {
                return NowCard(state, .training, coach.title, tr("From your coach. Part of it loads the sore spot."),
                               [Choice(tr("See what to leave out"), .seeCoachWorkout)])
            }
            let count = coach.exercises == 1 ? tr("From your coach, \(coach.team). 1 exercise, about \(coach.minutes) min.")
                : tr("From your coach, \(coach.team). \(coach.exercises) exercises, about \(coach.minutes) min.")
            return NowCard(state, .training, coach.title, count, [Choice(tr("Start"), .startCoach)], Choice(tr("See exercises"), .seeCoachWorkout))

        case .workout:
            guard now < workoutEnd else { return nil }
            if !f.exercisesLoaded, f.games.isEmpty, !f.workoutDone {
                // Never "Rest day" and never Start while the exercises aren't here.
                return NowCard(state, .calm, tr("Almost ready"), tr("Your exercises load as soon as you're online."), [Choice(tr("Try again"), .loadExercises)])
            }
            guard let workout = pending(f) else { return nil }
            return workoutCard(f, workout)

        case .evening:
            guard now >= evening, !f.eveningAnswered, !f.eveningSkipped, !f.isFirstDay, happened(f) || f.isSunday else { return nil }
            return happened(f)
                // What they finished stays said when the evening's question takes over the card.
                ? NowCard(state, .mind, tr("How was today?"), f.workoutDone ? tr("Your workout is done. A few questions for tomorrow's plan.")
                              : tr("A few quick questions. Tomorrow's plan uses them."),
                          [Choice(tr("Answer"), .evening)], Choice(tr("Not tonight"), .eveningLater))
                : NowCard(state, .mind, tr("How was your week?"), tr("One question about next week."),
                          [Choice(tr("Answer"), .evening)], Choice(tr("Not tonight"), .eveningLater))

        case .done:
            return doneCard(f)

        case .restDay:
            return rest(f)
        }
    }

    // MARK: Cards with more than one form

    private static func checkInCard(_ f: DayFacts) -> NowCard {
        let title = tr("How are you today?")
        let later = Choice(tr("Skip for now"), .skipCheckIn)
        let button = Choice(tr("Check in"), .checkIn)
        // Open pain is asked first, place by place, never closed by one tap.
        if !f.pain.open.isEmpty { return NowCard(.checkIn, .body, title, tr("First: how is the sore spot now?"), [button], later) }
        if f.usualDayKnown, f.pain.today.isEmpty, f.illness == nil {
            return NowCard(.checkIn, .body, tr("Feeling normal today?"), tr("Only if nothing hurts and you're not sick."),
                           [Choice(tr("Normal, no pain, not sick"), .normalDay)], Choice(tr("Something's different"), .somethingDifferent))
        }
        if let game = f.games.first(where: { !isOver($0, at: f.minute) }), let start = game.start {
            return NowCard(.checkIn, .body, title, joined(tr("\(f.words.Event) at \(time(start))."), tr("A quick check-in first.")), [button], later)
        }
        return NowCard(.checkIn, .body, title, checkInLine, [button], later)
    }

    /// The check-in's own promise, also for the row and the reminder.
    public static var checkInLine: String {
        shortCheckInShips ? tr("A few quick questions. Then your training fits you.") : tr("8 short questions. Then your training fits you.")
    }

    private static func gameCard(_ f: DayFacts, _ game: DayFacts.Game, _ state: State) -> NowCard {
        let title = game.start.map { tr("\(f.words.Event) at \(time($0))") } ?? tr("\(f.words.Event) day")
        let line = f.workoutDone ? tr("Workout done. Save your energy.") : f.isFirstDay && f.nextWorkout != nil ? joined(tr("Save your energy."), firstWorkoutLine(f)) : tr("No workout today. Save your energy.")
        return withCare(f, state, .game, title, line, [Choice(tr("Get ready, 2 min"), .getReady)],
                        game.start == nil ? Choice(tr("Add the time"), .addGameTime) : nil)
    }

    private static func practiceCard(_ f: DayFacts, _ state: State, start: Int?) -> NowCard {
        let title = start.map { tr("\(f.words.Practice) at \(time($0))") } ?? tr("\(f.words.Practice) today")
        let notToday = Choice(tr("No \(inside(f.words.Practice)) today?"), .noPracticeToday)
        if let workout = pending(f), start != nil {
            return withCare(f, state, .calm, title, tr("Your \(workout.minutes)-min workout comes after."), [], Choice(tr("See exercises"), .seeExercises))
        }
        if f.workoutDone { return withCare(f, state, .calm, title, tr("Your workout is done. Only this is left today."), [], notToday) }
        if f.isFirstDay, f.nextWorkout != nil {
            return withCare(f, state, .calm, title, joined(tr("That's your training."), firstWorkoutLine(f)), [], notToday)
        }
        return withCare(f, state, .calm, title, tr("That's your training today."), [], notToday)
    }

    /// Practice or a game with pain or just after being sick: the title stays, the line is the safe one, and the
    /// preparation (which may include movement) goes.
    private static func withCare(_ f: DayFacts, _ state: State, _ tone: Tone, _ title: String, _ line: String, _ buttons: [Choice], _ link: Choice?) -> NowCard {
        if f.pain.any { return NowCard(state, tone, title, tr("Tell your coach what hurts before you start."), [], help) }
        if f.isJustBack { return NowCard(state, tone, title, tr("Tell your coach you were sick. Go easy, or skip it."), [], help) }
        return NowCard(state, tone, title, line, buttons, link)
    }

    private static func workoutCard(_ f: DayFacts, _ workout: DayFacts.Workout) -> NowCard {
        let minutes = tr("\(workout.minutes) min.")
        let see = Choice(tr("See exercises"), .seeExercises)
        let start = Choice(tr("Start"), .start)
        func card(_ line: String, title: String? = nil, link: Choice? = nil) -> NowCard {
            NowCard(.workout, .training, title ?? AppLanguage.t(workout.title), line, [start], link ?? see)
        }
        // Pain and "not sure if sick" win over everything else the line could say, on the first day too.
        if f.pain.any { return card(joined(minutes, tr("It leaves out what hurts."))) }
        if f.illness == .unsure { return card(joined(minutes, tr("Light today. Tell a coach, athletic trainer or parent how you feel."))) }
        if f.isFirstDay, !f.firstWorkoutFinished {
            // The day before a game: the short warm-up keeps its own name, as on the setup's last page.
            var line = workout.isPrimer ? minutes : tr("\(workout.title), \(workout.minutes) min.")
            if workout.noEquipment { line = joined(line, tr("No equipment.")) }
            return card(joined(line, tr("It starts light.")), title: workout.isPrimer ? nil : tr("Your first workout"))
        }
        if case .easy(let activity)? = f.cardio {
            return card(joined(minutes, saved(activity)), link: Choice(tr("Enough for today"), .enoughForToday))
        }
        if let practice = f.practice {
            if practice.answered || f.minute >= (practice.start == nil ? evening : end(practice)) {
                // "Not yet": the workout stays offered, but nothing claims practice is over.
                return practice.answered ? card(tr("\(workout.minutes) min, now that \(inside(f.words.Practice)) is done.")) : card(afterPractice(f, workout.minutes))
            }
            return card(afterPractice(f, workout.minutes))
        }
        return card(reasonLine(workout, words: f.words).map { joined(minutes, $0) } ?? minutes)
    }

    /// One whole sentence for each word a sport uses for practice.
    private static func afterPractice(_ f: DayFacts, _ minutes: Int) -> String {
        switch f.words.practice {
        case "training": tr("\(minutes) min. Do it after training.")
        case "rehearsal": tr("\(minutes) min. Do it after rehearsal.")
        case "session": tr("\(minutes) min. Do it after your session.")
        default: tr("\(minutes) min. Do it after practice.")
        }
    }

    private static func saved(_ activity: DayFacts.PlainActivity) -> String {
        switch activity {
        case .run: tr("Your run is saved. Strength is still open.")
        case .swim: tr("Your swim is saved. Strength is still open.")
        case .ride: tr("Your ride is saved. Strength is still open.")
        case .other: tr("Your activity is saved. Strength is still open.")
        }
    }

    private static func doneCard(_ f: DayFacts) -> NowCard? {
        let look = Choice(tr("See what you trained"), .seeTrained)
        if f.cardio == .hard, !f.workoutDone {
            return NowCard(.done, .calm, tr("Done for today"), tr("That was a big one. Strength can wait."), [],
                           f.workout == nil || f.minute >= workoutEnd ? look : Choice(tr("I want to do more"), .wantMore))
        }
        guard f.workoutDone || happened(f) else { return nil }
        let tomorrow = f.tomorrow.map { tr("Tomorrow: \($0.title).") } ?? tr("Tomorrow: Rest day.")
        let trained = f.workoutDone || f.somethingHappened ? look : nil
        if f.isFirstDay {
            return f.firstWorkoutFinished ? NowCard(.done, .calm, tr("First workout done"), tomorrow, [], trained) : nil
        }
        // The evening's question still comes: not "done for today" yet.
        if f.minute < evening, !f.eveningAnswered, !f.eveningSkipped {
            return NowCard(.done, .calm, tr("Done for now"), tr("Nothing else until tonight."), [], trained)
        }
        return NowCard(.done, .calm, tr("Done for today"), tomorrow, [], trained)
    }

    private static func rest(_ f: DayFacts) -> NowCard {
        if f.isFirstDay, f.firstWorkoutFinished || f.minute >= workoutEnd || (f.practice == nil && f.games.isEmpty), let next = f.nextWorkout {
            let when = next.isTomorrow
                ? tr("Your first workout is tomorrow: \(next.title), \(next.minutes ?? 0) min.")
                : tr("Your first workout is \(weekday(next.date)): \(next.title), \(next.minutes ?? 0) min.")
            return NowCard(.restDay, .calm, tr("You're all set"), next.minutes == nil ? firstWorkoutLine(f) : when, [Choice(tr("See my week"), .seeWeek)])
        }
        if let practice = f.practice, !practice.answered, practice.start == nil, f.minute < workoutEnd { return practiceCard(f, .restDay, start: nil) }
        let away = f.status == .travel || f.status == .holiday
        return NowCard(.restDay, .calm, tr("Rest day"), tr("Nothing to do. Rest is part of training."), [],
                       away ? Choice(tr("I'm back"), .backToNormal)
                           : f.easyMinutes == nil || f.minute >= workoutEnd ? nil : Choice(tr("Want to move a little?"), .easyMovement))
    }

    private static func firstWorkoutLine(_ f: DayFacts) -> String {
        guard let next = f.nextWorkout else { return "" }
        return next.isTomorrow ? tr("Your first workout is tomorrow.") : tr("Your first workout is \(weekday(next.date)).")
    }

    // MARK: Reasons

    /// The one reason after the minutes: the first true one in this order, from the engine's own codes. No code here, no
    /// sentence. Private words: Lock Screen, widgets and notifications keep `PlanExplanation.publicBecause`.
    public static func reasonLine(_ workout: DayFacts.Workout, words: SportLanguage) -> String? {
        for (codes, text) in reasons(workout, words: words) where codes.contains(where: workout.reasons.contains) { return text }
        return nil
    }

    static func reasons(_ workout: DayFacts.Workout, words: SportLanguage) -> [(codes: [PlanReason], text: String)] {
        [
            ([.painReturn], tr("Easy start for the sore spot.")),
            ([.returnAfterIllness], tr("Easy start after being sick.")),
            ([.twinFlatDays], tr("Easier today. You've felt flat for a few days.")),
            ([.twinShortSleep], tr("Easier today, you slept less than usual.")),
            ([.lowReadiness, .belowNormalReadiness], tr("Easier today, you feel lower than usual.")),
            ([.soreLegs, .highLowerBodyFatigue, .lowerBodyFatigue], tr("Your legs are tired, so they rest.")),
            ([.highUpperBodyFatigue], tr("Your arms and shoulders are tired, so they rest.")),
            ([.hardLegCardio], workout.legsRestAfterRun ? tr("Your legs rest after yesterday's run.") : tr("Your legs rest after your last hard session.")),
            ([.gameTomorrow], tr("Light, you have a \(inside(words.Event)) tomorrow.")),
            ([.legsShortBeforeGame], tr("Few leg sets, your \(inside(words.Event)) is in two days.")),
            ([.gameYesterday], tr("Easier, your \(inside(words.Event)) was yesterday.")),
            ([.hardPracticeYesterday], tr("Easier, \(inside(words.Practice)) was hard yesterday.")),
            ([.examOrLongDay], tr("Shorter, school is busy.")),
            ([.availableTimeToday], tr("Fits the time you have.")),
            ([.limitedEquipment], tr("Fits your equipment.")),
            ([.firstSessionsBack], tr("It starts light.")),
            ([.taper], tr("Fewer sets, your \(inside(words.Event)) is close.")),
            ([.deloadWeek], tr("A lighter week, on purpose.")),
            ([.weekSetsFull], tr("Fewer sets, your week was big.")),
            ([.weekPullBehind], tr("More pulling today, to balance your week.")),
            ([.dryLandToday], tr("Easy, today's \(inside(words.Practice)) was your strength work.")),
        ]
    }

    /// Said once after a check-in: what it changed, or that it changed nothing.
    public static func afterCheckIn(minutesBefore: Int?, minutesNow: Int?, reason: String?) -> String? {
        guard let minutesNow else { return nil }
        guard let minutesBefore, minutesBefore != minutesNow else { return tr("\(minutesNow) min. Your plan fits as it is.") }
        return joined(tr("Changed: \(minutesNow) min now."), reason ?? "")
    }

    // MARK: Pieces

    private static var help: Choice { Choice(tr("When to get help"), .whenToGetHelp) }

    init(_ state: State, _ tone: Tone, _ title: String, _ line: String, _ buttons: [Choice] = [], _ link: Choice? = nil) {
        self.state = state
        self.tone = tone
        self.title = title
        self.line = line
        self.buttons = buttons
        self.link = link
    }

    /// ATHLE's workout while it is still offered today.
    static func pending(_ f: DayFacts) -> DayFacts.Workout? {
        guard !f.workoutDone, !f.enoughForToday, f.cardio != .hard, f.minute < workoutEnd else { return nil }
        return f.workout
    }

    private static func happened(_ f: DayFacts) -> Bool {
        if f.somethingHappened || f.workoutDone { return true }
        if let practice = f.practice, f.minute >= (practice.start == nil ? evening : end(practice)) { return true }
        return f.games.contains { isOver($0, at: f.minute) }
    }

    static func end(_ practice: DayFacts.Practice) -> Int { practice.end ?? (practice.start ?? evening) + practiceLength }

    static func isNow(_ game: DayFacts.Game, at minute: Int) -> Bool {
        guard let start = game.start else { return false }
        return minute >= start - lead && !isOver(game, at: minute)
    }

    static func isOver(_ game: DayFacts.Game, at minute: Int) -> Bool {
        guard let start = game.start else { return minute >= evening }
        return minute >= (game.allDay ? max(evening, start + gameLength) : start + gameLength)
    }

    /// Two whole sentences, one after the other (Japanese needs no space between them).
    static func joined(_ first: String, _ second: String) -> String {
        guard !second.isEmpty else { return first }
        return first + (AppLanguage.current == "ja" ? "" : " ") + second
    }

    /// A translation may put the sport's word first: a sentence starts with a capital in every language.
    static func sentence(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    /// The sport's word inside a sentence. Looked up by its capitalised form: "race" on its own is also a verb in the word
    /// list, and German came out as "ein Rennen gefahren" (B244).
    static func inside(_ word: String) -> String {
        let language = AppLanguage.current
        let own = AppLanguage.t(word)
        return language == "de" || language == "ja" ? own : own.prefix(1).lowercased() + own.dropFirst()
    }

    static func time(_ minute: Int) -> String {
        let day = Calendar.current.startOfDay(for: Date())
        let date = Calendar.current.date(bySettingHour: min(23, minute / 60), minute: minute % 60, second: 0, of: day) ?? day
        return date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: AppLanguage.locale))
    }

    static func weekday(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: AppLanguage.locale).weekday(.wide))
    }
}

/// The card never changes under a finger (home-final 2.1): an answer or a finished workout changes it at once, the
/// clock only when nobody touched the page for ten seconds and VoiceOver isn't reading the card.
public enum NowCardChange {
    public static let quietSeconds = 10.0

    public static func mayShow(byClock: Bool, secondsSinceTouch: Double?, voiceOverOnCard: Bool) -> Bool {
        guard byClock else { return true }
        return !voiceOverOnCard && (secondsSinceTouch ?? .infinity) >= quietSeconds
    }
}

/// What one tap after practice saves: 0 to 10, the evening's own scale (canon conflict 12: 7 is "hard", 8 already "very hard").
public enum PracticeAnswer {
    public static let normal = 5
    public static let hard = 7
}

/// "Skip for now", "Not tonight", "Later", "Not yet", "Enough for today": put off for this day only. Phone only.
public enum PutOff: String, Sendable, CaseIterable {
    case checkIn, evening, game, practice, workout

    static let key = "ui.putOffToday"

    public static func isSet(_ what: PutOff, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Bool {
        (defaults.stringArray(forKey: key) ?? []).contains(entry(what, date, calendar))
    }

    public static func set(_ what: PutOff, _ on: Bool = true, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        let prefix = DayKey.of(date, calendar: calendar) + "="
        var today = (defaults.stringArray(forKey: key) ?? []).filter { $0.hasPrefix(prefix) && $0 != entry(what, date, calendar) }
        if on { today.append(entry(what, date, calendar)) }
        defaults.set(today, forKey: key)
    }

    private static func entry(_ what: PutOff, _ date: Date, _ calendar: Calendar) -> String { DayKey.of(date, calendar: calendar) + "=" + what.rawValue }
}
