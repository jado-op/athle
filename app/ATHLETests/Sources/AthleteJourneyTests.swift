import SwiftData
import XCTest

/// Ten athletes, from what they enter to what they see (Project Zero stage 1B, part C). The production stores, engine and
/// texts; only the screens' layout is left out. Every message is written so that a failure reads as what went wrong for
/// the athlete. Two of the ten are Foundation only and live in `CorrectnessTests`: the return after three weeks and the
/// moved competition.
@MainActor
final class AthleteJourneyTests: XCTestCase {
    private var saved: [String: Any] = [:]
    private let calendar = Calendar.current

    override func setUp() async throws {
        saved = UserDefaults.standard.dictionaryRepresentation().filter { Self.mine($0.key) }
        for key in saved.keys { UserDefaults.standard.removeObject(forKey: key) }
    }

    override func tearDown() async throws {
        for key in UserDefaults.standard.dictionaryRepresentation().keys where Self.mine(key) { UserDefaults.standard.removeObject(forKey: key) }
        for (key, value) in saved { UserDefaults.standard.set(value, forKey: key) }
        StubURLProtocol.handler = nil
    }

    private nonisolated static func mine(_ key: String) -> Bool {
        ["schedule.", "calendar.", "profile.", "safety.", "progress.", "mindset.", "academyTwin.", "health.", "sleep.", "cloud.", "season.", "checkin.", "openWorkout", "dayStatus"]
            .contains { key.hasPrefix($0) }
    }

    private func makeContext() throws -> ModelContext { ModelContext(try AthleteStore.makeContainer(inMemory: true)) }

    private func athlete(_ context: ModelContext, age: Int = 16, sport: String, equipment: [String] = [], now: Date = .now) -> Athlete {
        let athlete = Athlete(appleUserId: "journey-\(sport)", birthDate: calendar.date(byAdding: .year, value: -age, to: now)!)
        athlete.equipmentAvailable = equipment
        context.insert(athlete)
        let season = SeasonDefaults.dates(for: allSportsBySlug[sport]!, now: now)
        context.insert(AthleteSport(sportSlug: sport, seasonStart: season.start, seasonEnd: season.end, isPrimary: true, athlete: athlete))
        return athlete
    }

