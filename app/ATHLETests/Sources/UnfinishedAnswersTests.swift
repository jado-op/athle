import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class UnfinishedAnswersTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_798_800_000)
    private var kept: UnfinishedAnswers<Int, [String], String> {
        UnfinishedAnswers(athleteID: "a", day: "2027-01-01", page: 3, answers: ["no pain", "energy good"], basis: "knee", at: start)
    }

    func testGoesOnAtTheSamePage() {
        let found = kept.resume(athleteID: "a", day: "2027-01-01", basis: "knee", within: 3600, now: start.addingTimeInterval(600))
        XCTAssertEqual(found?.page, 3)
        XCTAssertEqual(found?.answers, ["no pain", "energy good"])
    }

    func testStartsOverWhenTheAnswersMayNoLongerBeTrue() {
        let soon = start.addingTimeInterval(600)
        XCTAssertNil(kept.resume(athleteID: "b", day: "2027-01-01", basis: "knee", within: 3600, now: soon), "another athlete")
        XCTAssertNil(kept.resume(athleteID: "a", day: "2027-01-02", basis: "knee", within: 3600, now: soon), "another day")
        XCTAssertNil(kept.resume(athleteID: "a", day: "2027-01-01", basis: "knee, back", within: 3600, now: soon), "pain said elsewhere since")
        XCTAssertNil(kept.resume(athleteID: "a", day: "2027-01-01", basis: "knee", within: 3600, now: start.addingTimeInterval(3601)), "too long ago")
        XCTAssertNil(kept.resume(athleteID: "a", day: "2027-01-01", basis: "knee", within: 3600, now: start.addingTimeInterval(-60)), "the clock was set back")
    }
}
