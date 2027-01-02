// Bug 27, issue #44. FAILS at 376c191c: '9h 0m' instead of the app's one way to write a length of time.
// Once fixed: move to app/ATHLETests/Sources/SleepLabelTests.swift and add SleepLabelTests to the test list in tools/engine-harness.sh.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class SleepLabelTests: XCTestCase {
    func testSleepIsWrittenLikeEveryOtherLengthOfTime() {
        for hours in [9, 7.5, 0.75] { XCTAssertEqual(SleepMath.label(hours), TimeText.duration(hours: hours)) }
        XCTAssertFalse(SleepMath.label(9).contains("0m"))
    }
}
