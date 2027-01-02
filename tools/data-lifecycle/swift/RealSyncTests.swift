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
}
