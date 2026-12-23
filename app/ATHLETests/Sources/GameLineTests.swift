import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class GameLineTests: XCTestCase {
    func testHomeAwayWord() {
        XCTAssertEqual(GameLine.title(word: "Game", isHome: true, notes: nil), "Game · Home")
        XCTAssertEqual(GameLine.title(word: "Game", isHome: false, notes: "vs Tigers"), "Game · Away · vs Tigers")
    }

    func testNoDoubleAway() {
        XCTAssertEqual(GameLine.title(word: "Game", isHome: false, notes: "Away at Westfield"), "Game · Away at Westfield")
        XCTAssertEqual(GameLine.title(word: "Game", isHome: false, notes: "Away at Westfield", withNote: false), "Game")
    }

    func testRecordWordsLeaveOutZeros() {
        XCTAssertEqual(GameLine.record(wins: 2, draws: 0, losses: 1), "2 wins · 1 loss")
        XCTAssertEqual(GameLine.record(wins: 1, draws: 1, losses: 0), "1 win · 1 draw")
        XCTAssertNil(GameLine.record(wins: 0, draws: 0, losses: 0))
    }

    func testTips() {
        XCTAssertEqual(GameLine.tips(1), "1 tip")
        XCTAssertEqual(GameLine.tips(3), "3 tips")
    }

    func testMergeMovesAnswers() {
        let defaults = UserDefaults(suiteName: "gameline-merge")!
        defaults.removePersistentDomain(forName: "gameline-merge")
        CompetitionStore.save(CompetitionResult(id: "old", outcome: .win, placement: nil, score: "2–1", rating: 4, wentWell: [], toImprove: [], note: nil), defaults)
        CompetitionStore.save(CompetitionOutlook(id: "old", chance: 70), defaults)
        CompetitionMerge.moveAnswers(from: "old", to: "cal-x", defaults)
        XCTAssertEqual(CompetitionStore.results(defaults)["cal-x"]?.score, "2–1")
        XCTAssertNil(CompetitionStore.results(defaults)["old"])
        XCTAssertEqual(CompetitionStore.outlooks(defaults)["cal-x"]?.chance, 70)
    }

    func testAskResultOnlyRecentUnresulted() {
        let cal = Calendar.current, now = Date()
        let d: (Int) -> Date = { cal.date(byAdding: .day, value: -$0, to: now)! }
        XCTAssertEqual(GameLine.askResult(pastGames: [("a", d(2)), ("b", d(5))], results: ["b"], now: now), "a")
        XCTAssertNil(GameLine.askResult(pastGames: [("a", d(2))], results: ["a"], now: now))
        XCTAssertNil(GameLine.askResult(pastGames: [("a", d(9))], results: [], now: now))
    }

    private func plan(_ titles: [String], from start: Date, minutes: Int? = nil) -> PlanRecord {
        PlanRecord(builtAt: start, days: titles.enumerated().map { offset, title in
            PlannedDay(date: Calendar.current.date(byAdding: .day, value: offset, to: Calendar.current.startOfDay(for: start))!,
                       items: [TrainingCalendar.Item(kind: .workout, state: .planned, title: title)], minutes: minutes)
        })
    }

    func testMovedTellsOnlyRealChangesOnOtherDays() {
        let now = Date(), cal = Calendar.current
        let old = plan(["Legs", "Legs", "Core", "Upper body", "Core"], from: now)
        let new = plan(["Core", "Upper body", "Core", "Match", "Legs"], from: now)
        let moved = GameLine.moved(from: old, to: new, except: cal.date(byAdding: .day, value: 3, to: now)!, now: now)
        XCTAssertEqual(moved.count, 2, "not today, not the game's own day, not an unchanged day")
        XCTAssertTrue(moved[0].hasSuffix(": Legs → Upper body"))
        XCTAssertTrue(GameLine.moved(from: old, to: old, except: now, now: now).isEmpty)
        XCTAssertTrue(GameLine.moved(from: nil, to: new, except: now, now: now).isEmpty)
    }

    func testDayBeforeNamesThatDay() {
        let now = Date(), cal = Calendar.current
        let record = plan(["Legs", "Core", "Upper body", "Match"], from: now, minutes: 25)
        XCTAssertTrue(GameLine.dayBefore(cal.date(byAdding: .day, value: 3, to: now)!, in: record, now: now)?.hasSuffix(": Upper body · 25 min") ?? false)
        XCTAssertNil(GameLine.dayBefore(now, in: record, now: now), "yesterday is no plan")
        XCTAssertNil(GameLine.dayBefore(now, in: nil, now: now))
    }

    func testChanceChoicesKeepTheirWord() {
        for choice in ChanceChoice.allCases { XCTAssertEqual(ChanceChoice.from(chance: choice.rawValue), choice) }
        XCTAssertEqual(ChanceChoice.from(chance: 50), .even)
        XCTAssertEqual(ChanceChoice.from(chance: 100), .favourite)
    }
}
