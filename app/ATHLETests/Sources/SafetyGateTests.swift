import SwiftData
import XCTest

/// Project Zero stage 1C: a safety decision ATHLE has already made holds on every way into a workout. The production stores
/// and engine on the real exercise library; every message reads as what went wrong for the athlete.
@MainActor
final class SafetyGateTests: XCTestCase {
    private var saved: [String: Any] = [:]
    private let calendar = Calendar.current

    override func setUp() async throws {
        saved = UserDefaults.standard.dictionaryRepresentation().filter { Self.mine($0.key) }
        for key in saved.keys { UserDefaults.standard.removeObject(forKey: key) }
    }

    override func tearDown() async throws {
        for key in UserDefaults.standard.dictionaryRepresentation().keys where Self.mine(key) { UserDefaults.standard.removeObject(forKey: key) }
        for (key, value) in saved { UserDefaults.standard.set(value, forKey: key) }
    }

    private nonisolated static func mine(_ key: String) -> Bool {
        ["schedule.", "calendar.", "profile.", "safety.", "progress.", "mindset.", "academyTwin.", "health.", "sleep.", "season.",
         "checkin.", "openWorkout", "dayStatus", "gym."].contains { key.hasPrefix($0) }
    }

    private func athlete(_ sport: String = "soccer") throws -> Athlete {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "gate-\(sport)", birthDate: calendar.date(byAdding: .year, value: -17, to: .now)!)
        athlete.equipmentAvailable = ["barbell", "dumbbell", "bench", "band", "kettlebell", "pull-up-bar"]
        context.insert(athlete)
        let season = SeasonDefaults.dates(for: allSportsBySlug[sport]!, now: .now)
        context.insert(AthleteSport(sportSlug: sport, seasonStart: season.start, seasonEnd: season.end, isPrimary: true, athlete: athlete))
        try context.save()
        TrainingExperience.saved = .experienced
        Self.kept.append(context)
        return athlete
    }
    /// The in-memory stores of the running test (an athlete's context must outlive it).
    private static var kept: [ModelContext] = []

    private func library() throws -> Catalogue {
        let dist = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: dist.path), "content/dist isn't built")
        return CatalogueLoader.load(from: dist)
    }

    // MARK: Illness

    func testAnIllAthleteIsNotOfferedAFullSessionAnywhere() throws {
        let library = try library(), ill = try athlete()
        IllnessStore.set(.yes)
        for ask in [SessionType.gymDevelopment, .afterPractice, .travel, .conditioning] {
            let session = TodayEngine.session(ask, athlete: ill, sessions: [], catalogue: library, plannedGymDay: true)
            XCTAssertNil(session, "ill today, but asking for \(ask.rawValue) still gives \"\(session?.title ?? "")\" with \(session?.items.count ?? 0) exercises")
        }
    }

    private func slug(_ library: Catalogue, where matches: (CatalogueItem) -> Bool) throws -> String {
        try XCTUnwrap(library.itemsBySlug.values.filter { $0.profile != nil && !$0.isCoached && $0.minAge <= 13 && matches($0) }.map(\.slug).min())
    }
    private func workout(_ slugs: [String]) -> [GeneratedPlannedItem] {
        slugs.enumerated().map { GeneratedPlannedItem(itemSlug: $1, order: $0, dose: Dose(kind: "reps", sets: 3, reps: 8), restSec: 60, rationale: "", quality: "") }
    }
    private func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: .now)! }

    /// Every way in ends in this question: the previews, the Start buttons and the live workout ask it.
    private func check(_ items: [GeneratedPlannedItem], _ athlete: Athlete, _ library: Catalogue, decision: SessionDecision? = nil,
                       coach: Bool = false, done: Set<Int> = []) -> StartCheck {
        TodayEngine.startCheck(items, decision: decision, coach: coach, done: done, athlete: athlete, catalogue: library)
    }

    func testIllnessReportedAfterTheWorkoutWasBuiltStopsIt() throws {
        let library = try library(), athlete = try athlete()
        let built = try XCTUnwrap(TodayEngine.session(.gymDevelopment, athlete: athlete, sessions: [], catalogue: library, plannedGymDay: true))
        XCTAssertFalse(check(built.items, athlete, library, decision: built.decision).isBlocked, "a healthy athlete could not start their own workout")
        IllnessStore.set(.yes)
        XCTAssertTrue(check(built.items, athlete, library, decision: built.decision).isBlocked, "a workout built this morning still starts after \"I'm ill\"")
        XCTAssertTrue(check(built.items, athlete, library, decision: built.decision, done: [0]).isBlocked, "an interrupted workout could be carried on")
        XCTAssertNil(TodayEngine.session(.gymDevelopment, athlete: athlete, sessions: [], catalogue: library, plannedGymDay: true), "the kept copy was offered again")
        IllnessStore.set(.no)
        XCTAssertFalse(check(built.items, athlete, library, decision: built.decision).isBlocked, "corrected to \"no\": it must open again")
        XCTAssertNotNil(TodayEngine.session(.gymDevelopment, athlete: athlete, sessions: [], catalogue: library, plannedGymDay: true))
    }

    func testOwnSharedCoachAndLibraryWorkoutsFollowTheSameAnswer() throws {
        let library = try library(), athlete = try athlete()
        let items = workout([try slug(library) { $0.planProfile.role == "primary" }])
        for (answer, blocked) in [(IllnessAnswer.no, false), (.yes, true)] {
            IllnessStore.set(answer)
            XCTAssertEqual(check(items, athlete, library).isBlocked, blocked)
            XCTAssertEqual(check(items, athlete, library, coach: true).isBlocked, blocked)
        }
        IllnessStore.set(.no)
        DayStatusStore.set(.sick, days: 1)
        XCTAssertTrue(check(items, athlete, library).isBlocked, "\"Sick / rest\" today")
        DayStatusStore.set(.concussion, days: nil)
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .headInjury)
        // Only the head is cleared: the sick day goes on, then the first days back count.
        DayStatusStore.clearHeadInjury()
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .sick, "the sick day was forgotten")
        DayStatusStore.set(.active, days: nil)
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .backFromIllness)
    }

    /// "I'm back from vacation": today and the rest of that time away are normal again; a later trip stays, a pause or a sick day is never lifted.
    func testComingHomeEndsOnlyThisTimeAway() {
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: .now))! }
        DayStatusStore.set(.holiday, days: 5)
        DayStatusStore.schedule(.travel, from: day(10), days: 2)
        XCTAssertEqual(DayStatusStore.comeHome(), (0..<5).map(day))
        XCTAssertEqual(DayStatusStore.status(), .active)
        XCTAssertEqual(DayStatusStore.status(on: day(3)), .active)
        XCTAssertEqual(DayStatusStore.status(on: day(10)), .travel, "the later trip was lost")
        XCTAssertEqual(DayStatusStore.comeHome(), [], "not away any more")

        // Told before it began: told two days ago, it began today and has six days.
        DayStatusStore.set(.active, days: nil)
        DayStatusStore.schedule(.holiday, from: day(0), days: 6, now: day(-2).addingTimeInterval(3600))
        XCTAssertEqual(DayStatusStore.status(), .holiday)
        XCTAssertEqual(DayStatusStore.comeHome().count, 6)
        XCTAssertEqual(DayStatusStore.status(on: day(5)), .active)

        DayStatusStore.set(.sick, days: 3)
        XCTAssertEqual(DayStatusStore.comeHome(), [])
        XCTAssertEqual(DayStatusStore.status(), .sick)
        DayStatusStore.set(.active, days: nil)
        DayStatusStore.set(.holiday, days: 3)
        DayStatusStore.set(.concussion, days: nil)
        XCTAssertEqual(DayStatusStore.comeHome(), [])
        XCTAssertEqual(DayStatusStore.status(), .concussion, "coming home lifted a head-injury pause")
    }

    /// Sick for five days, a head knock on the first, cleared on the third: two sick days are left, then the easier days begin.
    func testAHeadKnockWhileSickKeepsTheRestOfTheSickDays() {
        DayStatusStore.set(.sick, days: 5, now: day(-2))
        DayStatusStore.set(.concussion, days: nil, now: day(-2))
        XCTAssertNil(IllnessReturn.day(on: day(-1)), "a head knock counted as being well again")
        DayStatusStore.set(.concussion, days: nil)
        DayStatusStore.clearHeadInjury()
        XCTAssertEqual(DayStatusStore.status(), .sick)
        XCTAssertEqual(DayStatusStore.status(on: day(2)), .sick)
        XCTAssertEqual(DayStatusStore.status(on: day(3)), .active)
        XCTAssertEqual(IllnessReturn.day(on: day(3)), 1)
    }

    func testFeelingBetterDuringThePauseEndsTheIllnessToo() {
        DayStatusStore.set(.sick, days: nil)
        DayStatusStore.set(.concussion, days: nil)
        PainIntake.endIllness()
        XCTAssertEqual(DayStatusStore.status(), .concussion, "feeling better lifted the head-injury pause")
        DayStatusStore.clearHeadInjury()
        XCTAssertEqual(DayStatusStore.status(), .active)
        XCTAssertEqual(IllnessReturn.day(), 1)
    }

    func testAnOpenEndedIllnessOutlastsTheHeadInjuryUntilTheAthleteIsWell() {
        DayStatusStore.set(.sick, days: nil, now: day(-9))
        XCTAssertTrue(DayStatusStore.pauseForHead([.head], now: day(-8)))
        DayStatusStore.clearHeadInjury()
        XCTAssertEqual(DayStatusStore.status(), .sick)
        DayStatusStore.set(.active, days: nil)
        XCTAssertEqual(IllnessReturn.day(), 1, "the easier days start when they are well, not at the head knock")
    }

    func testAHeadInjuryHoldsUntilItIsLiftedAndThenLetsGo() throws {
        let library = try library(), athlete = try athlete()
        let items = workout([try slug(library) { $0.planProfile.role == "primary" }])
        DayStatusStore.set(.concussion, days: nil)
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .headInjury)
        XCTAssertTrue(check(items, athlete, library, coach: true).isBlocked)
        // "Kind of day" (reachable from search) and days told ahead can't end it, for today or for later.
        for status in DayStatus.menu {
            DayStatusStore.set(status, days: 1)
            DayStatusStore.schedule(status, from: .now, days: 3)
            XCTAssertEqual(DayStatusStore.status(), .concussion, "choosing \"\(status.title)\" lifted the head-injury pause without a doctor")
        }
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .headInjury)
        DayStatusStore.clearHeadInjury()
        XCTAssertEqual(DayStatusStore.status(), .sick, "\"Sick\" told during the pause was forgotten")
        UserDefaults.standard.removeObject(forKey: "dayStatus.v1")
        DayStatusStore.set(.concussion, days: nil)
        DayStatusStore.clearHeadInjury()
        XCTAssertFalse(check(items, athlete, library).isBlocked, "cleared, but training stayed paused")
    }

    /// What the check-in saves when the head hurts: the pause starts there and outlives the day and a later "no pain".
    func testAHeadSaidInTheCheckInPausesUntilADoctorClears() throws {
        let library = try library(), athlete = try athlete()
        let items = workout([try slug(library) { $0.planProfile.role == "primary" }])
        XCTAssertFalse(DayStatusStore.pauseForHead([.knee]), "a knee never pauses everything")
        XCTAssertEqual(DayStatusStore.status(), .active)
        PainStore.set(PainReport(day: DayKey.of(day(-1)), areas: [.head], level: .little), on: day(-1))
        XCTAssertTrue(DayStatusStore.pauseForHead([.head, .neck], now: day(-1)))
        XCTAssertFalse(DayStatusStore.pauseForHead([.head]), "told to the team once, not twice")
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .headInjury, "reported yesterday, open again today")
        PainStore.clearToday()
        PainFollowUp.markResolved()
        XCTAssertEqual(check(items, athlete, library).hold?.reason, .headInjury, "\"no pain\" ended a head-injury pause without a doctor")
        DayStatusStore.clearHeadInjury()
        XCTAssertFalse(check(items, athlete, library).isBlocked)
    }

    /// The answers live on the phone: nothing here needs a network, and a restart reads the same place.
    func testARestrictionSurvivesARestartWithoutANetwork() throws {
        let library = try library(), first = try athlete()
        let knee = workout([try slug(library) { PainFilter.loads($0, areas: [.knee]) }])
        PainStore.set(PainReport(day: DayKey.of(.now), areas: [.knee], level: .some), on: .now)
        XCTAssertEqual(check(knee, first, library).nothingLeft, .pain)
        // A new launch: another store, another athlete object, only what was saved.
        UserDefaults.standard.synchronize()
        XCTAssertEqual(check(knee, try athlete(), library).nothingLeft, .pain)
    }

    func testSomeIllnessDoubtKeepsTheDayLighter() throws {
        let library = try library(), athlete = try athlete()
        IllnessStore.set(.unsure)
        let day = try XCTUnwrap(TodayEngine.trainingDay(athlete, sessions: [], catalogue: library, plannedGymDay: true))
        XCTAssertLessThan(day.readiness, .normal, "\"until then today stays light\" was said, not done")
        IllnessStore.set(.no)
        XCTAssertEqual(try XCTUnwrap(TodayEngine.trainingDay(athlete, sessions: [], catalogue: library, plannedGymDay: true)).readiness, .normal)
    }

    // MARK: After pain

    func testAWorkoutKeptFromBeforeThePainLeavesTheAreaOutThenEasesItIn() throws {
        let library = try library(), athlete = try athlete()
        let loads = try slug(library) { $0.planProfile.role == "primary" && PainFilter.loads($0, areas: [.knee]) }
        let free = try slug(library) { $0.planProfile.role == "primary" && !PainFilter.loads($0, areas: [.knee]) }
        let items = workout([loads, free])
        PainStore.set(PainReport(day: DayKey.of(day(-1)), areas: [.knee], level: .some), on: day(-1))
        XCTAssertEqual(Set(check(items, athlete, library).leftOut.keys), [0], "pain from yesterday, not said gone, is still open")
        XCTAssertTrue(TodayEngine.painProgression(library.item(loads)).open)
        PainFollowUp.markResolved(areas: [.knee])
        let eased = TodayEngine.painProgression(library.item(loads))
        XCTAssertEqual(eased.easing, .knee, "said gone today: day one of ten, no step up")
        XCTAssertTrue(eased.holdsLoad)
        XCTAssertFalse(TodayEngine.painProgression(library.item(free)).holdsLoad)
        XCTAssertNil(check(items, athlete, library).leftOut[1])
    }

    // MARK: The Watch

    private func forgetTheWatch() {
        for key in [WatchPain.acknowledgedKey, WatchPain.areasKey, WatchPain.atKey, WatchPain.athleteKey, WatchPain.athletesKey, WatchPain.planAthleteKey] {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    /// Log out on the phone, another athlete signs in, the Watch still holds the first one's pain.
    func testPainOfTheAthleteBeforeIsNeverFiledForTheNextOne() throws {
        forgetTheWatch()
        defer { forgetTheWatch() }
        let first = try athlete("soccer"), second = try athlete("tennis")
        WatchPain.setAthlete(first.id)
        let before = WatchTodayPayload.make(athlete: first, week: nil)
        let at = WatchPain.report(.head, plan: before)
        XCTAssertEqual(WatchPain.pending(before)?.athlete, first.id)
        // Logged out: the phone forgets what it had filed.
        UserDefaults.standard.removeObject(forKey: WatchPain.acknowledgedKey)
        WatchPain.forgetAthletes()
        PhoneWatchBridge.apply(day: DayKey.of(.now), hardness: 3, body: 3, pain: true, areas: [.head], level: .some, painAt: at, athleteId: first.id)
        XCTAssertNil(PainStore.report())
        WatchPain.setAthlete(second.id)
        PhoneWatchBridge.apply(day: DayKey.of(.now), hardness: 3, body: 3, pain: true, areas: [.head], level: .some, painAt: at, athleteId: first.id)
        XCTAssertNil(PainStore.report(), "another athlete's pain was filed")
        XCTAssertNotEqual(DayStatusStore.status(), .concussion, "another athlete's head injury paused this one")
        XCTAssertNil(MindsetStore.reflection(on: .now))
        let plan = WatchTodayPayload.make(athlete: second, week: nil)
        XCTAssertNil(WatchPain.pending(plan), "the Watch still held the next athlete for it")
        WatchPain.settle(plan)
        XCTAssertNil(WatchPain.pending(nil), "kept on the Watch although it was somebody else's")
        // "Sick" said on this Watch is the first athlete's too.
        WatchPain.settle(before)
        IllnessStore.set(.yes)
        WatchPain.settle(before)
        XCTAssertEqual(IllnessStore.answer(), .yes)
        WatchPain.settle(plan)
        XCTAssertNil(IllnessStore.answer(), "the next athlete couldn't start because the last one was sick")
    }

    func testPainFromTheWatchIsFiledOnceAndAcknowledged() throws {
        forgetTheWatch()
        defer { forgetTheWatch() }
        let library = try library(), athlete = try athlete()
        let at = WatchPain.report(.knee)
        XCTAssertNotNil(WatchPain.pending(nil))
        PhoneWatchBridge.apply(day: DayKey.of(.now), hardness: nil, body: nil, pain: true, areas: [.knee], level: .some, painAt: at)
        XCTAssertEqual(PainStore.report()?.areas, [.knee])
        var plan = WatchTodayPayload.make(athlete: athlete, week: nil)
        XCTAssertNil(WatchPain.pending(plan), "the phone's plan includes it now")
        PainStore.clearToday()
        PhoneWatchBridge.apply(day: DayKey.of(.now), hardness: nil, body: nil, pain: true, areas: [.knee], level: .some, painAt: at)
        XCTAssertNil(PainStore.report(), "a late copy brought back pain the athlete had said was gone")
        // An older phone build sends none of the new fields: still readable, and what's said on the wrist counts.
        plan.hold = nil; plan.painAcknowledgedAt = nil
        XCTAssertNotNil(WatchPain.pending(try JSONDecoder().decode(WatchTodayPayload.self, from: JSONEncoder().encode(plan))))
        PainStore.set(PainReport(day: DayKey.of(.now), areas: [.knee], level: .some))
        XCTAssertEqual(WatchTodayPayload.make(athlete: athlete, week: nil).painAreas, ["knee"], "a workout running on the Watch doesn't hear of it")
        IllnessStore.set(.yes)
        XCTAssertEqual(WatchTodayPayload.make(athlete: athlete, week: nil).hold?.reason, .illness)
        _ = library
    }
}
