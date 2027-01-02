// Bug 8, issue #44. FAILS at 376c191c: no earlier evenings count as 'harder than usual', and a plan change nobody checked is claimed.
// Once fixed: move to app/ATHLETests/Sources/FirstEveningTests.swift and add FirstEveningTests to the test list in tools/engine-harness.sh.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class FirstEveningTests: XCTestCase {
    private func evening(_ day: String, hardness: Int) -> Reflection {
        Reflection(day: day, win: "", lesson: "", feeling: nil, hardness: hardness, body: nil, practice: nil, wentWell: [], needsWork: [], learned: nil)
    }

    func testTheFirstEveningHasNoUsualToCompareWith() {
        let first = ReflectionInsight.make(today: evening("2026-10-02", hardness: 4), recent: [], practiceToday: true)
        XCTAssertFalse(first?.text.contains("than usual") ?? false, first?.text ?? "")
        let second = ReflectionInsight.make(today: evening("2026-10-02", hardness: 4), recent: [evening("2026-10-01", hardness: 2)], practiceToday: true)
        XCTAssertFalse(second?.text.contains("than usual") ?? false, "one evening is no usual either")
    }

    /// The function gets no plan, so it can't know that tomorrow has a workout or that it changed.
    func testNothingIsSaidAboutAPlanItDoesNotKnow() {
        for practice in [true, false] {
            let text = ReflectionInsight.make(today: evening("2026-10-02", hardness: 4), recent: [], practiceToday: practice)?.text ?? ""
            XCTAssertFalse(text.contains("has been adjusted") || text.contains("session is lighter"), text)
        }
    }
}
