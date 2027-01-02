// Bug 29, issue #44. FAILS at 376c191c: the ending of the heart note stays English.
// Once fixed: move to app/ATHLETests/Sources/HeartNoteLanguageTests.swift and add HeartNoteLanguageTests to the test list in tools/engine-harness.sh. Covers part 1 of 3; parts 2 and 3 are SwiftUI.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class HeartNoteLanguageTests: XCTestCase {
    /// Every text is swapped for a marked one; what has no mark was never looked up.
    func testTheWholeNoteIsTranslated() {
        AppLanguage.$probe.withValue({ "«" + $0 + "»" }) {
            let heart = HeartMorning(usual: 52, lastTwo: [58, 58], raised: true, variabilityLow: true)
            XCTAssertTrue(heart.note?.hasSuffix("»") ?? false, heart.note ?? "no note")
            let others = HeartMorning(usual: nil, lastTwo: [], raised: false, variabilityLow: true, breathingRaised: true)
            XCTAssertTrue(others.note?.hasSuffix("»") ?? false, others.note ?? "no note")
        }
    }
}
