import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class EveningPagesTests: XCTestCase {
    private func store() -> UserDefaults { UserDefaults(suiteName: "evening.\(UUID().uuidString)")! }

    private func pages(_ change: (inout EveningPages) -> Void) -> EveningPages {
        var p = EveningPages()
        change(&p)
        return p
    }

    /// F032, F033: a newcomer can say "practice"; a practice evening is one page and the body.
    func testThePages() {
        XCTAssertEqual(EveningPages().steps, [.did, .body])
        XCTAssertEqual(pages { $0.workout = true }.steps, [.did, .body], "a finished workout doesn't rule out practice")
        XCTAssertEqual(pages { $0.did = [.practice, .ownWorkout] }.steps, [.did, .practice, .ownWorkout, .body])
        XCTAssertEqual(pages { $0.practiceDaysKnown = true; $0.practice = true }.steps, [.practice, .body])
        XCTAssertEqual(pages { $0.practiceDaysKnown = true; $0.practice = true; $0.game = true }.steps, [.game, .note, .practice, .body])
        XCTAssertEqual(pages { $0.game = true; $0.played = false }.steps, [.game, .body])
        XCTAssertEqual(pages { $0.practiceDaysKnown = true }.steps, [.body])
    }

    /// Home's Sunday card promises one question.
    func testSundayAfterNothingAsksOneThing() {
        XCTAssertEqual(pages { $0.practiceDaysKnown = true; $0.asksNextWeek = true }.steps, [.nextWeek])
        XCTAssertEqual(pages { $0.practiceDaysKnown = true; $0.asksNextWeek = true; $0.workout = true }.steps, [.body])
        XCTAssertEqual(pages { $0.asksNextWeek = true }.steps, [.did, .body])
    }

    func testNothingStandsAlone() {
        XCTAssertEqual(EveningPages.tapped(.nothing, in: [.practice, .game]), [.nothing])
        XCTAssertEqual(EveningPages.tapped(.practice, in: [.nothing]), [.practice])
        XCTAssertEqual(EveningPages.tapped(.practice, in: [.practice, .game]), [.game])
        XCTAssertEqual(EveningPages.tapped(.nothing, in: [.nothing]), [])
    }

    func testWhatIsStillAheadIsNotAsked() {
        XCTAssertTrue(EveningPages.isAhead(startMinute: 20 * 60, nowMinute: 18 * 60, isToday: true))
        XCTAssertFalse(EveningPages.isAhead(startMinute: 20 * 60, nowMinute: 60, isToday: false), "after midnight it was yesterday's")
        XCTAssertFalse(EveningPages.isAhead(startMinute: nil, nowMinute: 18 * 60, isToday: true))
        XCTAssertFalse(EveningPages.isAhead(startMinute: 0, nowMinute: 0, isToday: true), "midnight means no time known")
    }

    /// F035: closed halfway it goes on where it stopped, and tomorrow already reads it.
    func testADraftIsKeptAndResumed() {
        let d = store()
        var draft = EveningDraft(day: "2026-12-23")
        draft.passed = ["did", "practice", "a later version's page"]
        draft.did = ["practice"]
        draft.hardness = 3
        draft.save(d)
        XCTAssertEqual(EveningDraft.load(day: "2026-12-23", d), draft)
        XCTAssertNil(EveningDraft.load(day: "2026-12-24", d))
        let p = pages { $0.did = draft.didRows }
        XCTAssertEqual(p.resume(passed: draft.passedSteps), .body)
        XCTAssertEqual(p.resume(passed: Set(p.steps)), .did, "finished and reopened: from the start")
        XCTAssertEqual(draft.signal, EveningSignal(hardness: 3, body: nil))
        XCTAssertNil(EveningDraft(day: "x").signal)
        EveningDraft.clear(day: "2026-12-24", d)
        XCTAssertNotNil(EveningDraft.load(day: "2026-12-23", d), "another day's evening stays")
        EveningDraft.clear(day: "2026-12-23", d)
        XCTAssertNil(EveningDraft.load(day: "2026-12-23", d))
    }

    func testWentWellOpensForRegulars() {
        let days = (10...22).map { "2026-12-\($0)" }
        XCTAssertTrue(EveningNote.wentWellOpen(finishedDays: days, today: "2026-12-23", startingLevel: false))
        XCTAssertFalse(EveningNote.wentWellOpen(finishedDays: days, today: "2026-12-23", startingLevel: true))
        XCTAssertFalse(EveningNote.wentWellOpen(finishedDays: Array(days.prefix(9)), today: "2026-12-23", startingLevel: false))
        XCTAssertFalse(EveningNote.wentWellOpen(finishedDays: days, today: "2027-02-01", startingLevel: false), "long ago isn't most evenings")
    }

    func testAreasKeepTheirKeys() {
        XCTAssertEqual(EveningOptions.areas, ["Effort", "Focus", "Technique", "Speed", "Strength", "Decisions", "Communication", "Confidence", "Recovery"])
        XCTAssertEqual(EveningNote.title("Decisions", team: false), "Good choices")
        XCTAssertEqual(EveningNote.title("Communication", team: true), "Talking to teammates")
        XCTAssertEqual(EveningNote.title("Communication", team: false), "Communication")
    }

    /// F036, F040: "lighter" only when it is.
    func testTomorrowsLine() {
        let legs = EveningEnd.Day(title: "Legs", minutes: 25, isWorkout: true)
        XCTAssertEqual(EveningEnd.line(before: legs, after: legs), "Tomorrow: Legs, 25 min.")
        XCTAssertEqual(EveningEnd.line(before: legs, after: .init(title: "Legs", minutes: 15, isWorkout: true)), "Tomorrow is lighter now: Legs, 15 min.")
        XCTAssertEqual(EveningEnd.line(before: nil, after: legs), "Tomorrow: Legs, 25 min.")
        XCTAssertEqual(EveningEnd.line(before: legs, after: .init(title: "Rest day", minutes: nil, isWorkout: false)), "Tomorrow: Rest day.")
        XCTAssertNil(EveningEnd.line(before: legs, after: nil))
    }
}
