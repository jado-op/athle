import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class AdaptationTests: XCTestCase {
    func testRegularIsFromFourteenOn() {
        XCTAssertFalse(Adaptation.regular(experience: .experienced, answered: true, age: 13, finishedWorkouts: 50))
        XCTAssertTrue(Adaptation.regular(experience: .experienced, answered: true, age: 14, finishedWorkouts: 0))
        XCTAssertFalse(Adaptation.regular(experience: .intermediate, answered: true, age: 17, finishedWorkouts: 50))
        // Never asked: ten workouts, for the help only.
        XCTAssertTrue(Adaptation.regular(experience: .intermediate, answered: false, age: 17, finishedWorkouts: 10))
        XCTAssertFalse(Adaptation.regular(experience: .intermediate, answered: false, age: 17, finishedWorkouts: 9))
    }

    func testUnknownIsNeverNew() {
        XCTAssertTrue(Adaptation(finishedWorkouts: 0).newToWorkouts)
        XCTAssertFalse(Adaptation(finishedWorkouts: 0, known: false).newToWorkouts)
        XCTAssertFalse(Adaptation(finishedWorkouts: 3).newToWorkouts)
        XCTAssertFalse(Adaptation(finishedWorkouts: 0, trainsRegularly: true).newToWorkouts)
    }

    func testThePainLabelIsLongForEveryonesFirstWorkouts() {
        XCTAssertEqual(Adaptation(finishedWorkouts: 0, trainsRegularly: true).painLabel, "Something hurts? Stop and tap here.")
        XCTAssertEqual(Adaptation(finishedWorkouts: 3).painLabel, "Something hurts?")
    }
}
