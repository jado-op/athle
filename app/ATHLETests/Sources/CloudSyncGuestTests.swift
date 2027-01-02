import SwiftData
import XCTest

/// Signing in to an account that has data (B181), and "Delete twin" while a sync is under way.
@MainActor
final class CloudSyncGuestTests: XCTestCase {
    private let keys = ["cloud.meta", "cloud.sending", "cloud.waitingForKey", "cloud.lastRowPull", "cloud.guestMerge", "cloud.pendingDeletes", "cloud.twinDeletedAt", "cloud.twinMarkerDone", "cloud.twinDeletionKept"]

    override func setUp() {
        super.setUp()
        for key in keys { UserDefaults.standard.removeObject(forKey: key) }
    }

    override func tearDown() {
        StubURLProtocol.handler = nil
        for key in keys { UserDefaults.standard.removeObject(forKey: key) }
        super.tearDown()
    }

    private func client() -> APIClient {
        APIClient(baseURL: URL(string: "https://example.invalid")!, session: StubURLProtocol.makeSession())
    }

    nonisolated private static func answer(_ request: URLRequest, _ data: Data, status: Int = 200) -> (HTTPURLResponse, Data) {
        (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, data)
    }

    nonisolated private static func body(of request: URLRequest) -> Data {
        if let data = request.httpBody { return data }
        guard let stream = request.httpBodyStream else { return Data("{}".utf8) }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: buffer.count)
            if read <= 0 { break }
            data.append(buffer, count: read)
        }
        return data
    }

    /// The account: soccer, and one game on the day of the guest's own game. The kind as the app writes it (`CompetitionKind`).
    nonisolated private static let account = Data("""
        {"states": {
          "sports": {"updatedAt": "2026-09-20T10:00:00.000Z", "value": [
            {"id": "a-soccer", "sportSlug": "soccer", "positionSlug": "midfielder", "formatSlug": null,
             "seasonStart": 1788220800, "seasonEnd": 1798761600, "isPrimary": true}]},
          "competitions": {"updatedAt": "2026-09-20T10:00:00.000Z", "value": [
            {"id": "a-game", "sportSlug": "soccer", "date": 1798027200, "kind": "GAME", "isHome": false, "notes": null}]}
        }}
        """.utf8)

    private func guest(_ context: ModelContext) -> Athlete {
        let athlete = Athlete(appleUserId: "guest-merge", birthDate: Date(timeIntervalSince1970: 1_262_304_000))
        context.insert(athlete)
        context.insert(AthleteSport(id: "p-golf", sportSlug: "golf", seasonStart: .now, seasonEnd: .now, isPrimary: true, athlete: athlete))
        context.insert(Competition(id: "p-game", sportSlug: "soccer", date: Date(timeIntervalSince1970: 1_798_027_200), kind: .game, isHome: true, athlete: athlete))
        context.insert(Competition(id: "p-later", sportSlug: "golf", date: Date(timeIntervalSince1970: 1_799_000_000), kind: .game, isHome: true, athlete: athlete))
        return athlete
    }

    func testAGuestWhoSignsInKeepsTheirSportsAndGames() async throws {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = guest(context)
        GuestMerge.begin()
        StubURLProtocol.handler = { request in
            request.httpMethod == "PUT" ? Self.answer(request, Self.body(of: request)) : Self.answer(request, Self.account)
        }

        _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: InMemoryTokenStore(token: "tok"))

        XCTAssertEqual(Set(athlete.sports.map(\.sportSlug)), ["soccer", "golf"])
        XCTAssertEqual(athlete.sports.filter(\.isPrimary).map(\.sportSlug), ["soccer"])
        XCTAssertEqual(Set(athlete.competitions.map(\.id)), ["a-game", "p-later"], "the same game once, the other one kept")
    }

    func testALostUploadMergesAgainInsteadOfReplacing() async throws {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = guest(context)
        let tokens = InMemoryTokenStore(token: "tok")
        GuestMerge.begin()
        StubURLProtocol.handler = { request in
            if request.httpMethod == "PUT" { throw URLError(.notConnectedToInternet) }
            return Self.answer(request, Self.account)
        }
        let first = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: tokens)
        XCTAssertFalse(first)
        XCTAssertNotNil(GuestMerge.pending())

        StubURLProtocol.handler = { request in
            request.httpMethod == "PUT" ? Self.answer(request, Self.body(of: request)) : Self.answer(request, Self.account)
        }
        _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: tokens)
        XCTAssertEqual(Set(athlete.sports.map(\.sportSlug)), ["soccer", "golf"])
        XCTAssertEqual(Set(athlete.competitions.map(\.id)), ["a-game", "p-later"])
    }

    func testWithoutAGuestSignInANewPhoneStillTakesTheAccountsCopy() async throws {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = guest(context)
        StubURLProtocol.handler = { request in
            request.httpMethod == "PUT" ? Self.answer(request, Self.body(of: request)) : Self.answer(request, Self.account)
        }
        _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: InMemoryTokenStore(token: "tok"))
        XCTAssertEqual(athlete.sports.map(\.id), ["a-soccer"])
    }

    /// Practice kinds and push-up sets are dictionaries: the backup never carried them, so a copy without them is no deletion.
    func testAServerCopyNeverDeletesWhatTheBackupCannotCarry() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "CloudSyncGuestTests"))
        suite.removePersistentDomain(forName: "CloudSyncGuestTests")
        suite.set(["2": "On snow"], forKey: "schedule.practiceKinds")
        suite.set(true, forKey: "schedule.isSet")
        CloudSync.applySettings(["schedule.practiceWeekdays": .numbers([2, 4])], group: "schedule", to: suite)
        XCTAssertEqual(suite.dictionary(forKey: "schedule.practiceKinds") as? [String: String], ["2": "On snow"])
        XCTAssertNil(suite.object(forKey: "schedule.isSet"), "a value the backup carries still follows it")
        XCTAssertEqual(suite.array(forKey: "schedule.practiceWeekdays") as? [Int], [2, 4])
    }

    /// "Delete twin" offline, then log out: the first sync of the same account deletes it on the server, another account's never.
    func testATwinDeletedOfflineBeforeALogOutIsDeletedAtTheNextSignIn() async throws {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = guest(context)
        let tokens = InMemoryTokenStore(token: "tok")
        StubURLProtocol.handler = { request in throw URLError(.notConnectedToInternet) }
        TwinDeletionKept(account: "somebody else", deletedAt: .now).save()
        _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: tokens)
        XCTAssertFalse(CloudSync.pendingDeletes.contains(CloudSync.twinKey))
        XCTAssertNotNil(TwinDeletionKept.load())

        TwinDeletionKept(account: athlete.id, deletedAt: .now).save()
        _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: tokens)
        XCTAssertTrue(CloudSync.pendingDeletes.contains(CloudSync.twinKey), "waits until the server has it")
        XCTAssertNotNil(CloudSync.twinDeletedAt)
        XCTAssertNil(TwinDeletionKept.load())
    }
}
