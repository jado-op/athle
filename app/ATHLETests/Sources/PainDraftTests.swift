import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class PainDraftTests: XCTestCase {
    private func store() -> UserDefaults { UserDefaults(suiteName: "pain.\(UUID().uuidString)")! }

    func testSaveNeedsAPlaceAndHowMuch() {
        var draft = PainDraft()
        XCTAssertFalse(draft.canSave)
        draft.tap(.knee)
        XCTAssertFalse(draft.canSave)
        XCTAssertTrue(draft.hasUnsaved)
        draft.level = .some
        XCTAssertTrue(draft.canSave)
        XCTAssertEqual(draft.report(day: "2026-12-23", existing: nil), PainReport(day: "2026-12-23", areas: [.knee], level: .some))
    }

    func testASecondReportIsAddedAndNeverMilder() {
        let first = PainReport(day: "2026-12-23", areas: [.knee], level: .some)
        var draft = PainDraft(today: first)
        XCTAssertTrue(draft.isPicked(.knee))
        // Only "Gone" takes a place away.
        draft.tap(.knee)
        XCTAssertTrue(draft.isPicked(.knee))
        draft.level = .little
        XCTAssertFalse(draft.canSave)
        draft.level = .lot
        XCTAssertTrue(draft.canSave)
        draft.tap(.back)
        draft.level = .little
        XCTAssertEqual(draft.report(day: first.day, existing: first), PainReport(day: first.day, areas: [.back, .knee], level: .some))
    }

    func testHeadAndChestNeverWait() {
        let first = PainReport(day: "d", areas: [.knee], level: .little)
        XCTAssertEqual(PainDraft.chest(day: "d", existing: first).level, .lot)
        XCTAssertEqual(Set(PainDraft.chest(day: "d", existing: first).areas), [.chest, .knee])
        XCTAssertTrue(PainDraft.head(day: "d", existing: nil).involvesHead)
        XCTAssertFalse(PainDraft.places.contains(.head) || PainDraft.places.contains(.chest))
        // Every place of the store has a way in.
        XCTAssertEqual(Set(PainDraft.places).union([.head, .chest]), Set(PainArea.allCases))
    }

    func testPlacesPickedBeforeTheHeadOrChestAreNotLost() {
        var draft = PainDraft()
        draft.tap(.knee)
        XCTAssertEqual(Set(PainDraft.chest(day: "d", existing: nil, also: draft.unsaved).areas), [.chest, .knee])
        let head = PainDraft.head(day: "d", existing: nil, also: draft.unsaved, level: .lot)
        XCTAssertEqual(Set(head.areas), [.head, .knee])
        XCTAssertEqual(head.level, .lot)
    }

    func testTheTwoQuestions() {
        var q = StartQuestions()
        XCTAssertNil(q.outcome)
        q.hurts = false
        XCTAssertNil(q.outcome)
        q.sick = .no
        XCTAssertEqual(q.outcome, .go)
        q.sick = .unsure
        XCTAssertEqual(q.outcome, .changed)
        q.hurts = true
        q.sick = .yes
        XCTAssertEqual(q.outcome, .rest)
    }

    func testOpenPainIsAskedPlaceByPlace() {
        var q = StartQuestions(openPlaces: [.knee, .back, .head])
        XCTAssertEqual(q.openPlaces, [.knee, .back])
        q.hurts = false
        q.sick = .no
        XCTAssertFalse(q.isComplete)
        q.gone = [.knee: true, .back: false]
        XCTAssertEqual(q.outcome, .changed)
        XCTAssertEqual(q.closed, [.knee])
    }

    func testAskedOnceADayAndNeverWithACheckIn() {
        let d = store(), now = Date(timeIntervalSince1970: 1_797_900_000)
        XCTAssertTrue(StartQuestions.isDue(checkedInToday: false, resuming: false, held: false, on: now, d))
        XCTAssertFalse(StartQuestions.isDue(checkedInToday: true, resuming: false, held: false, on: now, d))
        XCTAssertFalse(StartQuestions.isDue(checkedInToday: false, resuming: true, held: false, on: now, d))
        XCTAssertFalse(StartQuestions.isDue(checkedInToday: false, resuming: false, held: true, on: now, d))
        StartQuestions.markAnswered(on: now, d)
        XCTAssertFalse(StartQuestions.isDue(checkedInToday: false, resuming: false, held: false, on: now, d))
        XCTAssertTrue(StartQuestions.isDue(checkedInToday: false, resuming: false, held: false, on: now.addingTimeInterval(86_400), d))
    }

    func testFeelingBetterEndsOnlyWithoutARestOrder() {
        var f = FeelBetter()
        XCTAssertFalse(f.isComplete)
        f.well = false
        XCTAssertTrue(f.isComplete)
        XCTAssertFalse(f.ends)
        f.well = true
        XCTAssertFalse(f.isComplete)
        f.told = .resting
        XCTAssertTrue(f.isComplete)
        XCTAssertFalse(f.ends)
        f.told = FeelBetter.RestOrder.none
        XCTAssertTrue(f.ends)
        f.told = .cleared
        XCTAssertTrue(f.ends)
    }

    func testBackIsAPlaceNotAButton() {
        XCTAssertEqual(PainArea.back.title, BackWord.place)
        XCTAssertEqual(Set([BackWord.place, BackWord.button, BackWord.figure]).count, 3)
    }
}
