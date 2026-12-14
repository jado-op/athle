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
                                        "lat-pulldown", "foam-roller", "jump-rope", "bumper-plates", "landmine", "hurdle", "ball", "stick", "partner"]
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
}
