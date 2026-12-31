import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Tell ATHLE waits a few seconds for the phone's language model, never longer.
final class TimeLimitTests: XCTestCase {
    /// Work that doesn't stop when it is asked to.
    @Sendable private static func stubborn(_ seconds: Double) async -> String? {
        await withCheckedContinuation { done in
            DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { done.resume(returning: "late") }
        }
    }

    func testTheLimitHoldsWhenTheWorkDoesNotStop() async {
        let clock = ContinuousClock()
        let start = clock.now
        let answer = await TimeLimit.run(.milliseconds(200)) { await Self.stubborn(6) }
        XCTAssertNil(answer)
        XCTAssertLessThan(clock.now - start, .seconds(4))
    }

    func testAQuickAnswerIsUsedAtOnce() async {
        let clock = ContinuousClock()
        let start = clock.now
        let answer = await TimeLimit.run(.seconds(20)) { "read" }
        XCTAssertEqual(answer, "read")
        XCTAssertLessThan(clock.now - start, .seconds(10))
    }

    func testNoAnswerIsNoAnswer() async {
        let answer: String? = await TimeLimit.run(.seconds(20)) { nil }
        XCTAssertNil(answer)
    }
}
