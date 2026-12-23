import XCTest
#if canImport(ATHLE)
@testable import ATHLE
#else
@testable import Engine
#endif

final class ChangeTodayTests: XCTestCase {
    func testTheCanonsRowsInTheirOrder() {
        XCTAssertEqual(ChangeToday.rows(status: .normal).map(\.title),
                       ["Can't train today", "Less time today", "Practice or game is different", "I already trained", "I'm sick",
                        "Travel or holiday", "Something else", "Another day"])
    }

    /// B150: while training is paused nothing here can lift the pause.
    func testPausedHasNoRows() {
        XCTAssertTrue(ChangeToday.rows(status: .paused).isEmpty)
    }

    func testSickLeadsWithBackToNormalAndOffersNoTraining() {
        for rows in [ChangeToday.rows(status: .sick), ChangeToday.rows(status: .normal, ill: true)] {
            XCTAssertEqual(rows.first, .backToNormal)
            XCTAssertFalse(rows.contains(.lessTime) || rows.contains(.trained))
        }
    }

    func testCantTrainIsUndoneInTheSamePlace() {
        let rows = ChangeToday.rows(status: .normal, cantTrain: true)
        XCTAssertEqual(rows.first, .backToNormal)
        XCTAssertFalse(rows.contains(.cantTrain))
    }

    func testTwentyMinutesWaitForTheSimulation() {
        XCTAssertEqual(ChangeToday.lengths, ChangeToday.twentyMinutesReady ? [20, 30] : [30])
    }

    func testWhereTheWorkoutWent() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = Date(timeIntervalSince1970: 1_797_900_000)
        let day = { calendar.date(byAdding: .day, value: $0, to: today)! }
        let moved = ChangeToday.moved(before: [day(0), day(1)], after: [(day(1), "Legs"), (day(3), "Upper body")], today: today, calendar: calendar)
        XCTAssertEqual(moved?.title, "Upper body")
        XCTAssertNil(ChangeToday.moved(before: [day(0), day(1)], after: [(day(1), "Legs")], today: today, calendar: calendar))
    }
}
