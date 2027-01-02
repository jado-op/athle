@testable import App
@testable import CryptoKit
import Foundation
import SwiftData
import XCTest

/// The app's own CloudSync and SyncQueue against a small server. Each test is one confirmed defect of 2 January 2027
/// (docs/technical-excellence/DATA-INTEGRITY.md); all of them failed before its correction.
@MainActor
final class RealSyncTests: XCTestCase {
    private var server = FakeServer()
    private var context = ModelContext()
    private var athlete = Athlete()
    private var now: Date { server.now }
    private let day: TimeInterval = 86_400

    private func newPhone() {
        for key in UserDefaults.standard.dictionaryRepresentation().keys { UserDefaults.standard.removeObject(forKey: key) }
        UserDefaults.standard.set(true, forKey: "cloud.mealsRetired")
        context = ModelContext()
        athlete = Athlete()
        context.insert(athlete)
    }

    override func setUp() async throws {
        server = FakeServer()
        CloudSeal.keychain = nil
        CloudSeal.keysMade = 0
        newPhone()
    }

    @discardableResult
    private func sync(_ at: Date? = nil) async -> Bool {
        await CloudSync.sync(athlete: athlete, context: context, apiClient: APIClient(server), tokenStore: KeychainTokenStore(), now: at ?? now)
    }

    private func game(_ id: String) { context.insert(Competition(id: id, sportSlug: "soccer", date: now, kind: .game, isHome: true, notes: nil, athlete: athlete)) }
    private var games: [String] { athlete.competitions.map(\.id).sorted() }

    private func workout(_ id: String, at: Date? = nil, synced: Bool = false) -> Session {
        let start = at ?? now
        let session = Session(startedAt: start, endedAt: start.addingTimeInterval(3600), sessionRPE: 5, minutes: 60, source: .phone, healthKitWorkoutId: nil,
                              notes: nil, clientId: id, syncedAt: synced ? start : nil, athlete: athlete)
        context.insert(session)
        return session
    }

    /// The clock was set back (or runs behind): an edit on the copy this phone last synced is still the newer one.
    func testAnEditSurvivesAClockThatRunsBehind() async {
        game("a")
        await sync()
        game("b")
        await sync(now.addingTimeInterval(-2 * day))
        XCTAssertEqual(games, ["a", "b"], "the new game is still on the phone")
        XCTAssertTrue(String(decoding: server.states["competitions"]!.json, as: UTF8.self).contains("\"b\""), "and in the backup")
    }

    func testANewerCopyFromAnotherPhoneIsStillTaken() async {
        game("a")
        await sync()
        server.now += 60
        server.states["competitions"] = .init(json: Data("[]".utf8), updatedAt: now)
        server.now += 60
        await sync()
        XCTAssertEqual(games, [])
    }

    /// The first upload arrived, its answer didn't, and the athlete went on.
    func testAnEditAfterALostAnswerIsNotReplaced() async {
        game("a")
        server.answerLost = ["pushState"]
        await sync()
        server.answerLost = []
        game("b")
        server.now += 60
        await sync()
        XCTAssertEqual(games, ["a", "b"])
    }

    /// The upload arrived, its answer didn't, and another phone went on from it: this phone's untouched copy is no edit.
    func testAnUntouchedCopyAfterALostAnswerNeverReplacesAnotherPhones() async {
        game("a")
        await sync()
        game("b")
        server.now += 60
        server.answerLost = ["pushState"]
        await sync()
        server.answerLost = []
        server.now += 60
        server.states["competitions"] = .init(json: Data("[]".utf8), updatedAt: now)
        server.now += 60
        await sync()
        XCTAssertEqual(games, [])
        XCTAssertEqual(String(decoding: server.states["competitions"]!.json, as: UTF8.self), "[]")
    }

    /// The server keeps its own time when a phone's clock runs far ahead: a first upload without an answer is still known.
    func testAFirstUploadWithAClockAheadIsKnownAgain() async {
        game("a")
        server.answerLost = ["pushState"]
        await sync(now.addingTimeInterval(day))
        server.answerLost = []
        server.states["competitions"]?.updatedAt = now
        game("b")
        server.now += 60
        await sync(now.addingTimeInterval(day))
        XCTAssertEqual(games, ["a", "b"])
    }

    /// Answer lost, a quiet sync, then two writes from another phone.
    func testAnUploadNotedOnceNeverSpeaksForALaterCopy() async {
        game("a")
        await sync()
        game("b")
        server.now += 60
        server.answerLost = ["pushState"]
        await sync()
        server.answerLost = []
        server.now += 60
        await sync()
        let two = server.states["competitions"]!.json
        server.now += 60
        server.states["competitions"] = .init(json: Data("[]".utf8), updatedAt: now)
        server.now += 60
        await sync()
        XCTAssertEqual(games, [])
        server.now += 60
        server.states["competitions"] = .init(json: two, updatedAt: now)
        server.now += 60
        await sync()
        XCTAssertEqual(games, ["a", "b"], "an untouched phone takes the newer copy")
        XCTAssertEqual(server.states["competitions"]!.json, two, "and never overwrites it")
    }

    func testAnUntouchedFirstUploadWithAClockAheadYields() async {
        game("a")
        server.answerLost = ["pushState"]
        await sync(now.addingTimeInterval(day))
        server.answerLost = []
        server.states["competitions"]?.updatedAt = now
        server.now += 60
        server.states["competitions"] = .init(json: Data("[]".utf8), updatedAt: now)
        server.now += 60
        await sync(now.addingTimeInterval(day))
        XCTAssertEqual(games, [], "another phone's newer copy stays")
    }

