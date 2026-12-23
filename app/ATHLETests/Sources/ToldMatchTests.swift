import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Telling about a workout the watch already saved never makes a second one by itself (B209).
final class ToldMatchTests: XCTestCase {
    private let gym = ToldMatch.Candidate(id: "gym", activity: "Strength training", minutes: 58, regions: [.lower], cardio: false)
    private let run = ToldMatch.Candidate(id: "run", activity: "Run", minutes: 30, regions: [], cardio: true)

    func testTheSameWorkoutToldAgainStaysOne() {
        XCTAssertEqual(ToldMatch.decide([gym], regions: [.lower], cardio: false, minutes: 60), .same("gym"))
        XCTAssertEqual(ToldMatch.decide([gym], regions: [.lower, .core], cardio: false, minutes: nil), .same("gym"))
        XCTAssertEqual(ToldMatch.decide([run], regions: [], cardio: true, minutes: 30), .same("run"))
        XCTAssertEqual(ToldMatch.decide([gym], regions: [], cardio: false, minutes: nil), .same("gym"), "\"I worked out\" means the day's one workout")
    }

    func testAClearlyDifferentOneIsAsked() {
        XCTAssertEqual(ToldMatch.decide([run], regions: [.upper], cardio: false, minutes: 45), .ask(["run"]))
        XCTAssertEqual(ToldMatch.decide([gym], regions: [.upper], cardio: false, minutes: 60), .ask(["gym"]))
        XCTAssertEqual(ToldMatch.decide([gym], regions: [.lower], cardio: false, minutes: 15), .ask(["gym"]), "a quarter of the length")
        XCTAssertEqual(ToldMatch.decide([gym, run], regions: [.lower], cardio: false, minutes: 60), .ask(["gym", "run"]))
    }

    func testNothingFromTheWatchIsANewOne() {
        XCTAssertEqual(ToldMatch.decide([], regions: [.lower], cardio: false, minutes: 60), .new)
    }
}
