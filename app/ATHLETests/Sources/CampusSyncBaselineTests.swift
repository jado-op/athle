import CryptoKit
import SwiftData
import XCTest

/// How Campus progress behaves across phones TODAY, before Phase 3.2B (#13, #24, #25). Test-only: nothing here
/// changes the app. Each known gap is an expected failure of the behaviour 3.2B must deliver; once 3.2B
/// delivers it, the strict expectation fails and the wrapper is removed.
@MainActor
final class CampusSyncBaselineTests: XCTestCase {
    override func setUp() {
        super.setUp()
        clear()
    }

    override func tearDown() {
        StubURLProtocol.handler = nil
        clear()
        super.tearDown()
    }

    private func clear() {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys
        where ["cloud.meta", "cloud.sending", "cloud.waitingForKey", "cloud.pendingDeletes", "cloud.mealsRetired"].contains(key) || key.hasPrefix("campus.") || key.hasPrefix("benchmark.") {
            defaults.removeObject(forKey: key)
        }
    }

    /// The server's rule (`backend/src/routes/state.js`): a write lands when its time is newer or no row exists.
    private final class Server: @unchecked Sendable {
        private let lock = NSLock()
        private var rows: [String: [String: Any]] = [:]

        subscript(key: String) -> [String: Any]? {
            get { lock.lock(); defer { lock.unlock() }; return rows[key] }
            set { lock.lock(); defer { lock.unlock() }; rows[key] = newValue }
        }

        func answer(_ request: URLRequest) throws -> (HTTPURLResponse, Data) {
            lock.lock(); defer { lock.unlock() }
            var reply = rows
            if request.httpMethod == "PUT" {
                let sent = (Self.body(of: request)["states"] as? [String: [String: Any]]) ?? [:]
                for (key, doc) in sent {
                    let old = rows[key].flatMap { APIClient.parseTimestamp($0["updatedAt"] as? String ?? "") }
                    let new = APIClient.parseTimestamp(doc["updatedAt"] as? String ?? "") ?? .distantPast
                    if old.map({ $0 < new }) ?? true { rows[key] = doc }
                }
                reply = rows.filter { sent[$0.key] != nil }
            }
            let data = try JSONSerialization.data(withJSONObject: ["states": reply])
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, data)
        }

