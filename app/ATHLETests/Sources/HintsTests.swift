import XCTest
#if canImport(ATHLE)
@testable import ATHLE
#else
@testable import Engine
#endif

final class HintsTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_797_900_000)
    private func store(settled: Bool = true) -> UserDefaults {
        let d = UserDefaults(suiteName: "hints.\(UUID().uuidString)")!
        if settled { Hints.settle(hasHistory: false, known: true, d) }
        return d
    }

    func testUnknownIsNotNew() {
        let d = store(settled: false)
        XCTAssertFalse(Hints.mayShow(.firstReps, regular: false, on: now, d))
        Hints.settle(hasHistory: false, known: false, d)
        XCTAssertFalse(Hints.mayShow(.firstReps, regular: false, on: now, d))
        Hints.settle(hasHistory: false, known: true, d)
        XCTAssertTrue(Hints.mayShow(.firstReps, regular: false, on: now, d))
    }

    func testWhoeverTrainedBeforeStartsWithAllDone() {
        let d = store(settled: false)
        Hints.settle(hasHistory: true, known: true, d)
        for hint in Hint.allCases { XCTAssertFalse(Hints.mayShow(hint, regular: false, on: now, d)) }
        Hints.reset(d)
        for hint in Hint.allCases where hint.inWorkout { XCTAssertTrue(Hints.mayShow(hint, regular: false, on: now, d)) }
    }

    func testEndsAfterThreeShowingsOrWhenDone() {
        let d = store()
        for _ in 0..<3 { XCTAssertTrue(Hints.mayShow(.firstHold, regular: false, on: now, d)); Hints.shown(.firstHold, on: now, d) }
        XCTAssertFalse(Hints.mayShow(.firstHold, regular: false, on: now, d))
        Hints.done(.firstRest, d)
        XCTAssertFalse(Hints.mayShow(.firstRest, regular: false, on: now, d))
    }

    func testOneAtATimeAndOneNewOneADayOutsideAWorkout() {
        let d = store()
        XCTAssertFalse(Hints.mayShow(.firstRest, regular: false, showing: .firstReps, on: now, d))
        Hints.shown(.readings, on: now, d)
        XCTAssertTrue(Hints.mayShow(.readings, regular: false, on: now, d))
        XCTAssertFalse(Hints.mayShow(.tellFaster, regular: false, on: now, d))
        XCTAssertTrue(Hints.mayShow(.tellFaster, regular: false, on: now.addingTimeInterval(86_400), d))
        XCTAssertTrue(Hints.mayShow(.swapEquipment, regular: false, on: now, d))
    }

    func testRegularAthletesSkipTheSetLines() {
        let d = store()
        XCTAssertFalse(Hints.mayShow(.firstWeight, regular: true, on: now, d))
        XCTAssertTrue(Hints.mayShow(.swapEquipment, regular: true, on: now, d))
    }
}
