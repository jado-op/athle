import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 2.7 (owner, Q21): environment eligibility. Sprints, jumps and throws need room the athlete confirmed;
/// unknown is never read as available. One rule for the builder, swaps and additions.
final class TrainingSpaceTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()

    private let gym: Set<String> = ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "cones",
                                    "kettlebell", "weight-plate", "trap-bar", "low-bar", "step", "mini-band", "slider", "cable-machine",
                                    "lat-pulldown", "foam-roller", "jump-rope", "bumper-plates", "landmine", "hurdle", "ball", "stick", "partner"]
    private var room: Set<String> { gym.union(TrainingSpace.tags) }
    private let date = Date(timeIntervalSince1970: 1_790_000_000)

    private func item(_ slug: String) -> CatalogueItem {
        guard let item = Self.catalogue.item(slug) else { fatalError("missing \(slug)") }
        return item
    }

    private func day(goals: [Capacity] = [.power, .acceleration]) -> TrainingDay {
        var day = TrainingDay(date: date, phase: .offSeason, age: 16, experience: .intermediate,
                              demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug["soccer"], position: nil),
                              practice: nil, daysToNextGame: nil, plannedGymDay: true)
        day.goals = goals
        day.gym = GymRequest(focus: .lower, length: .standard, anchorSeed: "a|1", stalledAnchors: [], lastAccessories: [])
        return day
    }

    private func build(_ equipment: Set<String>) -> GeneratedSession {
        let day = day()
        let decision = SessionPlanner.decide(day, requested: .gymDevelopment)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: equipment, seed: "space")
        return SessionBuilder.build(decision, day: day, kit: kit)
    }

    func testWhatEachKindOfItemNeeds() {
        XCTAssertEqual(TrainingSpace.needs(item("sprint-from-push-up-start")), [.run])
        XCTAssertEqual(TrainingSpace.needs(item("countermovement-jump")), [.jump])
        XCTAssertEqual(TrainingSpace.needs(item("med-ball-chest-pass")), [.throwing])
        XCTAssertEqual(TrainingSpace.needs(item("goblet-squat")), [])
        // Warm-up drills need a strip of floor, nothing more.
        XCTAssertEqual(TrainingSpace.needs(item("a-skip")), [])
        XCTAssertEqual(TrainingSpace.needs(item("acceleration-wall-drill")), [])
    }

    /// Unknown room: no sprint, jump or throw in the generated session; confirmed room: the fast work comes back.
    func testUnknownRoomKeepsSprintsJumpsAndThrowsOut() {
        let without = build(gym)
        for planned in without.items {
            XCTAssertTrue(TrainingSpace.needs(item(planned.itemSlug)).isEmpty, "\(planned.itemSlug) needs room nobody confirmed")
        }
        let with = build(room)
        XCTAssertTrue(with.items.contains { !TrainingSpace.needs(item($0.itemSlug)).isEmpty }, "\(with.items.map(\.itemSlug))")
    }

    func testEligibilitySaysWhyAndLetsTheAthleteAddIt() {
        let day = day()
        let decision = SessionPlanner.decide(day, requested: .gymDevelopment)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: gym, seed: "space")
        let jump = item("countermovement-jump")
        XCTAssertTrue(ExerciseEligibility.reasons(jump, decision: decision, day: day, kit: kit).contains(.space))
        XCTAssertFalse(IneligibleReason.space.isSafety)
        // The athlete who has the room may still add it themselves (not a person-level safety rule).
        XCTAssertNil(Substitution.additionBlocked(jump, decision: decision, day: day, kit: kit))
        var roomy = kit
        roomy.equipment = room
        XCTAssertFalse(ExerciseEligibility.reasons(jump, decision: decision, day: day, kit: roomy).contains(.space))
    }

    /// A swap never offers something that needs room the athlete hasn't confirmed.
    func testSwapsDoNotOfferUnconfirmedRoom() {
        let day = day()
        let decision = SessionPlanner.decide(day, requested: .gymDevelopment)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: gym, seed: "space")
        let result = Substitution.options(for: "goblet-squat", sessionSlugs: ["goblet-squat"], decision: decision, day: day, kit: kit)
        for option in result.options {
            XCTAssertTrue(TrainingSpace.missing(item(option.slug), available: gym).isEmpty, option.slug)
        }
        // Equipment checks elsewhere (plans, skill menus) read the room too.
        XCTAssertFalse(PlanGenerator.isEligibleForEquipment(item("countermovement-jump"), available: gym))
        XCTAssertTrue(PlanGenerator.isEligibleForEquipment(item("countermovement-jump"), available: room))
    }
}
