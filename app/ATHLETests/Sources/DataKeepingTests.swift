import SwiftData
import XCTest

/// Nothing goes missing: changing a sport (B171), a workout finished on the Watch (B217), log out (B170, B189).
@MainActor
final class DataKeepingTests: XCTestCase {
    private func makeAthlete() throws -> (Athlete, ModelContext) {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "google:1", birthDate: Date(timeIntervalSince1970: 1_262_304_000))
        context.insert(athlete)
        return (athlete, context)
    }

    private func suite(_ name: String) throws -> UserDefaults {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "DataKeepingTests.\(name)"))
        suite.removePersistentDomain(forName: "DataKeepingTests.\(name)")
        return suite
    }

    func testChangeSportReplacesOnlyTheActiveOne() throws {
        let (athlete, context) = try makeAthlete()
        for (slug, active) in [("soccer", true), ("golf", false), ("tennis", false)] {
            context.insert(AthleteSport(sportSlug: slug, seasonStart: .now, seasonEnd: .now, isPrimary: active, athlete: athlete))
        }
        try context.save()
        let added = AthleteSport(sportSlug: "rowing", seasonStart: .now, seasonEnd: .now, isPrimary: true, athlete: athlete)
        context.insert(added)
        SportChange.replaceActive(with: added, athlete: athlete, context: context)
        try context.save()
        XCTAssertEqual(Set(athlete.sports.map(\.sportSlug)), ["rowing", "golf", "tennis"])
        XCTAssertEqual(athlete.activeSport?.sportSlug, "rowing")
        XCTAssertTrue(SportChange.plays("golf", athlete: athlete))
    }

    func testAWatchWorkoutIsFiledOnceAndOnlyForItsAthlete() throws {
        let (athlete, context) = try makeAthlete()
        let suite = try suite("watch")
        let end = Date(timeIntervalSince1970: 1_797_000_000)
        func workout(_ id: String, athlete: String) -> WatchFinishedSession {
            WatchFinishedSession(athleteId: athlete, clientId: id, startedAt: end.addingTimeInterval(-1800), endedAt: end, minutes: 30, sessionRPE: 6,
                                 healthKitWorkoutId: "h", sets: [.init(clientId: id + "-1", itemSlug: "split-squat", setIndex: 0, reps: 8, weightKg: 20)])
        }
        let sent = workout("w1", athlete: athlete.id)
        let message = try XCTUnwrap(sent.message)
        XCTAssertEqual(WatchFinishedSession.read(message), sent)
        XCTAssertNil(WatchFinishedSession.read(["day": "2026-12-20"]))

        WatchSessionInbox.add(sent, suite)
        WatchSessionInbox.add(sent, suite)
        WatchSessionInbox.add(workout("w2", athlete: "somebody else"), suite)
        XCTAssertTrue(WatchSessionInbox.file(athlete: athlete, context: context, suite))
        XCTAssertEqual(athlete.sessions.map(\.clientId), ["w1"])
        XCTAssertEqual(athlete.sessions.first?.sets.first?.weightKg, 20)
        XCTAssertEqual(athlete.sessions.first?.source, .watch)
        XCTAssertTrue(WatchSessionInbox.pending(suite).isEmpty)

        WatchSessionInbox.add(sent, suite)
        XCTAssertFalse(WatchSessionInbox.file(athlete: athlete, context: context, suite), "already here")
        XCTAssertEqual(athlete.sessions.count, 1)

        // Done as a guest, arrived after signing in: the athlete has a new id, the workout is still theirs.
        WatchPain.setAthlete("guest", suite)
        WatchPain.setAthlete(athlete.id, suite)
        WatchSessionInbox.add(workout("w3", athlete: "guest"), suite)
        XCTAssertTrue(WatchSessionInbox.file(athlete: athlete, context: context, suite))
        XCTAssertEqual(Set(athlete.sessions.map(\.clientId)), ["w1", "w3"])
    }

    /// B089: the open pages are told first; the workout stops counting at once and its row goes after they closed.
    func testARemovedWatchWorkoutClosesItsPagesBeforeItGoes() async throws {
        let (athlete, context) = try makeAthlete()
        let session = Session(startedAt: .now.addingTimeInterval(-3600), endedAt: .now, minutes: 60, source: .watch, clientId: "leaving-1", athlete: athlete)
        context.insert(session)
        try context.save()
        let told = expectation(forNotification: SessionRemoval.leaving, object: nil) { SessionRemoval.isLeaving($0, "leaving-1") }
        HealthWorkoutInbox.remove(session, context: context)
        await fulfillment(of: [told], timeout: 1)
        XCTAssertFalse(SessionRemoval.isGone(session), "a page may still draw it")
        XCTAssertTrue(athlete.sessions.isEmpty, "but it doesn't count any more")
        try await Task.sleep(for: .seconds(1.5))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Session>()), 0)
        XCTAssertNil(UserDefaults.standard.stringArray(forKey: "health.leavingSessions"))
    }

    func testARemovedGameComesBackWithItsResult() throws {
        let (athlete, context) = try makeAthlete()
        let suite = try suite("game")
        let game = Competition(id: "cal-test-removed", sportSlug: "golf", date: Date(timeIntervalSince1970: 1_797_000_000), kind: .game, isHome: false,
                               notes: "Away at Central", athlete: athlete)
        context.insert(game)
        try context.save()
        CompetitionStore.save(CompetitionOutlook(id: game.id, chance: 70), suite)
        let removed = RemovedGame(game, suite)
        ScheduleStore.hiddenGameIDs.insert(game.id)
        CompetitionStore.forget(game.id, suite)
        context.delete(game)
        try context.save()

        removed.restore(athlete: athlete, context: context)
        removed.restore(athlete: athlete, context: context)

        XCTAssertEqual(athlete.competitions.map(\.id), ["cal-test-removed"])
        XCTAssertEqual(athlete.competitions.first?.sportSlug, "golf")
        XCTAssertEqual(CompetitionStore.outlooks(suite)["cal-test-removed"]?.chance, 70)
        XCTAssertFalse(ScheduleStore.hiddenGameIDs.contains("cal-test-removed"), "the calendar keeps it up to date again")
    }

    func testLogOutKeepsTheChosenLanguageForIOSToo() throws {
        let (_, context) = try makeAthlete()
        let suite = try suite("language")
        suite.set("de", forKey: AppLanguage.storageKey)
        LocalWipe.wipeData(context: context, tokenStore: InMemoryTokenStore(token: nil), defaults: suite)
        XCTAssertEqual(suite.stringArray(forKey: "AppleLanguages"), ["de"])
    }

    /// N010: a workout that was only opened is no workout; one saved set, or a finished one from Health, is.
    func testAWorkoutThatWasOnlyOpenedCountsNowhere() throws {
        let (athlete, context) = try makeAthlete()
        let opened = Session(startedAt: .now, source: .phone, athlete: athlete)
        let started = Session(startedAt: .now, source: .phone, athlete: athlete)
        let fromHealth = Session(startedAt: .now, endedAt: .now, source: .phone, athlete: athlete)
        for session in [opened, started, fromHealth] { context.insert(session) }
        context.insert(SetLog(itemSlug: "push-up", setIndex: 0, reps: 8, session: started))
        try context.save()
        XCTAssertEqual(Set(athlete.countedSessions.map(\.clientId)), [started.clientId, fromHealth.clientId])
        XCTAssertFalse(opened.countsAsWorkout)
    }
}
