import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class ChangeTodayTests: XCTestCase {
    func testTheCanonsRowsInTheirOrder() {
        XCTAssertEqual(ChangeToday.rows(status: .normal).map(\.title),
                       ["Can't train today", "Less time today", "No gym today", "Practice or game is different", "I already trained", "I'm sick",
                        "Travel or holiday", "Something else", "Another day"])
    }

    /// B150: while training is paused nothing here can lift the pause.
    func testPausedHasNoRows() {
        XCTAssertTrue(ChangeToday.rows(status: .paused).isEmpty)
    }

    func testSickLeadsWithBackToNormalAndOffersNoTraining() {
        for rows in [ChangeToday.rows(status: .sick), ChangeToday.rows(status: .normal, ill: true)] {
            XCTAssertEqual(rows.first, .backToNormal)
            XCTAssertFalse(rows.contains(.lessTime) || rows.contains(.noGym) || rows.contains(.trained))
        }
    }

    func testCantTrainIsUndoneInTheSamePlace() {
        let rows = ChangeToday.rows(status: .normal, cantTrain: true)
        XCTAssertEqual(rows.first, .backToNormal)
        XCTAssertFalse(rows.contains(.cantTrain))
    }

    /// Pain that stops training: nothing that changes a workout is offered.
    func testHeldOffersNoOtherWorkout() {
        let rows = ChangeToday.rows(status: .normal, held: true)
        XCTAssertFalse(rows.contains(.lessTime) || rows.contains(.noGym))
        XCTAssertTrue(rows.contains(.sick))
        XCTAssertTrue(ChangeToday.rows(status: .normal, workoutPending: false).contains(.noGym), "practice days and tomorrow need it too")
    }

    /// The workout is done or under way: "How many minutes do you have?" could only be answered for nothing.
    func testAfterTheWorkoutNothingAsksAboutIt() {
        let rows = ChangeToday.rows(status: .normal, over: true)
        XCTAssertFalse(rows.contains(.lessTime) || rows.contains(.noGym))
        XCTAssertTrue(rows.contains(.practiceOrGame) && rows.contains(.trained) && rows.contains(.sick) && rows.contains(.anotherDay))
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
