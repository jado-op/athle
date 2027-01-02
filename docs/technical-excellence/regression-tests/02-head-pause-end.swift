// Bug 2, issue #44. `HeadPauseTodayTests` FAILS at 1e25c4db: one tap ends the pause, a mistaken tap can only be undone with a doctor's words, and a newer
// settings copy from a second phone ends the pause without any answer.
// `HeadPauseEndTests` PASSES: it tests the proposed `HeadPauseEnd` (see SAFETY-PREPARATION.md), which is connected nowhere yet. Its rules need approval first.
// Once approved: move `HeadPauseEnd` to app/Shared/Sources/HeadPauseEnd.swift (+ tools/engine-sources.sh), the tests to app/ATHLETests/Sources/HeadPauseEndTests.swift
// (+ tools/engine-harness.sh). `clearHeadInjury` itself is covered on the Mac by SafetyGateTests.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Proposal: how a head-injury pause ends, and which copy wins between two phones.
struct HeadPauseEnd: Codable, Equatable {
    enum Reason: String, Codable { case doctor, mistake }
    var reason: Reason
    /// Which pause it ends: one that began later is never ended by it.
    var pauseBegan: Date
    var at: Date

    /// Two steps: the choice, then the confirmation. Nil: the pause goes on.
    static func make(_ reason: Reason?, confirmed: Bool, pauseBegan: Date, now: Date) -> HeadPauseEnd? {
        guard let reason, confirmed else { return nil }
        return HeadPauseEnd(reason: reason, pauseBegan: pauseBegan, at: now)
    }

    /// What the team's record gets. A mistake is never written down as a clearance.
    var healthNote: String { reason == .doctor ? "cleared" : "pausedByMistake" }

    /// Two phones: a pause stays unless an end for this very pause is known. A copy that just lacks it (an older one, or an older app) ends nothing.
    static func stillPaused(began: Date?, ends: [HeadPauseEnd]) -> Bool {
        guard let began else { return false }
        return !ends.contains { $0.pauseBegan >= began }
    }
}

final class HeadPauseTodayTests: XCTestCase {
    /// COPY of SafetyViews.swift, the button's action: what one tap does and what the team's record gets.
    private func oneTap() -> (paused: Bool, sent: String) { (false, "cleared") }

    /// COPY of `CloudSync.applySettings`: another phone's newer copy of the "app" group replaces this phone's.
    private func applied(_ settings: [String: String], to phone: [String: String]) -> [String: String] {
        var out = phone
        for key in phone.keys where settings[key] == nil { out[key] = nil }
        for (key, value) in settings { out[key] = value }
        return out
    }

    func testOneTapDoesNotEndThePause() {
        XCTAssertTrue(oneTap().paused, "one tap, no second question")
    }

    func testAMistakenTapIsNotRecordedAsAClearance() {
        XCTAssertNotEqual(oneTap().sent, "cleared", "the only way out says a doctor did it")
    }

    func testASecondPhonesSettingsDoNotEndThePause() {
        let paused = ["dayStatus.v1": "concussion", "weightUnit": "kg"]
        XCTAssertEqual(applied(["weightUnit": "lb"], to: paused)["dayStatus.v1"], "concussion", "the other phone only changed kg to lb")
    }

    /// When this fails the app has changed: the copies above are out of date.
    func testTheCopiesAreStillTheAppsCode() throws {
        let button = try source("app/Shared/Sources/SafetyViews.swift")
        XCTAssertTrue(button.contains("Button(\"A doctor has cleared me\") {\n                    DayStatusStore.clearHeadInjury()\n                    HealthShare.send(kind: \"cleared\")"))
        let sync = try source("app/Shared/Sources/CloudSync.swift")
        XCTAssertTrue(sync.contains("where settingGroup(of: key) == group && settings[key] == nil {"))
        XCTAssertTrue(sync.contains("\"dayStatus.v1\", \"reminderSettings\""), "the pause travels in the \"app\" group")
    }
}

final class HeadPauseEndTests: XCTestCase {
    private let began = Date(timeIntervalSince1970: 1_798_000_000)
    private var later: Date { began.addingTimeInterval(3600) }

    func testNothingEndsWithoutAChoiceAndAConfirmation() {
        XCTAssertNil(HeadPauseEnd.make(nil, confirmed: true, pauseBegan: began, now: later))
        XCTAssertNil(HeadPauseEnd.make(.doctor, confirmed: false, pauseBegan: began, now: later))
        XCTAssertNil(HeadPauseEnd.make(.mistake, confirmed: false, pauseBegan: began, now: later))
    }

    func testEachWayIsRecordedAsWhatItWas() {
        XCTAssertEqual(HeadPauseEnd.make(.doctor, confirmed: true, pauseBegan: began, now: later)?.healthNote, "cleared")
        XCTAssertEqual(HeadPauseEnd.make(.mistake, confirmed: true, pauseBegan: began, now: later)?.healthNote, "pausedByMistake")
    }

    func testTwoPhones() throws {
        XCTAssertFalse(HeadPauseEnd.stillPaused(began: nil, ends: []))
        XCTAssertTrue(HeadPauseEnd.stillPaused(began: began, ends: []), "a copy without the pause ends nothing")
        let end = try XCTUnwrap(HeadPauseEnd.make(.doctor, confirmed: true, pauseBegan: began, now: later))
        XCTAssertFalse(HeadPauseEnd.stillPaused(began: began, ends: [end]))
        XCTAssertTrue(HeadPauseEnd.stillPaused(began: later, ends: [end]), "a new knock is a new pause")
    }

    /// Kept as it is: the pause holds everything, gentle movement too.
    func testThePauseHoldsEverything() {
        var facts = PlanningContext()
        facts.trainingPausedAfterHeadInjury = true
        let hold = TrainingGate.hold(PlanningRules.evaluate(facts), sickToday: false)
        XCTAssertEqual(hold?.reason, .headInjury)
        XCTAssertEqual(hold?.allowsGentle, false)
    }

    /// A head in today's pain report holds the day on its own, also after the pause was ended: ending must settle both.
    func testTodaysReportHoldsOnItsOwn() {
        var facts = PlanningContext()
        facts.headPainToday = true
        XCTAssertEqual(TrainingGate.hold(PlanningRules.evaluate(facts), sickToday: false)?.reason, .headInjury)
    }
}

/// A file of the app, found from this one; skipped where the repository isn't there.
private func source(_ path: String) throws -> String {
    var root = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
    for _ in 0..<4 { root.deleteLastPathComponent() }
    guard let text = try? String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) else { throw XCTSkip("\(path) isn't here") }
    return text
}
