import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Signing in as a guest to an account with data loses nothing on either side (B181).
final class GuestMergeTests: XCTestCase {
    private func data(_ json: String) -> Data { Data(json.utf8) }
    private func object(_ data: Data?) throws -> Any { try JSONSerialization.jsonObject(with: XCTUnwrap(data), options: [.fragmentsAllowed]) }

    private func blob(_ json: String) -> String { "{\"data\":\"\(data(json).base64EncodedString())\"}" }

    /// One setting merged, its stored value back as JSON.
    private func setting(_ key: String, phone: String, account: String, ids: [String: String] = [:]) throws -> [String: Any] {
        let merged = GuestMerge.merged("settings.x", phone: data("{\"\(key)\":\(phone)}"), account: data("{\"\(key)\":\(account)}"), gameIDs: ids)
        let all = try XCTUnwrap(object(merged) as? [String: Any])
        return try XCTUnwrap(all[key] as? [String: Any])
    }

    private func value(_ key: String, phone: String, account: String, ids: [String: String] = [:]) throws -> Any {
        let stored = try XCTUnwrap(try setting(key, phone: blob(phone), account: blob(account), ids: ids)["data"] as? String)
        return try object(Data(base64Encoded: stored))
    }

    func testSportsAreJoinedBySportWithOneMainSport() throws {
        let merged = GuestMerge.merged("sports", phone: data("""
            [{"id":"p1","sportSlug":"soccer","isPrimary":true,"seasonStart":2},{"id":"p2","sportSlug":"golf","isPrimary":false,"seasonStart":3}]
            """), account: data("""
            [{"id":"a1","sportSlug":"soccer","isPrimary":false,"seasonStart":1.5},{"id":"a2","sportSlug":"tennis","isPrimary":true,"seasonStart":1}]
            """))
        let all = try XCTUnwrap(object(merged) as? [[String: Any]])
        XCTAssertEqual(all.compactMap { $0["id"] as? String }, ["a1", "a2", "p2"])
        XCTAssertEqual(all.filter { $0["isPrimary"] as? Bool == true }.count, 1)
        XCTAssertEqual(all[0]["seasonStart"] as? Double, 1.5)
        XCTAssertNil(all[0]["seasonStart"] as? String)
    }

    func testAnAccountWithoutSportsKeepsThePhones() throws {
        let phone = "[{\"id\":\"p1\",\"isPrimary\":true,\"sportSlug\":\"golf\"}]"
        XCTAssertEqual(GuestMerge.merged("sports", phone: data(phone), account: data("[]")), data(phone))
    }

