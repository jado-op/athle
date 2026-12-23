import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The check-in's and the evening's flow rules: the bar only moves forward, and the last answer about pain counts.
final class CheckInFlowTests: XCTestCase {
    private let day = "2026-12-23"
    private func pain(_ areas: [PainArea], _ level: PainLevel = .some) -> PainReport { PainReport(day: day, areas: areas, level: level) }

    /// B011: pain, where, illness, what's different, then one to five more pages.
    func testTheBarNeverRunsBackwardsWhenPagesAreAdded() {
        let atBranch = CheckInProgress.value(index: 3, count: 4, branch: 3)
        for added in 0...6 {
            XCTAssertEqual(CheckInProgress.value(index: 3, count: 4 + added, branch: 3), atBranch, accuracy: 0.0001)
            let values = (0..<(4 + added)).map { CheckInProgress.value(index: $0, count: 4 + added, branch: 3) }
            XCTAssertEqual(values, values.sorted())
            XCTAssertLessThan(values.last ?? 1, 1)
        }
        XCTAssertEqual(CheckInProgress.value(index: 2, count: 8, branch: nil), 0.25, accuracy: 0.0001)
    }

    /// B058: the evening asks blank, so its picks join what was said that day; the last picks count.
    func testUntickedPainGoesAndEarlierPainStays() {
        let morning = pain([.shoulder], .little)
        var answer = PainAnswer(before: morning, shown: false)
        let first = answer.report(day: day, areas: [.knee], level: .lot, stored: morning)
        XCTAssertEqual(first, pain([.shoulder, .knee], .lot))
        let second = answer.report(day: day, areas: [.ankle], level: .little, stored: first)
        XCTAssertEqual(second, pain([.shoulder, .ankle], .little))
        XCTAssertTrue(answer.takeBack(stored: second))
        XCTAssertEqual(answer.before, morning)
        XCTAssertFalse(answer.takeBack(stored: morning), "taken back once")
    }

    /// Reopened with the areas ticked: unticking one removes it.
    func testShownAreasAreTheWholeAnswer() {
        let reported = pain([.knee, .ankle])
        var answer = PainAnswer(before: reported, shown: true)
        XCTAssertEqual(answer.report(day: day, areas: [.ankle], level: .some, stored: reported), pain([.ankle]))
    }

    /// B065: a mis-tap in the check-in leaves nothing behind.
    func testAMistapLeavesNothing() {
        var answer = PainAnswer(before: nil, shown: true)
        let saved = answer.report(day: day, areas: [.knee], level: .lot, stored: nil)
        XCTAssertTrue(answer.takeBack(stored: saved))
        XCTAssertNil(answer.before)
    }

    /// Pain said on the Watch while the sheet is open is never lost, neither by a new answer nor by taking it back.
    func testPainFromElsewhereStays() {
        var answer = PainAnswer(before: nil, shown: true)
        _ = answer.report(day: day, areas: [.knee], level: .some, stored: nil)
        let merged = pain([.back, .knee])
        XCTAssertEqual(answer.report(day: day, areas: [.ankle], level: .some, stored: merged), pain([.back, .knee, .ankle]))
        var other = PainAnswer(before: nil, shown: true)
        _ = other.report(day: day, areas: [.knee], level: .some, stored: nil)
        XCTAssertFalse(other.takeBack(stored: merged))
        XCTAssertEqual(other.report(day: day, areas: [.hip], level: .some, stored: merged).areas, [.back, .hip, .knee])
    }
}
