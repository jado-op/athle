import SwiftData
import XCTest

/// T13 on the real store: what the live workout reads about earlier workouts, after edits, deletions and swaps.
@MainActor
final class ProgressionStoreTests: XCTestCase {
    private var context: ModelContext!
    private var athlete: Athlete!
    private let dose = Dose(kind: "reps", sets: 3, reps: 8)

    override func setUp() async throws {
        context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        athlete = Athlete(appleUserId: "progression", birthDate: Calendar.current.date(byAdding: .year, value: -17, to: .now)!)
        context.insert(athlete)
    }

    override func tearDown() async throws { athlete = nil; context = nil }

    @discardableResult
    private func workout(_ daysAgo: Int, _ slug: String, kg: Double?, reps: Int = 8, clientId: String = UUID().uuidString) throws -> Session {
        // Noon: the hour the test runs at never moves a workout to another day.
        let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now)!
        let session = Session(startedAt: Calendar.current.date(byAdding: .day, value: -daysAgo, to: noon)!, sessionRPE: 7, source: .phone,
                              clientId: clientId, athlete: athlete)
        context.insert(session)
        for index in 0..<3 { context.insert(SetLog(itemSlug: slug, setIndex: index, reps: reps, weightKg: kg, session: session)) }
        try context.save()
        return session
    }

    private func nextWeight(_ slug: String, learning: Bool = false) throws -> Double? {
        let sets = try context.fetch(FetchDescriptor<SetLog>(predicate: #Predicate { $0.itemSlug == slug }))
        let history = LiveSessionView.progressionHistory(sets, learning: learning, isDeload: { _ in false })
        guard let read = ProgressionReference.from(history) else { return nil }
        return ProgressionEngine.next(last: read.last, dose: dose, sessionRPE: read.lastRPE, isYouth: true, stepKg: 2.5,
                                      previous: read.previous, previousRPE: read.previousRPE, learning: learning)?.weightKg
    }

    func testAnEditedOldWorkoutCountsAsItIsNow() throws {
        let first = try workout(4, "dumbbell-bench-press", kg: 20)
        try workout(2, "dumbbell-bench-press", kg: 22.5)
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 22.5, "22.5 has been done once")
        // The athlete corrects the older one: it was 22.5 as well.
        for set in first.sets { set.weightKg = 22.5 }
        try context.save()
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 25)
        // And then: the last set was only five reps.
        first.sets.first { $0.setIndex == 2 }?.reps = 5
        try context.save()
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 22.5)
    }

    func testARemovedWorkoutNoLongerCounts() throws {
        let first = try workout(4, "dumbbell-bench-press", kg: 20)
        try workout(2, "dumbbell-bench-press", kg: 20)
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 22.5)
        for set in Array(first.sets) { context.delete(set) }
        try context.save()
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 20)
    }

    func testAnotherExerciseNeverLendsItsProgress() throws {
        try workout(4, "dumbbell-bench-press", kg: 20)
        try workout(3, "bench-press", kg: 20)
        try workout(2, "bench-press", kg: 20)
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 20, "the barbell's workouts counted for the dumbbells")
        XCTAssertNil(try nextWeight("incline-dumbbell-press"), "a swapped-in exercise starts without a target")
    }

    func testARestoredCopyOfAWorkoutIsOneWorkout() throws {
        try workout(2, "dumbbell-bench-press", kg: 20, clientId: "phone")
        try workout(2, "dumbbell-bench-press", kg: 20, clientId: "restored")
        XCTAssertEqual(try nextWeight("dumbbell-bench-press"), 20)
    }
}