    func testTheSameGameStaysOnceAndTwoGamesOnOneDayStayTwo() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let noon = 1_798_027_200.0 // 2026-12-23 12:00 UTC
        let phone = data("""
            [{"id":"p1","sportSlug":"soccer","kind":"game","date":\(noon),"isHome":true,"notes":"Bring the white kit"},
             {"id":"p2","sportSlug":"soccer","kind":"game","date":\(noon + 14_400),"isHome":true},
             {"id":"p3","sportSlug":"soccer","kind":"game","date":\(noon + 86_400),"isHome":true},
             {"id":"cal-1","sportSlug":"soccer","kind":"game","date":\(noon + 2 * 86_400),"isHome":true}]
            """)
        let account = data("""
            [{"id":"a1","sportSlug":"soccer","kind":"game","date":\(noon + 600),"isHome":false,"notes":null},
             {"id":"cal-1","sportSlug":"soccer","kind":"game","date":\(noon + 2 * 86_400),"isHome":true}]
            """)
        let ids = GuestMerge.sameGames(phone: phone, account: account, calendar: calendar)
        XCTAssertEqual(ids, ["p1": "a1"])
        let all = try XCTUnwrap(object(GuestMerge.merged("competitions", phone: phone, account: account, gameIDs: ids)) as? [[String: Any]])
        XCTAssertEqual(all.compactMap { $0["id"] as? String }, ["a1", "cal-1", "p2", "p3"])
        XCTAssertEqual(all[0]["notes"] as? String, "Bring the white kit")
        XCTAssertEqual(all[0]["isHome"] as? Bool, false, "the account's version")
    }

    func testAResultFollowsItsGamesNewId() throws {
        let all = try XCTUnwrap(value("mindset.competitionResults", phone: "{\"p1\":{\"id\":\"p1\",\"rating\":4},\"p2\":{\"id\":\"p2\",\"rating\":2}}",
                                      account: "{\"a9\":{\"id\":\"a9\",\"rating\":5}}", ids: ["p1": "a1"]) as? [String: [String: Any]])
        XCTAssertEqual(Set(all.keys), ["a1", "p2", "a9"])
        XCTAssertEqual(all["a1"]?["id"] as? String, "a1")
    }

    func testDaysOfBothSidesStayOnce() throws {
        let reflections = try XCTUnwrap(value("mindset.reflections", phone: "[{\"day\":\"2026-12-22\",\"win\":\"phone\"},{\"day\":\"2026-12-20\",\"win\":\"phone\"}]",
                                              account: "[{\"day\":\"2026-12-21\",\"win\":\"account\"},{\"day\":\"2026-12-20\",\"win\":\"account\"}]") as? [[String: Any]])
        XCTAssertEqual(reflections.compactMap { $0["day"] as? String }, ["2026-12-22", "2026-12-21", "2026-12-20"], "newest first, as stored")
        XCTAssertEqual(reflections.last?["win"] as? String, "account")

        let practice = try XCTUnwrap(value("progress.practiceLogs", phone: """
            [{"id":"p1","day":"2026-12-20","sportSlug":"soccer"},{"id":"p2","day":"2026-12-20","sportSlug":"golf"}]
            """, account: "[{\"id\":\"a1\",\"day\":\"2026-12-20\",\"sportSlug\":\"soccer\"}]") as? [[String: Any]])
        XCTAssertEqual(practice.compactMap { $0["id"] as? String }, ["a1", "p2"], "one log a day and sport")
    }

    func testAHeadInjuryPauseStaysWhicheverSideHasIt() throws {
        let paused = "{\"status\":\"concussion\",\"from\":100}"
        let travel = "{\"status\":\"travel\",\"from\":900,\"until\":950}"
        for (phone, account) in [(paused, travel), (travel, paused)] {
            let kept = try XCTUnwrap(value("dayStatus.v1", phone: phone, account: account) as? [String: Any])
            XCTAssertEqual(kept["status"] as? String, "concussion")
            XCTAssertNil(kept["until"], "never mixed")
        }
        let later = try XCTUnwrap(value("dayStatus.v1", phone: travel, account: "{\"status\":\"sick\",\"from\":200}") as? [String: Any])
        XCTAssertEqual(later["status"] as? String, "travel")
        XCTAssertEqual(try setting("safety.concussionStep", phone: "{\"number\":2}", account: "{\"number\":5}")["number"] as? Int, 2)
    }

    func testPainOfOneDayIsJoined() throws {
        let all = try XCTUnwrap(value("safety.pain", phone: "[{\"day\":\"2026-12-20\",\"areas\":[\"knee\"],\"level\":\"lot\"}]",
                                      account: "[{\"day\":\"2026-12-22\",\"areas\":[\"back\"],\"level\":\"some\"},{\"day\":\"2026-12-20\",\"areas\":[\"ankle\"],\"level\":\"little\"}]") as? [[String: Any]])
        XCTAssertEqual(all.compactMap { $0["day"] as? String }, ["2026-12-20", "2026-12-22"])
        XCTAssertEqual(all[0]["areas"] as? [String], ["ankle", "knee"])
        XCTAssertEqual(all[0]["level"] as? String, "lot")
    }

    func testSmallSettings() throws {
        XCTAssertEqual(try setting("campus.learned", phone: "{\"string\":\"a,b\"}", account: "{\"string\":\"b,c\"}")["string"] as? String, "b,c,a")
        XCTAssertEqual(try setting("progress.frozenDays", phone: "{\"strings\":[\"2026-12-01\"]}", account: "{\"strings\":[\"2026-12-05\"]}")["strings"] as? [String],
                       ["2026-12-01", "2026-12-05"])
        XCTAssertEqual(try setting("safety.illness", phone: "{\"strings\":[\"2026-12-01=ill\"]}", account: "{\"strings\":[\"2026-12-01=fine\",\"2026-12-02=fine\"]}")["strings"] as? [String],
                       ["2026-12-01=ill", "2026-12-02=fine"])
        XCTAssertEqual(try setting("profile.struggles", phone: "{\"strings\":[\"speed\"]}", account: "{\"strings\":[\"recovery\"]}")["strings"] as? [String], ["recovery"])
        XCTAssertEqual(try setting("weightUnit", phone: "{\"string\":\"lb\"}", account: "{\"string\":\"kg\"}")["string"] as? String, "kg")
        let pushUps = try XCTUnwrap(value("progress.pushUps", phone: "{\"days\":{\"2026-12-20\":40,\"2026-12-21\":10}}", account: "{\"days\":{\"2026-12-20\":20}}") as? [String: [String: Int]])
        XCTAssertEqual(pushUps["days"], ["2026-12-20": 40, "2026-12-21": 10])
    }

    func testKeysOnlyOneSideHasStayAndMergingTwiceChangesNothing() throws {
        let phone = data("{\"tip.a\":{\"bool\":true},\"plans.myWorkouts\":\(blob("[{\"id\":\"w1\"}]"))}")
        let account = data("{\"tip.b\":{\"bool\":true},\"plans.myWorkouts\":\(blob("[{\"id\":\"w2\"}]"))}")
        let once = try XCTUnwrap(GuestMerge.merged("settings.x", phone: phone, account: account))
        let all = try XCTUnwrap(object(once) as? [String: [String: Any]])
        XCTAssertEqual(Set(all.keys), ["tip.a", "tip.b", "plans.myWorkouts"])
        XCTAssertEqual(all["tip.a"]?["bool"] as? Bool, true)
        XCTAssertEqual(GuestMerge.merged("settings.x", phone: once, account: account).flatMap { try? object($0) } as? NSDictionary, try object(once) as? NSDictionary)
    }

    func testTheTwinKeepsBothInterviewsAndTheUnreadableStaysTheAccounts() throws {
        let twin = try XCTUnwrap(value("academyTwin.state.v3", phone: "{\"version\":3,\"intake\":{\"q1\":\"mine\",\"q2\":\"mine\"},\"performances\":[{\"id\":\"p\"}]}",
                                       account: "{\"version\":3,\"intake\":{\"q1\":\"theirs\"},\"performances\":[{\"id\":\"a\"}]}") as? [String: Any])
        XCTAssertEqual(twin["intake"] as? [String: String], ["q1": "theirs", "q2": "mine"])
        XCTAssertEqual((twin["performances"] as? [[String: Any]])?.count, 2)
        XCTAssertNil(GuestMerge.merged("settings.safety", phone: data("{}"), account: data("not json")))
        XCTAssertNil(GuestMerge.merged("summary", phone: data("{}"), account: data("{}")))
    }

    func testWhatIsStillToMergeIsRemembered() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "GuestMergeTests"))
        suite.removePersistentDomain(forName: "GuestMergeTests")
        XCTAssertNil(GuestMerge.pending(suite))
        GuestMerge.begin(suite)
        var pending = try XCTUnwrap(GuestMerge.pending(suite))
        pending.done.insert("sports")
        GuestMerge.setPending(pending, suite)
        XCTAssertEqual(GuestMerge.pending(suite)?.done, ["sports"])
        GuestMerge.setPending(nil, suite)
        XCTAssertNil(GuestMerge.pending(suite))
    }
}
