import SwiftData
import XCTest

/// A sign-in that ended: told apart, never "saved", and resumed without losing or mixing anything. The sync itself is tested
/// with the app's own code in tools/data-lifecycle/swift/RealSyncTests.swift; this runs the real request layer.
@MainActor
final class SignInAgainTests: XCTestCase {
    override func setUp() async throws { clear() }
    override func tearDown() async throws { clear() }

    private func clear() {
        StubURLProtocol.handler = nil
        for key in [BackupHealth.key, "cloud.meta", "cloud.sending", "cloud.waitingForKey", "dayStatus.v1", DayStatusBackup.marker, "cloud.dayStatusCompared"] {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    /// What `issueSessionToken` of the server hands out (made with it, for the account "athlete-1").
    private let serverToken = "eyJzdWIiOiJhdGhsZXRlLTEiLCJpYXQiOjEsImV4cCI6NjF9.DvFSe-4AlfWNr4nm2svjFZZ2zT8sN7EcbUOPSUnDFXg"

    private func client() -> APIClient { APIClient(baseURL: URL(string: "https://example.invalid")!, session: StubURLProtocol.makeSession()) }

    private func answer(_ status: Int, _ body: String) {
        StubURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
        }
    }

    private func phone() throws -> (Athlete, ModelContext) {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "apple-1", birthDate: Date(timeIntervalSince1970: 0))
        athlete.id = "athlete-1"
        context.insert(athlete)
        return (athlete, context)
    }

    private func response(id: String, apple: String) -> APIClient.AuthResponse {
        .init(sessionToken: "new", athlete: .init(id: id, appleUserId: apple, birthDate: .now, createdAt: .now), parentConsentApproved: false)
    }

    func testTheAccountIsReadFromTheServersOwnToken() {
        XCTAssertEqual(SignInToken.account(serverToken), "athlete-1")
        XCTAssertTrue(SignInToken.belongs(serverToken, to: "ATHLETE-1"))
        XCTAssertFalse(SignInToken.belongs(serverToken, to: "athlete-2"))
        XCTAssertTrue(SignInToken.belongs("unreadable", to: "athlete-2"), "only the server judges what can't be read")
    }

    func testTheServersAnswersAreToldApart() async throws {
        let (athlete, context) = try phone()
        let store = InMemoryTokenStore(token: "tok")
        for (status, body, problem) in [(401, #"{"error":"signed_out"}"#, BackupProblem.signedOut), (401, #"{"error":"account_gone"}"#, .accountGone),
                                        (401, #"{"error":"expired"}"#, .signInExpired), (401, "", .signInExpired),
                                        (503, "", .server), (200, "not json", .server)] {
            UserDefaults.standard.removeObject(forKey: BackupHealth.key)
            answer(status, body)
            let reached = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: store)
            XCTAssertFalse(reached)
            XCTAssertEqual(BackupHealth.load().problem, problem, body)
        }
        UserDefaults.standard.removeObject(forKey: BackupHealth.key)
        StubURLProtocol.handler = nil
        _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client(), tokenStore: store)
        XCTAssertEqual(BackupHealth.load().problem, .offline)
    }

    func testSavedIsOnlySaidWhenItIsTrue() {
        let at = Date(timeIntervalSince1970: 1_000)
        let done = BackupHealth(lastComplete: at)
        XCTAssertEqual(BackupStatus.read(done, hasAccount: true, hasSignIn: true, unsent: false), .saved(at))
        XCTAssertEqual(BackupStatus.read(done, hasAccount: true, hasSignIn: true, unsent: true), .waiting(lastComplete: at))
        XCTAssertEqual(BackupStatus.read(done, hasAccount: true, hasSignIn: false, unsent: false, now: at), .stopped(.signInExpired, since: at, lastComplete: at))
        XCTAssertEqual(BackupStatus.read(BackupHealth(), hasAccount: true, hasSignIn: true, unsent: false), .waiting(lastComplete: nil))
        XCTAssertEqual(BackupStatus.read(done, hasAccount: false, hasSignIn: true, unsent: false), .noAccount)
        let ended = BackupHealth(lastComplete: at, problem: .signedOut, since: at)
        XCTAssertEqual(BackupStatus.read(ended, hasAccount: true, hasSignIn: true, unsent: false), .stopped(.signedOut, since: at, lastComplete: at))
    }

    func testAnotherAccountIsNeverStored() async throws {
        let (athlete, context) = try phone()
        let store = InMemoryTokenStore(token: "old")
        answer(200, "{}")
        let other = response(id: "athlete-2", apple: "apple-2")
        let outcome = await SignInAgain.finish(athlete: athlete, context: context, apiClient: client(), tokenStore: store) { other }
        XCTAssertEqual(outcome, .otherAccount)
        XCTAssertEqual(try store.read(), "old")
        XCTAssertEqual(athlete.id, "athlete-1")
    }

    func testTheSameAccountGoesOn() async throws {
        let (athlete, context) = try phone()
        let store = InMemoryTokenStore(token: "old")
        BackupHealth.note(.signedOut)
        let same = response(id: "athlete-1", apple: "apple-1")
        // Signed in, but no connection for the backup itself: nothing is called saved.
        let outcome = await SignInAgain.finish(athlete: athlete, context: context, apiClient: client(), tokenStore: store) { same }
        XCTAssertEqual(outcome, .resumed(saved: false))
        XCTAssertEqual(try store.read(), "new")
        XCTAssertEqual(BackupHealth.load().problem, .offline)
        XCTAssertNil(BackupHealth.load().lastComplete)
    }

    func testAnUnknownAccountIsNotCreated() async throws {
        let (athlete, context) = try phone()
        let client = client()
        answer(400, #"{"error":"missing_birth_date"}"#)
        let outcome = await SignInAgain.finish(athlete: athlete, context: context, apiClient: client, tokenStore: InMemoryTokenStore(token: nil)) {
            try await client.signInWithApple(identityToken: "t", rawNonce: nil, birthDate: nil)
        }
        XCTAssertEqual(outcome, .noAccount)
    }

    /// An older build's copy: a head-injury pause counts always, anything else only on a phone that knows nothing.
    func testAnOlderCopyOnlyEverAddsAPause() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "signInAgain.dayStatus"))
        defaults.removePersistentDomain(forName: "signInAgain.dayStatus")
        defer { defaults.removePersistentDomain(forName: "signInAgain.dayStatus") }
        let key = "dayStatus.v1", sick = Data(#"{"status":"sick","from":1}"#.utf8), pause = Data(#"{"status":"concussion","from":1}"#.utf8)
        DayStatusBackup.adopt(fromOlderCopy: [key: .data(sick)], defaults)
        XCTAssertEqual(defaults.data(forKey: key), sick)
        defaults.removeObject(forKey: key)
        DayStatusBackup.adopt(fromOlderCopy: [key: .data(sick)], defaults)
        XCTAssertNil(defaults.data(forKey: key), "well again here: the old copy is old")
        DayStatusBackup.adopt(fromOlderCopy: [key: .data(pause)], defaults)
        XCTAssertEqual(defaults.data(forKey: key), pause)
    }
}
