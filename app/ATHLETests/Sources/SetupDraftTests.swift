import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The setup survives a closed app (B006, B042).
final class SetupDraftTests: XCTestCase {
    private func suite() throws -> UserDefaults {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "SetupDraftTests"))
        suite.removePersistentDomain(forName: "SetupDraftTests")
        return suite
    }

    func testEveryAnswerComesBackForTheSameAthleteOnly() throws {
        let suite = try suite()
        var draft = SetupDraft(athleteID: "me", page: "season")
        draft.sportSlug = "soccer"
        draft.positionSlug = "goalkeeper"
        draft.seasonStart = Date(timeIntervalSince1970: 1_790_000_000)
        draft.equipment = ["dumbbells"]
        draft.trainsUnderCoach = false
        draft.practiceWeekdays = [3, 5]
        SetupDraftStore.save(draft, suite)
        XCTAssertEqual(SetupDraftStore.load(athleteID: "me", suite), draft)
        XCTAssertNil(SetupDraftStore.load(athleteID: "someone else", suite))
        SetupDraftStore.clear(suite)
        XCTAssertNil(SetupDraftStore.load(athleteID: "me", suite))
    }

    func testADraftFromAnotherVersionStillOpens() throws {
        let suite = try suite()
        suite.set(Data(#"{"athleteID":"me","page":"aPageOfLater","sportSlug":"golf","newAnswer":7}"#.utf8), forKey: SetupDraftStore.key)
        let draft = try XCTUnwrap(SetupDraftStore.load(athleteID: "me", suite))
        XCTAssertEqual(draft.sportSlug, "golf")
        XCTAssertNil(draft.equipment)
    }
}
