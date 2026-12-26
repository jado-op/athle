import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Home's list, its messages and the line after an answer (#40).
final class HomeListTests: XCTestCase {
    private let soccer = SportLanguage(event: "game", verb: "play", past: "played", result: .score, team: true)
    private let upper = DayFacts.Workout(title: "Upper body", minutes: 30)

    private func facts(_ minute: Int = 10 * 60, _ change: (inout DayFacts) -> Void = { _ in }) -> DayFacts {
        var f = DayFacts(minute: minute)
        f.words = soccer
        f.checkedIn = true
        change(&f)
        return f
    }

    private func list(_ f: DayFacts, _ change: (inout HomeExtras) -> Void = { $0.daysHere = 30 }) -> HomeList {
        var extras = HomeExtras()
        change(&extras)
        return HomeList.make(f, card: NowCard.decide(f), extras: extras)
    }

    func testANormalDayHasCheckInPracticeAndTheEvening() {
        let made = list(facts { $0.practice = .init(); $0.workout = self.upper })
        XCTAssertEqual(made.rows(open: false).map(\.kind), [.checkIn, .practice, .evening])
        XCTAssertEqual(made.rows(open: false).map(\.value), ["Change", "Add time", "Tonight"])
        XCTAssertTrue(made.day[0].done)
        XCTAssertFalse(made.day[1].done)
    }

    func testTheCardIsNotRepeated() {
        XCTAssertFalse(list(facts { $0.checkedIn = false }).rows(open: true).contains { $0.kind == .checkIn })
        XCTAssertFalse(list(facts { $0.workout = self.upper }).rows(open: true).contains { $0.kind == .workout })
        let ahead = facts { $0.practice = .init(start: 16 * 60); $0.checkedIn = true }
        XCTAssertEqual(NowCard.decide(ahead).state, .practiceAhead)
        XCTAssertFalse(list(ahead).rows(open: true).contains { $0.kind == .practice })
        XCTAssertNil(list(facts(18 * 60) { $0.somethingHappened = true }).evening)
    }

    /// Skipped questions don't vanish.
    func testASkippedCheckInAndEveningStayReachable() {
        let skipped = list(facts(18 * 60) { $0.checkedIn = false; $0.checkInSkipped = true; $0.eveningSkipped = true; $0.somethingHappened = true })
        XCTAssertEqual(skipped.day.first?.kind, .checkIn)
        XCTAssertEqual(skipped.evening?.value, "Open")
    }

    func testNothingWhileSickPausedOrAtNight() {
        XCTAssertTrue(list(facts { $0.status = .sick }).isEmpty)
        XCTAssertTrue(list(facts { $0.status = .paused }).isEmpty)
        XCTAssertTrue(list(facts { $0.pain = .init(today: [.head]) }).isEmpty)
        // 1:00: a check-in now would count for the new day (B064).
        XCTAssertTrue(list(facts(60) { $0.checkedIn = false }).isEmpty)
    }

    /// Known pain at its strongest: no row leads into training.
    func testNoTrainingRowWhileHeld() {
        let held = list(facts { $0.pain = .init(today: [.knee], level: .lot); $0.workout = self.upper; $0.easyMinutes = 9
            $0.coach = .init(id: "c", title: "Speed", team: "Eagles", exercises: 5, minutes: 15) }) {
            $0.daysHere = 30
            $0.skills = [.init(id: "s", title: "Passing drills", minutes: 10)]
        }
        for row in held.rows(open: true) {
            switch row.kind {
            case .workout, .coach, .skill, .easyMovement: XCTFail("\(row.kind) while held")
            default: break
            }
        }
    }

    func testCoachDayMakesOursOptional() {
        let made = list(facts { $0.workout = self.upper; $0.coach = .init(id: "c", title: "Speed", team: "Eagles", exercises: 5, minutes: 15) })
        XCTAssertEqual(made.day.first { $0.kind == .workout }?.value, "Optional today")
        XCTAssertFalse(made.day.contains { $0.kind == .coach }, "the card is the coach's workout")
    }

    func testPracticeIsOnlyTickedByAnAnswer() {
        let over = facts(18 * 60) { $0.practice = .init(start: 15 * 60, putOff: true); $0.workout = self.upper }
        XCTAssertEqual(list(over).day.first { $0.kind == .practice }?.value, "How was it?")
        let answered = facts(18 * 60) { $0.practice = .init(start: 15 * 60, answered: true) }
        let row = list(answered) { $0.practiceWord = "Hard" }.day.first { $0.kind == .practice }
        XCTAssertEqual(row?.done, true)
        XCTAssertEqual(row?.value, "Hard")
    }

    func testTwoGamesStandInTheirOrder() {
        let made = list(facts(9 * 60) { $0.games = [.init(id: "late", start: 16 * 60), .init(id: "early", start: 13 * 60)] })
        XCTAssertEqual(made.day.map(\.kind).filter { $0 != .checkIn }, [.game("early"), .game("late")])
    }

