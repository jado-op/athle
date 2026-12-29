import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// One day as time passes: what happened stays said, nothing is asked twice, nothing is offered before its time.
/// Written from walking invented athletes through whole days (Project 2B, `docs/project-two/temporal-model.md`).
final class TemporalHomeTests: XCTestCase {
    private let soccer = SportLanguage(event: "game", verb: "play", past: "played", result: .score, team: true)
    private let upper = DayFacts.Workout(title: "Upper body", minutes: 30)
    private let easy = DayFacts.Workout(title: "Easy movement", minutes: 11, isEasy: true)

    private func facts(_ minute: Int, _ change: (inout DayFacts) -> Void = { _ in }) -> DayFacts {
        var f = DayFacts(minute: minute)
        f.words = soccer
        f.checkedIn = true
        change(&f)
        return f
    }

    private func list(_ f: DayFacts, _ change: (inout HomeExtras) -> Void = { _ in }) -> HomeList {
        var extras = HomeExtras()
        extras.daysHere = 30
        change(&extras)
        return HomeList.make(f, card: NowCard.decide(f), extras: extras)
    }

    private func ahead() -> DayFacts.Ahead { DayFacts.Ahead(date: Date(timeIntervalSince1970: 1_800_000_000), title: "Upper body", minutes: 30) }

    // MARK: A finished workout stays said

    /// The first workout is done before practice: Home no longer announces a first workout, and says what is behind them.
    func testAFinishedFirstWorkoutIsNotAnnouncedAgain() {
        for (minute, games) in [(14 * 60, false), (15 * 60 + 40, false), (14 * 60, true)] {
            let f = facts(minute) {
                $0.isFirstDay = true
                $0.firstWorkoutFinished = true
                $0.workoutDone = true
                $0.somethingHappened = true
                $0.nextWorkout = self.ahead()
                if games { $0.games = [.init(id: "g", start: 18 * 60)] } else { $0.practice = .init(start: 16 * 60) }
            }
            let card = NowCard.decide(f)
            XCTAssertFalse(card.line.contains("first workout"), "\(card.state): \(card.line)")
            XCTAssertTrue(card.line.contains("done"), "\(card.state): \(card.line)")
        }
    }

    /// Any other day: "No workout today" and "That's your training today" are wrong once one is done.
    func testAFinishedWorkoutIsNotDeniedBeforePracticeOrAGame() {
        let practice = NowCard.decide(facts(14 * 60) { $0.workoutDone = true; $0.somethingHappened = true; $0.practice = .init(start: 16 * 60) })
        XCTAssertEqual(practice.state, .practiceAhead)
        XCTAssertEqual(practice.line, "Your workout is done. Only this is left today.")
        let game = NowCard.decide(facts(10 * 60) { $0.workoutDone = true; $0.somethingHappened = true; $0.games = [.init(id: "g", start: 18 * 60)] })
        XCTAssertEqual(game.line, "Workout done. Save your energy.")
        // Nothing done yet: the canon's own words.
        XCTAssertEqual(NowCard.decide(facts(14 * 60) { $0.practice = .init(start: 16 * 60) }).line, "That's your training today.")
        XCTAssertEqual(NowCard.decide(facts(10 * 60) { $0.games = [.init(id: "g", start: 18 * 60)] }).line, "No workout today. Save your energy.")
    }

    /// 17:29 says "Done for now"; at 17:30 the evening's question must not wipe that away.
    func testTheEveningKeepsTheFinishedWorkout() {
        let done: (inout DayFacts) -> Void = { $0.workoutDone = true; $0.somethingHappened = true }
        XCTAssertEqual(NowCard.decide(facts(17 * 60 + 29, done)).state, .done)
        let evening = NowCard.decide(facts(17 * 60 + 30, done))
        XCTAssertEqual(evening.state, .evening)
        XCTAssertTrue(evening.line.hasPrefix("Your workout is done."), evening.line)
        // Practice only: nothing claims a workout.
        let practiced = NowCard.decide(facts(20 * 60) { $0.somethingHappened = true; $0.practice = .init(start: 16 * 60, answered: true) })
        XCTAssertEqual(practiced.line, "A few quick questions. Tomorrow's plan uses them.")
    }

    // MARK: Nothing twice

