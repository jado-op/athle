import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// A workout finished on the Watch comes straight to the iPhone (H2, B217): once, whatever else carries it, and only to its athlete.
final class WatchSessionMessageTests: XCTestCase {
    private func defaults() -> UserDefaults {
        let name = "WatchSessionMessageTests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    private func workout(_ id: String, athlete: String = "me") -> WatchFinishedSession {
        let end = Date(timeIntervalSince1970: 1_797_000_000)
        return WatchFinishedSession(athleteId: athlete, clientId: id, startedAt: end.addingTimeInterval(-1800), endedAt: end, minutes: 30, sessionRPE: 6,
                                    healthKitWorkoutId: nil, sets: [.init(clientId: id + "-1", itemSlug: "push-up", setIndex: 0, reps: 8, weightKg: nil)])
    }

    func testTheMessageKeepsTheWholeWorkoutAndOthersAreNotOne() throws {
        let sent = workout("w1")
        XCTAssertEqual(WatchFinishedSession.read(try XCTUnwrap(sent.message)), sent)
        XCTAssertNil(WatchFinishedSession.read(["day": "2026-12-20", "pushUpsTotal": 10]), "a check-in message goes its own way")
        XCTAssertNil(sent.message?["day"], "an older phone build finds no day in it and ignores it")
    }

    func testTheSameWorkoutTwiceWaitsOnce() {
        let d = defaults()
        WatchSessionInbox.add(workout("w1"), d)
        WatchSessionInbox.add(workout("w1"), d)
        XCTAssertEqual(WatchSessionInbox.pending(d).map(\.clientId), ["w1"])
    }

    func testFiledOnceAndNeverBesideTheServersCopy() {
        let all = [workout("w1"), workout("w1"), workout("server"), workout("thrown away")]
        XCTAssertEqual(WatchSessionInbox.toFile(all, athletes: ["me"], known: ["server", "thrown away"]).map(\.clientId), ["w1"])
    }

    func testAnotherAthletesWorkoutIsNotFiled() {
        XCTAssertTrue(WatchSessionInbox.toFile([workout("w1", athlete: "the last one")], athletes: ["me"], known: []).isEmpty)
    }

    /// Trained as a guest with the phone off, signed in before the message arrived: the athlete's id is a new one by then.
    func testAGuestsWorkoutStillArrivesAfterSigningIn() {
        XCTAssertEqual(WatchSessionInbox.toFile([workout("w1", athlete: "guest-1")], athletes: ["guest-1", "account-1"], known: []).count, 1)
    }

    func testOnlyWhatWasFiledLeavesTheInbox() {
        let d = defaults()
        WatchSessionInbox.add(workout("w1"), d)
        let handled = WatchSessionInbox.pending(d)
        WatchSessionInbox.add(workout("w2"), d)
        WatchSessionInbox.remove(handled, d)
        XCTAssertEqual(WatchSessionInbox.pending(d).map(\.clientId), ["w2"])
        WatchSessionInbox.remove(WatchSessionInbox.pending(d), d)
        XCTAssertNil(d.data(forKey: WatchSessionInbox.key))
    }
}
