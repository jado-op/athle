import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 2.3: every session has a purpose, development and maintenance differ, the window is a limit
/// (not a goal), conditioning follows the week's development need — and safety stays as it was.
final class StrengthDevelopmentTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()

    private let fullGym: Set<String> = ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "cones",
                                        "kettlebell", "weight-plate", "trap-bar", "low-bar", "step", "mini-band", "slider", "cable-machine",
                                        "lat-pulldown", "foam-roller", "jump-rope", "bumper-plates", "landmine", "hurdle", "ball", "stick", "partner", "space-run", "space-jump", "space-throw"]
    private let date = Date(timeIntervalSince1970: 1_790_000_000)

    private func day(_ sport: String, phase: SeasonPhase, age: Int = 16, experience: TrainingExperience = .intermediate,
                     practice: PracticeIntensity? = nil, readiness: ReadinessLevel = .normal, painAreas: Set<PainArea> = [],
                     recent: RecentLoad = RecentLoad(), gymDay: Bool = true) -> TrainingDay {
        TrainingDay(date: date, phase: phase, age: age, experience: experience,
                    demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: nil),
                    practice: practice, readiness: readiness, painAreas: painAreas, recent: recent, plannedGymDay: gymDay)
    }

    private func build(_ day: TrainingDay, sport: String, equipment: Set<String>? = nil) -> (SessionDecision, GeneratedSession) {
        let decision = SessionPlanner.decide(day)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil,
                             equipment: equipment ?? fullGym, seed: "test")
        return (decision, SessionBuilder.build(decision, day: day, kit: kit))
    }

    private func profile(_ item: GeneratedPlannedItem) -> ExerciseProfile? { Self.catalogue.item(item.itemSlug)?.planProfile }

    // MARK: Intent

    func testCompetitiveSeasonKeepsStrengthWithoutAddingVolume() {
        let (decision, session) = build(day("basketball", phase: .inSeason), sport: "basketball")
        XCTAssertEqual(decision.sessionType, .gymDevelopment)
        XCTAssertEqual(decision.intent, .maintain, "an experienced athlete in season keeps strength")
        XCTAssertEqual(decision.purpose, .maintainStrength)
        for item in session.items where [.primaryStrength, .secondaryStrength].contains(item.block) {
            XCTAssertLessThanOrEqual(item.dose.sets, 2, "in season ≤ 2 sets per main lift: no extra sets added to fill time")
        }
        XCTAssertFalse(session.items.contains { $0.block == .conditioning }, "practice gives the conditioning in season")
    }

    func testBeginnerInSeasonStillDevelopsFundamentals() {
        let decision = SessionPlanner.decide(day("basketball", phase: .inSeason, age: 14, experience: .beginner))
        XCTAssertEqual(decision.intent, .develop, "a beginner has nothing built yet to keep (AAP 2020, Lesinski 2016)")
    }

    func testAHardPracticeDayHasNoSupplementalStrength() {
        let (decision, session) = build(day("soccer", phase: .inSeason, practice: .hard, gymDay: false), sport: "soccer")
        XCTAssertFalse([.gymDevelopment, .afterPractice].contains(decision.sessionType))
        XCTAssertNotEqual(decision.intent, .develop)
        XCTAssertFalse(session.items.contains { $0.block == .primaryStrength }, "no strength work on a hard-practice day off the plan")
    }

    // MARK: Strength after practice

    func testRunnerStrengthDayAfterPracticeCarriesAMainLegLift() {
        var runner = day("cross-country", phase: .inSeason, age: 15, experience: .beginner, practice: .normal)
        runner.strengthAfterPractice = true
        let (decision, session) = build(runner, sport: "cross-country")
        XCTAssertEqual(decision.sessionType, .afterPractice)
        XCTAssertTrue(decision.reasons.contains(.strengthAfterPractice))
        XCTAssertTrue(session.items.contains { $0.block == .primaryStrength && (profile($0)?.isLower ?? false) && profile($0)?.role == "primary" },
                      "the strength day the reason promises has a real lower-body main lift")
        XCTAssertFalse(session.items.contains { $0.block == .conditioning }, "a runner's practice is the endurance: no extra running")
    }

    func testNoMainLegLiftTheDayAfterHeavyLegs() {
        var runner = day("cross-country", phase: .inSeason, age: 15, experience: .beginner, practice: .normal,
                         recent: RecentLoad(days: [DayLoad(daysAgo: 1, heavyLower: true)]))
        runner.strengthAfterPractice = true
        let (_, session) = build(runner, sport: "cross-country")
        XCTAssertFalse(session.items.contains { $0.block == .primaryStrength && (profile($0)?.isLower ?? false) && (profile($0)?.fatigue ?? 0) >= 4 },
                       "legs keep their 48 h between heavy sessions")
    }

    func testMissingEquipmentStillBuildsOnlyWhatTheKitAllows() {
        var runner = day("cross-country", phase: .inSeason, age: 15, experience: .beginner, practice: .normal)
        runner.strengthAfterPractice = true
        let bodyweight: Set<String> = ["wall"]
        let (_, session) = build(runner, sport: "cross-country", equipment: bodyweight)
        XCTAssertFalse(session.items.isEmpty)
        for item in session.items {
            guard let catalogueItem = Self.catalogue.item(item.itemSlug) else { continue }
            XCTAssertTrue(PlanGenerator.isEligibleForEquipment(catalogueItem, available: bodyweight), "\(item.itemSlug) needs kit the athlete doesn't have")
        }
    }

    // MARK: No padding

    func testACoreSessionIsNotPaddedWithTrunkExercises() {
        var rower = day("rowing", phase: .offSeason, age: 18, experience: .experienced)
        rower.gym = GymRequest(focus: .core, length: .standard, anchorSeed: "block-1")
        let (decision, session) = build(rower, sport: "rowing")
        XCTAssertEqual(decision.gymFocus, .core)
        let trunk = session.items.filter { $0.block == .accessory }
        XCTAssertLessThanOrEqual(trunk.count, 5, "two anchors and three accessories at most — no loop of extra trunk work")
    }

    func testSessionEndsWhenItsWorkIsDoneOnALighterDay() {
        let (decision, session) = build(day("golf", phase: .offSeason, age: 17, readiness: .belowNormal), sport: "golf")
        XCTAssertEqual(decision.intent, .reduced)
        XCTAssertFalse(session.items.contains { $0.block == .accessory && $0.rationale == "Extra resilience work while there's time." },
                       "a lighter day isn't filled up to its window")
    }

    // MARK: Conditioning

    func testConditioningIsNotAddedToUnusedTime() {
        // The week's conditioning is already done: a long free window doesn't buy more.
        let done = RecentLoad(days: (1...4).map { DayLoad(daysAgo: $0, capacities: [.aerobic], conditioningMinutes: 60, sessionType: .conditioning) })
        let decision = SessionPlanner.decide(day("skiing", phase: .offSeason, recent: done, gymDay: false))
        XCTAssertNotEqual(decision.sessionType, .conditioning)
        XCTAssertNil(decision.conditioning.flatMap { $0 == .recovery ? nil : $0 })
    }

    func testOffSeasonAerobicDevelopmentAimsForTheSportsWeeklyMinutes() {
        // One normal practice and a 30-minute ride: the old target (half, for one practice) was already met.
        let week = RecentLoad(days: [DayLoad(daysAgo: 2, practice: .normal),
                                     DayLoad(daysAgo: 3, capacities: [.aerobic], conditioningMinutes: 30, sessionType: .conditioning)])
        let skier = day("skiing", phase: .offSeason, recent: week, gymDay: false)
        XCTAssertEqual(WeekDevelopment.status(.aerobic, WeekDevelopmentFacts(day: skier)), .developmentRequired)
        XCTAssertGreaterThanOrEqual(SessionPlanner.conditioningRemaining(skier), 20, "aerobic development still has room this week")
    }

    func testMissingPracticeDetailsStayUnknown() {
        let unknown = RecentLoad(days: (1...3).map { DayLoad(daysAgo: $0, practice: .normal) })
        XCTAssertEqual(unknown.conditioningPracticeDays, 3, "an ordinary practice is the sport's expected conditioning")
        XCTAssertEqual(unknown.conditioningMinutes, 0, "never turned into measured minutes")
        let light = RecentLoad(days: (1...3).map { DayLoad(daysAgo: $0, practice: .light) })
        XCTAssertEqual(light.conditioningPracticeDays, 0, "a confirmed light practice gives no conditioning")
        XCTAssertEqual(light.practiceDays, 3, "it still counts as practice")
    }

    // MARK: Progression

    func testMaintenanceProgressionHoldsWhereDevelopmentStepsUp() {
        let dose = Dose(kind: "reps", sets: 2, reps: 5)
        let steady = [LoggedSet(reps: 5, weightKg: 60, seconds: nil), LoggedSet(reps: 5, weightKg: 60, seconds: nil)]
        let develop = ProgressionEngine.next(last: steady, dose: dose, sessionRPE: 7, isYouth: true, stepKg: 2.5,
                                             previous: steady, previousRPE: 7)
        let maintain = ProgressionEngine.next(last: steady, dose: dose, sessionRPE: 7, isYouth: true, stepKg: 2.5,
                                              previous: steady, previousRPE: 7, maintain: true)
        XCTAssertEqual(develop?.weightKg, 62.5)
        XCTAssertEqual(maintain?.weightKg, 60, "keeping strength holds the weight")
        XCTAssertEqual(maintain?.state, .hold)
        // A weight that is clearly light still steps up: maintenance keeps the intensity.
        let light = [LoggedSet(reps: 5, weightKg: 60, seconds: nil), LoggedSet(reps: 8, weightKg: 60, seconds: nil)]
        XCTAssertEqual(ProgressionEngine.next(last: light, dose: dose, sessionRPE: 6, isYouth: true, stepKg: 2.5, maintain: true)?.weightKg, 62.5)
        // Pain still pauses either way.
        XCTAssertEqual(ProgressionEngine.next(last: steady, dose: dose, sessionRPE: 7, isYouth: true, stepKg: 2.5,
                                              previous: steady, previousRPE: 7, painInArea: true, maintain: true)?.state, .pauseForReview)
    }

    // MARK: Determinism and safety

    func testDecisionsAndSessionsAreDeterministic() {
        let a = build(day("rowing", phase: .offSeason, age: 18, experience: .experienced), sport: "rowing")
        let b = build(day("rowing", phase: .offSeason, age: 18, experience: .experienced), sport: "rowing")
        XCTAssertEqual(a.0, b.0)
        XCTAssertEqual(a.1.items.map(\.itemSlug), b.1.items.map(\.itemSlug))
    }

    func testPainAndRestBehaviourIsUnchanged() {
        // (A head injury never reaches the planner: the safety gate stops the day first — `PainSafetyTests`.)
        var ill = day("soccer", phase: .offSeason)
        ill.illnessReturnDay = 1
        let (back, backSession) = build(ill, sport: "soccer")
        XCTAssertFalse(backSession.items.contains { $0.block == .power }, "the first day back after illness: nothing fast")
        XCTAssertNotEqual(back.intent, .develop, "coming back is never a development day")
        let (_, knee) = build(day("soccer", phase: .offSeason, painAreas: [.knee]), sport: "soccer")
        for item in knee.items {
            guard let catalogueItem = Self.catalogue.item(item.itemSlug) else { continue }
            XCTAssertFalse(PainFilter.loads(catalogueItem, areas: [.knee]), "\(item.itemSlug) loads the painful knee")
        }
    }
}
