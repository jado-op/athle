import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The activity of a workout from Health is read back in every language: leg load and the body map go by it.
final class WorkoutNoteTests: XCTestCase {
    func testTheNoteIsKeptInEnglishAndReadBack() {
        let note = WorkoutNote.imported("Run", device: "Apple Watch")
        XCTAssertEqual(note, "Run · from your Apple Watch")
        XCTAssertEqual(WorkoutNote.activity(note), "Run")
        XCTAssertEqual(WorkoutNote.device(note), "Apple Watch")
        XCTAssertEqual(WorkoutNote.activity(nil), "Workout")
        XCTAssertEqual(WorkoutNote.device("Run"), "watch")
        XCTAssertEqual(WorkoutNote.activity(WorkoutNote.told("Chest, upper back and core")), "Chest, upper back and core")
    }

    /// Every activity has one name, so a note an older build saved translated finds its way back.
    func testActivitiesAreKnownToTheRules() {
        for name in WorkoutNote.activities { XCTAssertEqual(WorkoutNote.activity(name + " · something"), name) }
        XCTAssertEqual(WorkoutTagging.kind(ofActivity: WorkoutNote.activity("Run · aus deinem Apple Watch")), .cardio)
    }
}
