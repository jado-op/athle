import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The practice form never drops what it doesn't show and never saves what nobody said (B091, B098, F082, N065, B154).
final class PracticeLogDraftTests: XCTestCase {
    private func saved() -> PracticeLog {
        var log = PracticeLog(id: "x", day: "2026-12-05", sportSlug: "alpine-skiing", types: ["Slalom"], hard: 4, went: 4, mood: 3,
                              tiredMuscles: ["quads"], ratings: ["Edges": 3], note: "New boots", rpe: 8)
        log.kind = "Dry land"
        return log
    }

    func testChangingTheMoodKeepsEverythingElse() {
        let log = saved()
        var draft = PracticeLogDraft(log: log, scheduledMinutes: 120)
        XCTAssertNil(draft.minutes, "the schedule never fills in a saved log")
        draft.mood = 5
        var expected = log
        expected.mood = 5
        XCTAssertEqual(draft.log(over: log, day: log.day, sportSlug: log.sportSlug, typeOrder: []), expected)
    }

    func testANewFormIsEmpty() {
        let draft = PracticeLogDraft(log: nil, scheduledMinutes: nil)
        XCTAssertEqual(draft.hard, 0)
        XCTAssertNil(draft.minutes)
        XCTAssertFalse(draft.canSave(over: nil))
        XCTAssertEqual(PracticeLogDraft(log: nil, scheduledMinutes: 90).minutes, 90)
    }

    /// "How hard?" alone is an answer the plan can read, on the app's one scale.
    func testAnAnsweredEffortCountsAsSaid() {
        for word in 1...5 {
            var draft = PracticeLogDraft(log: nil, scheduledMinutes: nil)
            draft.hard = word
            let log = draft.log(over: nil, day: "2026-12-05", sportSlug: "soccer", typeOrder: [])
            XCTAssertEqual(log.rpe, [2, 3, 5, 7, 9][word - 1])
            XCTAssertEqual(PracticeLog.hard(fromRPE: log.rpe ?? 0), word, "the evening shows the same word")
            XCTAssertEqual(PracticeLogDraft(log: log, scheduledMinutes: nil).hard, word, "and so does the form")
        }
    }

    /// A 3 the old form preset, or a watch guessed, is not shown as chosen, and saving doesn't turn it into an answer.
    func testAGuessStaysAGuess() {
        let guess = PracticeLog(id: "g", day: "2026-12-05", sportSlug: "soccer", types: [], hard: 3, went: 0, mood: 0, minutes: 60)
        var draft = PracticeLogDraft(log: guess, scheduledMinutes: nil)
        XCTAssertEqual(draft.hard, 0)
        XCTAssertTrue(draft.canSave(over: guess))
        XCTAssertEqual(draft.log(over: guess, day: guess.day, sportSlug: "soccer", typeOrder: []), guess)
        draft.hard = 3
        XCTAssertEqual(draft.log(over: guess, day: guess.day, sportSlug: "soccer", typeOrder: []).rpe, 5)
    }

    /// "Went well" never turns a watch's guess into the athlete's effort.
    func testWentNeedsTheEffortToo() {
        let guess = PracticeLog(id: "g", day: "2026-12-05", sportSlug: "soccer", types: [], hard: 4, went: 0, mood: 0, minutes: 60)
        var draft = PracticeLogDraft(log: guess, scheduledMinutes: nil)
        draft.went = 4
        XCTAssertFalse(draft.canSave(over: guess))
        draft.hard = 2
        XCTAssertTrue(draft.canSave(over: guess))
        XCTAssertEqual(draft.log(over: guess, day: guess.day, sportSlug: "soccer", typeOrder: []).rpe, 3)
    }

    /// The effort stays the athlete's own when "went" is taken back or the one-tap note is rewritten.
    func testASaidEffortIsNeverLost() {
        let old = PracticeLog(id: "o", day: "2026-12-05", sportSlug: "soccer", types: [], hard: 4, went: 4, mood: 3)
        var draft = PracticeLogDraft(log: old, scheduledMinutes: nil)
        draft.went = 0
        XCTAssertEqual(draft.log(over: old, day: old.day, sportSlug: "soccer", typeOrder: []).rpe, 7)
        let tapped = PracticeLog(id: "t", day: "2026-12-05", sportSlug: "soccer", types: [], hard: 4, went: 0, mood: 0,
                                 note: PracticeLog.confirmedNote)
        var edited = PracticeLogDraft(log: tapped, scheduledMinutes: nil)
        edited.note = "Long session"
        XCTAssertEqual(edited.log(over: tapped, day: tapped.day, sportSlug: "soccer", typeOrder: []).rpe, 7)
    }

    func testANewEffortReplacesTheEveningsNumber() {
        let log = saved()
        var draft = PracticeLogDraft(log: log, scheduledMinutes: nil)
        draft.hard = 2
        let new = draft.log(over: log, day: log.day, sportSlug: log.sportSlug, typeOrder: [])
        XCTAssertEqual(new.hard, 2)
        XCTAssertEqual(new.rpe, 3)
    }

    func testTheNoteChangesOnlyWhenTheAthleteChangedIt() {
        let log = saved()
        var draft = PracticeLogDraft(log: log, scheduledMinutes: nil)
        draft.note = "  "
        XCTAssertNil(draft.log(over: log, day: log.day, sportSlug: log.sportSlug, typeOrder: []).note)
    }

    /// The wrong sport picked first: what was said about the practice stays, the other sport's own words don't.
    func testAnotherSportKeepsWhatWasSaid() {
        var draft = PracticeLogDraft(log: nil, scheduledMinutes: 90)
        draft.hard = 4
        draft.went = 3
        draft.note = "New coach"
        draft.types = ["Passing"]
        draft.ratings = ["Passing": 2]
        let other = draft.forAnotherSport
        XCTAssertEqual([other.hard, other.went, other.minutes], [4, 3, 90])
        XCTAssertEqual(other.note, "New coach")
        XCTAssertTrue(other.types.isEmpty && other.ratings.isEmpty)
        XCTAssertEqual(other.log(over: nil, day: "2026-12-30", sportSlug: "basketball", typeOrder: []).note, "New coach")
    }

    func testTheSummaryIsWords() {
        XCTAssertEqual(PracticeEffort.summary(hard: 3, hardSaid: true, went: 4), "medium effort, went well")
        XCTAssertEqual(PracticeEffort.summary(hard: 3, hardSaid: false, went: 0), "")
    }

    func testMidnightMeansNoStartTime() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let midnight = Date(timeIntervalSince1970: 1_765_065_600)   // 2025-12-07 00:00 UTC
        XCTAssertNil(GameClock.timeText(midnight, calendar: calendar))
        XCTAssertTrue(GameClock.hasStartTime(midnight.addingTimeInterval(60), calendar: calendar))
    }
}
