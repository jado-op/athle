import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 2.5 part B: every swap and addition goes through the same eligibility rules as the plan itself
/// (`ExerciseEligibility`, `Substitution`), checked when the list is shown and again right before it applies.
final class SubstitutionTests: XCTestCase {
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

    private func day(age: Int = 17, experience: TrainingExperience = .intermediate, pain: Set<PainArea> = []) -> TrainingDay {
        var d = TrainingDay(date: date, phase: .offSeason, age: age, experience: experience,
                            demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug["soccer"], position: nil),
                            practice: nil, recent: RecentLoad(), plannedGymDay: true)
        d.painAreas = pain
        return d
    }

    private func kit(equipment: Set<String>? = nil, coach: Bool = false) -> AthleteKit {
        AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], positionSlug: nil,
                   equipment: equipment ?? fullGym, trainsUnderCoach: coach, seed: "test")
    }

    private func refusals(_ candidate: String, for original: String, day d: TrainingDay, decision: SessionDecision? = nil,
                          kit k: AthleteKit? = nil, session: Set<String> = []) -> [SwapRefusal] {
        Substitution.refusals(Self.catalogue.item(candidate), replacing: Self.catalogue.item(original), sessionSlugs: session,
                              decision: decision ?? SessionPlanner.decide(d), day: d, kit: k ?? kit())
    }

    // MARK: Safety

    func testShoulderPainKeepsHangingPullsOutOfTheSwapList() {
        let d = day(pain: [.shoulder])
        let options = Substitution.options(for: "inverted-row", sessionSlugs: [], decision: SessionPlanner.decide(d), day: d, kit: kit())
        XCTAssertFalse(options.options.map(\.slug).contains("pull-up"), "pain in the shoulder: no hanging pull as a swap")
        XCTAssertTrue(refusals("pull-up", for: "inverted-row", day: d).contains(.ineligible(.pain)))
    }

    func testPainReportedAfterThePlanWasMadeIsCaughtAtApply() {
        // The list was shown before the pain; the swap is checked again with today's fresh day.
        let before = day()
        XCTAssertFalse(refusals("pull-up", for: "inverted-row", day: before).contains(.ineligible(.pain)))
        let after = day(pain: [.shoulder])
        XCTAssertTrue(refusals("pull-up", for: "inverted-row", day: after).contains(where: \.isSafety))
    }

    func testCoachedLiftNeverOfferedWithoutACoach() {
        XCTAssertTrue(refusals("hang-power-clean", for: "box-jump", day: day()).contains(.ineligible(.needsCoach)))
        XCTAssertFalse(refusals("hang-power-clean", for: "box-jump", day: day(), kit: kit(coach: true)).contains(.ineligible(.needsCoach)))
    }

    func testMissingEquipmentIsRefused() {
        XCTAssertTrue(refusals("pull-up", for: "inverted-row", day: day(), kit: kit(equipment: ["low-bar"])).contains(.ineligible(.equipment)))
    }

    func testUnknownExerciseIsRefusedAsSafety() {
        let r = Substitution.refusals(nil, replacing: Self.catalogue.item("push-up"), sessionSlugs: [],
                                      decision: SessionPlanner.decide(day()), day: day(), kit: kit())
        XCTAssertEqual(r, [.unknownExercise])
        XCTAssertTrue(r.allSatisfy(\.isSafety))
    }

    // MARK: Purpose

    func testASquatNeverSwapsToARow() {
        XCTAssertTrue(refusals("dumbbell-row", for: "goblet-squat", day: day()).contains(.differentPurpose))
        XCTAssertFalse(refusals("split-squat", for: "goblet-squat", day: day()).contains(.differentPurpose))
    }

    func testANewLifterDoesNotSwapToAHarderLift() {
        // inverted row (technique 1) → pull-up (2): a step up in skill is not a like-for-like swap for a beginner.
        XCTAssertTrue(refusals("pull-up", for: "inverted-row", day: day(experience: .beginner)).contains(.moreTechnical))
        XCTAssertFalse(refusals("pull-up", for: "inverted-row", day: day(experience: .experienced)).contains(.moreTechnical))
    }

    func testReducedAndLighterSessionsTakeNoHeavierStandIn() {
        let d = day()
        var decision = SessionPlanner.decide(d)
        decision.intent = .maintain
        let heavier = Self.catalogue.itemsBySlug.values.first { c in
            guard let o = Self.catalogue.item("goblet-squat")?.profile, let p = c.profile else { return false }
            return Substitution.samePurpose(p, o) && (p.fatigue > o.fatigue || p.impact > o.impact)
        }
        guard let heavier else { return }
        XCTAssertTrue(refusals(heavier.slug, for: "goblet-squat", day: d, decision: decision).contains(.moreDemanding))
        decision.intent = .develop
        XCTAssertFalse(refusals(heavier.slug, for: "goblet-squat", day: d, decision: decision).contains(.moreDemanding))
        decision.reasons.append(.deloadWeek)
        XCTAssertTrue(refusals(heavier.slug, for: "goblet-squat", day: d, decision: decision).contains(.moreDemanding))
    }

    func testAFullRegionTakesNoNewWorkFromASwap() {
        var d = day()
        d.setsFull = [.lower]
        // A swap that moves an upper-body slot onto the legs is refused while the legs' week is full.
        let r = refusals("goblet-squat", for: "push-up", day: d)
        XCTAssertTrue(r.contains(.regionFull))
    }

    func testAlreadyInTheSessionIsNotOffered() {
        XCTAssertTrue(refusals("split-squat", for: "goblet-squat", day: day(), session: ["split-squat", "goblet-squat"]).contains(.alreadyInSession))
    }

    // MARK: The list and the swap itself

    func testOfferedOptionsHaveNoRefusalsAndTheCatalogueSubstituteLeads() {
        let d = day()
        let decision = SessionPlanner.decide(d)
        let result = Substitution.options(for: "push-up", sessionSlugs: ["push-up"], decision: decision, day: d, kit: kit())
        XCTAssertFalse(result.options.isEmpty)
        for option in result.options {
            XCTAssertTrue(Substitution.refusals(Self.catalogue.item(option.slug), replacing: Self.catalogue.item("push-up"),
                                                sessionSlugs: ["push-up"], decision: decision, day: d, kit: kit()).isEmpty, option.slug)
        }
        XCTAssertEqual(result.options.map(\.match), result.options.map(\.match).sorted(), "listed first, then group, then pattern")
        // Deterministic.
        XCTAssertEqual(result.options, Substitution.options(for: "push-up", sessionSlugs: ["push-up"], decision: decision, day: d, kit: kit()).options)
    }

    func testNoFittingReplacementIsAnEmptyListNotAWrongOne() {
        // Only bodyweight kit and shoulder pain: nothing may stand in for a hanging pull.
        let d = day(pain: [.shoulder])
        let result = Substitution.options(for: "pull-up", sessionSlugs: [], decision: SessionPlanner.decide(d), day: d,
                                          kit: kit(equipment: ["none"]))
        for option in result.options {
            XCTAssertFalse(PainFilter.loads(Self.catalogue.item(option.slug)!, areas: [.shoulder]), option.slug)
        }
    }

    func testTheSwapKeepsThePrescribedDoseAndIsMarkedAsTheAthletes() {
        var dose = Self.catalogue.item("goblet-squat")!.defaultDose
        dose.sets = 2   // e.g. a lighter week
        var original = GeneratedPlannedItem(itemSlug: "goblet-squat", order: 3, dose: dose, restSec: 120, rationale: "Legs", quality: "strength")
        original.block = .primaryStrength
        original.effort = "2 reps left"
        let swapped = Substitution.replacement(for: original, with: Self.catalogue.item("split-squat")!)
        XCTAssertEqual(swapped.dose.sets, 2)
        XCTAssertEqual(swapped.restSec, 120)
        XCTAssertEqual(swapped.block, .primaryStrength)
        XCTAssertEqual(swapped.effort, "2 reps left")
        XCTAssertEqual(swapped.order, 3)
        XCTAssertEqual(swapped.origin, .athleteSwap)
    }

    // MARK: Additions and independent logging

    func testAddingRespectsPersonLevelSafetyOnly() {
        let d = day(pain: [.shoulder])
        let decision = SessionPlanner.decide(d)
        XCTAssertEqual(Substitution.additionBlocked(Self.catalogue.item("pull-up")!, decision: decision, day: d, kit: kit()), .pain)
        XCTAssertEqual(Substitution.additionBlocked(Self.catalogue.item("hang-power-clean")!, decision: SessionPlanner.decide(day()),
                                                    day: day(), kit: kit()), .needsCoach)
        // Not a safety reason: the athlete may add it on their own (marked as added, never as the prescription).
        var full = day()
        full.setsFull = [.upper]
        XCTAssertNil(Substitution.additionBlocked(Self.catalogue.item("push-up")!, decision: SessionPlanner.decide(full), day: full, kit: kit()))
    }

    // MARK: The builder and the pickers share one rule

    func testTheBuilderOnlyPicksWhatTheSharedRuleAllows() {
        for (age, pain) in [(13, Set<PainArea>()), (17, [.shoulder]), (16, [.knee])] {
            let d = day(age: age, pain: pain)
            let decision = SessionPlanner.decide(d)
            let session = SessionBuilder.build(decision, day: d, kit: kit())
            for item in session.items {
                guard let c = Self.catalogue.item(item.itemSlug) else { continue }
                XCTAssertTrue(ExerciseEligibility.allows(c, decision: decision, day: d, kit: kit()),
                              "\(item.itemSlug): \(ExerciseEligibility.reasons(c, decision: decision, day: d, kit: kit()))")
            }
        }
    }

    // MARK: Pain in the middle of a workout

    func testPainMidWorkoutLeavesTheRestOfThatAreaOut() {
        func item(_ slug: String, _ order: Int) -> GeneratedPlannedItem {
            GeneratedPlannedItem(itemSlug: slug, order: order, dose: Self.catalogue.item(slug)?.defaultDose ?? Dose(kind: "reps", sets: 2, reps: 8),
                                 restSec: 60, rationale: "", quality: "")
        }
        let queue = [item("goblet-squat", 0), item("pull-up", 1), item("split-squat", 2), item("bench-press", 3), item("not-in-the-library", 4)]
        let left = LivePain.positionsToLeave(queue, catalogue: Self.catalogue, areas: [.shoulder], open: { $0 != 0 })
        XCTAssertTrue(left.contains(1), "a hanging pull with a sore shoulder")
        XCTAssertFalse(left.contains(2), "a split squat doesn't load the shoulder")
        XCTAssertTrue(left.contains(4), "unknown never means safe with pain")
        XCTAssertFalse(left.contains(0), "the current or finished exercise isn't touched")
        XCTAssertEqual(LivePain.positionsToLeave(queue, catalogue: Self.catalogue, areas: [], open: { _ in true }), [])
    }

    // MARK: Deload (phase 2.5 step 3): applied once

    func testADeloadWeekIsAppliedOnceByTheBuilder() {
        let normal = day()
        var deload = day()
        deload.deloadWeek = true
        let normalDecision = SessionPlanner.decide(normal)
        let deloadDecision = SessionPlanner.decide(deload)
        XCTAssertFalse(normalDecision.reasons.contains(.deloadWeek))
        XCTAssertTrue(deloadDecision.reasons.contains(.deloadWeek))
        let before = SessionBuilder.build(normalDecision, day: normal, kit: kit())
        let after = SessionBuilder.build(deloadDecision, day: deload, kit: kit())
        func work(_ s: GeneratedSession) -> Int {
            s.items.filter { ![.prep, .mobility, .cooldown].contains($0.block) }.map(\.dose.sets).reduce(0, +)
        }
        XCTAssertLessThan(work(after), work(before), "the lighter week has fewer working sets")
        // The week-level pass leaves an engine-built session alone: never one set off twice.
        let week = GeneratedWeek(phase: .offSeason, weekStart: date, sessions: [after])
        XCTAssertEqual(Deload.apply(to: week).sessions[0].items.map(\.dose), after.items.map(\.dose))
    }

    func testTheLighterWeekIsOneSetUnderTheNormalWeekForAnAdult() {
        // Phase 2.7: a normal adult session grows its main lifts to 4 sets when it has the time; the lighter week
        // must keep that set too and take one off — 3, never 2 (two cuts).
        for experience in [TrainingExperience.experienced, .intermediate] {
            let normal = day(age: 26, experience: experience)
            var deload = day(age: 26, experience: experience)
            deload.deloadWeek = true
            let before = SessionBuilder.build(SessionPlanner.decide(normal), day: normal, kit: kit())
            let after = SessionBuilder.build(SessionPlanner.decide(deload), day: deload, kit: kit())
            let normalSets = Dictionary(before.items.filter { $0.block == .primaryStrength }.map { ($0.itemSlug, $0.dose.sets) }, uniquingKeysWith: max)
            for item in after.items where item.block == .primaryStrength {
                guard let n = normalSets[item.itemSlug] else { continue }
                XCTAssertGreaterThanOrEqual(item.dose.sets, n - 1, "\(experience) \(item.itemSlug): \(item.dose.sets) vs normal \(n)")
            }
        }
    }

    func testTheLighterWeekAlwaysTakesASetOffTheMainLifts() {
        // Phase 2.7 (found by SIM-DELOAD-OMITTED, boccia 35): a normal week without time for the extra set has 3 main
        // sets; the lighter week must be 2, never 3 + 1 − 1 = 3. And a normal week trimmed to fit its time keeps its lighter
        // week from getting more exercises at the same sets. Every length, age and experience.
        for minutes in [30, 45, 60, 90] {
            for (age, experience) in [(35, TrainingExperience.beginner), (26, .experienced), (16, .intermediate), (17, .experienced)] {
                var normal = day(age: age, experience: experience)
                normal.context.minutes = minutes
                var deload = normal
                deload.deloadWeek = true
                let deloadDecision = SessionPlanner.decide(deload)
                guard deloadDecision.reasons.contains(.deloadWeek) else { continue }
                let before = SessionBuilder.build(SessionPlanner.decide(normal), day: normal, kit: kit())
                let after = SessionBuilder.build(deloadDecision, day: deload, kit: kit())
                let normalSets = Dictionary(before.items.filter { $0.block == .primaryStrength }.map { ($0.itemSlug, $0.dose.sets) }, uniquingKeysWith: max)
                for item in after.items where item.block == .primaryStrength {
                    guard let n = normalSets[item.itemSlug], n > 1 else { continue }
                    XCTAssertLessThan(item.dose.sets, n, "\(minutes) min, \(age), \(experience), \(item.itemSlug): \(item.dose.sets) vs normal \(n)")
                }
                // The same exercises as the normal week, never more.
                XCTAssertTrue(Set(after.items.map(\.itemSlug)).isSubset(of: Set(before.items.map(\.itemSlug))), "\(minutes) min, \(age), \(experience): the lighter week added exercises")
            }
        }
    }

    func testALongSportBlockNeverPushesASessionPastItsTime() {
        // A 45-minute steady ride is the sport's own training: when the session doesn't fit, it goes first.
        let tri = Self.catalogue.sportsBySlug["triathlon"]
        guard tri != nil else { return }
        for minutes in [30, 45] {
            var d = day(age: 28, experience: .experienced)
            d.demands = SportDemandsTable.demands(sport: tri, position: nil)
            d.context.minutes = minutes
            let k = AthleteKit(catalogue: Self.catalogue, sport: tri, positionSlug: nil, equipment: fullGym, trainsUnderCoach: false, seed: "test")
            let decision = SessionPlanner.decide(d)
            let session = SessionBuilder.build(decision, day: d, kit: k)
            XCTAssertLessThanOrEqual(session.estimatedMinutes, max(decision.durationTarget, 5), "\(minutes) min")
        }
    }

    /// Project 1B: "I have 15 minutes" gave up to 23. The minutes said are a limit, to the second, on every kind of day; the
    /// warm-up and the lighter sets before a heavy lift are never what goes, and when that can't fit the plan says so.
    func testMinutesTheAthleteSaidAreALimitAndTheWarmUpStays() {
        for sport in ["soccer", "rowing", "volleyball", "ice-hockey"] {
            for experience in [TrainingExperience.beginner, .experienced] {
                for asked in [SessionType.gymDevelopment, .conditioning, .recovery, .mobility, .travel, .primer] {
                    for minutes in [5, 10, 15, 20, 25, 30, 45] {
                        var d = day(experience: experience)
                        d.demands = SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: nil)
                        d.context.minutes = minutes
                        let k = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil,
                                           equipment: fullGym, trainsUnderCoach: false, seed: "test")
                        let decision = SessionPlanner.decide(d, requested: asked)
                        let session = SessionBuilder.build(decision, day: d, kit: k)
                        let what = "\(sport), \(experience), \(asked), \(minutes) min: \(session.items.map(\.itemSlug))"
                        XCTAssertFalse(session.items.isEmpty, what)
                        let seconds = session.duration?.totalSeconds ?? 0
                        if seconds > minutes * 60 {
                            XCTAssertLessThan(minutes, 10, "\(seconds) s, \(what)")
                            if session.estimatedMinutes > minutes {
                                XCTAssertTrue(session.explanation?.summary.contains("shortest useful version") == true, session.explanation?.summary ?? what)
                            }
                        }
                        guard asked == .gymDevelopment else { continue }
                        XCTAssertGreaterThanOrEqual(session.items.filter { $0.block == .prep }.count, 2, what)
                        XCTAssertTrue(session.items.contains { $0.block == .primaryStrength }, what)
                    }
                }
            }
        }
    }

    /// Project 1B: the plan said "lower-body strength and power" over a ten-minute workout without one fast exercise. What the
    /// sentence, the line on Home and the reasons name has to be in the workout, and the minutes said are the workout's own.
    func testThePlanOnlyNamesWhatTheWorkoutContains() {
        let fast = ["vertical-power", "horizontal-power", "rotational-power", "overhead-power", "reactive-strength"]
        var named = 0, left = 0
        for sport in ["soccer", "volleyball", "golf", "swimming"] {
            for experience in [TrainingExperience.beginner, .experienced] {
                for equipment in [fullGym, []] {
                    for minutes in [nil, 10, 15, 20, 45] as [Int?] {
                        var d = day(experience: experience)
                        d.demands = SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: nil)
                        d.context.minutes = minutes
                        let k = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil,
                                           equipment: equipment, trainsUnderCoach: false, seed: "test")
                        let session = SessionBuilder.build(SessionPlanner.decide(d), day: d, kit: k)
                        guard let explanation = session.explanation, let decision = session.decision, decision.primaryTargets.contains(.power) else { continue }
                        let what = "\(sport), \(experience), \(minutes ?? 0) min: \(explanation.summary) \(session.items.map(\.itemSlug))"
                        let hasFast = session.items.contains { item in
                            guard item.block != .prep, item.block != .cooldown, let entry = Self.catalogue.item(item.itemSlug) else { return false }
                            return entry.planProfile.role == "power" || fast.contains { (entry.qualities[$0] ?? 0) >= 0.5 }
                        }
                        let focus = explanation.parts.first { $0.question == "Why these qualities?" }?.answer ?? ""
                        XCTAssertEqual(explanation.summary.contains(Capacity.power.title), hasFast, what)
                        XCTAssertEqual(focus.contains(Capacity.power.title), hasFast, what)
                        XCTAssertEqual(session.focusQualities.contains(Capacity.power.rawValue), hasFast, what)
                        XCTAssertFalse(explanation.summary.contains(": ."), what)
                        let long = explanation.parts.first { $0.question == "Why this long?" }?.answer ?? ""
                        XCTAssertTrue(long.hasPrefix("About \(session.estimatedMinutes) minutes"), "\(session.estimatedMinutes): \(long)")
                        if hasFast { named += 1 } else { left += 1 }
                    }
                }
            }
        }
        XCTAssertGreaterThan(named, 10, "the check has to see both cases")
        XCTAssertGreaterThan(left, 10, "the check has to see both cases")
    }

    func testADeloadIsNotStackedOnATaper() {
        var d = day()
        d.deloadWeek = true
        d.daysToKeyEvent = 5
        let decision = SessionPlanner.decide(d)
        XCTAssertFalse(decision.reasons.contains(.deloadWeek) && decision.reasons.contains(.taper),
                       "a taper is already lighter; the deload is not added on top")
    }

    // MARK: Duration (phase 2.5): one transparent model, available time is a ceiling

    func testTheSessionCarriesItsTimeBreakdownAndFitsTheTime() {
        for minutes in [20, 30, 45, 60] {
            var d = day()
            d.context.minutes = minutes
            let decision = SessionPlanner.decide(d)
            let session = SessionBuilder.build(decision, day: d, kit: kit())
            guard let duration = session.duration else { return XCTFail("no breakdown") }
            XCTAssertEqual(duration.totalMinutes, session.estimatedMinutes)
            XCTAssertLessThanOrEqual(duration.totalMinutes, max(decision.durationTarget, 5), "\(minutes) min told")
            XCTAssertGreaterThan(duration.workSeconds, 0)
        }
    }

    func testRampUpSetsAreCountedBeforeLoadedMainLiftsOnly() {
        let squat = GeneratedPlannedItem(itemSlug: "barbell-back-squat", order: 0, dose: Dose(kind: "reps", sets: 3, reps: 5), restSec: 150,
                                         rationale: "", quality: "max-strength")
        var main = squat; main.block = .primaryStrength
        var plank = GeneratedPlannedItem(itemSlug: "plank", order: 1, dose: Dose(kind: "time", sets: 2, seconds: 30), restSec: 40,
                                         rationale: "", quality: "stability")
        plank.block = .accessory
        let d = SessionDuration.of([main, plank], loaded: { $0 == "barbell-back-squat" }, conditioningMinutes: nil)
        XCTAssertEqual(d.rampSets, 2)
        XCTAssertEqual(d.restSeconds, 2 * 150 + 40)
        XCTAssertEqual(d.workSeconds, 3 * 5 * 4 + 2 * 30)
        XCTAssertEqual(SessionDuration.of([plank], loaded: { _ in true }, conditioningMinutes: nil).rampSets, 0)
    }

    func testFoundationAthletesRestShorterThanTrainedAdults() {
        let young = SessionBuilder.build(SessionPlanner.decide(day(age: 13)), day: day(age: 13), kit: kit())
        let adult = SessionBuilder.build(SessionPlanner.decide(day(age: 19, experience: .experienced)), day: day(age: 19, experience: .experienced), kit: kit())
        let youngMain = young.items.filter { $0.block == .primaryStrength }.map(\.restSec)
        let adultMain = adult.items.filter { $0.block == .primaryStrength }.map(\.restSec)
        XCTAssertFalse(youngMain.isEmpty); XCTAssertFalse(adultMain.isEmpty)
        XCTAssertLessThanOrEqual(youngMain.max() ?? 0, 90)
        XCTAssertGreaterThanOrEqual(adultMain.min() ?? 0, 150)
    }
}