    /// "Log out anyway" while a workout's deletion is still on its way: the deleted athlete is never read again.
    func testALogOutDuringAWorkoutDeletionStopsTheSync() async {
        game("a")
        await sync()
        CloudSync.discard(sessionClientId: "w1")
        server.before = { [self] name in
            if name == "deleteSession" { context.delete(athlete) }
        }
        server.calls = []
        let reached = await sync()
        XCTAssertFalse(reached)
        XCTAssertFalse(server.calls.contains("fetchState"))
    }

    /// iCloud Keychain hasn't brought the key yet, and only some private groups are in the backup.
    func testNoSecondKeyWhileTheBackupIsSealedWithTheFirst() async {
        UserDefaults.standard.set("x", forKey: "safety.pain")
        await sync()
        XCTAssertEqual(CloudSeal.keysMade, 1)
        let first = CloudSeal.keychain
        newPhone()
        CloudSeal.keychain = nil
        server.now += 60
        await sync()
        XCTAssertEqual(CloudSeal.keysMade, 1, "a second key would replace the first in iCloud Keychain")
        CloudSeal.keychain = first
        server.now += 60
        await sync()
        XCTAssertEqual(UserDefaults.standard.string(forKey: "safety.pain"), "x")
    }

    /// Written while waiting for the key: joined with the backup, not replaced by it.
    func testWhatWasWrittenWithoutTheKeyStays() async {
        UserDefaults.standard.set("one", forKey: "campus.learned")
        await sync()
        let key = CloudSeal.keychain
        newPhone()
        CloudSeal.keychain = nil
        server.now += 60
        await sync()
        UserDefaults.standard.set("two", forKey: "campus.learned")
        server.now += 60
        await sync()
        CloudSeal.keychain = key
        server.now += 60
        await sync()
        XCTAssertEqual(UserDefaults.standard.string(forKey: "campus.learned"), "one,two")
        XCTAssertTrue(String(decoding: CloudSeal.open(server.states["settings.campus"]!.json, key: key!)!, as: UTF8.self).contains("one,two"))
    }

    /// Log out asks this before it deletes anything.
    func testLogOutHearsOfADocumentTheServerLeftOut() async {
        game("a")
        server.refuses = ["competitions"]
        let reached = await sync()
        XCTAssertTrue(reached)
        XCTAssertEqual(CloudSync.leftOut, ["competitions"])
        server.refuses = []
        await sync()
        XCTAssertEqual(CloudSync.leftOut, [])
    }

    func testLogOutHearsOfPrivateNotesWithoutAKey() async {
        UserDefaults.standard.set("x", forKey: "safety.pain")
        await sync()
        newPhone()
        CloudSeal.keychain = nil
        await sync()
        XCTAssertEqual(CloudSync.leftOut, [], "nothing of its own yet")
        UserDefaults.standard.set("y", forKey: "safety.pain")
        await sync()
        XCTAssertEqual(CloudSync.leftOut, ["settings.safety"])
    }

    /// Deleted without internet: the server hears of it at the next sync.
    func testAWorkoutDeletedOfflineLeavesTheBackup() async {
        let session = workout("w")
        let queue = SyncQueue(apiClient: APIClient(server), tokenStore: KeychainTokenStore(), modelContext: context)
        await queue.drainPendingSessions()
        XCTAssertNotNil(server.sessions["w"])
        CloudSync.discard(sessionClientId: "w")
        context.delete(session)
        await sync()
        XCTAssertNil(server.sessions["w"])
        XCTAssertEqual(server.calls.filter { $0 == "deleteSession" }.count, 1)
        await sync()
        XCTAssertEqual(server.calls.filter { $0 == "deleteSession" }.count, 1, "said once")
    }

    /// One deletion the server won't or can't do never holds up the backup or the other deletions.
    func testARefusedWorkoutDeletionNeverBlocksTheBackup() async {
        for (status, leftOut) in [(400, Set<String>()), (404, []), (500, ["workouts"]), (429, ["workouts"])] {
            CloudSync.discard(sessionClientId: "bad-\(status)")
            server.before = { if $0 == "deleteSession" { throw APIClient.APIError.http(status: status, code: nil) } }
            game("game-\(status)")
            let reached = await sync()
            XCTAssertTrue(reached)
            XCTAssertTrue(String(decoding: server.states["competitions"]!.json, as: UTF8.self).contains("game-\(status)"))
            XCTAssertEqual(CloudSync.leftOut, leftOut, "\(status)")
            server.now += 60
        }
        server.before = { _ in }
        await sync()
        XCTAssertEqual(CloudSync.leftOut, [], "the ones that waited went through")
    }

