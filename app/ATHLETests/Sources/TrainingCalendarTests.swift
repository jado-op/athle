import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The calendar shows the past as it happened and the future as planned.
final class TrainingCalendarTests: XCTestCase {
    func testThePastNeverShowsAPlan() {
        var facts = TrainingCalendar.Facts(when: .past)
        facts.plannedWorkout = ("Lower body", 45)
        facts.practiceScheduled = "4:00–6:00 pm"
        let items = TrainingCalendar.items(facts)
        XCTAssertFalse(items.contains { $0.state == .planned })
        XCTAssertEqual(items.map(\.kind), [.practice])
        XCTAssertEqual(items.first?.state, .fromSchedule)
    }

    func testTodayShowsThePlanUntilAWorkoutIsDone() {
        var facts = TrainingCalendar.Facts(when: .today)
        facts.plannedWorkout = ("Upper body", 30)
        XCTAssertEqual(TrainingCalendar.items(facts).first?.state, .planned)
        facts.workoutsDone = [("Upper body", "32 min", false)]
        let items = TrainingCalendar.items(facts)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.state, .done)
    }

    func testAGameComesFirstAndADayOffHidesThePlan() {
        var facts = TrainingCalendar.Facts(when: .future)
        facts.plannedWorkout = ("Full body", 60)
        facts.off = "Can't train"
        XCTAssertEqual(TrainingCalendar.items(facts).map(\.kind), [.off])
        var game = TrainingCalendar.Facts(when: .future)
        game.practiceScheduled = ""
        game.games = [("Match", "3:00 pm")]
        let items = TrainingCalendar.items(game)
        XCTAssertEqual(items.map(\.kind), [.game, .practice])
        XCTAssertEqual(TrainingCalendar.line(items), "Match · 3:00 pm + Practice")
    }

    func testMarksAreOnePerKindAndAtMostThree() {
        var facts = TrainingCalendar.Facts(when: .past)
        facts.workoutsDone = [("Gym", nil, false), ("Gym 2", nil, false), ("Stretch", nil, true)]
        facts.practiceLogged = ""
        facts.games = [("Game", nil)]
        let marks = TrainingCalendar.marks(TrainingCalendar.items(facts))
        XCTAssertEqual(marks.map(\.kind), [.game, .workout, .practice])
    }

    /// B102, N055: a game with a result (or an evening answer) is done today already, and its row carries both.
    func testAPlayedGameIsDoneAndShowsItsResult() {
        var facts = TrainingCalendar.Facts(when: .today)
        facts.games = [("Match", "Home"), ("Match", "Away")]
        facts.gameInfo = [.init(id: "a", played: true, result: "Won 3–1"), .init(id: "b")]
        let items = TrainingCalendar.items(facts)
        XCTAssertEqual(items.map(\.state), [.done, .planned])
        XCTAssertEqual(items[0].detail, "Home · Won 3–1")
        XCTAssertNil(items[0].resultMissing)
        XCTAssertNil(items[1].resultMissing, "nothing to add before it was played")
        facts.gameInfo[1].played = true
        XCTAssertEqual(TrainingCalendar.items(facts)[1].resultMissing, true)
    }

    /// A plan record saved by an older version has no game id: it must still decode.
    func testAnItemFromAnOlderVersionDecodes() throws {
        let old = Data(#"{"kind":"game","state":"planned","title":"Match","detail":"4:00 PM · home"}"#.utf8)
        let item = try JSONDecoder().decode(TrainingCalendar.Item.self, from: old)
        XCTAssertNil(item.gameID)
        XCTAssertEqual(item.title, "Match")
    }

    /// A skier trains; "Team practice" is said by nobody there.
    func testPracticeIsCalledWhatTheSportCallsIt() {
        var facts = TrainingCalendar.Facts(when: .future)
        facts.practiceScheduled = "16:00"
        XCTAssertEqual(TrainingCalendar.items(facts).map(\.title), ["Team practice"])
        facts.practiceTitle = SportLanguage.of("skiing").practiceDay
        XCTAssertEqual(TrainingCalendar.items(facts).map(\.title), ["Training"])
        XCTAssertEqual(TrainingCalendar.line(TrainingCalendar.items(facts)), "Training 16:00")
        XCTAssertEqual(SportLanguage.of("skiing").afterPractice, "After training")
        XCTAssertEqual(SportLanguage.of("soccer").afterPractice, "After practice")
        XCTAssertEqual(SportLanguage.of("marching-band-athletics").practiceDay, "Rehearsal")
    }
}
