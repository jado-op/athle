import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The Tell ATHLE page without its drawing: what becomes a row, what is said instead, and the model beside the rules.
final class TellPageTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()
    /// Wednesday 16 December 2026, 14:00.
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 14))! }
    private func day(_ d: Int, _ hour: Int = 0) -> Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))! }
    private func parse(_ text: String) -> TellParser.Result { TellParser.parse(text, now: now, calendar: calendar, locale: Locale(identifier: "en_US")) }
    private var words: TellPage.Words { TellPage.Words(event: "game", now: now, calendar: calendar) }
    private func changes(_ text: String, _ change: (inout TellPage.World) -> Void = { _ in }) -> TellPage.Changes {
        var world = TellPage.World(now: now)
        change(&world)
        return TellPage.changes(parse(text), world: world, words: words, calendar: calendar)
    }
    private func item(_ kind: String, _ day: String = "", areas: [String] = [], level: String = "", opponent: String = "", parts: [String] = [], effort: String = "", words: String = "") -> TellModelReader.Item {
        TellModelReader.Item(kind: kind, day: day, time: "", days: 0, areas: areas, level: level, goals: [], opponent: opponent, words: words, parts: parts, effort: effort)
    }
    private func model(_ text: String, _ items: [TellModelReader.Item]) -> TellParser.Result {
        TellModelReader.proposals(from: items, rules: parse(text), now: now, calendar: calendar)
    }

    // MARK: Questions about the plan

    private func item(_ kind: TrainingCalendar.Item.Kind, _ title: String, _ detail: String? = nil, _ state: TrainingCalendar.Item.State = .planned) -> TrainingCalendar.Item {
        TrainingCalendar.Item(kind: kind, state: state, title: title, detail: detail)
    }
    private func answer(_ text: String, today: [TrainingCalendar.Item], builtAt: Date? = nil, games: [TellPage.Coming] = [], reasons: [String] = [], practiceOver: Bool = false) -> TellPage.PlanAnswer? {
        let days = [PlannedDay(date: day(16), items: today, because: "Legs tired"), PlannedDay(date: day(17), items: []),
                    PlannedDay(date: day(18), items: [item(.practice, "Team practice", "16:00")])] + (19...23).map { PlannedDay(date: day($0), items: []) }
        guard let asked = parse(text).plan else { XCTFail("not read as a question about the plan: \(text)"); return nil }
        return TellPage.answer(asked, record: PlanRecord(builtAt: builtAt ?? now, days: days), games: games, reasons: reasons, practiceOver: practiceOver, words: words)
    }

    /// The answer is the saved plan in its own words, and only today's open workout can be opened from it.
    func testAPlanQuestionIsAnsweredFromThePlan() {
        let gym = item(.workout, "Upper body", "About 40 min"), practice = item(.practice, "Team practice", "16:00")
        let today = answer("What's my workout today?", today: [gym, practice])
        XCTAssertEqual(today?.day, "Today")
        XCTAssertEqual(today?.plan, "Upper body · 40 min + Practice 16:00")
        XCTAssertEqual(today?.lines, ["Legs tired"])
        XCTAssertEqual(today?.page, .workout)
        let rest = answer("What should I do tomorrow?", today: [gym])
        XCTAssertEqual(rest?.plan, "Rest")
        XCTAssertNil(rest?.page)
        XCTAssertEqual(answer("Why is my workout so short?", today: [gym], reasons: ["Your knee hurts"])?.lines, ["Your knee hurts"])
        // Done is done; a day off or sick opens no workout.
        let done = answer("What's my workout today?", today: [item(.workout, "Upper body", nil, .done)])
        XCTAssertEqual(done?.lines, ["Done for today. Nothing else is planned."])
        XCTAssertNil(done?.page)
        let off = answer("Should I train today?", today: [item(.off, "Sick"), gym])
        XCTAssertEqual(off?.plan, "Sick")
        XCTAssertNil(off?.page, "a sick day must not lead into a workout")
        // A plan from another day isn't today's answer.
        XCTAssertNil(answer("What's my workout today?", today: [gym], builtAt: day(15)))
    }

    func testWhatComesNext() {
        let practice = item(.practice, "Team practice", "16:00")
        XCTAssertEqual(answer("When is practice?", today: [practice])?.lines, ["Wednesday · today"])
        XCTAssertEqual(answer("When is practice?", today: [practice], practiceOver: true)?.lines, ["Friday · in 2 days"])
        XCTAssertEqual(answer("When is my next workout?", today: [])?.plan, "No workout in the next seven days.")
        let games = [TellPage.Coming(date: day(16, 10), title: "Game · Central", hasTime: true), TellPage.Coming(date: day(19), title: "Game · Home", hasTime: false)]
        XCTAssertEqual(answer("When is my next game?", today: [], games: games)?.plan, "Game · Home", "this morning's game is over")
        XCTAssertEqual(answer("When is my next game?", today: [], games: games)?.lines, ["Saturday · in 3 days"])
        XCTAssertEqual(answer("When is my next game?", today: [])?.page, .games)
        XCTAssertEqual(answer("What does my week look like?", today: [practice])?.rows.map(\.day).prefix(3), ["Today", "Thursday", "Friday"])
        XCTAssertEqual(answer("What does my week look like?", today: [practice])?.rows.count, 7)
    }

    // MARK: Nothing is silent (B206)

    func testAChangeThatIsAlreadySoSaysWhy() {
        XCTAssertEqual(changes("Can't train tomorrow") { $0.busy = [self.day(17)] }.reasons, ["Tomorrow is already a day off."])
        XCTAssertEqual(changes("Match on Saturday is cancelled").reasons, ["There is no game saved for \(words.when(day(19)))."])
        XCTAssertEqual(changes("I'm not sick").reasons, ["You're not marked as sick. Nothing to change."])
        XCTAssertEqual(changes("I was sick yesterday").rows, [])
        XCTAssertEqual(changes("I was sick yesterday").reasons.count, 1)
        XCTAssertEqual(changes("The game is cancelled").reasons, ["You have no game saved, so there is nothing to change."])
        XCTAssertEqual(changes("I have practice on Tuesdays") { $0.practiceWeekdays = [3] }.reasons.count, 1)
        // Paused by a head injury: "not sick" lifts nothing.
        XCTAssertEqual(changes("I'm not sick anymore") { $0.sick = true; $0.paused = true }.rows, [])
    }

    func testARealChangeIsARow() {
        XCTAssertEqual(changes("I'm not sick") { $0.sick = true }.rows, [.wellAgain])
        XCTAssertEqual(changes("Match on Saturday is cancelled") { $0.games = [.init(date: self.day(19, 15), kind: .game)] }.rows, [.competitionOff(date: day(19))])
        // Only the check-in said "game" (B207): still a row, so today can become a normal day.
        XCTAssertEqual(changes("The game today got cancelled") { $0.saidGame = [self.day(16)] }.rows, [.competitionOff(date: day(16))])
        XCTAssertEqual(changes("I'm sick for 3 days").rows, [16, 17, 18].map { .dayStatus("sick", from: day($0), days: 1) })
    }

    /// Home again is a change only for somebody who is away; being sick or paused is never lifted by it.
    func testBackHomeEndsOnlyATimeAway() {
        XCTAssertEqual(changes("I'm back from vacation") { $0.away = true }.rows, [.backHome])
        XCTAssertEqual(changes("I'm back from vacation").rows, [])
        XCTAssertEqual(changes("I'm back from vacation").reasons, ["You're not marked as away. Nothing to change."])
        XCTAssertEqual(changes("I'm back") { $0.sick = true }.rows, [])
        XCTAssertEqual(changes("I'm back") { $0.sick = true }.reasons.count, 1)
        XCTAssertEqual(changes("I'm back") { $0.paused = true; $0.away = true }.rows, [])
        XCTAssertEqual(changes("I'm back") { $0.paused = true }.reasons.count, 1)
    }

    /// Exams that are over change something only in a week marked as an exam week; an exam in the calendar stays one.
    func testExamsAreOverOnlyInAMarkedWeek() {
        XCTAssertEqual(changes("Exams are over") { $0.examWeek = [self.day(16)] }.rows, [.examsOver(day(16))])
        XCTAssertEqual(words.fact(.examsOver(day(16))), "Exams are over")
        XCTAssertNil(words.days(.examsOver(day(16))))
        XCTAssertEqual(words.fact(.examsOver(day(21))), "No exams")
        XCTAssertEqual(changes("Exams are over").rows, [])
        XCTAssertEqual(changes("Exams are over").reasons, ["That week isn't marked as an exam week. Nothing to change."])
        let both = changes("Exams are over") { $0.examWeek = [self.day(16)]; $0.calendarExams = [self.day(16)] }
        XCTAssertEqual(both.rows, [])
        XCTAssertEqual(both.reasons, ["Your calendar has exams that week, so it stays lighter."])
    }

    /// In the US a calendar's week begins on Sunday. "Next week" names the Monday after it, as the exam week is saved, and said on a Sunday it starts tomorrow.
    func testNextWeekWhereWeeksBeginOnSunday() {
        var us = calendar
        us.firstWeekday = 1
        func exams(_ now: Date) -> TellParser.Proposal? { TellParser.parse("Exams next week", now: now, calendar: us, locale: Locale(identifier: "en_US")).proposals.first }
        let wednesday = TellPage.Words(event: "game", now: now, calendar: us)
        XCTAssertEqual(exams(now), .examWeek(day(20)))
        XCTAssertEqual(wednesday.days(.examWeek(day(20))), wednesday.days(.examWeek(day(21))))
        XCTAssertEqual(wednesday.days(.examWeek(day(20))), words.days(.examWeek(day(21))))
        XCTAssertNotEqual(wednesday.days(.examWeek(day(20))), wednesday.days(.examWeek(day(16))))
        XCTAssertEqual(exams(day(20, 14)), .examWeek(day(21)))
    }

    func testTheHeadComesFirstAndPainNext() {
        let rows = changes("We won 3-1 and my knee hurts but I hit my head").rows
        XCTAssertEqual(rows.first, .headKnock)
        XCTAssertTrue(TellPage.isPain(rows[1]))
        XCTAssertTrue(TellPage.mustNotBeLost(rows))
        XCTAssertFalse(TellPage.mustNotBeLost(changes("Game on Saturday").rows))
    }

    // MARK: Moves

    func testAMovedGameKeepsItsOpponentAndTouchesNoOther() {
        let games: [TellParser.Known] = [.init(date: day(18, 18), kind: .meet, note: nil), .init(date: day(19, 15), kind: .game, note: "vs. Central")]
        XCTAssertEqual(changes("The game got moved to Sunday") { $0.games = games }.rows,
                       [.competitionOff(date: day(19)), .competition(date: day(20), kind: .game, note: "vs. Central", hasTime: false)])
        // A day was named and nothing is saved there: the new day, and no other competition goes.
        XCTAssertEqual(changes("The game on Monday is moved to Tuesday") { $0.games = games }.rows, [.competition(date: day(22), kind: .game, note: nil, hasTime: false)])
        // Every day of a tournament goes, every new day comes.
        let cup = (18...20).map { TellParser.Known(date: day($0), kind: .tournament) }
        XCTAssertEqual(changes("Tournament Friday to Sunday moved to next weekend") { $0.games = cup }.rows,
                       [.competitionOff(date: day(18)), .competitionOff(date: day(19)), .competitionOff(date: day(20)),
                        .competition(date: day(26), kind: .tournament, note: nil, hasTime: false), .competition(date: day(27), kind: .tournament, note: nil, hasTime: false)])
    }

    // MARK: The model beside the rules (T3, B208)

    func testAMovedGameSurvivesTheModel() {
        let read = model("The game on Saturday was moved to Sunday", [item("game", "2026-12-20")])
        XCTAssertEqual(read.moves.count, 1)
        XCTAssertEqual(read.moves.first?.to, day(20))
    }

    func testTheRulesReadingIsNotLostBesideAnUnusedSentence() {
        let read = model("My mom is sick and I have a game Saturday against Lincoln High", [item("game", "2026-12-19", opponent: "Lincoln"), item("sick", "2026-12-16")])
        XCTAssertEqual(read.proposals, [.competition(date: day(19), kind: .game, note: "vs. Lincoln", hasTime: false)])
        XCTAssertFalse(read.unread.isEmpty, "the sentence about somebody else is still shown as not used")
        XCTAssertEqual(model("My coach cancelled practice tomorrow", [item("practiceOff", "2026-12-17")]).proposals, [.practice(from: day(17), days: 1, happening: false)])
        XCTAssertEqual(model("I'm not going because I'm sick", [item("sick", "2026-12-16")]).proposals, [.dayStatus("sick", from: day(16), days: 2)])
    }

    func testPainIsMergedByPlace() {
        // The model missed one place and read the other weaker: both stay, once, with the athlete's own strength.
        let read = model("My knee really hurts and my ankle hurts", [item("pain", areas: ["knee"], level: "some")])
        XCTAssertEqual(read.proposals, [.pain(areas: ["knee"], level: "lot"), .pain(areas: ["ankle"], level: "some")])
        XCTAssertEqual(model("Why does my knee hurt? Game on Saturday.", [item("game", "2026-12-19")]).proposals.filter(TellPage.isPain).count, 1)
    }

    func testTheModelNeverBringsBackTrainingInAnEmergency() {
        let read = model("I fainted at practice today", [item("practiceReport", "2026-12-16", effort: "hard"), item("practiceOn", "2026-12-16")])
        XCTAssertEqual(read.proposals, [.busy(from: day(16), days: 1)])
        XCTAssertTrue(read.emergency)
    }

    func testAnEmptyWorkoutIsAskedAboutNotSaved() {
        let read = model("I trained today", [item("ownWorkout", "2026-12-16")])
        XCTAssertEqual(read.proposals, [])
        XCTAssertEqual(read.needs.map(\.kind), [.whatWasTrained])
        XCTAssertEqual(model("I trained today", [item("ownWorkout", "2026-12-16", parts: ["legs"])]).needs, [])
    }

    // MARK: Tiles, words, draft

    func testAnswersBecomeTheSameChangesAsWords() {
        // "I already did my workout": today's plan answers what and how long.
        XCTAssertEqual(TellPage.PlannedWorkout(regions: [.core, .lower], cardio: false, minutes: 35)?.parts, [.legs, .core])
        XCTAssertEqual(TellPage.PlannedWorkout(regions: [.core, .lower, .upper], cardio: true, minutes: nil)?.parts, [.fullBody, .cardio])
        XCTAssertNil(TellPage.PlannedWorkout(regions: [], cardio: false, minutes: 20), "easy movement is none of the answers")
        XCTAssertEqual(TellPage.workout(day: day(16), parts: [.legs], level: 3, minutes: 60), parse("Did legs today, brutal, 1 hour").proposals.first)
        XCTAssertEqual(TellPage.game(day: day(19), kind: .game, note: nil, hour: 16, minute: 0, calendar: calendar), parse("Game on Saturday at 4").proposals.first)
        XCTAssertEqual(TellPage.practice(day: day(16), level: 2, running: false, jumping: false), parse("Practice was good").proposals.first)
        XCTAssertEqual(parse("Practice was good").guessedEffort.count, 1, "normal is only a guess, the row lets them change it")
        XCTAssertEqual(TellPage.level(of: TellPage.withLevel(3, parse("Practice was good").proposals[0])), 3)
        for (rate, practice) in [(true, true), (true, false), (false, true), (false, false)] {
            let tiles = TellPage.tiles(gameToRate: rate, practiceToday: practice)
            XCTAssertEqual(tiles.first.count, 6)
            XCTAssertTrue(tiles.first.contains(.pain))
            XCTAssertEqual(Set(tiles.first + tiles.more), Set(TellPage.Tile.allCases))
        }
    }

    func testRowsAreAFactAndOneShortLine() {
        XCTAssertEqual(words.title(.fatigue(day: day(15), regions: ["legs"], level: 3)), "Very tired: legs · yesterday")
        XCTAssertEqual(words.title(.busy(from: day(17), days: 1)), "Day off · tomorrow")
        XCTAssertEqual(words.title(.gameReport(day: day(15), qualities: [], level: 3)), "Game · hard · yesterday")
        XCTAssertEqual(words.title(.practiceDays([1, 3])), "Practice every week · Tuesday, Sunday")
        XCTAssertEqual(words.title(.headKnock), "Pause training — possible head injury")
        XCTAssertEqual(words.line(.headKnock), "No training until a doctor clears you. Tell a parent or coach today.")
        for text in ["Game on Saturday", "I'm sick", "Exams next week", "No gym tomorrow", "Practice was hard", "Can't train tomorrow", "Season starts Monday", "50 push-ups"] {
            for row in changes(text).rows { XCTAssertLessThanOrEqual(words.line(row).split(separator: " ").count, 9, text) }
        }
        // What is remembered has no day in it (B204); older entries lose theirs when shown.
        XCTAssertEqual(words.fact(.training(day: day(16), qualities: ["sprinting"], level: 3)), "Practice · hard, a lot of sprinting")
        XCTAssertEqual(TellPage.withoutDay("Hard practice: a lot of sprinting · today"), "Hard practice: a lot of sprinting")
    }

    func testDraftLastsForTheDay() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TellPageTests"))
        defaults.removePersistentDomain(forName: "TellPageTests")
        TellPage.keepDraft("Game on Sat", defaults, now: now)
        XCTAssertEqual(TellPage.draft(defaults, now: now, calendar: calendar), "Game on Sat")
        XCTAssertNil(TellPage.draft(defaults, now: day(17, 8), calendar: calendar))
        TellPage.keepDraft("  ", defaults, now: now)
        XCTAssertNil(TellPage.draft(defaults, now: now, calendar: calendar))
    }

    func testAToldWorkoutKnowsTheWatchsOne() {
        XCTAssertTrue(TellPage.sameWorkout(toldRegions: ["lower"], toldCardio: false, savedRegions: ["lower", "core"], savedCardio: false))
        XCTAssertFalse(TellPage.sameWorkout(toldRegions: ["upper"], toldCardio: false, savedRegions: [], savedCardio: true))
        XCTAssertTrue(TellPage.sameWorkout(toldRegions: [], toldCardio: false, savedRegions: ["upper"], savedCardio: false))
    }

    /// One plain thing about one day goes straight to the day as it would be; everything "Did we get this right?" is there for keeps it.
    func testOnePlainThingIsNotAskedTwice() {
        func straight(_ text: String) -> Bool { TellPage.needsNoConfirming(changes(text) { $0.games = [.init(date: self.day(19, 15))] }, reading: parse(text), now: self.now, calendar: self.calendar) }
        for text in ["No practice today", "No gym today", "Kein Gym heute", "Practice is cancelled on Friday", "I only have 25 minutes", "Can't train tomorrow", "No legs today", "Heute keine Beine"] { XCTAssertTrue(straight(text), text) }
        for text in ["Practice is cancelled and I only have 25 minutes", "Can't train for 3 days", "Game on Friday at 5", "The game is cancelled", "No gym tomorrow", "No gym for 3 days",
                     "I have no barbell today", "No practice today. Blorp the fizz", "No practice today and why are rest days important?", "Practice might be cancelled today",
                     "My knee hurts", "My knee hurts and no practice today", "I hit my head, no practice today", "I'm sick", "I only slept 4 hours, no practice today", "Did legs today", "ok"] {
            XCTAssertFalse(straight(text), text)
        }
        // A day that is already off has a reason to read, not a page to look at.
        XCTAssertFalse(TellPage.needsNoConfirming(changes("Can't train tomorrow") { $0.busy = [self.day(17)] }, reading: parse("Can't train tomorrow")))
        // The answers to "What would help?".
        let calm = parse("I don't feel like training")
        for choice in TellPage.lessChoices(planned: 50) {
            guard let answer = choice.proposal(day: day(16)) else { continue }
            var said = calm
            said.proposals.append(answer)
            XCTAssertTrue(TellPage.needsNoConfirming(TellPage.changes(said, world: TellPage.World(now: now), words: words, calendar: calendar), reading: said), "\(answer)")
        }
    }

    /// A reminder helps with a day still ahead, never with the one the athlete is talking about.
    func testRemindersAreOnlyForDaysAhead() {
        func remindable(_ proposal: TellParser.Proposal) -> Bool { TellPage.isRemindable(proposal, now: now, calendar: calendar) }
        XCTAssertFalse(remindable(.noGym(from: day(16), days: 1)))
        XCTAssertFalse(remindable(.dayStatus("travel", from: day(16), days: 1)))
        XCTAssertTrue(remindable(.noGym(from: day(17), days: 1)))
        XCTAssertTrue(remindable(.noGym(from: day(16), days: 2)), "today and tomorrow: tomorrow is still ahead")
        XCTAssertTrue(remindable(.dayStatus("holiday", from: day(20), days: 7)))
        XCTAssertFalse(remindable(.dayStatus("sick", from: day(17), days: 2)))
        XCTAssertFalse(remindable(.practice(from: day(17), days: 1, happening: false)))
    }

    /// Sick, paused, a head injury, strong or chest pain never lead to "See what changes"; the message is saved the ordinary way.
    func testTheDaysPageStaysClosedWhileTrainingIsHeld() {
        func opens(_ text: String, held: Bool = false) -> Bool { TellPage.opensDayPage(changes(text) { $0.games = [.init(date: self.day(19, 15))] }.rows, reading: parse(text), held: held) }
        let aboutTheDay = ["No practice today", "Practice is cancelled and I only have 25 minutes", "No gym tomorrow", "Can't train tomorrow", "Game on Friday at 5", "The game is cancelled"]
        for text in aboutTheDay {
            XCTAssertTrue(opens(text), text)
            XCTAssertFalse(opens(text, held: true), "held: \(text)")
        }
        // Said in the message itself, also when its row is taken out again.
        for text in ["I'm sick and practice is cancelled", "My knee hurts and no practice today", "I hit my head, no practice today", "No gym today, my chest hurts and I can't breathe"] {
            XCTAssertFalse(opens(text), text)
            XCTAssertFalse(TellPage.opensDayPage([.noGym(from: day(16), days: 1)], reading: parse(text), held: false), text)
        }
        // More than the day: one ordinary save.
        XCTAssertFalse(opens("Practice was hard and no gym tomorrow"))
        XCTAssertFalse(TellPage.opensDayPage([], reading: parse("ok"), held: false))
        // What closes it (`DayChanges.staysClosed` reads the same rule).
        var facts = DayFacts(minute: 0)
        XCTAssertFalse(facts.isHeld)
        facts.pain = .init(today: [.knee], level: .lot)
        XCTAssertTrue(facts.isHeld)
        facts.pain = .init(today: [.chest], level: .little)
        XCTAssertTrue(facts.isHeld)
        for status in [DayFacts.Status.sick, .paused] {
            facts.pain = .init()
            facts.status = status
            XCTAssertTrue(facts.isHeld, "\(status)")
        }
    }

    /// "The game is cancelled" without a day takes the next one off, and names it.
    // MARK: A maybe

    private func offered(_ text: String, practice: Bool = true, games: [Date] = []) -> TellParser.Proposal? {
        TellPage.justInCase(parse(text), games: games, hasPractice: { _ in practice }, calendar: calendar)
    }

    /// Nobody knows yet: nothing is saved or asked, and the day that differs from the plan can be looked at.
    func testAMaybeChangesNothingAndOffersTheOtherDay() {
        for text in ["Practice might be cancelled today", "Practice could be cancelled today", "Practice may be cancelled today", "Practice is probably off today", "Maybe practice is cancelled",
                     "Practice is likely cancelled today", "Practice might not happen today", "We might not have practice today", "If it rains practice is off today", "Practice is off if it rains",
                     "Not sure if practice is on today", "I might not make it to practice today", "Training fällt heute wahrscheinlich aus", "Training könnte heute ausfallen",
                     "Wenn es regnet fällt das Training heute aus", "Ich weiß nicht ob heute Training ist", "Quizás no hay entrenamiento hoy"] {
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(offered(text), .practice(from: day(16), days: 1, happening: false), text)
            XCTAssertEqual(offered(text, practice: false), .practice(from: day(16), days: 1, happening: true), text)
        }
        XCTAssertEqual(offered("Practice might be cancelled tomorrow"), .practice(from: day(17), days: 1, happening: false))
        let game = TellParser.Proposal.competition(date: day(19), kind: .game, note: nil, hasTime: false)
        XCTAssertEqual(offered("We might have a game on Saturday"), game)
        XCTAssertEqual(offered("Vielleicht haben wir am Samstag ein Spiel"), game)
        XCTAssertEqual(offered("The game on Saturday might be cancelled", games: [day(19, 16)]), .competitionOff(date: day(19)))
        // Not in the list: there is no day without it to show.
        XCTAssertNil(offered("The game on Saturday might be cancelled"))
        let gym = parse("I might not get to the gym today")
        XCTAssertEqual(gym.needs, [], "a gym visit that may not happen was read as a workout that did")
        XCTAssertEqual(offered("I might not get to the gym today"), .noGym(from: day(16), days: 1))
        for text in ["Maybe no gym tomorrow", "No gym tomorrow maybe", "Might be no gym tomorrow", "Vielleicht kein Gym morgen"] {
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(offered(text), .noGym(from: day(17), days: 1), text)
        }
        for text in ["I might not be able to train tomorrow", "I probably can't train tomorrow", "I may not train tomorrow", "Vielleicht kann ich morgen nicht trainieren"] {
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(offered(text), .busy(from: day(17), days: 1), text)
        }
        XCTAssertEqual(offered("I might only have 20 minutes today"), .time(day: day(16), minutes: 20))
        XCTAssertEqual(offered("Maybe I'll train tomorrow instead"), .busy(from: day(16), days: 1))
        // Certain about the gym: only how long it lasts isn't.
        XCTAssertFalse(parse("Gym is closed, maybe until Friday").proposals.isEmpty)
        // The body goes first, whatever is a maybe beside it.
        XCTAssertTrue(parse("Maybe I can't train because my knee hurts").proposals.contains(.pain(areas: ["knee"], level: "some")))
        XCTAssertNil(offered("Might not train today, feeling dizzy"))
    }

    /// Two possible days, a longer practice, a second fact beside it: nothing certain enough to show.
    func testAMaybeThatIsntOnePlainFactOffersNothing() {
        for text in ["Practice Tuesday or Wednesday", "Practice might be longer today", "Practice might be cancelled today and the gym is closed", "Practice could have been harder today",
                     "Practice is cancelled today", "Maybe I should drink more"] {
            XCTAssertNil(offered(text), text)
        }
    }

    /// The practice may be a maybe, the body never is.
    func testPainBesideAMaybeIsNeverSetAside() {
        func hurts(_ text: String) -> [String] { parse(text).proposals.flatMap { if case .pain(let areas, _) = $0 { areas } else { [String]() } } }
        for text in ["My knee could be hurt from practice", "I might have hurt my knee at practice", "Vielleicht hab ich mir beim Training das Knie verletzt", "Mein Knie könnte vom Training verletzt sein"] {
            XCTAssertEqual(hurts(text), ["knee"], text)
            XCTAssertNil(offered(text), text)
        }
        XCTAssertEqual(hurts("My shoulder hurts so I might skip practice today"), ["shoulder"])
        XCTAssertNil(offered("My shoulder hurts so I might skip practice today"))
        XCTAssertTrue(parse("I could have a concussion from practice").proposals.contains(.headKnock))
        XCTAssertNil(offered("I might miss practice today because I'm sick"))
        for text in ["I'm tired so maybe no practice today", "I'm exhausted, might not go to practice", "Ich bin müde, also vielleicht kein Training heute"] {
            XCTAssertTrue(parse(text).asks.contains { if case .tiredPlace = $0 { true } else { false } }, text)
        }
        XCTAssertEqual(parse("I might be too sick for practice today").proposals, [.dayStatus("sick", from: day(16), days: 2)])
        XCTAssertEqual(parse("That might be a sick game on Saturday").proposals, [])
    }

    /// Nothing is guessed from "I can barely walk": it is asked where it hurts, like any pain without a place.
    func testBarelyWalkingIsAskedAbout() {
        func asked(_ text: String) -> Bool { parse(text).asks.contains { if case .painPlace = $0 { true } else { false } } }
        for text in ["I can barely walk", "I can barely walk after practice", "I could barely walk after practice today", "I can hardly stand", "I can't walk", "I couldn't walk after the game", "Ich kann kaum laufen", "Ich kann nach dem Spiel nicht auftreten", "Ich kann nicht mehr auftreten"] {
            XCTAssertTrue(asked(text), text)
        }
        for text in ["I can't walk to practice", "I can't stand my coach", "My legs were so sore I could barely walk", "I can walk again", "Ich kann nicht mehr nach Hause laufen", "My coach can barely walk", "My teammate couldn't walk after the game"] {
            XCTAssertFalse(asked(text), text)
        }
    }

    /// "No practice, I have a headache after getting hit": the "no" was read as "no headache", and nothing at all was said about the head.
    func testANoAboutSomethingElseNeverTakesAHeadacheBack() {
        for text in ["No practice today, I have a headache after getting hit", "I'm not playing because I have a headache after getting hit", "Kein Training, ich habe Kopfschmerzen nach dem Sturz",
                     "I have a headache after getting hit not sure if I can play on Saturday"] {
            XCTAssertTrue(parse(text).proposals.contains(.headKnock), text)
        }
        for text in ["I have a headache but no practice today", "I didn't get hit but I have a headache"] {
            XCTAssertTrue(parse(text).asks.contains(.headHit), text)
            XCTAssertFalse(parse(text).proposals.contains(.headKnock), text)
        }
        for text in ["No headache today", "I don't have a headache", "My headache is gone, practice was fun", "Keine Kopfschmerzen mehr nach dem Training"] {
            XCTAssertFalse(parse(text).proposals.contains(.headKnock), text)
            XCTAssertFalse(parse(text).asks.contains(.headHit), text)
        }
    }

    /// The words athletes really use. A sore joint is asked about on the pain page; sore muscles stay tired muscles.
    func testEverydayWordsForAKneeThatIsNotRight() {
        func pain(_ text: String) -> [String] { parse(text).proposals.compactMap { if case .pain(let areas, let level) = $0 { areas.joined(separator: "+") + " " + level } else { nil } } }
        for (text, wanted) in [("My knee is sore", "knee some"), ("My ankle is a bit sore after practice", "ankle little"), ("sore achilles", "ankle some"), ("My knee is bothering me", "knee some"),
                               ("My knee is acting up again", "knee some"), ("My calf cramped up", "leg some"), ("Mein Oberschenkel zieht", "leg some"), ("Mein Knie macht mir Probleme", "knee some")] {
            XCTAssertEqual(pain(text), [wanted], text)
        }
        for text in ["My legs are sore", "My shoulders are sore", "My little brother is bothering me", "My knee isn't sore anymore", "My quads are sore from squats"] {
            XCTAssertEqual(pain(text), [], text)
        }
    }

    /// "I don't feel like training": one calm question. Never a day off by itself, never a shrug.
    func testSeveralDaysOffAreUnderstood() {
        let today = Calendar.current.startOfDay(for: now)
        for (text, days) in [("I need a week off", 7), ("Ich brauche eine Woche Pause", 7), ("I'm taking two days off", 2), ("I need a few days off", 3)] {
            XCTAssertEqual(parse(text).proposals, [.busy(from: today, days: days)], text)
        }
        func isBusy(_ text: String) -> Bool { if case .busy? = parse(text).proposals.first { true } else { false } }
        for text in ["Can I take a break this week", "I'm taking this week off", "I want to take next week off", "Ich mache diese Woche Pause", "I'm taking the weekend off"] {
            XCTAssertTrue(isBusy(text), text)
        }
        // Practice is off, the athlete's own workouts aren't.
        guard case .practice(today, let days, false)? = parse("Coach gave us the week off").proposals.first else { return XCTFail() }
        XCTAssertGreaterThan(days, 1)
        // Off school isn't off training, and which two days isn't said.
        for text in ["I need a week off from school", "I have this week off", "I need 2 rest days this week", "I have two days off work"] {
            XCTAssertEqual(parse(text).proposals, [], text)
        }
        // Pain in the sentence: the pain path, no days off by itself.
        XCTAssertEqual(parse("I need a week off because my knee hurts").proposals, [.pain(areas: ["knee"], level: "some")])
    }

    func testADayWithoutTrainingIsNeverAskedWhatWasTrained() {
        let today = Calendar.current.startOfDay(for: now)
        func asks(_ text: String) -> [TellParser.Ask] { parse(text).asks }
        // Both named, a day to do nothing, a break: the same calm question.
        for text in ["I don't feel like going to practice or the gym", "I don't want to go to practice or to the gym today", "I don't feel like going to the gym or practice",
                     "I just want to chill today", "I'd rather stay home today", "Can I skip today?", "Can I skip the gym today", "Ich will heute einfach nur chillen",
                     "I missed my workout today", "I haven't trained today", "Ich habe heute nicht trainiert"] {
            XCTAssertEqual(asks(text), [.lessToday(day: today)], text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(parse(text).needs.count, 0, text)
        }
        // Said as a fact: the day off, and practice too when both are named, in either order.
        for text in ["I'm not going to the gym today", "I skipped the gym today"] {
            XCTAssertEqual(parse(text).proposals, [.busy(from: today, days: 1)], text)
        }
        for text in ["I'm not going to practice or the gym today", "I'm not going to the gym or practice today", "I'm skipping practice and the gym today"] {
            XCTAssertEqual(parse(text).proposals, [.practice(from: today, days: 1, happening: false), .busy(from: today, days: 1)], text)
        }
        // Over: nothing to log and nothing to make up for.
        for text in ["I didn't go to the gym yesterday", "I skipped my workout yesterday", "I missed the gym on Monday", "I didn't train yesterday", "Ich war gestern nicht im Gym"] {
            XCTAssertEqual(parse(text).notes, [.missedBefore], text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(parse(text).needs.count, 0, text)
        }
        // Pain in the same sentence is still read, and resting between sets is no day off.
        XCTAssertEqual(parse("I'm skipping the gym because my knee hurts").proposals, [.busy(from: today, days: 1), .pain(areas: ["knee"], level: "some")])
        XCTAssertEqual(parse("I want to rest between sets").proposals, [])
        XCTAssertEqual(parse("I'm not going to the gym anymore").proposals, [])
    }

    func testNoMotivationIsAskedAbout() {
        func asks(_ text: String) -> [TellParser.Ask] { parse(text).asks }
        let today = Calendar.current.startOfDay(for: now), tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        for text in ["I don't feel like training", "I don't feel like training today", "I really don't want to work out", "no motivation today", "I'm not in the mood", "can't be bothered",
                     "I'm so lazy today", "do I have to train today", "can I do less today", "something easy today please", "don't feel like it", "Not feeling up to the gym today",
                     "I'm not feeling it today", "Just not feeling it", "Bin heute nicht in Stimmung", "Ich fühl's heute nicht",
                     "can I go lighter today", "I want an easy workout today", "make it easier today", "I need an easier day", "I don't enjoy training anymore", "I'm burned out",
                     "Kann ich heute etwas leichter trainieren", "heute lieber locker", "ich bin ausgebrannt", "Training macht mir keinen Spaß mehr",
                     "kein Bock heute", "Ich hab keine Lust auf Training", "keine Motivation", "Muss ich heute trainieren", "Heute bitte was leichtes"] {
            XCTAssertEqual(asks(text), [.lessToday(day: today)], text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
        XCTAssertEqual(asks("I don't feel like training tomorrow"), [.lessToday(day: tomorrow)])
        // Practice too: a wish, not news that it is on or off.
        for text in ["I don't feel like going to practice", "I don't feel like practice today", "I really don't want to go to practice", "No motivation for practice", "I'm not in the mood for practice today",
                     "Do I have to go to practice today", "I'm dreading practice", "Kein Bock auf Training heute"] {
            XCTAssertEqual(asks(text), [.lessToday(day: today)], text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
        XCTAssertEqual(asks("I don't want to go to practice tomorrow"), [.lessToday(day: tomorrow)])
        // Decided, or a pain beside it: read for what it says.
        XCTAssertEqual(parse("I'm not going to practice today").proposals, [.practice(from: today, days: 1, happening: false)])
        XCTAssertEqual(parse("I don't want to go to practice because my knee hurts").proposals, [.pain(areas: ["knee"], level: "some")])
        // The same with its question mark; a real question about training stays one.
        for text in ["Do I have to train today?", "Do I have to go to practice today?", "Muss ich heute trainieren?", "Can I do less today?"] { XCTAssertEqual(asks(text), [.lessToday(day: today)], text) }
        for text in ["Do I have to train every day to get better?", "Do I have practice today?", "When do I have to go to practice?"] { XCTAssertEqual(asks(text), [], text) }
        XCTAssertFalse(asks("I didn't feel like practice yesterday").contains { if case .lessToday = $0 { true } else { false } })
        // Food, school and somebody else's mood aren't about training.
        for text in ["I don't feel like eating", "My brother has no motivation", "I didn't feel like training yesterday", "The game was easy",
                     "I want to train more", "I'm not in the mood for school", "My coach is not feeling it", "I'm not feeling it in my chest when I bench", "super Stimmung beim Training heute"] {
            XCTAssertFalse(asks(text).contains { if case .lessToday = $0 { true } else { false } }, text)
        }
        // The answer is already in the message, or something else comes first.
        for text in ["No motivation. Only 20 minutes today", "I'm sick and don't feel like training", "I don't feel like training, I need a day off", "I hit my head. I don't feel like training",
                     "I'm exhausted. I don't feel like training"] {
            XCTAssertFalse(asks(text).contains { if case .lessToday = $0 { true } else { false } }, text)
        }
        // Pain is asked about first, and the wish for less still stands.
        XCTAssertEqual(asks("It hurts. I don't feel like training").count, 2)
    }

    /// "No leg day" is a wish, never a leg workout already done, and "I did legs, no upper body" trained legs only.
    func testWhatWasLeftOutWasNotTrained() {
        func trained(_ text: String) -> [[String]] { parse(text).proposals.compactMap { if case .workout(_, _, _, let names, _, _) = $0 { names } else { nil } } }
        for text in ["please no leg day", "no leg day today", "not leg day again", "skip leg day", "I hate leg day", "no more leg day", "I skipped leg day", "bitte kein Beintag"] {
            XCTAssertEqual(trained(text), [], text)
        }
        XCTAssertEqual(trained("I did legs, no upper body"), [["legs"]])
        XCTAssertEqual(trained("did leg day"), [["leg day"]])
        XCTAssertEqual(trained("leg day was brutal"), [["leg day"]])
    }

    /// "I joined a gym" has its own page: one line says so, nothing is offered to save here and nothing is asked back.
    func testALastingChangeIsSentToItsPage() {
        for text in ["I joined a gym", "I want to train 3 days a week", "I switched to lacrosse"] {
            XCTAssertEqual(changes(text).reasons, ["That stays, so it has its own page. Look it over and save it there."], text)
            XCTAssertTrue(changes(text).rows.isEmpty, text)
            XCTAssertTrue(TellPage.isOnlyLasting(TellParser.parse(text)), text)
        }
        XCTAssertEqual(changes("I hate burpees").reasons, ["You can swap or take out any exercise in the workout itself."])
        // Whatever else was said is still read.
        let both = TellParser.parse("I joined a gym and practice is off today")
        XCTAssertEqual(both.proposals.count, 1)
        XCTAssertFalse(TellPage.isOnlyLasting(both))
        XCTAssertFalse(TellParser.parse("I hate squats, my knee hurts").proposals.isEmpty)
    }

    /// Nerves and hard days: a calm answer and what is already in the app, never "What does it change?" and never a change by itself.
    func testAFeelingGetsACalmAnswerAndChangesNothing() {
        let said: [(String, TellParser.Feeling)] = [
            ("I'm so nervous", .nervous), ("I'm nervvous", .nervous), ("nervous for the race", .nervous), ("I was so nervous today", .nervous), ("I can't calm down before the match", .nervous), ("I have game anxiety", .nervous),
            ("I'm scared I'll mess up", .nervous), ("I can't sleep before games", .nervous), ("Ich bin so nervös", .nervous), ("estoy muy nervioso", .nervous), ("緊張している", .nervous),
            ("I'm stressed", .stressed), ("so much pressure from my coach", .stressed), ("I can't handle the pressure", .stressed), ("Ich bin gestresst", .stressed), ("je suis stressé", .stressed),
            ("I played terrible today", .badGame), ("I missed the penalty", .badGame), ("Ich hab richtig schlecht gespielt", .badGame), ("ho giocato malissimo", .badGame),
            ("coach yelled at me", .coach), ("Trainer hat mich angeschrien", .coach),
            ("I got benched", .setback), ("I didn't make the team", .setback), ("I had a rough day", .setback), ("I'm sad", .setback)]
        for (text, feeling) in said {
            let read = parse(text)
            XCTAssertEqual(read.notes, [.feeling(feeling)], text)
            XCTAssertTrue(read.proposals.isEmpty && read.unread.isEmpty && read.asks.isEmpty && read.needs.isEmpty && !read.support, text)
            XCTAssertEqual(changes(text).reasons, [feeling == .nervous ? "Nerves are normal. They mean you care." : "That sounds hard."], text)
        }
        // The lessons it leads to exist.
        for feeling in [TellParser.Feeling.nervous, .stressed, .badGame, .coach] {
            XCTAssertNotNil(TellPage.lesson(for: feeling).flatMap { LessonPicker.lesson($0) }, feeling.rawValue)
        }
    }

    /// What else the message says is read as always; the nerves stand beside it.
    func testAFeelingNeverHidesWhatElseWasSaid() {
        let game = parse("I'm nervous about tomorrow's game")
        XCTAssertEqual(game.notes, [.feeling(.nervous)])
        XCTAssertEqual(game.proposals, [.competition(date: day(17), kind: .game, note: nil, hasTime: false)])
        XCTAssertFalse(TellPage.needsNoConfirming(changes("I'm nervous about tomorrow's game"), reading: game))
        XCTAssertEqual(parse("I'm nervous and my knee hurts").proposals, [.pain(areas: ["knee"], level: "some")])
        XCTAssertEqual(parse("I'm stressed, no gym today").proposals, [.noGym(from: day(16), days: 1)])
        XCTAssertEqual(parse("I'm too stressed to train today").asks, [.lessToday(day: day(16))])
        XCTAssertEqual(parse("I want to be less nervous").proposals, [.goals(["confidence"])])
        // Somebody to talk to comes before any of this.
        for text in ["I have panic attacks before games", "I hate my life", "I'm nervous and I want to hurt myself"] {
            XCTAssertTrue(parse(text).support, text)
            XCTAssertEqual(parse(text).notes, [], text)
        }
        // Not a feeling of their own.
        for text in ["I'm not nervous", "My brother is nervous", "nerve pain in my leg", "I had a bad practice", "I'm worried about my knee"] { XCTAssertEqual(parse(text).notes, [], text) }
        XCTAssertEqual(parse("I'm not nervous").unread, [])
    }

    /// "I barely slept": last night leads to the check-in, which already knows what sleep changes. Never training time, never a change by itself.
    /// "Coach said no lifting today" was asked "What did you train?": it is the day without a workout, never one they did.
    func testNoWorkoutTodayIsNeverAWorkout() {
        for text in ["Coach said no lifting today", "No workout today", "Coach told us not to lift today", "Heute kein Krafttraining", "Trainer sagt heute kein Krafttraining", "Not lifting today"] {
            XCTAssertEqual(parse(text).proposals, [.busy(from: day(16), days: 1)], text)
            XCTAssertTrue(parse(text).needs.isEmpty, text)
        }
        XCTAssertEqual(parse("No workout today, practice is cancelled").proposals, parse("Practice was cancelled, no workout today").proposals)
        for text in ["No workout yesterday", "I had no workout today"] { XCTAssertTrue(parse(text).proposals.isEmpty && parse(text).needs.isEmpty, text) }
        // What they did stays theirs.
        for text in ["No workout today but I ran 5k", "Did legs, no lifting"] {
            XCTAssertTrue(parse(text).proposals.contains { if case .workout = $0 { true } else { false } }, text)
        }
        for text in ["Light workout today", "Easy day today"] { XCTAssertEqual(parse(text).asks, [.lessToday(day: day(16))], text) }
        XCTAssertNotEqual(parse("I did a light workout today").asks, [.lessToday(day: day(16))])
    }

    /// The workout that replaced a cancelled practice was dropped without a word.
    func testWhatWasDoneInsteadOfPracticeCounts() {
        func workout(_ text: String) -> (day: Date, names: [String])? { parse(text).proposals.compactMap { if case .workout(let day, _, _, let names, _, _) = $0 { (day, names) } else { nil } }.first }
        XCTAssertEqual(workout("Practice was cancelled so I did legs")?.names, ["legs"])
        XCTAssertEqual(workout("Practice was cancelled so I went for a run")?.day, day(16))
        XCTAssertEqual(workout("Practice was cancelled yesterday so I did upper body")?.day, day(15))
        XCTAssertEqual(parse("Practice was cancelled so I did a workout").needs.map(\.kind), [.whatWasTrained])
        XCTAssertEqual(parse("Training fiel aus, ich war im Gym").needs.map(\.kind), [.whatWasTrained])
        for text in ["Practice was cancelled so I went home", "Practice was cancelled and I did nothing"] {
            XCTAssertEqual(parse(text).proposals, [.practice(from: day(16), days: 1, happening: false)], text)
            XCTAssertTrue(parse(text).needs.isEmpty, text)
        }
    }

    /// School, a job, family: the day is full, and what helps is asked in one tap. Nothing is changed, nothing assumed.
    func testAFullDayGetsTheCalmQuestion() {
        for text in ["I have to study tonight", "I have to study tonight after practice", "I need to study tonight", "I have a lot of homework today", "I have homework tonight", "I have to do homework tonight", "I have to work tonight",
                     "I have work tonight", "I work until 8 today", "I have to work until 8 today", "I have to babysit tonight", "School runs late today", "I get home late today",
                     "I have a dentist appointment today", "I've got a shift tonight", "Ich muss heute arbeiten", "Ich muss heute viel lernen", "Ich muss heute Abend noch lernen",
                     "Ich habe heute viele Hausaufgaben", "Ich bin heute lange in der Schule", "Ich komme heute spät nach Hause", "Heute muss ich lernen"] {
            let read = parse(text)
            XCTAssertEqual(read.asks, [.lessToday(day: day(16))], text)
            XCTAssertEqual(read.proposals, [], text)
            XCTAssertEqual(read.unread, [], text)
        }
        XCTAssertEqual(parse("I have to work tomorrow").asks, [.lessToday(day: day(17))])
        // Training, a doctor, yesterday, somebody else, or no day at all: not this question.
        for text in ["I have to work on my shot tonight", "I have to work out tonight", "I need to work legs today", "I have a doctor's appointment for my knee today", "I had to work yesterday",
                     "My brother has to work tonight", "I have homework", "I did my homework today", "I get home late", "I finished my homework today", "Ich muss heute trainieren", "Ich muss heute an meiner Technik arbeiten"] {
            XCTAssertFalse(parse(text).asks.contains { if case .lessToday = $0 { true } else { false } }, text)
        }
    }

    /// "No legs tomorrow": nothing is saved for a later day, and the answer says why instead of "not understood".
    func testAFocusForALaterDayIsAnswered() {
        for (text, later) in [("No legs tomorrow", 17), ("I can't train legs tomorrow", 17), ("I want to skip legs on Friday", 18), ("Morgen keine Beine", 17), ("No legs on Friday", 18), ("Friday no legs", 18), ("Am Freitag keine Beine", 18),
                              ("Can I do upper body tomorrow?", 17)] {
            XCTAssertEqual(parse(text).notes, [.focusLater(day: day(later))], text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
        XCTAssertEqual(changes("No legs tomorrow").reasons, ["ATHLE picks what you train on the day itself. Say it again that day."])
        XCTAssertEqual(changes("No legs tomorrow") { $0.noWorkout = [self.day(17)] }.reasons, ["Your plan has no workout that day, so nothing changes."])
        // What was said for today still counts next to it.
        XCTAssertEqual(parse("Only 20 minutes today, no legs tomorrow").proposals, [.time(day: day(16), minutes: 20)])
    }

    func testAFocusSaidInTwoWords() {
        func focus(_ text: String) -> GymFocus? { parse(text).proposals.compactMap { if case .focus(_, let focus) = $0 { focus } else { nil } }.first }
        for text in ["Upper body today", "Heute Oberkörper", "Nur Arme heute"] { XCTAssertEqual(focus(text), .upper, text) }
        XCTAssertEqual(focus("Just core today"), .core)
        XCTAssertEqual(focus("Full body today please"), .full)
        XCTAssertEqual(focus("Only legs today"), .lower)
        // A report, a pain, another day, or too little to go by.
        for text in ["Legs today", "Just back today", "Upper body hurts today", "Upper body yesterday", "Upper body tomorrow", "I lifted upper body today"] { XCTAssertNil(focus(text), text) }
    }

    func testLastNightLeadsToTheCheckIn() {
        let nights: [(String, Double?)] = [("I slept 4 hours", 4), ("I only slept five hours", 5), ("slept 4.5 hours last night", 4.5), ("got like 3 hours of sleep lol", 3), ("Hab nur 4 Stunden geschlafen", 4),
                                           ("Nur 4 Stunden Schlaf", 4), ("I barely slept", nil), ("Couldn't sleep last night", nil), ("no sleep last night", nil), ("I slept great", nil), ("Hab kaum geschlafen", nil)]
        for (text, hours) in nights {
            XCTAssertEqual(parse(text).notes, [.slept(hours: hours)], text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
        // Said next to something else, nothing of it is lost: the time, the pain, the question what would help.
        XCTAssertEqual(parse("I only slept 4 hours so only 20 min today").proposals, [.time(day: day(16), minutes: 20)])
        XCTAssertEqual(parse("I slept 4 hours and my knee hurts").proposals, [.pain(areas: ["knee"], level: "some")])
        XCTAssertEqual(parse("I barely slept, I don't feel like training").asks, [.lessToday(day: day(16))])
        XCTAssertFalse(parse("I'm tired because I slept 4 hours").asks.isEmpty)
        for text in ["I only slept 4 hours so only 20 min today", "I barely slept, I don't feel like training", "I'm tired because I slept 4 hours"] { XCTAssertFalse(parse(text).notes.isEmpty, text) }
        // A habit, weeks of it, somebody else or another kind of "slept": not last night.
        for text in ["I usually sleep 6 hours", "I haven't slept in days", "I can't sleep anymore", "I slept through practice", "I slept on my neck wrong", "My brother barely slept", "I won't sleep enough tonight", "I slept 4 hours and I want to hurt myself"] {
            XCTAssertEqual(parse(text).notes, [], text)
        }
        XCTAssertEqual(changes("I slept 4 hours").reasons, ["Your sleep counts through the morning check-in."])
        XCTAssertEqual(changes("I slept 4 hours") { $0.checkedIn = true }.reasons, ["Your sleep counts through this morning's check-in. You can change it there."])
    }

    /// "No legs today", "can I do upper body": what today's workout trains, never the whole day off and never one already done.
    func testWhatTodaysWorkoutTrains() {
        func focus(_ text: String) -> GymFocus? { parse(text).proposals.compactMap { if case .focus(_, let focus) = $0 { focus } else { nil } }.first }
        for text in ["No legs today", "I can't train legs today", "skip leg day today", "anything but legs today", "I don't feel like doing leg day", "Can I do upper body?", "upper body instead of legs today",
                     "let's do arms today", "Heute keine Beine", "Kein Bock auf Beine", "Lieber Oberkörper statt Beine", "Kann ich heute Oberkörper machen?"] {
            XCTAssertEqual(parse(text).proposals, [.focus(day: day(16), .upper)], text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
        for text in ["No upper body today", "I want to train legs today", "Can I do legs instead of upper body", "Ich mache heute Beine"] { XCTAssertEqual(focus(text), .lower, text) }
        XCTAssertEqual(focus("Can I do core today?"), .core)
        XCTAssertEqual(focus("I'd rather do full body"), .full)
        // Said next to something else, both count, each on its own day.
        XCTAssertEqual(parse("Only 20 minutes and no legs").proposals, [.time(day: day(16), minutes: 20), .focus(day: day(16), .upper)])
        XCTAssertTrue(parse("Game tomorrow, no legs today").proposals.contains(.competition(date: day(17), kind: .game, note: nil, hasTime: false)))
        XCTAssertEqual(focus("Practice is off and no legs today"), .upper)
        XCTAssertEqual(parse("My legs are dead, can I do upper body?").proposals, [.fatigue(day: day(16), regions: ["legs"], level: 3), .focus(day: day(16), .upper)])
        // Pain beside it is always heard, and nobody trains something else with a head injury or ill.
        XCTAssertTrue(parse("No legs today, my knee hurts").proposals.contains(.pain(areas: ["knee"], level: "some")))
        XCTAssertFalse(TellPage.opensDayPage(changes("No legs today, my knee hurts").rows, reading: parse("No legs today, my knee hurts"), held: false))
        for text in ["I have a concussion, can I do upper body?", "I'm sick, can I do upper body today?", "I can't feel my legs", "I can't move my legs"] { XCTAssertNil(focus(text), text) }
        // Two parts at once, or only talk about legs: nothing is guessed, and never a day off.
        for text in ["no legs and arms", "no legs, no arms", "I never do legs", "my legs don't work today", "I did no legs today"] {
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertFalse(parse(text).unread.isEmpty, text)
        }
        // A question to learn from stays one; a report stays a report.
        XCTAssertNil(focus("Should I skip legs today?"))
        XCTAssertNil(focus("I did upper body today"))
        // Nothing planned: nothing to train instead.
        XCTAssertEqual(changes("No legs today") { $0.noWorkout = [self.day(16)] }.reasons, ["Your plan has no workout to do today, so nothing changes."])
    }

    /// "Not feeling it" is a mood; "not feeling my foot" is numb and "nicht gut" is ill. None of them is a workout already done.
    func testNotFeelingItIsNotNotFeelingAFoot() {
        func pain(_ text: String) -> Bool { parse(text).proposals.contains { if case .pain = $0 { true } else { false } } }
        func sick(_ text: String) -> Bool { parse(text).proposals.contains { if case .dayStatus("sick", _, _) = $0 { true } else { false } } }
        for text in ["I'm not feeling my left foot", "Not feeling my toes after skiing", "Ich spüre meinen Fuß nicht"] { XCTAssertTrue(pain(text), text) }
        for text in ["I'm not feeling my glutes in squats", "Ich spüre meine Beine heute"] { XCTAssertFalse(pain(text), text) }
        for text in ["Ich fühle mich heute nicht gut", "Mir geht's heute nicht gut", "I'm not feeling well today"] { XCTAssertTrue(sick(text), text) }
    }

    /// Words about life itself are never answered with a workout: the app shows who to talk to.
    func testNoMotivationToLiveIsNeverAboutTraining() {
        for text in ["I have no motivation to live", "I don't feel like doing anything anymore", "Nothing is fun anymore", "Nothing matters anymore", "I don't see the point in living", "I have no energy left to go on",
                     "Ich habe keine Lust mehr zu leben", "Ich habe keine Motivation mehr zu leben", "Ich habe auf nichts mehr Lust", "Nichts macht mehr Sinn", "No motivation today. I don't want to live anymore"] {
            XCTAssertTrue(parse(text).support, text)
            XCTAssertEqual(parse(text).proposals, [], text)
            XCTAssertFalse(parse(text).asks.contains { if case .lessToday = $0 { true } else { false } }, text)
        }
        for text in ["No motivation today", "I have no energy today", "I don't feel like training anymore today", "No point in training today", "Nothing hurts anymore", "Heute keine Lust mehr"] {
            XCTAssertFalse(parse(text).support, text)
        }
    }

    /// A short version only where it is shorter; on a day without a workout nothing is asked.
    func testWhatWouldHelp() {
        XCTAssertEqual(TellPage.lessChoices(planned: 45), [.short(15), .dayOff, .keep])
        XCTAssertEqual(TellPage.lessChoices(planned: nil), [.short(15), .dayOff, .keep])
        XCTAssertEqual(TellPage.lessChoices(planned: 17), [.dayOff, .keep])
        let today = Calendar.current.startOfDay(for: now)
        XCTAssertEqual(TellPage.Less.short(15).proposal(day: today), .time(day: today, minutes: 15))
        XCTAssertEqual(TellPage.Less.dayOff.proposal(day: today), .busy(from: today, days: 1))
        XCTAssertNil(TellPage.Less.keep.proposal(day: today))
        var world = TellPage.World(now: now)
        XCTAssertEqual(TellPage.changes(parse("No motivation today"), world: world, words: TellPage.Words(now: now)).reasons, [])
        world.noWorkout = [today]
        XCTAssertEqual(TellPage.changes(parse("No motivation today"), world: world, words: TellPage.Words(now: now)).reasons, ["Your plan has no workout to do today, so nothing changes."])
        XCTAssertEqual(TellPage.lessChoices(on: now, planned: nil, world: world), [], "nothing to choose on a free day")
        // Practice alone: the same calm question, without a length only the coach decides, and never "nothing to do today".
        world.practiceAhead = [today]
        XCTAssertEqual(TellPage.lessChoices(on: now, planned: nil, world: world), [.dayOff, .keep])
        XCTAssertEqual(TellPage.changes(parse("No motivation today"), world: world, words: TellPage.Words(now: now)).reasons, [])
        world.noWorkout = []
        XCTAssertEqual(TellPage.lessChoices(on: now, planned: 45, world: world), [.short(15), .dayOff, .keep], "a workout beside practice can be shorter")
    }

    /// Late, somewhere without anything, or another day: the words athletes really use.
    func testLateOrAnotherDay() {
        func off(_ text: String) -> [Date] { parse(text).proposals.compactMap { if case .busy(let from, 1) = $0 { from } else { nil } } }
        for text in ["Running late", "I'm late", "Sorry I'm running late", "I'm running late for the gym", "Bin spät dran", "Practice ran long", "Practice is running late today", "I'm stuck at school until 6",
                     "Training hat heute überzogen", "Ich sitze bis 18 Uhr in der Schule fest"] {
            XCTAssertEqual(parse(text).needs.map(\.kind), [.minutesNow], text)
        }
        XCTAssertTrue(parse("I'm late for practice").needs.isEmpty, "late for practice says nothing about the workout")
        for text in ["I'm stuck at 60 kg", "Practice ran long yesterday", "Stuck at school until Friday"] { XCTAssertTrue(parse(text).needs.isEmpty, text) }
        let today = parse("Can't train today").proposals
        for text in ["Move today's workout to tomorrow", "Move my workout to another day", "Postpone my workout", "Can I train tomorrow instead", "I'll train tomorrow instead",
                     "Push the gym session to tomorrow", "Verschieb mein Workout auf morgen", "Ich trainiere morgen stattdessen"] {
            XCTAssertEqual(parse(text).proposals, today, text)
        }
        XCTAssertEqual(off("Move my workout from Friday to Saturday"), off("Can't train Friday"))
        for text in ["I won't train tomorrow", "Not training tomorrow", "Ich trainiere morgen nicht"] { XCTAssertEqual(off(text), off("Can't train tomorrow"), text) }
        for text in ["I'm not training enough", "I won't train legs tomorrow", "I didn't train today"] { XCTAssertEqual(off(text), [], text) }
        XCTAssertFalse(parse("Not training this week").proposals.isEmpty)
        // Pain said beside it is still heard.
        XCTAssertTrue(parse("Move my workout, my back hurts").proposals.contains(.pain(areas: ["back"], level: "some")))
        for text in ["My lift moved up to 100 kg", "I want to push my lift to 100 kg", "I pushed my workout really hard", "I moved my gym bag", "Don't move my workout",
                     "Practice moved to tomorrow", "I'll train tonight instead"] {
            XCTAssertEqual(off(text), [], text)
        }
        XCTAssertTrue(parse("I'm at my grandparents without any equipment").proposals.contains { if case .noGym = $0 { true } else { false } })
    }

    /// Words that sound like pain and aren't, and somebody else's.
    func testNobodyIsHurtHere() {
        func body(_ text: String) -> Bool {
            let r = parse(text)
            return r.proposals.contains { switch $0 { case .pain, .headKnock: true; default: false } } || r.asks.contains { switch $0 { case .painPlace, .headHit: true; default: false } }
        }
        for text in ["Practice was a pain today", "Foam rolled my back", "I rolled out my calves", "My little brother hurt his knee", "My best friend is injured", "Mom has a headache", "Our goalie got hit in the head"] {
            XCTAssertFalse(body(text), text)
        }
        for text in ["I rolled my ankle", "Foam rolled my back because it hurts", "My knee is a pain", "There is a pain in my knee", "Our goalie kneed me in the head", "My little brother hit my knee", "The goalie got me in the head", "Practice was a pain in my knee"] {
            XCTAssertTrue(body(text), text)
        }
    }

    /// Where it hurts was said in the same sentence: never asked again. And "I never said this but …" is said now.
    func testThePlaceIsNotAskedTwice() {
        func pain(_ text: String) -> [String] { parse(text).proposals.compactMap { if case .pain(let areas, _) = $0 { areas.joined(separator: "+") } else { nil } } }
        for (text, wanted) in [("My neck is stiff and hurts after the game", "neck"), ("My hamstring feels tight and hurts so I'm skipping practice", "leg"),
                               ("I never said this but my knee hurts", "knee"), ("I didn't say that, but I rolled my ankle", "ankle")] {
            XCTAssertEqual(pain(text), [wanted], text)
            XCTAssertFalse(parse(text).asks.contains { if case .painPlace = $0 { true } else { false } }, text)
        }
        XCTAssertEqual(pain("I never said my knee hurts"), [])
        // Another place that isn't named is still asked about.
        XCTAssertEqual(pain("My neck is stiff. Something hurts."), [])
    }

    /// A game, a "no" or a moved practice in the same sentence used to end the reading before the body was read.
    func testTheBodyIsReadWhateverElseTheSentenceSays() {
        func pain(_ text: String) -> [String] { parse(text).proposals.compactMap { if case .pain(let areas, let level) = $0 { areas.joined(separator: "+") + " " + level } else { nil } } }
        for (text, wanted) in [("I can't put weight on my foot after the game", "ankle lot"), ("I couldn't move my arm after the game", "arm some"), ("Practice moved to 7 my knee hurts", "knee some"),
                               ("My knee hurts when I practice on Mondays", "knee some"), ("Ich kann mein Knie kaum beugen", "knee some"),
                               // How little works isn't how little it hurts.
                               ("I can barely lift my arm", "arm some"), ("My knee barely hurts", "knee little")] {
            XCTAssertEqual(pain(text), [wanted], text)
        }
        for text in ["My brother might have hurt his knee at practice", "That loss hurt, we never win", "I couldn't lift legs yesterday"] {
            XCTAssertEqual(pain(text), [], text)
        }
    }

    func testACalledOffGameWithoutADayIsTheNextOne() {
        XCTAssertEqual(changes("The game is cancelled") { $0.games = [.init(date: self.day(26, 15), kind: .game), .init(date: self.day(19, 15), kind: .game)] }.rows, [.competitionOff(date: day(19))])
    }

    func testHalfASentenceFromSearchOpensItsQuestion() {
        XCTAssertEqual(TellPage.starter("I did a workout: "), .workout)
        XCTAssertEqual(TellPage.starter("Extra practice on "), .extraPractice)
        XCTAssertNil(TellPage.starter("I did a workout: legs"))
    }

    /// Words nobody taught it ("the bus is late"): the athlete says what they change. Only answers that can change something.
    func testWordsItCantReadAreAskedForWhatTheyChange() {
        XCTAssertEqual(TellPage.meanings(workoutToday: true, closed: false), [.lessTime, .noGym, .cannotTrain, .pain, .nothing])
        XCTAssertEqual(TellPage.meanings(workoutToday: false, closed: false), [.noGym, .cannotTrain, .pain, .nothing])
        // Sick, paused or too sore to train: the plan stays closed, pain can always be said.
        XCTAssertEqual(TellPage.meanings(workoutToday: true, closed: true), [.pain, .nothing])
    }

    // MARK: A practice that is over

    func testAMissedPracticeBelongsToTheDayThatIsOver() {
        let monday = TellParser.Proposal.practice(from: day(14), days: 1, happening: false)
        for text in ["I missed practice on Monday", "We had no practice on Monday", "Ich war am Montag nicht beim Training"] {
            XCTAssertEqual(changes(text) { $0.practiceBehind = [self.day(14)] }.rows, [monday], text)
            XCTAssertEqual(changes(text).rows, [], text)
            XCTAssertEqual(changes(text).reasons, ["Your plan had no practice that day. Nothing to change."], text)
            let logged = changes(text) { $0.practiceLogged = [self.day(14)] }
            XCTAssertEqual(logged.rows, [], text)
            XCTAssertEqual(logged.reasons.count, 1, text)
        }
        // Looked at before it is saved; a coming one goes on to the day's own page.
        let said = parse("I missed practice on Monday")
        let found = changes("I missed practice on Monday") { $0.practiceBehind = [self.day(14)] }
        XCTAssertFalse(TellPage.needsNoConfirming(found, reading: said, now: now, calendar: calendar))
        XCTAssertEqual(words.line(monday), "Your plan no longer counts it as training.")
        let coming = parse("No practice tomorrow")
        XCTAssertTrue(TellPage.needsNoConfirming(changes("No practice tomorrow"), reading: coming, now: now, calendar: calendar))
        XCTAssertEqual(words.line(.practice(from: day(17), days: 1, happening: false)), "Your plan uses the free day.")
    }

    func testAMissedGameBelongsToTheDayThatIsOver() {
        let saturday = TellParser.Proposal.competitionOff(date: day(12))
        let game = TellParser.Known(date: calendar.date(byAdding: .hour, value: 15, to: day(12))!, kind: .game)
        XCTAssertEqual(changes("I missed the game on Saturday") { $0.games = [game] }.rows, [saturday])
        XCTAssertEqual(words.line(saturday), "Your plan no longer counts it as training.")
        // None saved that day, or its result is: nothing goes, and it says why.
        XCTAssertEqual(changes("I missed the game on Saturday").rows, [])
        XCTAssertEqual(changes("I missed the game on Saturday").reasons.count, 1)
        let rated = changes("I missed the game on Saturday") { $0.games = [game]; $0.gameRated = [self.day(12)] }
        XCTAssertEqual(rated.rows, [])
        XCTAssertEqual(rated.reasons.count, 1)
        let sick = changes("I missed the game on Saturday because I was sick") { $0.games = [game] }
        XCTAssertEqual(sick.rows, [saturday])
        XCTAssertEqual(sick.reasons, [])
    }

    func testAGameThatIsOverCanStillBeRated() {
        let text = "I had a game on Saturday"
        let game = TellParser.Known(date: calendar.date(byAdding: .hour, value: 15, to: day(12))!, kind: .game)
        func toRate(_ text: String, _ games: [TellParser.Known], rated: Set<Date> = []) -> Date? {
            var world = TellPage.World()
            world.games = games
            world.gameRated = rated
            return TellPage.stillToRate(parse(text), world: world, calendar: calendar)
        }
        XCTAssertEqual(changes(text) { $0.games = [game] }.rows, [])
        XCTAssertEqual(changes(text) { $0.games = [game] }.reasons, ["That game is over. You can still save how it went."])
        XCTAssertEqual(toRate(text, [game]), day(12))
        // Already rated: the same button opens what was saved.
        var saved = TellPage.World()
        saved.games = [game]
        XCTAssertEqual(TellPage.alreadyRated(parse(text), world: saved, calendar: calendar), nil)
        saved.gameRated = [day(12)]
        XCTAssertEqual(TellPage.alreadyRated(parse(text), world: saved, calendar: calendar), day(12))
        XCTAssertEqual(TellPage.alreadyRated(parse("I missed the game on Saturday"), world: saved, calendar: calendar), day(12))
        XCTAssertEqual(TellPage.alreadyRated(parse("We have a game on Saturday"), world: saved, calendar: calendar), nil)
        XCTAssertEqual(toRate(text, [game], rated: [day(12)]), nil)
        XCTAssertEqual(changes(text) { $0.games = [game]; $0.gameRated = [self.day(12)] }.reasons.count, 1)
        // Not saved: how to save it, never a new game ahead.
        XCTAssertEqual(toRate(text, []), nil)
        XCTAssertEqual(changes(text).rows, [])
        XCTAssertEqual(changes(text).reasons.last, "Tell ATHLE how it went, like “I won” or “we lost”, and it's saved.")
        // "Last weekend" finds the one that was saved.
        XCTAssertEqual(toRate("I had a game last weekend", [game]), day(12))
        XCTAssertEqual(changes("I was on vacation last week").reasons, ["That's over, so nothing ahead changes."])
    }

    func testMissedBecauseOfBeingSickSaysOneThing() {
        let found = changes("I missed practice yesterday because I was sick") { $0.practiceBehind = [self.day(15)] }
        XCTAssertEqual(found.rows, [.practice(from: day(15), days: 1, happening: false)])
        XCTAssertEqual(found.reasons, [])
    }

    func testTeamLiftsSayWhatTheyDoToThePlan() {
        let weekly = TellParser.Proposal.teamLifts([3, 5])
        XCTAssertEqual(changes("We have team lifting on Tuesday and Thursday").rows, [weekly])
        XCTAssertEqual(words.line(weekly), "It counts as your gym work that day.")
        // Saved already: it says so, nothing to keep.
        let known = changes("We have team lifting on Tuesday and Thursday") { $0.liftWeekdays = [3, 5] }
        XCTAssertEqual(known.rows, [])
        XCTAssertEqual(known.reasons, ["Those team lifts are already in your plan."])
        // Easy movement leaves the plan alone and says so.
        XCTAssertEqual(changes("I did yoga this morning").rows, [])
        XCTAssertEqual(changes("I did yoga this morning").reasons.count, 1)
    }
}