    /// The Watch (or an upload that was under way) brought a deleted workout back to the server.
    func testADeletedWorkoutTheServerStillSendsIsDeletedAgain() async {
        let session = workout("w")
        await SyncQueue(apiClient: APIClient(server), tokenStore: KeychainTokenStore(), modelContext: context).drainPendingSessions()
        let copy = server.sessions["w"]
        CloudSync.discard(sessionClientId: "w")
        context.delete(session)
        await sync()
        server.sessions["w"] = copy
        await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: APIClient(server), full: true, tokenStore: KeychainTokenStore(), now: now)
        XCTAssertEqual(athlete.sessions.count, 0)
        await sync()
        XCTAssertNil(server.sessions["w"])
    }

    /// This phone was in a drawer for two months; the other one went on logging.
    func testAPhoneThatWasAwayGetsEveryWorkoutItMissed() async {
        let client = APIClient(server)
        func pull() async { await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: client, full: false, tokenStore: KeychainTokenStore(), now: now) }
        await pull()
        let start = now
        server.now += 60 * day
        try? await client.syncSession(.init(session: .init(clientId: "missed", startedAt: start.addingTimeInterval(20 * day), endedAt: start.addingTimeInterval(20 * day + 60),
                                                           sessionRPE: 5, minutes: 1, source: "PHONE", plannedSessionId: nil, healthKitWorkoutId: nil), sets: []), sessionToken: "token")
        await pull()
        XCTAssertEqual(athlete.sessions.map(\.clientId), ["missed"])
    }

    /// Log out while "Delete twin" is on its way: the next account on this phone keeps its twin.
    func testADeletionNeverReachesTheNextAccount() async {
        CloudSync.twinDeletedAt = now
        server.before = { [self] name in
            guard name == "pushMarker" else { return }
            context.delete(athlete)
            UserDefaults.standard.removeObject(forKey: "cloud.twinDeletedAt")
        }
        let reached = await sync()
        XCTAssertFalse(reached)
        XCTAssertNil(CloudSync.twinMarkerDone, "nothing of the last athlete is written after the log out")
    }

    // MARK: The sign-in ends (phase 2)

    private final class Store: TokenStore, @unchecked Sendable {
        var token: String?
        init(_ token: String?) { self.token = token }
        func save(_ t: String) { token = t }
        func read() -> String? { token }
        func delete() { token = nil }
    }

    /// A token of the server's shape for an account.
    private func token(_ account: String, _ n: Int = 1) -> String {
        Data("{\"sub\":\"\(account)\",\"iat\":\(n)}".utf8).base64EncodedString().replacingOccurrences(of: "=", with: "") + ".signature"
    }

    private func sync(with store: Store) async -> Bool {
        await CloudSync.sync(athlete: athlete, context: context, apiClient: APIClient(server), tokenStore: store, now: now)
    }

    private func status(_ store: Store) -> BackupStatus { CloudSync.status(athlete: athlete, tokenStore: store, now: now) }

    private func refuse(_ code: String?, _ http: Int = 401) { server.before = { _ in throw APIClient.APIError.http(status: http, code: code) } }

    func testEveryWayABackupStopsIsToldApart() async {
        let store = Store(token("account"))
        game("a")
        XCTAssertEqual(status(store), .waiting(lastComplete: nil))
        _ = await sync(with: store)
        XCTAssertEqual(status(store), .saved(now))
        let saved = now
        for (code, http, problem) in [("signed_out", 401, BackupProblem.signedOut), ("account_gone", 401, .accountGone), ("expired", 401, .signInExpired),
                                      ("bad_signature", 401, .signInExpired), ("parent_consent_needed", 451, .parentNeeded), ("oops", 503, .server)] {
            BackupHealth.reached(complete: true, now: saved)
            refuse(code, http)
            let reached = await sync(with: store)
            XCTAssertFalse(reached)
            XCTAssertEqual(status(store), .stopped(problem, since: now, lastComplete: saved), code)
        }
        BackupHealth.reached(complete: true, now: saved)
        server.before = { _ in throw APIClient.APIError.transport(underlying: URLError(.notConnectedToInternet)) }
        _ = await sync(with: store)
        XCTAssertEqual(status(store), .stopped(.offline, since: now, lastComplete: saved))
        // A request that was only cancelled says nothing.
        BackupHealth.reached(complete: true, now: saved)
        server.before = { _ in throw APIClient.APIError.transport(underlying: URLError(.cancelled)) }
        _ = await sync(with: store)
        XCTAssertEqual(status(store), .saved(saved))
    }

    func testNoConnectionNeverHidesAnEndedSignInAndSuccessEndsIt() async {
        let store = Store(token("account"))
        refuse("signed_out")
        _ = await sync(with: store)
        server.before = { _ in throw APIClient.APIError.transport(underlying: URLError(.notConnectedToInternet)) }
        _ = await sync(with: store)
        XCTAssertEqual(BackupHealth.load().problem, .signedOut)
        server.before = { _ in }
        _ = await sync(with: store)
        XCTAssertNil(BackupHealth.load().problem)
    }

    /// "Saved" is never said while something waits: a workout, an edit, a document the server left out.
    func testNothingIsCalledSavedWhileSomethingWaits() async {
        let store = Store(token("account"))
        _ = await sync(with: store)
        let saved = now
        XCTAssertEqual(status(store), .saved(saved))
        game("a")
        XCTAssertEqual(status(store), .waiting(lastComplete: saved))
        server.refuses = ["competitions"]
        _ = await sync(with: store)
        XCTAssertEqual(status(store), .waiting(lastComplete: saved))
        server.refuses = []
        _ = await sync(with: store)
        XCTAssertEqual(status(store), .saved(saved))
        _ = workout("w")
        XCTAssertEqual(status(store), .waiting(lastComplete: saved))
        store.token = nil
        XCTAssertEqual(status(store), .stopped(.signInExpired, since: now, lastComplete: saved))
    }

    private func signInAgain(_ store: Store, account: String = "account", apple: String = "apple", token new: String) async -> SignInAgain.Outcome {
        await SignInAgain.finish(athlete: athlete, context: context, apiClient: APIClient(server), tokenStore: store, now: now) {
            .init(sessionToken: new, athlete: .init(id: account, appleUserId: apple))
        }
    }

    /// Logged out from another device with work on the phone; part of it had arrived before its answer got lost.
    func testSigningInAgainBringsEverythingUpOnce() async {
        let store = Store(token("account"))
        game("a")
        _ = await sync(with: store)
        game("b")
        let queue = SyncQueue(apiClient: APIClient(server), tokenStore: store, modelContext: context)
        _ = workout("arrived")
        server.answerLost = ["syncSession", "pushState"]
        _ = await queue.drainPendingSessions()
        _ = await sync(with: store)
        server.answerLost = []
        for id in ["w1", "w2", "w3"] { _ = workout(id) }
        refuse("signed_out")
        server.calls = []
        let drained = await queue.drainPendingSessions()
        XCTAssertEqual(drained.failed, 4, "all of them wait")
        XCTAssertEqual(server.calls.count, 1, "and the server isn't asked again for each")
        _ = await sync(with: store)
        server.before = { _ in }
        server.now += 60
        let outcome = await signInAgain(store, token: token("account", 2))
        XCTAssertEqual(outcome, .resumed(saved: true))
        XCTAssertEqual(store.token, token("account", 2))
        XCTAssertEqual(server.sessions.keys.sorted(), ["arrived", "w1", "w2", "w3"])
        XCTAssertEqual(games, ["a", "b"])
        XCTAssertEqual(athlete.sessions.count, 4)
        XCTAssertEqual(status(store), .saved(now))
    }

    func testAnotherAccountGetsNothingAndChangesNothing() async {
        let store = Store(token("account"))
        game("a")
        refuse("expired")
        _ = await sync(with: store)
        server.before = { _ in }
        server.calls = []
        for (id, apple) in [("other", "other-apple"), ("other", "apple"), ("account", "other-apple")] {
            let outcome = await signInAgain(store, account: id, apple: apple, token: token(id, 9))
            XCTAssertEqual(outcome, .otherAccount)
        }
        XCTAssertEqual(store.token, token("account"), "the other sign-in isn't kept")
        XCTAssertEqual(server.signedOut.count, 3, "and ends at once")
        XCTAssertEqual(Set(server.calls), ["signOut"])
        XCTAssertEqual(games, ["a"])
        XCTAssertEqual(BackupHealth.load().problem, .signInExpired)
    }

    func testADeletedAccountIsNeverMadeAnew() async {
        let store = Store(token("account"))
        game("a")
        let outcome = await SignInAgain.finish(athlete: athlete, context: context, apiClient: APIClient(server), tokenStore: store, now: now) {
            throw APIClient.APIError.http(status: 400, code: "missing_birth_date")
        }
        XCTAssertEqual(outcome, .noAccount)
        XCTAssertEqual(games, ["a"])
        XCTAssertEqual(server.calls, [])
    }

    /// Even if a foreign sign-in were stored: nothing of this athlete goes up with it, nothing comes down.
    func testAForeignSignInSendsNothing() async {
        let store = Store(token("other"))
        game("a")
        _ = workout("w")
        let queue = SyncQueue(apiClient: APIClient(server), tokenStore: store, modelContext: context)
        _ = await queue.drainPendingSessions()
        let reached = await sync(with: store)
        await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: APIClient(server), full: true, tokenStore: store, now: now)
        XCTAssertFalse(reached)
        XCTAssertEqual(server.calls, [])
        XCTAssertEqual(BackupHealth.load().problem, .otherAccount)
    }

    /// A sync is under way; the athlete logs out and someone else signs in on this phone before each of its answers comes.
    func testALateAnswerNeverTouchesTheNextAccount() async {
        for request in ["fetchState", "pushState", "deleteState", "pushMarker", "fetchSessions"] {
            for failing in [false, true] {
                newPhone()
                server = FakeServer()
                server.states["competitions"] = .init(json: Data("[]".utf8), updatedAt: now.addingTimeInterval(-60))
                let store = Store(token("account"))
                game("old")
                if request == "deleteState" { CloudSync.pendingDeletes = ["settings.campus"] }
                if request == "pushMarker" { CloudSync.twinDeletedAt = now }
                let old = athlete, oldContext = context
                var switched = false
                server.before = { [self] name in
                    guard name == request, !switched else { return }
                    switched = true
                    old.isDeleted = true
                    old.modelContext = nil
                    newPhone()
                    athlete.id = "next"
                    athlete.appleUserId = "next-apple"
                    store.token = token("next")
                    if failing { throw APIClient.APIError.http(status: 401, code: "signed_out") }
                }
                let client = APIClient(server)
                _ = await CloudSync.sync(athlete: old, context: oldContext, apiClient: client, tokenStore: store, now: now)
                await CloudSync.restoreRows(athlete: old, context: oldContext, apiClient: client, full: true, tokenStore: store, now: now)
                if request == "fetchSessions", !switched {
                    await CloudSync.restoreRows(athlete: old, context: oldContext, apiClient: client, full: true, tokenStore: Store(token("account")), now: now)
                }
                XCTAssertTrue(switched, request)
                XCTAssertEqual(games, [], request)
                XCTAssertNil(BackupHealth.load().problem, "\(request): the old answer says nothing about the new sign-in")
                XCTAssertNil(BackupHealth.load().lastComplete, request)
                XCTAssertNil(UserDefaults.standard.data(forKey: "cloud.meta"), request)
            }
        }
    }

    // MARK: The day status is sealed

    private func setDay(_ status: String?) { UserDefaults.standard.set(status.map { Data("{\"status\":\"\($0)\",\"from\":1}".utf8) }, forKey: "dayStatus.v1") }
    private var dayStatus: String? {
        UserDefaults.standard.data(forKey: "dayStatus.v1").flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }?["status"] as? String
    }
    private func readable(_ text: String) -> Bool { server.states.values.contains { String(decoding: $0.json, as: UTF8.self).contains(text) } }
    private let olderApp = { (status: String, unit: String) in
        Data("{\"dayStatus.v1\":{\"data\":\"\(Data("{\"status\":\"\(status)\",\"from\":1}".utf8).base64EncodedString())\"},\"weightUnit\":{\"string\":\"\(unit)\"}}".utf8)
    }

    func testTheDayStatusIsNeverReadableOnTheServerAndReachesASecondPhone() async {
        for status in ["sick", "concussion"] {
            newPhone()
            server.states = [:]
            setDay(status)
            UserDefaults.standard.set("x", forKey: "dayStatus.planned.v1")
            await sync()
            XCTAssertFalse(readable("dayStatus"))
            newPhone()
            server.now += 60
            await sync()
            XCTAssertEqual(dayStatus, status)
            XCTAssertEqual(UserDefaults.standard.string(forKey: "dayStatus.planned.v1"), "x")
            // Cleared here: gone everywhere, and it doesn't come back.
            setDay(nil)
            server.now += 60
            await sync()
            newPhone()
            await sync()
            XCTAssertNil(dayStatus)
        }
    }

    /// A new phone finds only the readable copy of an older build: the pause comes along, and the copy is replaced.
    func testAnOlderCopyIsTakenOverAndCleaned() async {
        server.states["settings.app"] = .init(json: olderApp("concussion", "kg"), updatedAt: now.addingTimeInterval(-60))
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
        XCTAssertEqual(UserDefaults.standard.string(forKey: "weightUnit"), "kg")
        XCTAssertFalse(readable("dayStatus"))
        server.now += 60
        await sync()
        newPhone()
        server.now += 60
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
    }

    /// The update itself is no edit: another phone's newer setting stays, and so does this phone's pause.
    func testUpdatingTheAppLosesNothing() async {
        setDay("concussion")
        UserDefaults.standard.set("kg", forKey: "weightUnit")
        let at = now
        let before = olderApp("concussion", "kg")
        server.states["settings.app"] = .init(json: olderApp("concussion", "lb"), updatedAt: at.addingTimeInterval(30))
        server.states["settings.safety"] = nil
        let meta = ["settings.app": CloudSync.Meta(hash: CloudSync.digest(before), updatedAt: at)]
        UserDefaults.standard.set(try? JSONEncoder().encode(meta), forKey: "cloud.meta")
        server.now += 60
        await sync()
        XCTAssertEqual(UserDefaults.standard.string(forKey: "weightUnit"), "lb")
        XCTAssertEqual(dayStatus, "concussion")
        XCTAssertFalse(readable("dayStatus"))
    }

    /// A sealed copy from an older build knows nothing of the day status: taking it must not clear a pause, and the pause goes up.
    func testAnOlderSealedCopyNeverClearsAPause() async throws {
        await sync()
        UserDefaults.standard.set("old", forKey: "safety.note")
        server.now += 60
        await sync()
        let sealed = try XCTUnwrap(server.states["settings.safety"])
        setDay("concussion")
        server.now += 60
        let key = try XCTUnwrap(CloudSeal.key())
        let other = try XCTUnwrap(CloudSeal.seal(Data("{\"safety.note\":{\"string\":\"new\"}}".utf8), key: key))
        server.states["settings.safety"] = .init(json: other, updatedAt: now.addingTimeInterval(90))
        XCTAssertNotEqual(sealed.json, other)
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
        server.now += 120
        await sync()
        newPhone()
        server.now += 60
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
        XCTAssertEqual(UserDefaults.standard.string(forKey: "safety.note"), "new")
    }

    /// A guest signs in to an account that still has an older build's readable copy: joined, and not written back readable.
    func testAGuestMergeNeverWritesTheDayStatusBackReadable() async {
        for (here, there, expected) in [(nil, "concussion", "concussion"), ("sick", "concussion", "concussion"), ("concussion", "sick", "concussion"), (nil, "sick", "sick")] as [(String?, String, String)] {
            newPhone()
            server.states = ["settings.app": .init(json: olderApp(there, "kg"), updatedAt: now.addingTimeInterval(-60))]
            setDay(here)
            GuestMerge.begin()
            await sync()
            server.now += 60
            await sync()
            XCTAssertEqual(dayStatus, expected, "\(here ?? "nothing") and \(there)")
            XCTAssertFalse(readable("dayStatus"), "\(here ?? "nothing") and \(there)")
        }
    }

    /// Two phones, one not updated yet: its readable copies can add a head-injury pause here, never clear one.
    func testAPhoneThatIsNotUpdatedNeverClearsAPauseHere() async {
        setDay("concussion")
        await sync()
        for (n, status) in ["sick", "travel", "concussion"].enumerated() {
            server.now += 60
            server.states["settings.app"] = .init(json: olderApp(status, "u\(n)"), updatedAt: now)
            server.now += 60
            await sync()
            XCTAssertEqual(dayStatus, "concussion")
            XCTAssertEqual(UserDefaults.standard.string(forKey: "weightUnit"), "u\(n)")
            XCTAssertFalse(readable("dayStatus"))
        }
        server.now += 60
        server.states["settings.app"] = .init(json: Data("{\"weightUnit\":{\"string\":\"kg\"}}".utf8), updatedAt: now)
        server.now += 60
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
    }

    // MARK: Two phones, one account (the three-way merge in the real sync)

    private final class Phone {
        var values: [String: Any] = [:], context = ModelContext(), athlete = Athlete(), skew: TimeInterval = 0
    }

    private func put(_ values: [String: Any]) {
        for key in UserDefaults.standard.dictionaryRepresentation().keys { UserDefaults.standard.removeObject(forKey: key) }
        for (key, value) in values { UserDefaults.standard.set(value, forKey: key) }
    }

    private func on(_ phone: Phone, _ work: () async -> Void) async {
        put(phone.values)
        (context, athlete) = (phone.context, phone.athlete)
        await work()
        phone.values = UserDefaults.standard.dictionaryRepresentation()
    }

    private func newPair() -> [Phone] {
        (0..<2).map { _ in
            newPhone()
            let phone = Phone()
            (phone.context, phone.athlete, phone.values) = (context, athlete, UserDefaults.standard.dictionaryRepresentation())
            return phone
        }
    }

    private func delete(_ id: String) { athlete.competitions.filter { $0.id == id }.forEach { context.delete($0) } }

    func testTwoPhonesThatBothChangedTheGamesKeepBoth() async {
        let phones = newPair()
        await on(phones[0]) { game("a"); game("b"); await sync() }
        await on(phones[1]) { await sync(); game("second"); delete("a") }
        server.now += 60
        await on(phones[0]) { game("first"); await sync() }
        server.now += 60
        await on(phones[1]) { await sync(); XCTAssertEqual(games, ["b", "first", "second"]) }
        await on(phones[0]) { await sync(); XCTAssertEqual(games, ["b", "first", "second"]) }
    }

    /// Hundreds of histories: offline stretches, lost answers, a wrong clock, the other phone writing in the middle of an upload.
    func testRandomHistoriesOfTwoPhonesLoseNothing() async {
        struct Dice: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s ^ (s >> 29) } }
        var merges = 0
        for seed in 1...120 {
            var dice = Dice(s: UInt64(seed) &* 7919)
            server = FakeServer()
            CloudSeal.keychain = nil
            let phones = newPair()
            phones[1].skew = [0, 0, -7200, 90][Int.random(in: 0..<4, using: &dice)]
            var added: Set<String> = [], removed: Set<String> = [], learned: Set<String> = []
            for step in 0..<14 {
                server.now += Double.random(in: 1...5000, using: &dice)
                let who = Int.random(in: 0..<2, using: &dice), phone = phones[who]
                let id = "\(who)-\(step)", what = Int.random(in: 0..<8, using: &dice), pick = Int.random(in: 0..<100, using: &dice)
                let trouble = Int.random(in: 0..<6, using: &dice)
                await on(phone) {
                    switch what {
                    case 0...2: game(id); added.insert(id)
                    case 3: if !games.isEmpty { let gone = games[pick % games.count]; delete(gone); removed.insert(gone) }
                    case 4:
                        let all = (UserDefaults.standard.string(forKey: "campus.learned") ?? "").split(separator: ",").map(String.init) + [id]
                        UserDefaults.standard.set(all.joined(separator: ","), forKey: "campus.learned")
                        learned.insert(id)
                    default:
                        if trouble == 0 { server.answerLost = ["pushState"] }
                        if trouble == 1 { server.before = { _ in throw APIClient.APIError.transport(underlying: URLError(.timedOut)) } }
                        await sync(now.addingTimeInterval(phone.skew))
                        server.answerLost = []
                        server.before = { _ in }
                        merges += 1
                    }
                }
            }
            for _ in 0..<3 { for phone in phones { server.now += 60; await on(phone) { await sync(now.addingTimeInterval(phone.skew)) } } }
            for phone in phones {
                await on(phone) {
                    XCTAssertEqual(Set(games), added.subtracting(removed), "history \(seed)")
                    XCTAssertEqual(Set((UserDefaults.standard.string(forKey: "campus.learned") ?? "").split(separator: ",").map(String.init)), learned, "history \(seed)")
                }
            }
        }
        XCTAssertGreaterThan(merges, 300)
    }

    /// A pause after a head injury said on one phone outlives whatever the other phone saves that didn't know of it (kg to lb, a pain note).
    func testASecondPhoneNeverEndsAHeadInjuryPause() async {
        for other in ["weightUnit", "safety.note"] {
            server.states = [:]
            let phones = newPair()
            for phone in phones { await on(phone) { UserDefaults.standard.set("old", forKey: other); await sync() }; server.now += 60 }
            await on(phones[0]) { setDay("concussion") }
            await on(phones[1]) { UserDefaults.standard.set("new", forKey: other); await sync() }
            for _ in 0..<2 {
                for phone in phones {
                    server.now += 60
                    await on(phone) { await sync(); XCTAssertEqual(UserDefaults.standard.string(forKey: other), "new") }
                }
            }
            for phone in phones { await on(phone) { XCTAssertEqual(dayStatus, "concussion", other) } }
            // Ended by the athlete on the phone that knows of it: ended on both.
            await on(phones[1]) { setDay(nil); server.now += 60; await sync() }
            await on(phones[0]) { server.now += 60; await sync(); XCTAssertNil(dayStatus, other) }
        }
    }

    // MARK: A reset stays a reset (#24)

    private func learn(_ id: String) {
        UserDefaults.standard.set(((UserDefaults.standard.string(forKey: "campus.learned") ?? "").split(separator: ",").map(String.init) + [id]).joined(separator: ","), forKey: "campus.learned")
    }
    private var learnedHere: Set<String> { Set((UserDefaults.standard.string(forKey: "campus.learned") ?? "").split(separator: ",").map(String.init)) }
    private func resetCampus() async {
        for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix("campus.") { UserDefaults.standard.removeObject(forKey: key) }
        await CloudSync.deleteBackup(CloudSync.campusKey, apiClient: APIClient(server), tokenStore: KeychainTokenStore())
    }

    /// Also when a phone that was away uploads later, when answers get lost, when two phones reset, and when it is tapped in the middle of a sync.
    func testRandomHistoriesNeverBringBackWhatWasReset() async {
        struct Dice: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s ^ (s >> 29) } }
        var resets = 0
        for seed in 1...150 {
            var dice = Dice(s: UInt64(seed) &* 104729)
            server = FakeServer()
            server.resets = [CloudSync.campusKey: 0, CloudSync.twinKey: 0]
            CloudSeal.keychain = nil
            let phones = newPair()
            for phone in phones { server.now += 60; await on(phone) { await sync() } }
            /// What a phone had learned or seen when it reset: none of it may ever be anywhere again.
            var gone: Set<String> = []
            for step in 0..<14 {
                server.now += Double.random(in: 1...5000, using: &dice)
                let who = Int.random(in: 0..<2, using: &dice), what = Int.random(in: 0..<9, using: &dice), trouble = Int.random(in: 0..<8, using: &dice)
                await on(phones[who]) {
                    let fails: (String) async throws -> Void = { _ in throw APIClient.APIError.transport(underlying: URLError(.timedOut)) }
                    if trouble == 0 { server.before = fails }
                    if trouble == 1 { server.answerLost = ["deleteState"] }
                    if trouble == 2 { server.answerLost = ["pushState"] }
                    switch what {
                    case 0...3: learn("\(who)-\(step)")
                    case 4: gone.formUnion(learnedHere); resets += 1; await resetCampus()
                    case 5:
                        // Tapped while a sync is on its way.
                        var tapped = false
                        let at = trouble % 2 == 0 ? "fetchState" : "pushState"
                        let usual = server.before
                        server.before = { [self] name in
                            if name == at, !tapped { tapped = true; gone.formUnion(learnedHere); resets += 1; await resetCampus() }
                            try await usual(name)
                        }
                        await sync()
                    default: await sync()
                    }
                    server.before = { _ in }
                    server.answerLost = []
                }
            }
            for _ in 0..<4 { for phone in phones { server.now += 60; await on(phone) { await sync() } } }
            var ends: [Set<String>] = []
            for phone in phones { await on(phone) { ends.append(learnedHere) } }
            XCTAssertTrue(ends[0].isDisjoint(with: gone) && ends[1].isDisjoint(with: gone), "came back in history \(seed): \(ends[0].union(ends[1]).intersection(gone))")
            XCTAssertEqual(ends[0], ends[1], "history \(seed)")
        }
        XCTAssertGreaterThan(resets, 200)
    }

    func testAServerRestoredFromAnOlderBackupHearsOfTheResetAgain() async {
        server.resets = [CloudSync.campusKey: 0, CloudSync.twinKey: 0]
        learn("old")
        await sync()
        let before = server.states
        server.now += 60
        await resetCampus()
        learn("new")
        await sync()
        (server.states, server.resets) = (before, [CloudSync.campusKey: 0, CloudSync.twinKey: 0])
        server.now += 60
        await sync()
        XCTAssertEqual(learnedHere, ["new"])
        XCTAssertEqual(server.resets?[CloudSync.campusKey], 1)
        newPhone()
        await sync()
        XCTAssertEqual(learnedHere, ["new"])
    }

    func testWhatAGuestMadeIsNotWhatWasReset() async {
        server.resets = [CloudSync.campusKey: 3, CloudSync.twinKey: 0]
        learn("mine")
        GuestMerge.begin()
        await sync()
        server.now += 60
        await sync()
        XCTAssertEqual(learnedHere, ["mine"])
        newPhone()
        await sync()
        XCTAssertEqual(learnedHere, ["mine"])
    }

    // MARK: Found by the second reading


    private func open(_ key: String) -> [String: Any] {
        guard let d = server.states[key]?.json else { return [:] }
        let plain = CloudSeal.isEnvelope(d) ? CloudSeal.open(d, key: CloudSeal.key()!)! : d
        return (try? JSONSerialization.jsonObject(with: plain)) as? [String: Any] ?? [:]
    }
    private func sport(_ slug: String) { context.insert(AthleteSport(id: "p-" + slug, sportSlug: slug, positionSlug: nil, formatSlug: nil, seasonStart: now, seasonEnd: now, isPrimary: true, athlete: athlete)) }
    private let account = Data(#"[{"formatSlug":null,"id":"a-soccer","isPrimary":true,"positionSlug":null,"seasonEnd":1798761600,"seasonStart":1788220800,"sportSlug":"soccer"}]"#.utf8)

    func testANewPhoneDoesNotSendBackWhatItTook() async {
        server.states["sports"] = .init(json: account, updatedAt: now.addingTimeInterval(-500))
        let before = server.states["sports"]!.updatedAt
        await sync()
        XCTAssertEqual(server.states["sports"]!.updatedAt, before, "pushed back")
    }
    func testSetUpAgainOnANewPhoneTakesTheAccountsSports() async {
        server.states["sports"] = .init(json: account, updatedAt: now.addingTimeInterval(-500))
        sport("golf")
        await sync()
        XCTAssertEqual(athlete.sports.map(\.id), ["a-soccer"])
    }
    func testAnEarlierBuildsCopyNeverEndsAPause() async {
        setDay("concussion")
        await sync()
        // What an earlier build keeps of it: every safety. key, nothing of dayStatus.
        var old = open("settings.safety").filter { !$0.key.hasPrefix("dayStatus") }
        old["safety.note"] = ["string": "morning"]
        server.now += 60
        let d = try! JSONSerialization.data(withJSONObject: old)
        server.states["settings.safety"] = .init(json: CloudSeal.seal(d, key: CloudSeal.key()!)!, updatedAt: now)
        // Something else written here in between: joined with that copy, and still nobody said the pause is over.
        UserDefaults.standard.set("evening", forKey: "safety.other")
        server.now += 60
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
        server.now += 60
        await sync()
        XCTAssertNotNil(open("settings.safety")["dayStatus.v1"], "and the next phone finds it")
        XCTAssertNotNil(open("settings.safety")["safety.note"])
    }
    func testAJoinWhoseUploadFailedIsNotLost() async {
        server.states["competitions"] = .init(json: Data("[]".utf8), updatedAt: now.addingTimeInterval(-500))
        game("mine")
        server.before = { if $0 == "pushState" { throw APIClient.APIError.transport(underlying: URLError(.timedOut)) } }
        await sync()
        XCTAssertEqual(games, ["mine"])
        server.before = { _ in }
        server.now += 60
        await sync()
        XCTAssertEqual(games, ["mine"])
    }
    private func resetDuringFetch(deleteFails: Bool) async {
        learn("old")
        await sync()
        server.now += 60
        var tapped = false
        server.before = { [self] name in
            if name == "deleteState", deleteFails { throw APIClient.APIError.transport(underlying: URLError(.timedOut)) }
        }
        // The server has answered; the reset is tapped before the phone reads the answer.
        server.afterFetch = { [self] in if !tapped { tapped = true; await resetCampus() } }
        await sync()
        server.before = { _ in }
        server.afterFetch = {}
        for _ in 0..<2 { server.now += 60; await sync() }
        XCTAssertEqual(learnedHere, [])
        XCTAssertNil(open("settings.campus")["campus.learned"])
    }
    func testAResetDuringTheAnswerHoldsWithoutConnection() async { server.resets = [CloudSync.campusKey: 0, CloudSync.twinKey: 0]; await resetDuringFetch(deleteFails: true) }
    func testAResetDuringTheAnswerHoldsOnTodaysServer() async { await resetDuringFetch(deleteFails: false) }
    func testAResetDuringTheAnswerHolds() async { server.resets = [CloudSync.campusKey: 0, CloudSync.twinKey: 0]; await resetDuringFetch(deleteFails: false) }
    func testThePauseIsInABackupAtEveryMoment() async {
        server.states["settings.app"] = .init(json: olderApp("concussion", "kg"), updatedAt: now.addingTimeInterval(-60))
        await sync()
        XCTAssertTrue(open("settings.safety")["dayStatus.v1"] != nil || open("settings.app")["dayStatus.v1"] != nil, "in no backup")
    }
    func testAnEarlierBuildsPauseCountsUnderAnEditHere() async {
        UserDefaults.standard.set("kg", forKey: "weightUnit")
        let old = Data(#"{"weightUnit":{"string":"kg"}}"#.utf8)
        UserDefaults.standard.set(try? JSONEncoder().encode(["settings.app": CloudSync.Meta(hash: CloudSync.digest(old), updatedAt: now)]), forKey: "cloud.meta")
        server.states["settings.app"] = .init(json: olderApp("concussion", "kg"), updatedAt: now.addingTimeInterval(30))
        UserDefaults.standard.set("lb", forKey: "weightUnit")
        server.now += 60
        await sync(); server.now += 60; await sync()
        XCTAssertEqual(dayStatus, "concussion")
    }
    func testWithoutTheKeyTheEarlierCopyStays() async {
        CloudSeal.keychain = SymmetricKey(size: .bits256)
        server.states["settings.mindset"] = .init(json: CloudSeal.seal(Data("{}".utf8), key: CloudSeal.key()!)!, updatedAt: now.addingTimeInterval(-60))
        server.states["settings.app"] = .init(json: olderApp("concussion", "kg"), updatedAt: now.addingTimeInterval(-60))
        CloudSeal.keychain = nil
        await sync(); server.now += 60; await sync()
        XCTAssertTrue(readable("dayStatus") || server.states["settings.safety"] != nil, "in no backup")
    }
    func testAPhoneUpdatedLaterLearnsOfThePause() async {
        // The old build took the safety document (marker kept, status ignored), then the app is updated.
        setDay("concussion"); await sync()
        for name in ["dayStatus.v1", "dayStatus.here", "cloud.dayStatusCompared"] { UserDefaults.standard.removeObject(forKey: name) }
        var meta = try! JSONDecoder().decode([String: CloudSync.Meta].self, from: UserDefaults.standard.data(forKey: "cloud.meta")!)
        meta["settings.safety"]!.hash = CloudSync.digest(CloudSync.export("settings.safety", athlete: athlete, now: now))
        UserDefaults.standard.set(try? JSONEncoder().encode(meta), forKey: "cloud.meta")
        for _ in 0..<2 { server.now += 60; await sync() }
        XCTAssertEqual(dayStatus, "concussion")
    }

    func testNotesWrittenWithoutTheKeySurviveAFailedUpload() async {
        let key = SymmetricKey(size: .bits256)
        server.states["settings.safety"] = .init(json: CloudSeal.seal(Data(#"{"safety.note":{"string":"old"}}"#.utf8), key: key)!, updatedAt: now.addingTimeInterval(-500))
        UserDefaults.standard.set("pain", forKey: "safety.mine")
        await sync()
        CloudSeal.keychain = key
        server.before = { if $0 == "pushState" { throw APIClient.APIError.transport(underlying: URLError(.timedOut)) } }
        server.now += 60; await sync()
        server.before = { _ in }
        server.now += 60; await sync()
        XCTAssertEqual(UserDefaults.standard.string(forKey: "safety.mine"), "pain")
    }
    /// Updated with a "normal" day from before: the pause in the sealed copy counts, and it stays there.
    func testAPhoneUpdatedWithItsOwnNormalDayTakesThePause() async {
        setDay("concussion"); await sync()
        setDay("normal")
        UserDefaults.standard.removeObject(forKey: "dayStatus.here")
        UserDefaults.standard.removeObject(forKey: "cloud.dayStatusCompared")
        for _ in 0..<2 { server.now += 60; await sync() }
        XCTAssertEqual(dayStatus, "concussion")
        newPhone()
        await sync()
        XCTAssertEqual(dayStatus, "concussion")
        // Ended here by the athlete: that counts from now on.
        setDay("normal")
        for _ in 0..<2 { server.now += 60; await sync() }
        XCTAssertEqual(dayStatus, "normal")
    }
}
