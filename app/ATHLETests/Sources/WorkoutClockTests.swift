import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Hours between two sets, or after the last one, aren't training (B080).
final class WorkoutClockTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    private func at(_ minutes: Double) -> Date { start.addingTimeInterval(minutes * 60) }
    private func log(_ clock: WorkoutClock?, at minutes: Double, seconds: Int? = nil, distanceM: Double? = nil) -> WorkoutClock {
        .logging(clock, sessionID: "a", start: start, at: at(minutes), seconds: seconds, distanceM: distanceM)
    }

    func testANormalWorkoutLosesNothing() {
        var clock = log(nil, at: 12)
        for minute in stride(from: 15.0, through: 60, by: 5) { clock = log(clock, at: minute) }
        XCTAssertEqual(clock.idle(at: at(65)), 0)
    }

    func testANightInTheBackgroundIsNoTraining() {
        let evening = log(log(nil, at: 5), at: 30)
        // Finished the next morning: 30 minutes and the last rest stay.
        XCTAssertEqual((at(12 * 60).timeIntervalSince(start) - evening.idle(at: at(12 * 60))) / 60, 35, accuracy: 0.01)
        // Carried on instead: the night is out, the new sets count.
        let morning = log(log(evening, at: 12 * 60), at: 12 * 60 + 10)
        XCTAssertEqual((at(12 * 60 + 12).timeIntervalSince(start) - morning.idle(at: at(12 * 60 + 12))) / 60, 47, accuracy: 0.01)
    }

    func testALongRunIsNoBreak() {
        XCTAssertEqual(log(nil, at: 47, seconds: 45 * 60).idleSeconds, 0)
        XCTAssertEqual(log(nil, at: 47, distanceM: 8000).idleSeconds, 0)
        XCTAssertGreaterThan(log(nil, at: 47, distanceM: 20).idleSeconds, 0)
    }

    func testAnotherWorkoutsClockIsNotUsedAndTheClosedAppIsNotTakenOffTwice() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "WorkoutClockTests"))
        suite.removePersistentDomain(forName: "WorkoutClockTests")
        XCTAssertEqual(WorkoutClockStore.away(sessionID: "a", closed: 90, now: at(500), suite), 90, "no set yet: only what was closed")
        WorkoutClockStore.save(log(nil, at: 10), suite)
        XCTAssertNil(WorkoutClockStore.load(sessionID: "b", suite))
        let closed = 3.0 * 3600
        XCTAssertEqual(WorkoutClockStore.away(sessionID: "a", closed: closed, now: at(10 + 185), suite), closed)
        XCTAssertEqual(WorkoutClock.logging(WorkoutClock(sessionID: "b", lastSet: at(-600), idleSeconds: 999), sessionID: "a", start: start,
                                            at: at(5), seconds: nil, distanceM: nil).idleSeconds, 0)
    }
}
