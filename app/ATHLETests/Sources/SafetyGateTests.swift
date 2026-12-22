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
}
