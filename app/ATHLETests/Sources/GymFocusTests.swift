import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The athlete's own gym session (owner, 2026-11-19): focus + length, anchors
/// that hold for a block, accessories that rotate, and "you pick" that reads
/// what was trained when (docs/GYM-ALGORITHM-RESEARCH.md).
final class GymFocusTests: XCTestCase {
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

    private func day(phase: SeasonPhase = .offSeason, nextGame: Int? = nil, practice: PracticeIntensity? = nil,
                     gym: GymRequest?, date: Date? = nil) -> TrainingDay {
        var day = TrainingDay(date: date ?? self.date, phase: phase, age: 16, experience: .intermediate,
                              demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug["soccer"], position: nil),
                              practice: practice, daysToNextGame: nextGame, plannedGymDay: true)
        day.gym = gym
        return day
    }

    private func build(_ day: TrainingDay, seed: String = "test") -> (SessionDecision, GeneratedSession) {
        let decision = SessionPlanner.decide(day, requested: .gymDevelopment)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: fullGym, seed: seed)
        return (decision, SessionBuilder.build(decision, day: day, kit: kit))
    }

    private func request(_ focus: GymFocus, _ length: GymLength, last: Set<String> = [], stalled: Set<String> = []) -> GymRequest {
        GymRequest(focus: focus, length: length, anchorSeed: "athlete|1", stalledAnchors: stalled, lastAccessories: last)
    }

    private func anchors(_ session: GeneratedSession) -> [String] {
        session.items.filter { $0.isMainLift }.map(\.itemSlug)
    }

    private func profile(_ slug: String) -> ExerciseProfile? { Self.catalogue.item(slug)?.planProfile }

    func testUpperBodyTrainsNoLegs() {
        let (decision, session) = build(day(gym: request(.upper, .standard)))
        XCTAssertEqual(decision.gymFocus, .upper)
        XCTAssertEqual(session.title, "Upper body")
        for item in session.items where [.primaryStrength, .secondaryStrength].contains(item.block) {
            XCTAssertFalse(profile(item.itemSlug)?.isLower ?? true, "\(item.itemSlug) is a leg lift in an upper-body session")
        }
        XCTAssertEqual(anchors(session).count, 2, "one push, one pull")
    }

    func testLegsHaveSquatAndHingeAnchors() {
        let (_, session) = build(day(gym: request(.lower, .standard)))
        let groups = anchors(session).compactMap { profile($0)?.group }
        XCTAssertTrue(groups.contains { $0.hasPrefix("squat") || $0 == "single-leg-knee" }, "\(groups)")
        XCTAssertTrue(groups.contains { $0.hasPrefix("hinge") || $0 == "single-leg-hip" }, "\(groups)")
    }

    func testLengthsTakeTheirTime() {
        for length in GymLength.allCases {
            let (decision, session) = build(day(gym: request(.full, length)))
            XCTAssertEqual(decision.durationTarget, length.minutes)
            XCTAssertLessThanOrEqual(abs(session.estimatedMinutes - length.minutes), length == .quick ? 8 : 15,
                                     "\(length): \(session.estimatedMinutes) min")
        }
    }

    func testFullLengthEndsWithAFinisherAndQuickHasNone() {
        let (full, fullSession) = build(day(gym: request(.full, .full)))
        XCTAssertNotNil(full.conditioning)
        XCTAssertTrue(fullSession.items.contains { $0.block == .conditioning })
        let (quick, quickSession) = build(day(gym: request(.full, .quick)))
        XCTAssertNil(quick.conditioning)
        XCTAssertFalse(quickSession.items.contains { $0.block == .conditioning })
    }

    /// The page promised "It ends with 15 minutes of conditioning" on a workout without any (no bike, no rope, no time left).
    func testTheFinisherIsOnlyPromisedWhenItIsThere() {
        for minutes in [nil, 20, 45, 60, 90] as [Int?] {
            for focus in [GymFocus.upper, .lower, .full] {
                for equipment in [fullGym, ["wall"], ["dumbbell", "band"]] as [Set<String>] {
                    var day = day(gym: request(focus, .full))
                    day.context.minutes = minutes
                    let decision = SessionPlanner.decide(day, requested: .gymDevelopment)
                    let session = SessionBuilder.build(decision, day: day, kit: AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"],
                                                                                           equipment: equipment, seed: "test"))
                    let promised = session.explanation?.summary.contains("minutes of endurance") ?? false
                    // The strip on "What's different?" draws the whole workout: every exercise has its time, together the minutes said.
                    let workout = PlanSnapshot.Workout(session, catalogue: Self.catalogue), end = workout.timeline.last.map { $0.start + $0.minutes } ?? 0
                    XCTAssertEqual(workout.timeline.count, session.items.count)
                    XCTAssertEqual(end, Double(session.estimatedMinutes), accuracy: 0.01)
                    if session.estimatedMinutes > 5 {
                        XCTAssertEqual(Double(workout.exercises.reduce(0) { $0 + $1.seconds }) / 60, Double(session.estimatedMinutes), accuracy: 1)
                    }
                    XCTAssertEqual(promised, session.items.contains { $0.block == .conditioning }, "\(focus) \(minutes ?? 0) \(equipment.count)")
                }
            }
        }
    }

    /// "Short on time" on workouts the planner really builds, at every point of them: each way is shorter than the one before,
    /// keeps a main lift that was still to do, and leaves warm-up moves only as the planner would.
    func testARunningWorkoutCanEndEarlierInThePlannersOrder() {
        let loaded: (String) -> Bool = { Self.catalogue.item($0).map(SessionDuration.isLoaded) ?? false }
        for length in GymLength.allCases {
            for focus in [GymFocus.upper, .lower, .full, .core] {
                let (decision, session) = build(day(gym: request(focus, length)))
                let plan = LiveQueue.Plan(session.decision ?? decision)
                var queue = LiveQueue(items: session.items)
                XCTAssertEqual(queue.secondsLeft(plan, loaded: loaded), session.duration?.totalSeconds, "\(focus) \(length)")
                for _ in 0..<80 {
                    let full = queue.secondsLeft(plan, loaded: loaded)
                    let lifts = queue.entries.contains { $0.item.block == .primaryStrength && !$0.isClosed }
                    let choices = queue.shorterMinutes(plan, loaded: loaded)
                    for minutes in choices {
                        let way = queue.shortened(to: minutes, plan, loaded: loaded)
                        XCTAssertLessThan(way.seconds, full)
                        XCTAssertTrue(way.stays.contains { $0.part == .workout }, "\(focus) \(length)")
                        if lifts { XCTAssertTrue(way.stays.contains { $0.item.block == .primaryStrength }, "\(focus) \(length)") }
                        // Never the finisher in the place of strength work that had to give a set.
                        if way.stays.contains(where: { $0.item.block == .conditioning }) { XCTAssertTrue(way.fewerSets.isEmpty, "\(focus) \(length) \(minutes)") }
                    }
                    guard let next = queue.entries.first(where: { !$0.isClosed }) else { break }
                    queue.log(next.id)
                }
                XCTAssertTrue(queue.allClosed)
            }
        }
    }

    func testAnchorsStayAcrossSessionsAndAccessoriesRotate() {
        let first = build(day(gym: request(.upper, .standard)), seed: "monday").1
        let later = Calendar.current.date(byAdding: .day, value: 3, to: date)!
        let accessories = Set(first.items.filter { $0.block == .accessory }.map(\.itemSlug))
        let second = build(day(gym: request(.upper, .standard, last: accessories), date: later), seed: "thursday").1
        XCTAssertEqual(Set(anchors(first)), Set(anchors(second)), "anchors hold for the block")
        let next = Set(second.items.filter { $0.block == .accessory && !$0.isMainLift }.map(\.itemSlug))
        XCTAssertFalse(next.isEmpty)
        XCTAssertNotEqual(next, accessories.subtracting(anchors(first)), "accessories change session to session")
    }

    func testAStalledAnchorIsSwappedForItsSibling() {
        let first = build(day(gym: request(.upper, .standard))).1
        guard let stalled = anchors(first).first else { return XCTFail("no anchors") }
        let second = build(day(gym: request(.upper, .standard, stalled: [stalled]))).1
        XCTAssertFalse(anchors(second).contains(stalled))
    }

    func testLegsBeforeAGameStayLight() {
        let (decision, session) = build(day(phase: .inSeason, nextGame: 1, gym: request(.lower, .standard)))
        XCTAssertLessThan(decision.legBudget, 2)
        for item in session.items where item.block != .prep {
            XCTAssertLessThan(profile(item.itemSlug)?.legLoad ?? 0, 2, "\(item.itemSlug) is heavy legs the day before a game")
        }
    }

    // MARK: ATHLE's pick

    func testAdvisorPicksTheRegionMissingLongest() {
        let history = GymHistory(daysSince: [.upper: 1, .core: 2, .lower: 5])
        let advice = GymAdvisor.advise(day: day(gym: nil), history: history)
        XCTAssertEqual(advice.focus, .lower)
        XCTAssertTrue(advice.reason == "Your upper body needs one more day.", advice.reason)
    }

    func testTheReasonSaysLegsOnce() {
        let advice = GymAdvisor.advise(day: day(gym: nil), history: GymHistory(daysSince: [.lower: 2]))
        XCTAssertEqual(advice.reason.components(separatedBy: "egs").count - 1, 1, advice.reason)
    }

    func testAdvisorKeepsLegsFreshBeforeAGame() {
        let history = GymHistory(daysSince: [.upper: 4, .lower: 9])
        let advice = GymAdvisor.advise(day: day(phase: .inSeason, nextGame: 1, gym: nil), history: history)
        XCTAssertNotEqual(advice.focus, .lower)
        XCTAssertNotEqual(advice.focus, .full)
        XCTAssertNotNil(advice.notToday[.lower])
    }

    func testShortMeasuredSleepShortensTheSession() {
        let history = GymHistory(daysSince: [.upper: 4, .lower: 4], measuredSleepHours: 5.5)
        XCTAssertNotNil(GymAdvisor.advise(day: day(gym: nil), history: history).notToday[.lower], "under 6 h: no heavy legs")
        let advice = GymAdvisor.advise(day: day(gym: nil), history: history)
        XCTAssertEqual(advice.length, .quick)
        XCTAssertTrue(advice.reason.contains("slept"), advice.reason)
    }

    // MARK: Athlete evidence (docs/GYM-ALGORITHM-RESEARCH.md Part 2)

    func testTwoDaysBeforeAGameLegsStayAllowedButLight() {
        let history = GymHistory(daysSince: [.upper: 1, .core: 1, .lower: 9])
        let advice = GymAdvisor.advise(day: day(phase: .inSeason, nextGame: 2, gym: nil), history: history)
        XCTAssertNil(advice.notToday[.lower], "two days out legs are allowed (A6)")
        let (decision, _) = build(day(phase: .inSeason, nextGame: 2, gym: request(.lower, .standard)))
        XCTAssertTrue(decision.avoids(.highVolumeLowerBody), "but short: few sets")
    }

    func testInSeasonLegsComeBackAfterAWeek() {
        let history = GymHistory(daysSince: [.upper: 3, .core: 3, .lower: 9])
        let advice = GymAdvisor.advise(day: day(phase: .inSeason, gym: nil), history: history)
        XCTAssertTrue(advice.focus == .lower || advice.focus == .full, "\(advice.focus): \(advice.reason)")
    }

    func testLegDaysCarryTheSportsNordicAndCopenhagen() {
        let (_, session) = build(day(gym: request(.lower, .standard)))
        let groups = session.items.compactMap { profile($0.itemSlug)?.group }
        XCTAssertTrue(groups.contains("hamstring-eccentric"), "soccer leg day without Nordics: \(groups)")
        XCTAssertTrue(groups.contains("hip-adductor"), "soccer leg day without Copenhagen: \(groups)")
        let (_, quick) = build(day(gym: request(.lower, .quick)))
        XCTAssertTrue(quick.items.contains { profile($0.itemSlug)?.group == "hamstring-eccentric" }, "even quick keeps the Nordic")
    }

    func testTrainedAthletesRideEasyAfterHeavyLegs() {
        var experienced = day(gym: request(.lower, .full))
        experienced.age = 17
        experienced.experience = .experienced
        let decision = SessionPlanner.decide(experienced, requested: .gymDevelopment)
        XCTAssertEqual(decision.conditioning, .aerobicBase, "no hard intervals after heavy legs (A26)")
    }

    func testATournamentWithinTenDaysHalvesTheSets() {
        let normal = build(day(gym: request(.upper, .standard))).1
        var taperDay = day(gym: request(.upper, .standard))
        taperDay.daysToKeyEvent = 5
        let (decision, taper) = build(taperDay)
        XCTAssertTrue(decision.reasons.contains(.taper))
        let sets = { (s: GeneratedSession) in s.items.filter { $0.block == .primaryStrength }.map(\.dose.sets).reduce(0, +) }
        XCTAssertLessThan(sets(taper), sets(normal), "taper: fewer sets")
    }

    func testFullBodyWhenEverythingIsFresh() {
        let advice = GymAdvisor.advise(day: day(gym: nil), history: GymHistory())
        XCTAssertEqual(advice.focus, .full)
    }

    /// Part 2, A10: about 48 hours between jump blocks — the day after one,
    /// the legs session's fast work is throws, not jumps.
    func testTheDayAfterJumpsTheFastWorkIsThrows() {
        let training = day(gym: request(.lower, .full))
        let decision = SessionPlanner.decide(training, requested: .gymDevelopment)
        var kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: fullGym, seed: "test")
        let fresh = SessionBuilder.build(decision, day: training, kit: kit)
        XCTAssertTrue(fresh.items.contains { profile($0.itemSlug)?.group.hasPrefix("jump") ?? false }, "fresh legs jump")
        kit.jumpedYesterday = true
        let after = SessionBuilder.build(decision, day: training, kit: kit)
        let power = after.items.filter { $0.block == .power }
        XCTAssertFalse(power.isEmpty, "still fast work")
        // Isometric "jumps" never leave the floor: no landings, allowed.
        for item in after.items where !item.itemSlug.contains("isometric") {
            XCTAssertFalse(profile(item.itemSlug)?.group.hasPrefix("jump") ?? false, "\(item.itemSlug): jumps the day after jumps")
        }
        XCTAssertTrue(after.decision?.reasons.contains(.jumpsYesterday) ?? false)
    }

    /// Owner, 2026-11-19: a skier's gym session sent them onto the snow. A
    /// gym session never holds a drill that needs snow, ice, water, a trail,
    /// a pitch or a court; at most one general sprint or jump may go outside.
    /// A conditioning day always conditions — or says it can't: with every option loading what hurts, the day is easy
    /// movement with `NO_SAFE_CONDITIONING`, never a few minutes of warm-up that count as training (phase 2.6).
    func testConditioningWithNothingSafeBecomesEasyMovement() {
        let cases: [(Set<PainArea>, Set<String>)] = [([], fullGym), ([.knee], fullGym), ([.knee, .ankle, .hip], ["none"])]
        for (areas, kit) in cases {
            var d = day(gym: nil)
            d.painAreas = areas
            let decision = SessionPlanner.decide(d, requested: .conditioning)
            guard decision.sessionType == .conditioning else { continue }
            let athleteKit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: kit, seed: "c")
            let session = SessionBuilder.build(decision, day: d, kit: athleteKit)
            let built = session.decision ?? decision
            if built.sessionType == .conditioning {
                XCTAssertTrue(session.items.contains { $0.block == .conditioning }, "a conditioning session without conditioning (\(areas))")
            } else {
                XCTAssertEqual(built.sessionType, .mobility)
                XCTAssertTrue(built.reasons.contains(.noSafeConditioning))
                XCTAssertFalse(session.items.contains { $0.block == .conditioning })
            }
        }
    }

    /// A gym session always trains something, or says it can't (found in Project 1: pulling was behind, there was no gym,
    /// and "Upper body · 5 min" was two warm-up drills).
    func testAGymSessionWithNothingToTrainBecomesEasyMovement() {
        var empty: [String] = [], untrue: [String] = [], built = 0, easy = 0, pulling = 0
        for sport in ["soccer"] {
            for equipment in [fullGym, Set(["none"])] {
                for focus in GymFocus.allCases where focus != .auto {
                    for length in [GymLength.quick, .standard] {
                        for behind in [false, true] {
                            for morning in [ReadinessLevel.belowNormal, .normal] {
                                for experience in [TrainingExperience.beginner, .experienced] {
                                    for areas in [Set<PainArea>(), [.knee], [.knee, .shoulder, .back]] {
                                        var d = day(phase: .inSeason, gym: request(focus, length))
                                        d.pullBehind = behind
                                        d.painAreas = areas
                                        d.readiness = morning
                                        d.experience = experience
                                        let decision = SessionPlanner.decide(d)
                                        guard decision.sessionType == .gymDevelopment else { continue }
                                        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], equipment: equipment, seed: "e")
                                        let session = SessionBuilder.build(decision, day: d, kit: kit)
                                        built += 1
                                        let trains = session.items.contains { ![.prep, .mobility, .cooldown].contains($0.block) }
                                        untrue += claimsWithoutWork(session).map { "\(focus) \(length) \(equipment.count > 1) \(areas.map(\.rawValue).sorted()): \($0)" }
                                        if behind, session.explanation?.parts.contains(where: { $0.answer.contains("pulling comes first") }) == true { pulling += 1 }
                                        if session.decision?.sessionType == .gymDevelopment {
                                            if !trains { empty.append("\(sport) \(focus) \(length) behind \(behind) gym \(equipment.count > 1) \(morning) \(experience) pain \(areas.map(\.rawValue).sorted())") }
                                        } else {
                                            easy += 1
                                            XCTAssertFalse(trains)
                                            XCTAssertFalse(session.items.isEmpty)
                                            XCTAssertTrue(session.decision?.reasons.contains(.nothingToTrain) ?? false)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        XCTAssertGreaterThan(built, 200)
        XCTAssertEqual(empty.count, 0, "of \(built) gym sessions train nothing: \(empty.prefix(8))")
        XCTAssertGreaterThan(easy, 0, "the case this is about never came up")
        XCTAssertEqual(untrue.count, 0, "explanations that say more than the workout holds: \(untrue.prefix(6))")
        XCTAssertGreaterThan(pulling, 0, "a workout that does pull still says why")
    }

    /// What an explanation says that the finished workout doesn't contain (Project 1B: only what was really decided is told).
    private func claimsWithoutWork(_ session: GeneratedSession) -> [String] {
        guard let explanation = session.explanation else { return [] }
        let text = ([explanation.summary] + explanation.parts.map { $0.question + " " + $0.answer }).joined(separator: "\n")
        let lifts = session.items.filter { [.primaryStrength, .secondaryStrength, .accessory].contains($0.block) }
        var wrong: [String] = []
        if text.contains("pulling comes first"), !lifts.contains(where: { Self.catalogue.item($0.itemSlug)?.planProfile.pattern == "pull" }) { wrong.append("pulling first, nothing pulls") }
        if lifts.isEmpty {
            for claim in ["the weight stays honest", "Main focus: trunk", "strength session a week", "best day for development work", "hard sets this week", "first strength sessions back"]
            where text.contains(claim) { wrong.append(claim) }
        }
        if text.contains("about 0 min") { wrong.append("0 minutes of work") }
        return wrong
    }

    func testGymSessionsStayInTheGym() {
        XCTAssertEqual(Self.catalogue.item("skiing-hop-turns")?.venue, .away)
        let sports = ["skiing", "snowboarding", "soccer", "ice-hockey", "cross-country", "rowing", "ultimate", "mountain-biking", "basketball"]
        for slug in sports {
            guard let sport = Self.catalogue.sportsBySlug[slug] else { continue }
            let kit = { (seed: String) in AthleteKit(catalogue: Self.catalogue, sport: sport, equipment: self.fullGym, seed: seed) }
            for focus in GymFocus.allCases where focus != .auto {
                for length in [GymLength.quick, .standard, .full] {
                    for seed in ["a", "b", "c", "d"] {
                        var training = day(gym: request(focus, length))
                        training.demands = SportDemandsTable.demands(sport: sport, position: nil)
                        let decision = SessionPlanner.decide(training, requested: .gymDevelopment)
                        let session = SessionBuilder.build(decision, day: training, kit: kit(seed))
                        var outside = 0
                        for item in session.items {
                            guard let catalogueItem = Self.catalogue.item(item.itemSlug) else { continue }
                            XCTAssertNotEqual(catalogueItem.venue, .away, "\(slug) \(focus) gym session sends the athlete to \(catalogueItem.place): \(item.itemSlug)")
                            if catalogueItem.itemSportSlug != nil {
                                XCTAssertNotEqual(catalogueItem.venue, .hall, "\(slug) drill \(item.itemSlug) needs a court")
                            }
                            // Skiing has gym-floor drills of its own: no reason to leave the gym.
                            if slug == "skiing", catalogueItem.itemSportSlug != nil { XCTAssertEqual(catalogueItem.venue, .gym, "\(item.itemSlug)") }
                            if catalogueItem.venue == .open, item.block != .prep { outside += 1 }
                        }
                        XCTAssertLessThanOrEqual(outside, 1, "\(slug) \(focus): more than one item outside")
                    }
                }
            }
        }
    }

    /// The advisor and the planner read the same twin caution: no legs suggested
    /// that the session would then make light.
    func testAdvisorFollowsTheTwinsGameCaution() {
        var steered = day(phase: .inSeason, nextGame: 5, gym: nil)
        steered.daysSinceLastGame = 2
        steered.twin = [.slowGameRecovery]
        let advice = GymAdvisor.advise(day: steered, history: GymHistory(daysSince: [.lower: 9, .upper: 9]))
        XCTAssertEqual(advice.notToday[.lower], "You usually still feel a game two days later")
        XCTAssertNotEqual(advice.focus, .lower)

        steered.twin = []
        XCTAssertNil(GymAdvisor.advise(day: steered, history: GymHistory(daysSince: [.lower: 9, .upper: 9])).notToday[.lower])
    }

    // MARK: Phase 2.7 owner decisions (Q1, Q18, Q19)

    /// Q1: legs trained yesterday and upper body trained today leave only core; with no reason of its own
    /// that is no session — rest is the plan.
    func testACoreDayWithoutItsOwnReasonBecomesRest() {
        let history = GymHistory(daysSince: [.upper: 0, .lower: 1, .core: 2])
        var held = day(gym: nil)
        let advice = GymAdvisor.advise(day: held, history: history)
        XCTAssertTrue(advice.noMeaningfulFocus, advice.reason)
        var gym = request(.core, .quick)
        gym.noMeaningfulFocus = true
        held.gym = gym
        let decision = SessionPlanner.decide(held, requested: nil)
        XCTAssertEqual(decision.sessionType, .rest)
        XCTAssertTrue(decision.reasons.contains(.noMeaningfulFocus))
    }

    func testACoreDayWithAReasonStillTrainsCore() {
        let held = day(gym: nil)
        // A trunk goal.
        var goal = held
        goal.goals = [.trunk]
        let byGoal = GymAdvisor.advise(day: goal, history: GymHistory(daysSince: [.upper: 0, .lower: 1, .core: 2]))
        XCTAssertFalse(byGoal.noMeaningfulFocus)
        XCTAssertEqual(byGoal.focus, .core)
        // No trunk work for a week.
        let byGap = GymAdvisor.advise(day: held, history: GymHistory(daysSince: [.upper: 0, .lower: 1]))
        XCTAssertFalse(byGap.noMeaningfulFocus)
        XCTAssertEqual(byGap.focus, .core)
    }

    /// Q1: the athlete's own pick is never overruled — a chosen core session trains.
    func testAPickedCoreSessionTrains() {
        let (decision, session) = build(day(phase: .inSeason, nextGame: 1, gym: request(.core, .quick)))
        XCTAssertEqual(decision.sessionType, .gymDevelopment)
        XCTAssertFalse(session.items.isEmpty)
    }

    private func foundationDay(_ gym: GymRequest) -> TrainingDay {
        var day = day(gym: gym)
        day.experience = .beginner
        return day
    }

    private func easyMovement(_ session: GeneratedSession) -> [String] {
        session.items.filter { $0.block == .power }.map(\.itemSlug)
    }

    /// Q18: a quick foundation leg session with a power target carries one easy landing or start drill.
    func testQuickFoundationLegSessionCarriesOneEasyMovementItem() {
        let (decision, session) = build(foundationDay(request(.lower, .quick)))
        XCTAssertFalse(decision.primaryTargets.filter { [.power, .acceleration, .deceleration].contains($0) }.isEmpty)
        let fast = easyMovement(session)
        XCTAssertEqual(fast.count, 1, "\(fast)")
        for slug in fast {
            let p = profile(slug)
            XCTAssertLessThanOrEqual(p?.technique ?? 9, 1, slug)
            XCTAssertLessThanOrEqual(p?.impact ?? 9, 2, slug)
        }
        XCTAssertLessThanOrEqual(session.estimatedMinutes, 35, "the quick session keeps its time")
    }

    /// Q18 exclusions: not for a non-foundation athlete, an upper session, below-normal readiness or a day that rules out impact.
    func testQuickEasyMovementStaysOutWhereItDoesNotBelong() {
        XCTAssertTrue(easyMovement(build(day(gym: request(.lower, .quick))).1).isEmpty, "not foundation")
        XCTAssertTrue(easyMovement(build(foundationDay(request(.upper, .quick))).1).isEmpty, "upper focus")
        var low = foundationDay(request(.lower, .quick))
        low.readiness = .low
        XCTAssertTrue(easyMovement(build(low).1).isEmpty, "readiness below normal")
    }

    /// Q19: the foundation stage alone doesn't put a throw on an upper day; a power goal does.
    func testFoundationStageAloneDoesNotJustifyThrows() {
        var rower = foundationDay(request(.upper, .standard))
        rower.demands = SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug["rowing"], position: nil)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["rowing"], equipment: fullGym, seed: "test")
        let plain = SessionBuilder.build(SessionPlanner.decide(rower, requested: .gymDevelopment), day: rower, kit: kit)
        XCTAssertTrue(easyMovement(plain).isEmpty, "\(easyMovement(plain))")
        rower.goals = [.power]
        let withGoal = SessionBuilder.build(SessionPlanner.decide(rower, requested: .gymDevelopment), day: rower, kit: kit)
        XCTAssertFalse(easyMovement(withGoal).isEmpty)
    }
}