        private static func body(of request: URLRequest) -> [String: Any] {
            var data = request.httpBody ?? Data()
            if data.isEmpty, let stream = request.httpBodyStream {
                stream.open()
                var buffer = [UInt8](repeating: 0, count: 4096)
                while stream.hasBytesAvailable {
                    let read = stream.read(&buffer, maxLength: buffer.count)
                    if read <= 0 { break }
                    data.append(buffer, count: read)
                }
                stream.close()
            }
            return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        }
    }

    /// One phone and its server. `campus.` is used when the simulator's Keychain gives a backup key; without
    /// one the same steps run on a plain group, which goes through the same merge code.
    private struct Phone {
        let athlete: Athlete
        let context: ModelContext
        let client: APIClient
        let tokens = InMemoryTokenStore(token: "tok")
        @MainActor func sync(_ now: Date) async -> Bool {
            await CloudSync.sync(athlete: athlete, context: context, apiClient: client, tokenStore: tokens, now: now)
        }
    }

    private func makePhone(_ server: Server) throws -> Phone {
        StubURLProtocol.handler = { try server.answer($0) }
        UserDefaults.standard.set(true, forKey: "cloud.mealsRetired")
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "sub-campus-baseline", birthDate: Date(timeIntervalSince1970: 1_262_304_000))
        context.insert(athlete)
        let client = APIClient(baseURL: URL(string: "https://example.invalid")!, session: StubURLProtocol.makeSession())
        return Phone(athlete: athlete, context: context, client: client)
    }

    private func group() -> (document: String, key: String) {
        let sealed = CloudSeal.key() != nil
        print("CampusSyncBaseline: group \(sealed ? "campus (sealed)" : "benchmark (no Keychain here)")")
        return sealed ? ("settings.campus", CampusProgress.learnedKey) : ("settings.benchmark", "benchmark.baselineTest")
    }

    /// #24: "Reset Campus" on one phone removes the server's row. The athlete's other phone, online and
    /// unchanged, uploads its old copy again on its next sync, so the reset undoes itself.
    func testKnownGapAResetOnOnePhoneIsUndoneByTheOther() async throws {
        let server = Server()
        let phone = try makePhone(server)
        let (document, key) = group()
        UserDefaults.standard.set("adaptation,ps-routines", forKey: key)
        let start = Date(timeIntervalSince1970: 1_797_800_000)
        let first = await phone.sync(start)
        XCTAssertTrue(first)
        XCTAssertNotNil(server[document], "backed up")

        server[document] = nil   // the other phone's reset reached the server
        let second = await phone.sync(start.addingTimeInterval(60))
        XCTAssertTrue(second)

        XCTExpectFailure("#24: no reset marker for Campus") {
            XCTAssertNil(server[document], "a reset stays a reset")
        }
    }

    /// #25: two phones each finish a lesson before syncing. The whole document is replaced, so one is lost.
    func testKnownGapParallelProgressKeepsOnlyOnePhonesLessons() async throws {
        let server = Server()
        let phone = try makePhone(server)
        let (document, key) = group()
        let defaults = UserDefaults.standard
        let start = Date(timeIntervalSince1970: 1_797_800_000)
        defaults.set("adaptation", forKey: key)
        _ = await phone.sync(start)
        let baseMeta = defaults.object(forKey: "cloud.meta")
        let baseRow = server[document]

        // Phone A finishes ps-routines and syncs.
        defaults.set("adaptation,ps-routines", forKey: key)
        _ = await phone.sync(start.addingTimeInterval(60))
        XCTAssertNotEqual(baseRow?["updatedAt"] as? String, server[document]?["updatedAt"] as? String)

        // Phone B, still at the first sync, finishes sr-consistency a little later, then syncs.
        defaults.set(baseMeta, forKey: "cloud.meta")
        defaults.set("adaptation,sr-consistency", forKey: key)
        _ = await phone.sync(start.addingTimeInterval(120))
        // Phone A syncs again and takes the server's copy.
        defaults.removeObject(forKey: "cloud.meta")
        _ = await phone.sync(start.addingTimeInterval(180))

        let lessons = CampusProgress.learned(defaults.string(forKey: key) ?? "")
        XCTAssertTrue(lessons.contains("sr-consistency"))
        XCTExpectFailure("#25: last write wins for the whole group") {
            XCTAssertTrue(lessons.contains("ps-routines"), "both phones' lessons survive")
        }
    }

    /// "Which updated lessons were reopened" is a dictionary, which the backup format can't carry: it is never
    /// uploaded, so on a new phone the "Updated" marks come back.
    func testKnownGapReopenedLessonMarksAreNotBackedUp() {
        let name = "CampusSyncBaselineTests.revision"
        let suite = UserDefaults(suiteName: name)!
        suite.removePersistentDomain(forName: name)
        defer { suite.removePersistentDomain(forName: name) }
        suite.set("adaptation", forKey: CampusProgress.learnedKey)
        CampusRevisionSeen.markSeen("adaptation", revision: 3, defaults: suite)
        XCTAssertEqual(CampusRevisionSeen.seen("adaptation", defaults: suite), 3)

        let backup = CloudSync.exportSettings(group: "campus", suite)
        XCTAssertNotNil(backup[CampusProgress.learnedKey])
        XCTExpectFailure("dictionaries are not a SettingValue") {
            XCTAssertNotNil(backup[CampusRevisionSeen.key], "backed up")
        }
        CloudSync.applySettings(backup, group: "campus", to: suite)
        // Half of this gap is closed (#40): a dictionary the backup doesn't carry is no longer deleted on this phone.
        XCTAssertEqual(CampusRevisionSeen.seen("adaptation", defaults: suite), 3, "kept on this phone")
    }
}
