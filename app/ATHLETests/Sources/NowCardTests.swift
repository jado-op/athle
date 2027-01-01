import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The one card (#40): which state wins, that every card has whole words and every button an action, and that safety
/// always wins over training.
final class NowCardTests: XCTestCase {
    private let soccer = SportLanguage(event: "game", verb: "play", past: "played", result: .score, team: true)

    private func facts(_ minute: Int = 10 * 60, _ change: (inout DayFacts) -> Void = { _ in }) -> DayFacts {
        var f = DayFacts(minute: minute)
        f.words = soccer
        f.checkedIn = true
        change(&f)
        return f
    }

    private let upper = DayFacts.Workout(title: "Upper body", minutes: 30)

    /// One true day for each state.
    private var samples: [(NowCard.State, DayFacts)] {
        [
            (.paused, facts { $0.status = .paused }),
            (.night, facts(60)),
            (.sick, facts { $0.status = .sick }),
            (.strongPain, facts { $0.pain = .init(today: [.knee], level: .lot) }),
            (.workoutOpen, facts { $0.open = .init(title: "Upper body", done: 3, total: 6) }),
            (.notTraining, facts { $0.cantTrain = true }),
            (.gameSoon, facts(14 * 60 + 30) { $0.games = [.init(id: "a", start: 15 * 60)] }),
            (.gameOver, facts(18 * 60) { $0.games = [.init(id: "a", start: 15 * 60)] }),
            (.practiceSoon, facts(15 * 60 + 30) { $0.practice = .init(start: 16 * 60) }),
            (.checkIn, facts { $0.checkedIn = false }),
            (.gameLater, facts { $0.games = [.init(id: "a", start: 15 * 60)] }),
            (.practiceAhead, facts { $0.practice = .init(start: 16 * 60) }),
            (.practiceOver, facts(18 * 60) { $0.practice = .init(start: 15 * 60); $0.workout = self.upper }),
            (.easyDays, facts { $0.illnessReturnDay = 1; $0.easyMinutes = 9 }),
            (.coachWorkout, facts { $0.coach = .init(id: "c", title: "Speed and core", team: "Eagles U16", exercises: 5, minutes: 15) }),
            (.workout, facts { $0.workout = self.upper }),
            (.evening, facts(18 * 60) { $0.somethingHappened = true }),
            (.done, facts(18 * 60) { $0.workoutDone = true; $0.eveningAnswered = true }),
            (.restDay, facts()),
        ]
    }

    func testEveryStateHasADayAndTheOrderIsTheCanon() {
        XCTAssertEqual(samples.map(\.0), NowCard.State.allCases)
        for (state, facts) in samples { XCTAssertEqual(NowCard.decide(facts).state, state) }
    }

    /// Two states true on one day: the earlier one wins, for every pair.
    func testAnEarlierStateAlwaysWins() {
        for (index, sample) in samples.enumerated() {
            for state in NowCard.State.allCases.prefix(index) {
                XCTAssertNil(NowCard.card(state, sample.1), "\(state) also claims the day of \(sample.0)")
            }
        }
    }

    func testEveryCardSaysSomethingWhole() {
        for (state, facts) in samples {
            let card = NowCard.decide(facts)
            XCTAssertFalse(card.title.isEmpty, "\(state)")
            XCTAssertFalse(card.line.isEmpty, "\(state)")
            XCTAssertTrue([".", "?"].contains(String(card.line.suffix(1))), "\(state): \(card.line)")
            for text in [card.title, card.line] + card.buttons.map(\.label) + [card.link?.label ?? "x"] {
                XCTAssertFalse(text.contains("%@") || text.contains("  ") || text.isEmpty, "\(state): \(text)")
            }
            XCTAssertLessThanOrEqual(card.buttons.count, state == .practiceOver ? 3 : 1)
        }
    }

    /// A phone that died at 23:50: at 0:10 Home says "Sleep well" and still knows the way back.
    func testAWorkoutInterruptedAtNightKeepsItsWayBack() {
        let open = DayFacts.OpenWorkoutFacts(title: "Upper body", done: 3, total: 6)
        let card = NowCard.decide(facts(10) { $0.open = open; $0.yesterdayOpen = true })
        XCTAssertEqual(card.state, .night)
        XCTAssertEqual(card.link?.action, .continueWorkout)
        XCTAssertEqual(NowCard.decide(facts(10) { $0.open = open; $0.yesterdayOpen = true; $0.pain = .init(today: [.knee], level: .lot) }).link?.action, .yesterdayEvening)
        XCTAssertEqual(NowCard.decide(facts(10) { $0.yesterdayOpen = true }).link?.action, .yesterdayEvening)
    }

    func testNothingLeadsIntoTrainingWhileHeld() {
        let starts: Set<NowCard.Action> = [.start, .startCoach, .continueWorkout, .easyMovement, .seeExercises, .seeCoachWorkout, .wantMore, .getReady, .trainAfterAll]
        let holds: [(inout DayFacts) -> Void] = [
            { $0.status = .paused }, { $0.pain = .init(today: [.head], level: .little) }, { $0.status = .sick }, { $0.illness = .yes },
            { $0.pain = .init(today: [.back], level: .lot) }, { $0.pain = .init(today: [.chest], level: .little) },
        ]
        for hold in holds {
            for (_, day) in samples {
                var held = day
                held.pain = .init()
                hold(&held)
                XCTAssertTrue(held.isHeld)
                let card = NowCard.decide(held)
                XCTAssertTrue(Set((card.buttons + [card.link].compactMap { $0 }).map(\.action)).isDisjoint(with: starts), "\(card)")
            }
        }
    }

    func testChestIsNeverOnlyALotOfPain() {
        let card = NowCard.decide(facts { $0.pain = .init(today: [.knee, .chest], level: .lot) })
        XCTAssertEqual(card.line, "Chest pain needs checking. Tell an adult now.")
        XCTAssertEqual(card.buttons.map(\.action), [.whenToGetHelp])
    }

    func testAHeadInTodaysReportPausesBeforeTheStatusIsSet() {
        XCTAssertEqual(NowCard.decide(facts(60) { $0.pain = .init(today: [.head], level: .some) }).state, .paused)
    }

    func testPainWinsTheLineAndTheReason() {
        let card = NowCard.decide(facts {
            $0.workout = .init(title: "Upper body", minutes: 20, reasons: [.twinShortSleep])
            $0.pain = .init(open: [.knee])
            $0.practice = .init()
        })
        XCTAssertEqual(card.line, "20 min. It leaves out what hurts.")
        XCTAssertEqual(facts { $0.pain = .init(open: [.back, .knee]) }.painLine, "Still hurts: Back, Knee")
        XCTAssertEqual(facts { $0.pain = .init(today: [.knee], level: .some) }.painLine, "Hurts: Knee")
        XCTAssertNil(facts { $0.pain = .init(today: [.head], level: .some) }.painLine)
        // A later workout that loads the sore spot says that it doesn't know about it yet; the others say nothing.
        let thursday = Date(timeIntervalSince1970: 1_797_465_600), friday = thursday.addingTimeInterval(86_400)
        func ahead(_ pain: DayFacts.Pain, _ days: Set<Date> = [thursday]) -> DayFacts { facts { $0.pain = pain; $0.sorelyPlanned = days } }
        XCTAssertNotNil(ahead(.init(today: [.knee], level: .some)).painAheadLine(on: thursday))
        XCTAssertNotNil(ahead(.init(open: [.knee])).painAheadLine(on: thursday))
        XCTAssertNil(ahead(.init(open: [.knee])).painAheadLine(on: friday))
        XCTAssertNil(ahead(.init(open: [.knee]), []).painAheadLine(on: thursday))
        XCTAssertNil(ahead(.init(easing: [.knee: 3])).painAheadLine(on: thursday))
        XCTAssertNil(ahead(.init(today: [.head, .knee], level: .some)).painAheadLine(on: thursday))
    }

    func testPracticeAndGameWithPainOrAfterIllnessKeepTheTitle() {
        for change in [{ (f: inout DayFacts) in f.pain = .init(open: [.knee]) }, { f in f.illnessReturnDay = 2 }] as [(inout DayFacts) -> Void] {
            let game = NowCard.decide(facts { $0.games = [.init(id: "a", start: 15 * 60)]; change(&$0) })
            XCTAssertTrue(game.title.hasPrefix("Game at"))
            XCTAssertTrue(game.line.hasPrefix("Tell your coach"))
            XCTAssertTrue(game.buttons.isEmpty)
            XCTAssertEqual(game.link?.action, .whenToGetHelp)
            let practice = NowCard.decide(facts { $0.practice = .init(start: 16 * 60); change(&$0) })
            XCTAssertTrue(practice.line.hasPrefix("Tell your coach"))
        }
    }

    func testTheReasonsComeInTheCanonsOrder() {
        func line(_ reasons: [PlanReason]) -> String? { NowCard.reasonLine(.init(title: "Legs", minutes: 30, reasons: reasons), words: soccer) }
        XCTAssertEqual(line([.weekSetsFull, .painReturn]), "Easy start for the sore spot.")
        XCTAssertEqual(line([.gameTomorrow, .twinShortSleep]), "Easier today, you slept less than usual.")
        XCTAssertEqual(line([.gameTomorrow]), "Light, you have a game tomorrow.")
        XCTAssertNil(line([.practiceToday, .offSeason]))
        XCTAssertEqual(NowCard.decide(facts { $0.workout = self.upper }).line, "30 min.")
    }

    func testFirstDayChangesWordsNeverTheOrder() {
        let start = facts { $0.isFirstDay = true; $0.checkedIn = false; $0.workout = .init(title: "Full body", minutes: 15, noEquipment: true) }
        XCTAssertEqual(NowCard.decide(start).title, "Your first workout")
        XCTAssertEqual(NowCard.decide(start).line, "Full body, 15 min. No equipment. It starts light.")
        // The day before a game: the warm-up keeps its name, the first workout is still ahead.
        var before = start
        before.workout = .init(title: "Quick warm-up for tomorrow", minutes: 17)
        before.workout?.isPrimer = true
        XCTAssertEqual(NowCard.decide(before).title, "Quick warm-up for tomorrow")
        XCTAssertEqual(NowCard.decide(before).line, "17 min. It starts light.")
        var hurt = start
        hurt.pain = .init(today: [.knee], level: .some)
        XCTAssertEqual(NowCard.decide(hurt).line, "15 min. It leaves out what hurts.")
        var late = start
        late.minute = 21 * 60 + 5
        late.nextWorkout = .init(date: Date(timeIntervalSince1970: 1_797_900_000), title: "Full body", minutes: 15, isTomorrow: true)
        XCTAssertEqual(NowCard.decide(late).title, "You're all set")
        XCTAssertEqual(NowCard.decide(late).line, "Your first workout is tomorrow: Full body, 15 min.")
        let done = facts(18 * 60) { $0.isFirstDay = true; $0.workoutDone = true; $0.firstWorkoutFinished = true; $0.tomorrow = .init(date: .now, title: "Practice") }
        XCTAssertEqual(NowCard.decide(done).title, "First workout done")
        XCTAssertEqual(NowCard.decide(done).line, "Tomorrow: Practice.")
    }

    func testAMorningCheckIn() {
        let usual = facts { $0.checkedIn = false; $0.usualDayKnown = true }
        XCTAssertEqual(NowCard.decide(usual).buttons.map(\.action), [.normalDay])
        XCTAssertEqual(NowCard.decide(usual).link?.action, .somethingDifferent)
        // Never one tap over pain that is still open.
        var open = usual
        open.pain = .init(open: [.knee])
        XCTAssertEqual(NowCard.decide(open).line, "First: how is the sore spot now?")
        XCTAssertEqual(NowCard.decide(facts { $0.checkInSkipped = true; $0.checkedIn = false; $0.workout = self.upper }).state, .workout)
        XCTAssertEqual(NowCard.decide(facts(17 * 60 + 30) { $0.checkedIn = false; $0.workout = self.upper }).state, .workout)
    }

    func testPracticeByTheClock() {
        let day = { (minute: Int, practice: DayFacts.Practice) in self.facts(minute) { $0.practice = practice; $0.workout = .init(title: "Upper body", minutes: 16) } }
        XCTAssertEqual(NowCard.decide(day(600, .init())).line, "16 min. Do it after practice.")
        XCTAssertEqual(NowCard.decide(day(600, .init(start: 960))).line, "Your 16-min workout comes after.")
        XCTAssertEqual(NowCard.decide(day(970, .init(start: 960))).title, "Practice")
        XCTAssertEqual(NowCard.decide(day(1060, .init(start: 960))).title, "How was practice?")
        XCTAssertEqual(NowCard.decide(day(1060, .init(start: 960, answered: true))).line, "16 min, now that practice is done.")
        // "Not yet": the workout stays, and nothing claims that practice is over.
        XCTAssertEqual(NowCard.decide(day(1060, .init(start: 960, putOff: true))).line, "16 min. Do it after practice.")
    }

    func testTwoGames() {
        let day = facts(13 * 60 + 30) { $0.games = [.init(id: "a", start: 10 * 60), .init(id: "b", start: 14 * 60)] }
        XCTAssertTrue(NowCard.decide(day).title.hasPrefix("Next game at"))
        // A meet fills the day until the evening.
        XCTAssertEqual(NowCard.decide(facts(16 * 60) { $0.games = [.init(id: "m", start: 9 * 60, allDay: true)] }).state, .gameSoon)
        XCTAssertEqual(NowCard.decide(facts(18 * 60) { $0.games = [.init(id: "m", start: 9 * 60, allDay: true)] }).state, .gameOver)
    }

    func testWithoutExercisesNoRestDayAndNoStart() {
        let card = NowCard.decide(facts { $0.exercisesLoaded = false })
        XCTAssertEqual(card.title, "Almost ready")
        XCTAssertEqual(card.buttons.map(\.action), [.loadExercises])
    }

    func testAfterNineAnOpenWorkoutLeavesWithoutAWord() {
        let card = NowCard.decide(facts(21 * 60) { $0.workout = self.upper; $0.eveningAnswered = true })
        XCTAssertEqual(card.state, .restDay)
        XCTAssertNil(card.link)
    }

    func testSundayAsksAlsoWhenNothingHappened() {
        XCTAssertEqual(NowCard.decide(facts(18 * 60)).state, .restDay)
        XCTAssertEqual(NowCard.decide(facts(18 * 60) { $0.isSunday = true }).title, "How was your week?")
    }

    func testTheBodyLineHasOnlyRealValues() {
        XCTAssertNil(facts().bodyLine)
        XCTAssertEqual(facts { $0.sleepHours = 7 + 40.0 / 60; $0.recovery = .low }.bodyLine, "Slept 7 h 40 min · Recovery: Low")
        XCTAssertEqual(facts { $0.sleepHours = 8; $0.recovery = .low; $0.checkedIn = false }.bodyLine, "Slept 8 h")
        XCTAssertNil(facts { $0.recovery = .good; $0.status = .sick }.bodyLine)
    }

    func testTheClockWaitsForTheFinger() {
        XCTAssertTrue(NowCardChange.mayShow(byClock: false, secondsSinceTouch: 0, voiceOverOnCard: true))
        XCTAssertFalse(NowCardChange.mayShow(byClock: true, secondsSinceTouch: 3, voiceOverOnCard: false))
        XCTAssertFalse(NowCardChange.mayShow(byClock: true, secondsSinceTouch: 60, voiceOverOnCard: true))
        XCTAssertTrue(NowCardChange.mayShow(byClock: true, secondsSinceTouch: nil, voiceOverOnCard: false))
    }

    func testPutOffIsForTodayOnly() {
        let defaults = UserDefaults(suiteName: "putoff.\(UUID().uuidString)")!
        let now = Date(timeIntervalSince1970: 1_797_900_000)
        PutOff.set(.checkIn, on: now, defaults)
        PutOff.set(.evening, on: now, defaults)
        XCTAssertTrue(PutOff.isSet(.checkIn, on: now, defaults))
        XCTAssertFalse(PutOff.isSet(.checkIn, on: now.addingTimeInterval(86_400), defaults))
        PutOff.set(.checkIn, false, on: now, defaults)
        XCTAssertFalse(PutOff.isSet(.checkIn, on: now, defaults))
        XCTAssertTrue(PutOff.isSet(.evening, on: now, defaults))
    }
}

final class RecoveryWordTests: XCTestCase {
    func testOneWordAndNeverGoodWhenYouFeelWorse() {
        XCTAssertEqual(DayFacts.RecoveryWord.of(percent: 67, checkInZ: nil), .good)
        XCTAssertEqual(DayFacts.RecoveryWord.of(percent: 66, checkInZ: 1), .ok)
        XCTAssertEqual(DayFacts.RecoveryWord.of(percent: 33, checkInZ: 1), .low)
        XCTAssertEqual(DayFacts.RecoveryWord.of(percent: 90, checkInZ: -0.3), .ok)
        XCTAssertEqual(DayFacts.RecoveryWord.of(percent: 20, checkInZ: -2), .low)
    }
}
