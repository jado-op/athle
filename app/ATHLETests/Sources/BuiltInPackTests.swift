import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The exercises for a first start without internet: the same as the library's, and enough for a first workout.
final class BuiltInPackTests: XCTestCase {
    private func pack() throws -> CataloguePack { try JSONDecoder().decode(CataloguePack.self, from: Data(BuiltInPack.json.utf8)) }

    private func catalogue() throws -> Catalogue {
        Catalogue(itemsBySlug: Dictionary(uniqueKeysWithValues: try pack().items.map { ($0.slug, $0) }), sportsBySlug: allSportsBySlug)
    }

    func testOnlyThingsAnybodyCanDoAnywhere() throws {
        for item in try pack().items {
            XCTAssertTrue(item.equipment.allSatisfy { $0 == "none" }, item.slug)
            XCTAssertEqual(item.supervisionLevel, "SELF", item.slug)
            XCTAssertLessThanOrEqual(item.minAge, 13, item.slug)
            XCTAssertEqual(item.profile?.impact ?? 0, 0, "\(item.slug): no jumping")
            XCTAssertFalse(item.execution.isEmpty, item.slug)
        }
    }

    func testTheSameWordsAsTheLibrary() throws {
        guard let dist = ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] else { throw XCTSkip("needs content/dist") }
        let data = try Data(contentsOf: URL(fileURLWithPath: dist).appendingPathComponent("core.json"))
        let core = Dictionary(uniqueKeysWithValues: try JSONDecoder().decode(CataloguePack.self, from: data).items.map { ($0.slug, $0) })
        for item in try pack().items { XCTAssertEqual(core[item.slug], item, "run content/scripts/built-in-pack.mjs") }
    }

    func testItGoesOnceTheLibraryIsHere() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("BuiltInPackTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        XCTAssertTrue(BuiltInPack.installIfNeeded(in: folder))
        XCTAssertEqual(CatalogueLoader.load(from: folder).itemsBySlug.count, try pack().items.count)
        try Data("{}".utf8).write(to: folder.appendingPathComponent("core.json"))
        XCTAssertFalse(BuiltInPack.installIfNeeded(in: folder))
        XCTAssertEqual(CatalogueLoader.load(from: folder).itemsBySlug.count, 0)
        XCTAssertLessThan(BuiltInPack.fileName, "core.json", "the library's version is read later and wins")
    }

    func testAFirstWorkoutFromTheseAlone() throws {
        let catalogue = try catalogue()
        for age in [13, 16, 21] {
            for experience in TrainingExperience.allCases {
                for slug in ["soccer", "swimming-diving", "tennis"] {
                    let sport = allSportsBySlug[slug]
                    var day = TrainingDay(date: Date(timeIntervalSince1970: 1_790_000_000), phase: .offSeason, age: age, experience: experience,
                                          demands: SportDemandsTable.demands(sport: sport, position: nil))
                    day.finishedWorkouts = 0
                    day.hasTrainedBefore = false
                    day.gymComeback = true
                    day.seasonUnknown = true
                    day.rightHere = true
                    day.gym = GymRequest(focus: .full, length: .quick, anchorSeed: "a|1")
                    for type in [nil, SessionType.mobility] {
                        let decision = SessionPlanner.decide(day, requested: type)
                        let session = SessionBuilder.build(decision, day: day, kit: AthleteKit(catalogue: catalogue, sport: sport, equipment: [], seed: "t"))
                        XCTAssertGreaterThanOrEqual(session.items.count, 4, "\(slug) \(age) \(experience) \(String(describing: type))")
                        XCTAssertLessThanOrEqual(session.estimatedMinutes, StarterRules.firstMinutes)
                    }
                }
            }
        }
    }
}