    /// Today's workout is itself easy movement: no second "Easy movement" with other minutes below it.
    func testEasyMovementIsOfferedOnce() {
        for minute in [10 * 60, 18 * 60 + 5] {
            for done in [false, true] {
                let f = facts(minute) { $0.workout = self.easy; $0.workoutDone = done; $0.somethingHappened = done; $0.easyMinutes = 9 }
                XCTAssertFalse(list(f).rows(open: true).contains { $0.kind == .easyMovement }, "\(minute) done \(done)")
            }
        }
        // A real workout keeps the optional one.
        XCTAssertTrue(list(facts(10 * 60) { $0.workout = self.upper; $0.easyMinutes = 9 }).rows(open: true).contains { $0.kind == .easyMovement })
    }

    /// The evening card asks about the whole day: the practice and game rows below it don't ask the same.
    func testOneQuestionAboutPracticeInTheEvening() {
        let day: (inout DayFacts) -> Void = { $0.practice = .init(start: 16 * 60, end: 17 * 60 + 30); $0.games = [.init(id: "g", start: 10 * 60, putOff: true)] }
        let f = facts(18 * 60, day)
        XCTAssertEqual(NowCard.decide(f).state, .evening)
        let rows = list(f).rows(open: true)
        XCTAssertFalse(rows.contains { $0.value == "How was it?" })
        XCTAssertTrue(rows.contains { $0.kind == .practice && !$0.done }, "it stays there, and open")
        // "Not tonight": now the rows are the only place, so they ask again.
        let later = list(facts(18 * 60) { day(&$0); $0.eveningSkipped = true }).rows(open: true)
        XCTAssertEqual(later.filter { $0.value == "How was it?" }.count, 2)
    }

    /// "Normal" or "Hard" was tapped on Home: the evening knows it and only asks how practice went.
    func testTheEveningKeepsTheEffortAlreadySaid() {
        XCTAssertFalse(EveningOptions.asksPracticeEffort(said: 5, changing: false))
        XCTAssertFalse(EveningOptions.asksPracticeEffort(said: 0, changing: false))
        XCTAssertTrue(EveningOptions.asksPracticeEffort(said: 7, changing: true))
        XCTAssertTrue(EveningOptions.asksPracticeEffort(said: nil, changing: false))
        XCTAssertEqual(EveningOptions.effortWord(0), "Easy")
        XCTAssertEqual(EveningOptions.effortWord(PracticeAnswer.normal), "Normal")
        XCTAssertEqual(EveningOptions.effortWord(PracticeAnswer.hard), "Hard")
        XCTAssertEqual(EveningOptions.effortWord(9), "Very hard")
    }

    // MARK: Nothing before its time

    /// A workout after practice, from the morning to the night: Start only once practice is over.
    func testAnAfterPracticeWorkoutWaitsForPractice() {
        func card(_ minute: Int, answered: Bool = false) -> NowCard {
            NowCard.decide(facts(minute) { $0.practice = .init(start: 16 * 60, end: 17 * 60 + 30, answered: answered); $0.workout = self.upper })
        }
        for minute in stride(from: 5 * 60, to: 17 * 60 + 30, by: 15) {
            XCTAssertFalse(card(minute).buttons.contains { $0.action == .start }, "\(minute)")
        }
        XCTAssertEqual(card(17 * 60 + 30).state, .practiceOver)
        XCTAssertTrue(card(17 * 60 + 35, answered: true).buttons.contains { $0.action == .start })
    }

    /// Practice ended early: the athlete can say so and start. With pain, or with nothing planned, nothing is offered.
    func testPracticeThatEndsEarlyDoesntHoldTheWorkout() {
        func card(_ change: (inout DayFacts) -> Void = { _ in }) -> NowCard {
            NowCard.decide(facts(17 * 60 + 5) { $0.practice = .init(start: 16 * 60, end: 18 * 60); $0.workout = self.upper; change(&$0) })
        }
        XCTAssertEqual(card().state, .practiceSoon)
        XCTAssertTrue(card().buttons.isEmpty)
        XCTAssertEqual(card().link?.action, .start)
        XCTAssertTrue(card().line.contains("30"))
        XCTAssertNil(card { $0.workoutDone = true }.link)
        XCTAssertEqual(card { $0.pain.today = [.knee] }.link?.action, .whenToGetHelp)
    }

