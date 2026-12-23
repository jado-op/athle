import XCTest
#if canImport(ATHLE)
@testable import ATHLE
#else
@testable import Engine
#endif

final class DetailLevelTests: XCTestCase {
    private func store() -> UserDefaults { UserDefaults(suiteName: "detail.\(UUID().uuidString)")! }

    func testShortUntilSomethingIsKnown() {
        let d = store()
        XCTAssertEqual(DetailLevel.current(d), .short)
        d.set("something newer", forKey: DetailLevel.key)
        XCTAssertEqual(DetailLevel.current(d), .short)
    }

    func testTheStartValueFollowsUseAndIsDecidedOnce() {
        XCTAssertEqual(DetailLevel.suggested(mornings: 13, finishedWorkouts: 9), .short)
        XCTAssertEqual(DetailLevel.suggested(mornings: 14, finishedWorkouts: 0), .full)
        XCTAssertEqual(DetailLevel.suggested(mornings: 0, finishedWorkouts: 10), .full)
        let d = store()
        // Unknown is not new: nothing is written before the backup was read.
        DetailLevel.settle(mornings: 0, finishedWorkouts: 0, known: false, d)
        XCTAssertNil(d.string(forKey: DetailLevel.key))
        XCTAssertEqual(DetailLevel.settle(mornings: 20, finishedWorkouts: 0, known: true, d), .full)
        DetailLevel.set(.short, d)
        XCTAssertEqual(DetailLevel.settle(mornings: 200, finishedWorkouts: 90, known: true, d), .short)
    }
}