    func testOptionalRowsAreFewAndALessonNeverLeads() {
        func fill(_ extras: inout HomeExtras, days: Int) {
            extras.daysHere = days
            extras.practiceDaysUnknown = true
            extras.questionsOpen = 3
            extras.skills = [.init(id: "s", title: "Passing drills", minutes: 10)]
            extras.lesson = .init(id: "l", title: "Sleep", minutes: 2)
        }
        let week1 = list(facts { $0.easyMinutes = 9; $0.workout = self.upper }) { fill(&$0, days: 3) }
        XCTAssertEqual(week1.shown, 1)
        XCTAssertEqual(week1.hidden, 4)
        XCTAssertEqual(week1.optional.first?.kind, .practiceDays)
        let later = list(facts { $0.workout = self.upper }) { fill(&$0, days: 30) }
        XCTAssertEqual(later.shown, 2)
        XCTAssertEqual(later.optional.last?.kind, .lesson("l"))
        // Day 2 asks nothing about the athlete yet, a game day never.
        XCTAssertFalse(list(facts()) { fill(&$0, days: 1) }.optional.contains { $0.kind == .questions })
        XCTAssertFalse(list(facts { $0.games = [.init(id: "a", start: 900)] }) { fill(&$0, days: 5) }.optional.contains { $0.kind == .questions })
    }

    func testTheFirstDayIsQuiet() {
        let first = list(facts { $0.isFirstDay = true; $0.checkedIn = false; $0.workout = self.upper; $0.easyMinutes = 9 }) {
            $0.lesson = .init(id: "l", title: "Sleep", minutes: 2)
        }
        XCTAssertTrue(first.isEmpty)
        let done = list(facts { $0.isFirstDay = true; $0.checkedIn = false; $0.workoutDone = true; $0.firstWorkoutFinished = true }) {
            $0.finished = [.init(id: "x", title: "Full body", minutes: 14)]
        }
        XCTAssertEqual(done.rows(open: false).map(\.kind), [.finished("x")])
        XCTAssertEqual(done.day.first?.value, "14 min")
    }

    func testOneMessageAndHealthAlways() {
        let all = HomeMessage.arrange(Set(HomeMessage.allCases), offeredToday: nil)
        XCTAssertEqual(all.now, [.watchWorkout, .lowEnergy, .coachNote])
        XCTAssertEqual(Array(all.more.prefix(2)), [.parentAnswer, .planChanged])
        XCTAssertEqual(all.more.filter(\.isOffer), [.reminder], "one offer a day")
        XCTAssertEqual(HomeMessage.arrange([.watch, .widget], offeredToday: .reminder).now, [], "today's offer was another one")
        XCTAssertEqual(HomeMessage.arrange([.watch, .reminder], offeredToday: .watch).now, [.watch], "the one shown stays")
        XCTAssertEqual(HomeMessage.arrange([], offeredToday: nil).now, [])
    }

    func testTheOfferIsRememberedForTheDayOnly() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "HomeListTests"))
        defaults.removePersistentDomain(forName: "HomeListTests")
        let day = Date(timeIntervalSince1970: 1_766_000_000)
        HomeMessage.noteOffer(.weekReview, on: day, defaults)
        XCTAssertNil(HomeMessage.offered(on: day, defaults), "only offers count")
        HomeMessage.noteOffer(.watch, on: day, defaults)
        XCTAssertEqual(HomeMessage.offered(on: day, defaults), .watch)
        XCTAssertNil(HomeMessage.offered(on: day.addingTimeInterval(86_400), defaults))
    }

    func testTwoDaysWithoutATapEndAnOffer() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "HomeListTests"))
        defaults.removePersistentDomain(forName: "HomeListTests")
        let day = Date(timeIntervalSince1970: 1_766_000_000)
        for back in [2, 2, 1] { HomeMessage.noteOffer(.season, on: day.addingTimeInterval(Double(-back) * 86_400), defaults) }
        XCTAssertTrue(HomeMessage.isOver(.season, on: day, defaults))
        XCTAssertFalse(HomeMessage.isOver(.season, on: day.addingTimeInterval(-86_400), defaults), "the second day still shows it")
        XCTAssertFalse(HomeMessage.isOver(.account, on: day, defaults))
        HomeMessage.answer(.parentAnswer, defaults)
        XCTAssertTrue(HomeMessage.isOver(.parentAnswer, on: day, defaults))
    }

    func testTheNoteAfterAnAnswer() {
        let before = facts { $0.checkedIn = false; $0.workout = self.upper }
        XCTAssertEqual(HomeNote.line(before: before, after: facts { $0.workout = self.upper }), "30 min. Your plan fits as it is.")
        let shorter = DayFacts.Workout(title: "Upper body", minutes: 20, reasons: [.soreLegs])
        XCTAssertEqual(HomeNote.line(before: before, after: facts { $0.workout = shorter }), "Changed: 20 min now. Your legs are tired, so they rest.")
        let legs = DayFacts.Workout(title: "Legs", minutes: 30)
        XCTAssertEqual(HomeNote.line(before: facts { $0.workout = legs }, after: facts { $0.workout = self.upper }), "Changed: Legs → Upper body")
        XCTAssertNil(HomeNote.line(before: facts { $0.workout = self.upper }, after: facts { $0.workout = self.upper }))
        XCTAssertNil(HomeNote.line(before: before, after: facts { $0.workout = shorter; $0.pain = .init(today: [.chest]) }), "pain has its own card")
        XCTAssertNil(HomeNote.line(before: before, after: facts()), "a day without a workout promises no minutes")
    }
}
