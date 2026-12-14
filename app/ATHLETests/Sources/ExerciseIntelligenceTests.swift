import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 2.4: what actually happened reaches the plan (reported practice, declined sessions, recent exposure),
/// exercise selection follows the session's purpose, and safety stays authoritative.
final class ExerciseIntelligenceTests: XCTestCase {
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

    private func day(_ sport: String, phase: SeasonPhase = .offSeason, age: Int = 16, experience: TrainingExperience = .intermediate,
                     practice: PracticeIntensity? = nil, recent: RecentLoad = RecentLoad(), context: ContextSignals = ContextSignals(),
                     gymDay: Bool = true) -> TrainingDay {
        var d = TrainingDay(date: date, phase: phase, age: age, experience: experience,
                            demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: nil),
                            practice: practice, recent: recent, plannedGymDay: gymDay)
        d.context = context
        return d
    }

    private func build(_ day: TrainingDay, sport: String) -> (SessionDecision, GeneratedSession) {
        let decision = SessionPlanner.decide(day)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil, equipment: fullGym, seed: "test")
        return (decision, SessionBuilder.build(decision, day: day, kit: kit))
    }

    private func yesterday(_ practice: PracticeIntensity, reported: Bool?) -> RecentLoad {
        RecentLoad(days: [DayLoad(daysAgo: 1, practice: practice, practiceReported: reported)])
    }

    // MARK: 1. Yesterday's practice reaches today

    func testReportedPracticeEffortMapsWithoutGuessing() {
        XCTAssertEqual(PracticeReport.intensity(rpe: 8, hard: nil), .hard)
        XCTAssertEqual(PracticeReport.intensity(rpe: 3, hard: nil), .light)
        XCTAssertEqual(PracticeReport.intensity(rpe: 5, hard: 5), .normal, "the 0–10 effort wins over the 1–5")
        XCTAssertEqual(PracticeReport.intensity(rpe: nil, hard: 4), .hard)
        XCTAssertNil(PracticeReport.intensity(rpe: nil, hard: nil), "nothing said = nothing made up")
        XCTAssertNil(PracticeReport.harderThanUsual(rpe: 9, earlier: [5, 5, 6]), "no usual before six rated practices")
        XCTAssertEqual(PracticeReport.harderThanUsual(rpe: 8, earlier: [5, 6, 6, 5, 6, 6]), true)
        XCTAssertEqual(PracticeReport.harderThanUsual(rpe: 7, earlier: [5, 6, 6, 5, 6, 6]), false)
    }

    func testReportedHardPracticeYesterdayTrimsLegVolumeAndJumps() {
        let decision = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: true)))
        XCTAssertTrue(decision.reasons.contains(.hardPracticeYesterday))
        XCTAssertTrue(decision.avoidToday.contains(.highVolumeLowerBody))
        XCTAssertTrue(decision.avoidToday.contains(.highImpact))
        XCTAssertFalse(decision.avoidToday.contains(.heavyLowerBody), "no blanket rest: heavy strength at low volume stays allowed")
        XCTAssertEqual(decision.sessionType, SessionPlanner.decide(day("soccer")).sessionType,
                       "the input is connected without forcing a different kind of workout")
    }

    func testReportedHardPracticeMeansFewerLegSetsNotNoLegs() {
        func lowerSets(_ s: GeneratedSession) -> Int {
            s.items.filter { [.secondaryStrength, .accessory].contains($0.block) && (Self.catalogue.item($0.itemSlug)?.planProfile.isLower ?? false) }
                .reduce(0) { $0 + $1.dose.sets }
        }
        let (_, normal) = build(day("soccer"), sport: "soccer")
        let (_, after) = build(day("soccer", recent: yesterday(.hard, reported: true)), sport: "soccer")
        XCTAssertLessThan(lowerSets(after), lowerSets(normal), "less leg volume after a reported hard practice")
        XCTAssertTrue(after.items.contains { $0.block == .primaryStrength }, "the main lift stays")
    }

    func testExpectedHardPracticeFromTheScheduleAloneChangesNothing() {
        let reported = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: nil)))
        XCTAssertFalse(reported.reasons.contains(.hardPracticeYesterday), "a calendar title is an expectation, not a report")
    }

    func testLegsFreshAnswerLiftsTheCaution() {
        var fresh = ContextSignals()
        fresh.legsFresh = true
        let decision = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: true), context: fresh))
        XCTAssertFalse(decision.reasons.contains(.hardPracticeYesterday), "the athlete's own answer moves the plan")
    }

    func testLegsFreshNeverRelaxesASafetyFloor() {
        var fresh = ContextSignals()
        fresh.legsFresh = true
        fresh.fatigue = [.lower: 3]
        let decision = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: true), context: fresh))
        XCTAssertTrue(decision.avoidToday.contains(.highVolumeLowerBody), "very tired legs stay very tired")
    }

    func testLowLegLoadSportIgnoresHardPracticeForLegs() {
        let decision = SessionPlanner.decide(day("golf", recent: yesterday(.hard, reported: true)))
        XCTAssertFalse(decision.reasons.contains(.hardPracticeYesterday), "a hard range session isn't a leg load")
    }

    func testLightPracticeIsNotCountedAsConditioning() {
        let light = RecentLoad(days: (1...4).map { DayLoad(daysAgo: $0, practice: .light, practiceReported: true) })
        XCTAssertEqual(light.conditioningPracticeDays, 0)
        XCTAssertEqual(light.practiceDays, 4)
    }

    func testCheckInAsksOnceAfterAReportedHardPractice() {
        let now = date
        let questions = AthleteContext.questions([], now: now, hardPractice: .init(harderThanUsual: true))
        XCTAssertEqual(questions.count, 1)
        XCTAssertEqual(questions.first?.question, "How are your legs feeling?")
        XCTAssertEqual(questions.first?.context, "Yesterday's practice was harder than usual.")
        let answered = AthleteContext.legsAnswer(.backToNormal, relatedTo: questions[0].id, now: now)
        XCTAssertTrue(AthleteContext.questions([answered], now: now, hardPractice: .init(harderThanUsual: true)).isEmpty, "asked once")
        XCTAssertTrue(AthleteContext.signals([answered], on: now).legsFresh)
        let tired = AthleteContext.legsAnswer(.veryTired, relatedTo: questions[0].id, now: now)
        XCTAssertEqual(AthleteContext.signals([tired], on: now).lowerFatigue, 3)
        XCTAssertFalse(AthleteContext.signals([tired], on: now).legsFresh)
    }

    func testNoQuestionWithoutAReport() {
        XCTAssertTrue(AthleteContext.questions([], now: date).isEmpty)
    }

    // MARK: 2. Optional sessions

    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func daysAgo(_ n: Int) -> Date { cal.date(byAdding: .day, value: -n, to: cal.startOfDay(for: date))! }
    private func offers(_ list: [(Int, OptionalSessions.Outcome)]) -> [(offer: OptionalSessions.Offer, outcome: OptionalSessions.Outcome)] {
        list.map { (OptionalSessions.Offer(day: daysAgo($0.0), type: .conditioning), $0.1) }
    }

    func testOutcomesAreKeptApart() {
        XCTAssertEqual(OptionalSessions.outcome(.init(finished: true, outside: true)), .done)
        XCTAssertEqual(OptionalSessions.outcome(.init(started: true)), .partial)
        XCTAssertEqual(OptionalSessions.outcome(.init(outside: true)), .trainedElsewhere)
        XCTAssertEqual(OptionalSessions.outcome(.init(toldNoTime: true)), .noTime)
        XCTAssertEqual(OptionalSessions.outcome(.init(saidRest: true)), .declined)
        XCTAssertEqual(OptionalSessions.outcome(.init()), .unknown)
        XCTAssertFalse(OptionalSessions.Outcome.partial.isNotDone, "a partial session isn't a refusal")
    }

    func testThreeUndoneOffersInARowPauseThemWithoutAnAnswer() {
        let three = offers([(6, .unknown), (4, .declined), (2, .trainedElsewhere)])
        let through = OptionalSessions.pausedThrough(three, answers: [], today: date, calendar: cal)
        XCTAssertEqual(through, cal.date(byAdding: .day, value: 12, to: cal.startOfDay(for: date)), "14 days from the last offer")
        XCTAssertTrue(OptionalSessions.shouldAsk(three, answers: [], today: date, calendar: cal))
        // Two undone and one done: still offered, nothing asked.
        let mixed = offers([(6, .unknown), (4, .done), (2, .declined)])
        XCTAssertNil(OptionalSessions.pausedThrough(mixed, answers: [], today: date, calendar: cal))
        XCTAssertFalse(OptionalSessions.shouldAsk(mixed, answers: [], today: date, calendar: cal))
        // Old offers don't count.
        XCTAssertNil(OptionalSessions.pausedThrough(offers([(30, .unknown), (25, .unknown), (20, .unknown)]), answers: [], today: date, calendar: cal))
    }

    func testDeclinesCauseNoRepeatedPressure() {
        let three = offers([(6, .declined), (4, .declined), (2, .declined)])
        // Asked once; any answer (Skip included) stops the question for six weeks.
        let skipped = [OptionalSessions.Answer(day: daysAgo(1), reason: nil)]
        XCTAssertFalse(OptionalSessions.shouldAsk(three, answers: skipped, today: date, calendar: cal))
        XCTAssertNotNil(OptionalSessions.pausedThrough(three, answers: skipped, today: date, calendar: cal), "Skip keeps the automatic pause")
        // The athlete's reason sets how long.
        let time = [OptionalSessions.Answer(day: daysAgo(1), reason: .notEnoughTime)]
        XCTAssertEqual(OptionalSessions.pausedThrough(three, answers: time, today: date, calendar: cal),
                       cal.date(byAdding: .day, value: 26, to: cal.startOfDay(for: date)))
        // The answer alone pauses, even once the offers are old.
        XCTAssertNotNil(OptionalSessions.pausedThrough([], answers: time, today: date, calendar: cal))
        XCTAssertNil(OptionalSessions.pausedThrough([], answers: [OptionalSessions.Answer(day: daysAgo(40), reason: .notEnoughTime)],
                                                    today: date, calendar: cal), "and it ends")
    }

    func testAPausedOfferLeavesTheFreeDayFreeWithoutCatchUp() {
        var free = day("soccer", phase: .preSeason, gymDay: false)
        let offered = SessionPlanner.decide(free)
        guard offered.sessionType == .conditioning else {
            return XCTFail("precondition: a free pre-season soccer day offers conditioning, got \(offered.sessionType)")
        }
        free.optionalPaused = true
        let paused = SessionPlanner.decide(free)
        XCTAssertEqual(paused.sessionType, .rest)
        XCTAssertTrue(paused.reasons.contains(.optionalPaused))
        // A planned gym day is the plan, not an offer: the pause never touches it, and adds nothing to it.
        var planned = day("soccer", phase: .preSeason, gymDay: true)
        let before = build(planned, sport: "soccer")
        planned.optionalPaused = true
        let after = build(planned, sport: "soccer")
        XCTAssertEqual(before.0.sessionType, after.0.sessionType)
        XCTAssertEqual(before.1.items.map(\.itemSlug), after.1.items.map(\.itemSlug), "no catch-up volume")
        XCTAssertFalse(after.0.reasons.contains(.optionalPaused))
    }

    // MARK: Part A.3 — loaded lower primaries count toward heavy-leg spacing

    func testLoadedLowerPrimariesCountAsHeavyLegs() {
        // Goblet squat (fatigue 3) with two loaded sets counts; before 2.4 only fatigue 4+ did.
        XCTAssertTrue(RecentLoad.heavyLower(isLower: true, fatigue: 3, role: "primary", loadedSets: 2))
        // Bodyweight or a single loaded set doesn't.
        XCTAssertFalse(RecentLoad.heavyLower(isLower: true, fatigue: 3, role: "primary", loadedSets: 0))
        XCTAssertFalse(RecentLoad.heavyLower(isLower: true, fatigue: 3, role: "primary", loadedSets: 1))
        // Loaded accessories don't; fatigue 4+ lower work always does; upper work never does.
        XCTAssertFalse(RecentLoad.heavyLower(isLower: true, fatigue: 2, role: "accessory", loadedSets: 3))
        XCTAssertTrue(RecentLoad.heavyLower(isLower: true, fatigue: 4, role: "secondary", loadedSets: 0))
        XCTAssertFalse(RecentLoad.heavyLower(isLower: false, fatigue: 5, role: "primary", loadedSets: 4))
    }

    // MARK: Parts B/C — purpose-driven ranking of the main lifts

    private func gym(_ sport: String, focus: GymFocus, age: Int = 17, experience: TrainingExperience = .intermediate,
                     on date: Date? = nil, seed: String = "test", coach: Bool = false,
                     stalled: Set<String> = []) -> GeneratedSession {
        var d = day(sport, age: age, experience: experience)
        if let date { d.date = date }
        d.gym = GymRequest(focus: focus, length: .standard, anchorSeed: "athlete|1", stalledAnchors: stalled)
        let decision = SessionPlanner.decide(d)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil,
                             equipment: fullGym, trainsUnderCoach: coach, seed: seed)
        return SessionBuilder.build(decision, day: d, kit: kit)
    }

    private func mains(_ s: GeneratedSession) -> [String] { s.items.filter { $0.block == .primaryStrength }.map(\.itemSlug) }

    func testBeginnerFoundationGetsPlainBaseLifts() {
        let s = gym("soccer", focus: .full, age: 15, experience: .beginner)
        XCTAssertFalse(mains(s).isEmpty)
        for slug in mains(s) {
            XCTAssertNil(Self.catalogue.item(slug)?.variant, "\(slug): a new lifter learns the base movement, not a variant")
        }
    }

    func testExperiencedPowerlifterGetsTheCompetitionBench() {
        let s = gym("powerlifting", focus: .upper, age: 18, experience: .experienced)
        XCTAssertTrue(mains(s).contains("bench-press"), "\(mains(s))")
        XCTAssertEqual(ExposureClass.of(Self.catalogue.item("bench-press")!, profile: Self.catalogue.item("bench-press")!.planProfile,
                                        sport: "powerlifting", weights: [:], stage: .performance, intent: .develop), .direct)
    }

    func testSupervisionStaysAuthoritativeOverTheSportsOwnLifts() {
        let alone = gym("powerlifting", focus: .lower, age: 18, experience: .experienced)
        XCTAssertFalse(mains(alone).contains("barbell-back-squat"), "a coached lift needs a coach, competition lift or not")
        for slug in mains(alone) { XCTAssertFalse(Self.catalogue.item(slug)?.isCoached ?? true) }
    }

    func testGolfPowerIsRotationalNotAChestPass() {
        let s = gym("golf", focus: .upper)
        let power = s.items.filter { $0.block == .power }.compactMap { Self.catalogue.item($0.itemSlug)?.planProfile.group }
        XCTAssertEqual(power.first, "throw-rotational", "\(power)")
        XCTAssertEqual(PrimaryRanking.powerOrder(["throw-chest", "throw-overhead", "throw-rotational", "push-vertical-power"],
                                                 weights: ["rotational-power": 0.9]),
                       ["throw-rotational", "throw-chest", "throw-overhead", "push-vertical-power"])
        XCTAssertEqual(PrimaryRanking.powerOrder(["olympic", "jump-vertical", "jump-horizontal"], weights: [:]),
                       ["olympic", "jump-vertical", "jump-horizontal"], "no weights: the listed order holds")
    }

    func testAnchorsStayAcrossSessionsInABlockAndBuildsAreDeterministic() {
        let block = GymRequest.block(for: date)
        let start = Date(timeIntervalSince1970: Double(block) * 28 * 86_400 + 3_600)
        let a = gym("basketball", focus: .full, on: start, seed: "day-1")
        let b = gym("basketball", focus: .full, on: start.addingTimeInterval(5 * 86_400), seed: "day-6")
        XCTAssertEqual(mains(a), mains(b), "same block: same main lifts, whatever the day's seed")
        XCTAssertEqual(gym("basketball", focus: .full, on: start, seed: "day-1").items.map(\.itemSlug), a.items.map(\.itemSlug))
    }

    func testAStallDoesNotSwapANewLiftersAnchor() {
        let first = gym("soccer", focus: .full, age: 15, experience: .beginner)
        let stalled = gym("soccer", focus: .full, age: 15, experience: .beginner, stalled: Set(mains(first)))
        XCTAssertEqual(mains(first), mains(stalled), "a new lifter is still learning: a stall is not a reason to change")
    }

    func testBeginnerLoadNeverStepsUpOnRepsAlone() {
        let dose = Dose(kind: "reps", sets: 2, reps: 8)
        let sets = [LoggedSet(reps: 8, weightKg: 20), LoggedSet(reps: 11, weightKg: 20)]
        let experienced = ProgressionEngine.next(last: sets, dose: dose, sessionRPE: nil, isYouth: true, stepKg: 2.5)
        XCTAssertEqual(experienced?.weightKg, 22.5, "reps past the target step up when technique isn't the question")
        let beginner = ProgressionEngine.next(last: sets, dose: dose, sessionRPE: nil, isYouth: true, stepKg: 2.5,
                                              previous: sets, previousRPE: nil, learning: true)
        XCTAssertEqual(beginner?.weightKg, 20, "no effort answer: the weight holds")
        let rated = ProgressionEngine.next(last: sets, dose: dose, sessionRPE: 6, isYouth: true, stepKg: 2.5,
                                           previous: sets, previousRPE: 6, learning: true)
        XCTAssertEqual(rated?.weightKg, 22.5, "two steady sessions with the athlete's own effort answer still step up")
    }

    // MARK: Part A.5 / C.17 — trunk work never fills time

    func testTrunkNeverFillsASession() {
        for sport in ["rowing", "volleyball", "soccer"] {
            for practice in [PracticeIntensity.normal, nil] {
                let (_, s) = build(day(sport, age: 18, experience: .experienced, practice: practice), sport: sport)
                let trunk = s.items.filter { Self.catalogue.item($0.itemSlug)?.planProfile.role == "trunk" }
                XCTAssertLessThanOrEqual(trunk.count, 2, "\(sport) \(String(describing: practice)): \(trunk.map(\.itemSlug))")
                let main = s.items.filter { $0.block == .primaryStrength }.map(\.dose.sets).max() ?? 99
                for item in trunk { XCTAssertLessThanOrEqual(item.dose.sets, main, "trunk never outweighs the main lift") }
            }
        }
        let core = gym("rowing", focus: .core, age: 18, experience: .experienced)
        XCTAssertGreaterThan(core.items.filter { Self.catalogue.item($0.itemSlug)?.planProfile.role == "trunk" }.count, 2,
                             "a core focus is the athlete's own choice: it may hold more")
    }

    // MARK: Part C.18 — positions and events get their own session

    static let positionPairs: [(String, String, String)] = [
        ("soccer", "goalkeeper", "midfielder"), ("track-and-field", "sprints", "distance"),
        ("baseball", "pitcher", "infield"), ("volleyball", "middle-blocker", "libero"),
        // Not here, on purpose (ENGINE-AUDIT §13.8): basketball guard/center and hockey defence/forward still get the
        // same session — the catalogue has no position drills for them yet. A content gap, listed for review.
    ]

    private func positionGym(_ sport: String, _ position: String, focus: GymFocus) -> GeneratedSession {
        var d = day(sport, age: 17)
        d.demands = SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport],
                                              position: position)
        d.gym = GymRequest(focus: focus, length: .standard, anchorSeed: "athlete|1")
        let decision = SessionPlanner.decide(d)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: position,
                             equipment: fullGym, seed: "test")
        return SessionBuilder.build(decision, day: d, kit: kit)
    }

    func testPositionsGetTheirOwnSession() {
        for (sport, a, b) in Self.positionPairs {
            for focus in [GymFocus.full, .lower] {
                let sa = positionGym(sport, a, focus: focus), sb = positionGym(sport, b, focus: focus)
                let line = { (s: GeneratedSession) in s.items.filter { [.skill, .power, .primaryStrength].contains($0.block) }
                    .map { "\($0.block?.rawValue ?? ""):\($0.itemSlug)" }.joined(separator: " ") }
                                                XCTAssertNotEqual(sa.items.map(\.itemSlug), sb.items.map(\.itemSlug),
                                  "\(sport) \(focus): \(a) and \(b) get the same session — \(line(sa))")
            }
        }
    }

    /// D.21: power is named by type, from the profile, and slow work has no power type.
    func testPowerIsNamedByType() {
        func p(_ group: String, _ quality: String? = nil, role: String = "power") -> ExerciseProfile {
            ExerciseProfile(pattern: "jump", role: role, regions: ["lower"], fatigue: 2, impact: 2, technique: 1,
                            legLoad: 1, group: group, quality: quality)
        }
        XCTAssertEqual(PowerType.of(p("sprint-accel", "acceleration")), .acceleration)
        XCTAssertEqual(PowerType.of(p("sprint-maxv", "max-velocity")), .maxVelocity)
        XCTAssertEqual(PowerType.of(p("jump-vertical", "speed-strength")), .vertical)
        XCTAssertEqual(PowerType.of(p("jump-vertical", "reactive")), .reactive)
        XCTAssertEqual(PowerType.of(p("jump-horizontal", "speed-strength")), .horizontal)
        XCTAssertEqual(PowerType.of(p("throw-rotational", "speed-strength")), .rotational)
        XCTAssertEqual(PowerType.of(p("throw-chest", "speed-strength")), .upperBodyThrow)
        XCTAssertEqual(PowerType.of(p("landing", "deceleration")), .landing)
        XCTAssertEqual(PowerType.of(p("decel", "deceleration")), .deceleration)
        XCTAssertEqual(PowerType.of(p("reactive-agility", "change-of-direction")), .reactiveAgility)
        XCTAssertEqual(PowerType.of(p("olympic", "speed-strength")), .loadedPower)
        XCTAssertEqual(PowerType.of(p("push-vertical-power", "strength-speed")), .loadedPower)
        XCTAssertEqual(PowerType.of(p("shuttle", "repeated-sprint", role: "conditioning")), .repeatedEffort)
        XCTAssertNil(PowerType.of(p("squat-bilateral", "max-strength", role: "primary")))
    }

    /// Phase 2.6 (part B): a warm-up drill prepares a quality, it doesn't develop it.
    func testPreparationIsNotDirectExposure() {
        func p(_ group: String, _ quality: String, role: String) -> ExerciseProfile {
            ExerciseProfile(pattern: "sprint", role: role, regions: ["lower"], fatigue: 1, impact: 1, technique: 1,
                            legLoad: 1, group: group, quality: quality)
        }
        XCTAssertEqual(FastExposure.of(p("sprint-mechanics", "max-velocity", role: "prep"), block: "prep"), .preparation)
        XCTAssertEqual(FastExposure.of(p("sprint-mechanics", "max-velocity", role: "prep"), block: "power"), .preparation)
        XCTAssertEqual(FastExposure.of(p("sprint-accel-drill", "acceleration", role: "speed"), block: "power"), .preparation)
        XCTAssertEqual(FastExposure.of(p("sprint-maxv", "max-velocity", role: "speed"), block: "prep"), .preparation)
        XCTAssertEqual(FastExposure.of(p("sprint-maxv", "max-velocity", role: "speed"), block: "power"), .direct)
        XCTAssertEqual(PowerType.maxVelocity.family, .speed)
        XCTAssertEqual(PowerType.landing.family, .movement)
        XCTAssertEqual(PowerType.loadedPower.family, .power)
    }

    /// Phase 2.6: one goal table for the app and the simulation — every goal the athlete can pick reaches the planner.
    func testEveryGoalMapsToACapacity() {
        XCTAssertEqual(Capacity.fromGoal("maxSpeed"), .speed)
        XCTAssertEqual(Capacity.fromGoal("verticalJump"), .power)
        XCTAssertEqual(Capacity.fromGoal("agility"), .coordination)
        XCTAssertEqual(Capacity.fromGoal("aerobicFitness"), .aerobic)
        XCTAssertEqual(Capacity.fromGoal("strength"), .strength)
        XCTAssertNil(Capacity.fromGoal("confidence"))
    }

}