    private func catalogue() throws -> Catalogue {
        let dist = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: dist.path), "content/dist isn't built")
        return CatalogueLoader.load(from: dist)
    }

    // 1
    func testABeginnerWithoutEquipmentIsNeverSentToAMachine() throws {
        let context = try makeContext(), library = try catalogue()
        for sport in ["soccer", "basketball", "tennis", "skiing"] {
            let young = athlete(context, age: 14, sport: sport)
            TrainingExperience.saved = .beginner
            for offset in 0..<7 {
                let date = calendar.date(byAdding: .day, value: offset, to: .now)!
                for ask in [nil, SessionType.gymDevelopment, .conditioning] {
                    guard let session = TodayEngine.session(ask, athlete: young, sessions: [], catalogue: library, date: date, plannedGymDay: ask == .gymDevelopment) else { continue }
                    for item in session.items {
                        let info = try XCTUnwrap(library.item(item.itemSlug))
                        XCTAssertTrue(PlanGenerator.hasEquipment(info, available: []), "\(sport), day \(offset): \"\(info.name)\" needs equipment this athlete said they don't have")
                    }
                }
            }
        }
    }

    // 2
    func testASkiRacerJoiningInJanuaryIsInSeason() throws {
        let january = calendar.date(from: DateComponents(year: 2027, month: 1, day: 15))!
        let racer = athlete(try makeContext(), sport: "skiing", now: january)
        let sport = try XCTUnwrap(racer.activeSport)
        XCTAssertEqual(PhaseCalculator.phase(today: january, seasonStart: sport.seasonStart, seasonEnd: sport.seasonEnd, preSeasonStart: nil), .inSeason,
                       "a ski racer who joins in January must get an in-season plan")
    }

    // 3
    func testACancelledPracticeStaysCancelledAfterTheMorningCheckIn() {
        PracticeSchedule.weekdays = Set(1...7)
        let day = DayKey.of(.now)
        XCTAssertTrue(PracticeSchedule.hasPractice(on: .now))
        PracticeOverride.set(false, on: day)
        // The next morning's check-in is left on "Let ATHLE decide".
        DayChoiceStore.set(DayAnswer(choices: [.auto]))
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now), "the practice the athlete cancelled came back with the check-in")
        DayChoiceStore.set(nil)
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now), "the practice the athlete cancelled came back with an empty answer")
        // Said in the check-in, then left to ATHLE again: the schedule counts again.
        PracticeOverride.set(nil, on: day)
        DayChoiceStore.set(DayAnswer(choices: [.rest]))
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now))
        DayChoiceStore.set(DayAnswer(choices: [.auto]))
        XCTAssertTrue(PracticeSchedule.hasPractice(on: .now), "taking the answer back must bring the schedule back")
    }

    // 6
    func testANewAthleteWithoutAWatchSeesUnknownNotReady() throws {
        let context = try makeContext(), new = athlete(try makeContext(), sport: "soccer")
        _ = context
        var body = BodyScoresStore.today(new, history: GymHistory())
        XCTAssertNil(body.recovery)
        XCTAssertTrue(body.muscles.isEmpty, "nothing is logged, so no muscle may be called ready")
        XCTAssertEqual(body.strain.word, "Nothing logged")
        XCTAssertFalse(body.checkedIn)
        _ = try CheckInStore(modelContext: new.modelContext!).submit(athlete: new, sleepQuality: 3, soreness: 3, energy: 3, stress: 4)
        body = BodyScoresStore.today(new, history: GymHistory())
        XCTAssertTrue(body.checkedIn, "after the check-in the app must not ask for the check-in")
        let moment = try XCTUnwrap(CheckInMoment.time(on: .now), "the check-in's time was lost")
        XCTAssertLessThan(abs(moment.timeIntervalSinceNow), 60, "the check-in's time is wrong (it used to be midnight)")
    }

    // 7
    func testAWorkoutFinishedHoursLaterIsNotHoursLong() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "basketball"), logger = SessionLogger(modelContext: context)
        let now = Date.now
        let session = Session(startedAt: now.addingTimeInterval(-5 * 3600), source: .phone, athlete: athlete)
        context.insert(session)
        try logger.finishSession(session, sessionRPE: 7, awaySeconds: 4.5 * 3600, now: now)
        XCTAssertEqual(session.minutes, 30, "30 minutes of training were saved as \(session.minutes)")
        XCTAssertEqual(session.endedAt.map { $0.timeIntervalSince(session.startedAt) } ?? 0, 1800, accuracy: 1)
    }

    /// Started at 23:40, the phone dies, back at 0:10: still the workout to finish, until the app files it after six hours.
    func testAWorkoutInterruptedBeforeMidnightCanStillBeFinished() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "basketball")
        let midnight = calendar.startOfDay(for: .now), started = midnight.addingTimeInterval(-20 * 60)
        let session = Session(startedAt: started, source: .phone, athlete: athlete)
        context.insert(session)
        XCTAssertNil(DayFactsBuilder.openSession([session], now: midnight.addingTimeInterval(600)), "nothing was done yet")
        try SessionLogger(modelContext: context).logSet(session: session, itemSlug: "goblet-squat", setIndex: 0, reps: 8)
        XCTAssertNotNil(DayFactsBuilder.openSession([session], now: midnight.addingTimeInterval(600)))
        XCTAssertNil(DayFactsBuilder.openSession([session], now: midnight.addingTimeInterval(6 * 3600)), "filed by now")
        // Stopped because it hurt a lot: midnight is no reason to go on.
        PainStore.set(PainReport(day: DayKey.of(started), areas: [.knee], level: .lot), on: started)
        XCTAssertNil(DayFactsBuilder.openSession([session], now: midnight.addingTimeInterval(600)))
        PainStore.set(PainReport(day: DayKey.of(started), areas: [.knee], level: .little), on: started)
        XCTAssertNotNil(DayFactsBuilder.openSession([session], now: midnight.addingTimeInterval(600)), "a sore spot only leaves exercises out")
        session.endedAt = midnight
        XCTAssertNil(DayFactsBuilder.openSession([session], now: midnight.addingTimeInterval(600)))
    }

    /// Finish, the phone into the bag, and iOS closes the app on the effort question: that workout is done, never "Continue".
    func testAFinishedWorkoutIsDoneWithoutAnAnswer() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "basketball"), logger = SessionLogger(modelContext: context)
        let now = Date.now, started = now.addingTimeInterval(-50 * 60)
        let session = Session(startedAt: started, source: .phone, athlete: athlete)
        context.insert(session)
        try logger.logSet(session: session, itemSlug: "push-up", setIndex: 0, reps: 8)
        WorkoutClockStore.save(.logging(nil, sessionID: session.clientId, start: started, at: started.addingTimeInterval(20 * 60), seconds: nil, distanceM: nil))
        defer { OpenWorkoutStore.clear() }
        var kept = OpenWorkout(sessionID: session.clientId, lastActive: started.addingTimeInterval(38 * 60))
        OpenWorkoutStore.save(kept)
        XCTAssertNotNil(DayFactsBuilder.openSession([session], now: now), "left in the middle: still the one to finish")
        XCTAssertTrue(logger.endFinished().isEmpty)
        kept.finishedAt = started.addingTimeInterval(38 * 60)
        OpenWorkoutStore.save(kept)
        XCTAssertNil(DayFactsBuilder.openSession([session], now: now))
        XCTAssertEqual(logger.endFinished().count, 1)
        XCTAssertEqual(session.minutes, 38, "its real length, not three minutes a set")
        XCTAssertEqual(session.endedAt, started.addingTimeInterval(38 * 60))
        XCTAssertNil(session.sessionRPE, "nobody said how hard it was")
        XCTAssertNil(OpenWorkoutStore.load(sessionID: session.clientId))
    }

    /// Every set done, the phone put away without Finish, the app closed: done too, as long as it was.
    func testAWorkoutWithEverySetDoneIsDoneWithoutFinish() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "basketball"), logger = SessionLogger(modelContext: context)
        let now = Date.now, started = now.addingTimeInterval(-50 * 60), ended = started.addingTimeInterval(20 * 60)
        let session = Session(startedAt: started, source: .phone, athlete: athlete)
        context.insert(session)
        defer { OpenWorkoutStore.clear() }
        let item = GeneratedPlannedItem(itemSlug: "push-up", order: 0, dose: Dose(kind: "reps", sets: 2, reps: 8), restSec: 60, rationale: "", quality: "")
        OpenWorkoutStore.save(OpenWorkout(sessionID: session.clientId, title: "Upper", items: [item], lastActive: ended))
        try logger.logSet(session: session, itemSlug: "push-up", setIndex: 0, reps: 8)
        XCTAssertNotNil(DayFactsBuilder.openSession([session], now: now), "one set to go")
        XCTAssertTrue(logger.endFinished().isEmpty)
        try logger.logSet(session: session, itemSlug: "push-up", setIndex: 1, reps: 8)
        WorkoutClockStore.save(.logging(nil, sessionID: session.clientId, start: started, at: ended, seconds: nil, distanceM: nil))
        XCTAssertNil(DayFactsBuilder.openSession([session], now: now))
        XCTAssertEqual(logger.endFinished().count, 1)
        XCTAssertEqual(session.minutes, 20)
        XCTAssertNil(session.sessionRPE)
    }

    // 8
    func testASkippedEffortRatingStaysUnknown() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "basketball"), logger = SessionLogger(modelContext: context)
        // Noon, not "half an hour ago": just after midnight that workout belongs to yesterday (a run at 00:28 failed on it).
        let noon = try XCTUnwrap(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now)), end = noon.addingTimeInterval(1800)
        let session = Session(startedAt: noon, source: .phone, athlete: athlete)
        context.insert(session)
        try logger.logSet(session: session, itemSlug: "push-up", setIndex: 0, reps: 8)
        // `logSet` stamps the real clock. Run in the evening, the hours since noon would count as one long break.
        WorkoutClockStore.save(.logging(nil, sessionID: session.clientId, start: noon, at: noon.addingTimeInterval(600), seconds: nil, distanceM: nil))
        try logger.finishSession(session, sessionRPE: nil, now: end)
        XCTAssertEqual(session.minutes, 30)
        XCTAssertNil(session.sessionRPE, "the athlete gave no rating, the app made one up")
        XCTAssertEqual(BodyScoresStore.today(athlete, history: nil, now: end).strain.unratedMinutes, 30, "unrated minutes must be named as unrated")
    }

    // 9
    func testADeletedCalendarGameStaysDeletedAndAnEditedOneStaysEdited() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "soccer")
        let first = ScheduleEvent(id: "feed-1", title: "Game vs. Tigers", start: .now.addingTimeInterval(3 * 86_400), kind: .game)
        let second = ScheduleEvent(id: "feed-2", title: "Game vs. Lions", start: .now.addingTimeInterval(5 * 86_400), kind: .game)
        let schedule = ImportedSchedule(byFeed: ["feed": [first, second]])
        CalendarSync.applyGames(schedule, athlete: athlete, context: context)
        XCTAssertEqual(athlete.competitions.count, 2)

        let removed = try XCTUnwrap(athlete.competitions.first { $0.id == CalendarSync.competitionID(for: first) })
        CalendarSync.removeForAthlete(removed, context: context)
        let edited = try XCTUnwrap(athlete.competitions.first { $0.id == CalendarSync.competitionID(for: second) })
        CalendarSync.keepAthleteVersion(of: edited)
        edited.kind = .tournament
        try context.save()

        CalendarSync.applyGames(schedule, athlete: athlete, context: context)
        let ids = athlete.competitions.map(\.id)
        XCTAssertFalse(ids.contains(CalendarSync.competitionID(for: first)), "the game the athlete deleted came back with the next calendar download")
        XCTAssertEqual(athlete.competitions.first { $0.id == edited.id }?.kind, .tournament, "the download overwrote what the athlete corrected")
    }

    /// B158: a second calendar with the same game, and a game added by hand, both end as one game with its answers.
    func testTheSameGameFromTwoCalendarsAndByHandIsOneGame() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "soccer")
        let start = Calendar.current.startOfDay(for: .now).addingTimeInterval(3 * 86_400 + 15 * 3600)
        let byHand = Competition(sportSlug: "soccer", date: start, kind: .game, athlete: athlete)
        context.insert(byHand)
        try context.save()
        CompetitionStore.save(CompetitionOutlook(id: byHand.id, chance: 65))
        let link = ScheduleEvent(id: "two-link", title: "Game vs. Tigers", start: start, kind: .game)
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["link": [link]]), athlete: athlete, context: context)
        XCTAssertEqual(athlete.competitions.map(\.id), [CalendarSync.competitionID(for: link)])
        XCTAssertEqual(CompetitionStore.outlooks()[CalendarSync.competitionID(for: link)]?.chance, 65)
        // Whatever order the ids sort in, the game already there stays the only one.
        for copy in ["two-a", "two-b", "two-c", "two-d"] {
            let phone = ScheduleEvent(id: copy, title: "Tigers", start: start, kind: .game)
            CalendarSync.applyGames(ImportedSchedule(byFeed: ["link": [link], "phone": [phone]]), athlete: athlete, context: context)
            XCTAssertEqual(athlete.competitions.map(\.id), [CalendarSync.competitionID(for: link)])
        }
    }

    func testRemovingTodaysGameFreesTheDay() throws {
        let context = try makeContext(), athlete = athlete(context, sport: "soccer")
        let game = Competition(sportSlug: "soccer", date: .now, kind: .game, athlete: athlete)
        context.insert(game)
        DayChoiceStore.set(DayAnswer(choices: [.game]))
        XCTAssertTrue(TodayEngine.gameOn(athlete, date: .now))
        CalendarSync.removeForAthlete(game, context: context)
        try context.save()
        XCTAssertFalse(TodayEngine.gameOn(athlete, date: .now), "the cancelled game still blocks the day")
    }

    // 10
    func testHowTheAthleteFeelsIsNeverOverruledByAGoodWatch() {
        let answers = MorningAnswers(sleepQuality: 4, sleepHours: 8.5, energy: 1, soreness: 2, stress: 2)
        let result = ReadinessRule.readiness(answers: answers, personalBand: nil, pain: nil, yesterday: nil, measuredSleep: MeasuredSleep(lastNight: 8.5, average: 8.5))
        XCTAssertEqual(result?.level, .reduced, "low energy must ease the day although the watch saw a good night")
        XCTAssertEqual(result?.reason, "Your energy is low, so today is a bit lighter.")
    }

    /// "Hard practice tomorrow" reaches the plan as what is expected. It is no report: the evening still asks, and a word about the day wins.
    func testAPracticeSaidAheadIsExpectedNotReported() {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now)!
        PracticeOverride.set(true, on: DayKey.of(tomorrow))
        PracticeSchedule.expect(.hard, on: tomorrow)
        let read = TodayEngine.practiceRead(on: tomorrow)
        XCTAssertEqual(read?.intensity, .hard)
        XCTAssertEqual(read?.reported, false)
        XCTAssertFalse(TodayEngine.practiceConfirmed(on: tomorrow))
        PracticeSchedule.expect(.light, on: tomorrow)
        XCTAssertEqual(TodayEngine.practiceRead(on: tomorrow)?.intensity, .light, "the later word counts")
        PracticeOverride.set(false, on: DayKey.of(tomorrow))
        XCTAssertNil(TodayEngine.practiceRead(on: tomorrow), "no practice, so nothing to expect")
    }

    /// Home's one tap about yesterday's practice reaches the plan; what a watch guessed stays a guess.
    func testPracticeCalledHardWithOneTapCountsAsHard() {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: .now)!
        PracticeAnswers.save(.hard, on: yesterday, sportSlug: "soccer")
        let read = TodayEngine.practiceRead(on: yesterday)
        XCTAssertEqual(read?.intensity, .hard, "the athlete tapped \"Went · hard\", but the plan reads an ordinary practice")
        XCTAssertEqual(read?.reported, true)
        let guess = PracticeLog(day: DayKey.of(yesterday), sportSlug: "soccer", types: [], hard: 5, went: 0, mood: 0, note: "From your watch")
        XCTAssertNil(guess.saidHard, "a watch's guess must not count as the athlete's word")
    }

    // MARK: Privacy: what the audit found on the way

    /// After "Delete twin" the marker on the server deleted every later twin at each sync.
    func testANewTwinSurvivesTheMarkerOfTheDeletedOne() async throws {
        let context = try makeContext(), athlete = athlete(context, sport: "soccer")
        let marker = Date.now.addingTimeInterval(-3600)
        let stamp = ISO8601DateFormatter().string(from: marker)
        StubURLProtocol.handler = { request in
            let body = request.httpMethod == "PUT" ? #"{"states": {}}"# : #"{"states": {"deleted.academyTwin": {"updatedAt": "\#(stamp)", "value": {"at": 1}}}}"#
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
        }
        let client = APIClient(baseURL: URL(string: "https://example.invalid")!, session: StubURLProtocol.makeSession())
        func sync() async { _ = await CloudSync.sync(athlete: athlete, context: context, apiClient: client, tokenStore: InMemoryTokenStore(token: "tok")) }
        var state = AcademyState()
        state.intake = ["q": "old"]
        AcademyStore.save(state)
        await sync()
        XCTAssertTrue(AcademyStore.load().intake.isEmpty, "a twin deleted on another phone goes here too")
        state.intake = ["q": "new"]
        AcademyStore.save(state)
        await sync()
        await sync()
        XCTAssertEqual(AcademyStore.load().intake["q"], "new", "the interview the athlete answered again was deleted by the next sync")
    }

    func testTheDecisionLogNeverLeavesThePhone() {
        XCTAssertNil(CloudSync.settingGroup(of: DecisionTraceStore.key), "pain areas and head injuries would go into an unsealed backup")
        XCTAssertEqual(CloudSync.settingGroup(of: "progress.pushUps"), "progress")
    }
}