    /// The setup's last page says "Do it after practice": its big button can't be Start.
    func testTheFirstPlanDoesntStartBeforePractice() {
        var f = FirstWorkoutPage.Facts(hour: 10, experience: .intermediate, place: .gym)
        f.practiceToday = true
        f.workout = .init(title: "Upper body", minutes: 16, rightHere: false)
        let page = FirstWorkoutPage.decide(f)
        XCTAssertEqual(page.line, "16 min. Do it after practice.")
        XCTAssertEqual(page.action, .home)
        XCTAssertEqual(page.button, "Go to Home")
        XCTAssertEqual(page.link, "Practice is over? Start now")
        XCTAssertEqual(page.linkAction, .start)
        // Every other page's link still leads Home.
        f.practiceToday = false
        XCTAssertEqual(FirstWorkoutPage.decide(f).action, .start)
        XCTAssertEqual(FirstWorkoutPage.decide(f).linkAction, .home)
    }

    // MARK: Tomorrow's game, and what is only an offer

    /// "Next" stands below the fold: the evening before a game the card's first line says it, whatever the card is about.
    func testTomorrowsGameStandsOnTheCard() {
        var f = facts(14 * 60) { $0.practice = .init(start: 16 * 60); $0.eventTomorrow = true }
        XCTAssertEqual(f.cardMeta(date: "Thu, Oct 8", name: "Eli"), "Thu, Oct 8 · Game tomorrow")
        f.words = SportLanguage.of("swimming-diving")
        XCTAssertEqual(f.cardMeta(date: "Thu, Oct 8", name: "Eli"), "Thu, Oct 8 · Race tomorrow")
        f.eventTomorrow = false
        XCTAssertEqual(f.cardMeta(date: "Thu, Oct 8", name: "Eli"), "Thu, Oct 8 · Hi Eli")
        XCTAssertEqual(f.cardMeta(date: "Thu, Oct 8", name: nil), "Thu, Oct 8")
        // Two days in a row: today's game comes first. Paused: nothing leads into it.
        f.eventTomorrow = true
        f.games = [.init(id: "g")]
        XCTAssertEqual(f.cardMeta(date: "Thu, Oct 8", name: "Eli"), "Thu, Oct 8 · Hi Eli")
        f.games = []
        f.status = .paused
        XCTAssertEqual(f.cardMeta(date: "Thu, Oct 8", name: "Eli"), "Thu, Oct 8 · Hi Eli")
    }

    /// An open circle means "part of today". Offers have none, so they never look like something left undone.
    func testOnlyThePlanHasAnOpenCircle() {
        let f = facts(10 * 60) { $0.practice = .init(); $0.workout = self.upper; $0.easyMinutes = 8 }
        let rows = list(f).rows(open: true).filter { !$0.done }
        XCTAssertTrue(rows.contains { $0.kind == .practice && $0.isPlanned })
        for row in rows where [.easyMovement, .evening, .checkIn].contains(row.kind) { XCTAssertFalse(row.isPlanned, "\(row.kind)") }
        XCTAssertTrue(rows.contains { $0.kind == .evening })
    }

    // MARK: The gym only for who has one

    func testTheFirstWorkoutNamesNoGym() {
        for focus in GymFocus.allCases { XCTAssertFalse(GymReason.first(focus).sentence.lowercased().contains("gym"), "\(focus)") }
    }

    // MARK: Midnight and time zones

    /// A quarter past midnight is still last night: no check-in, no training, no list. At five the new day starts.
    func testAfterMidnightIsStillTheNight() {
        let f = facts(15) { $0.checkedIn = false; $0.practice = .init(start: 16 * 60); $0.workout = self.upper; $0.yesterdayOpen = true }
        XCTAssertEqual(NowCard.decide(f).state, .night)
        XCTAssertTrue(list(f).isEmpty)
        XCTAssertEqual(NowCard.decide(facts(5 * 60) { $0.checkedIn = false }).state, .checkIn)
    }

    /// Known limit, written down so it can't be forgotten: a game without a time is stored as midnight of the place it was
    /// entered in. After flying west it is on the day before; after flying east it has a time nobody gave it.
    func testAGameWithoutATimeMovesWithTheTimeZone() {
        func calendar(_ zone: String) -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: zone)!; return c }
        let berlin = calendar("Europe/Berlin"), newYork = calendar("America/New_York"), tokyo = calendar("Asia/Tokyo")
        let game = berlin.date(from: DateComponents(year: 2027, month: 1, day: 16))!
        XCTAssertEqual(berlin.component(.hour, from: GameTime.start(game, usualMinutes: 17 * 60, calendar: berlin)), 17)
        XCTAssertEqual(newYork.component(.day, from: game), 15, "a day early")
        XCTAssertEqual(tokyo.component(.hour, from: GameTime.start(game, usualMinutes: 17 * 60, calendar: tokyo)), 8, "a time nobody gave")
    }
}
