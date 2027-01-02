import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The Watch's body page shows only what the iPhone shows (H4): the iPhone held it back, the Watch said it anyway.
final class WatchBodyTests: XCTestCase {
    private let recovery = BodyScores.Recovery(percent: 72, band: .high, parts: [BodyScores.Part(name: "HRV", value: "64 ms", pull: 0.4)])

    private func body(recovery: BodyScores.Recovery?, strain: [BodyScores.Effort] = [], muscles: [BodyScores.Muscle] = []) -> WatchBody {
        WatchBody.shown(recovery: recovery, strain: BodyScores.strain(strain), sleepLast: 7, sleepUsual: 8, muscles: muscles)
    }

    func testAMuscleNothingIsKnownAboutIsNeverReady() {
        // Nothing logged for the legs in two weeks: the engine says "unknown", its score still reads 1.
        let muscles = BodyScores.muscles(GymHistory(daysSince: [.lower: 20, .upper: 0]))
        XCTAssertEqual(muscles.filter(\.known).map(\.region), [.upper])
        let sent = body(recovery: nil, muscles: muscles).muscles
        XCTAssertEqual(sent.map(\.label), ["Upper body"])
        XCTAssertFalse(sent.contains { $0.word == "Ready" })
    }

    func testHeldBackRecoveryLeavesNoPercentWordOrParts() {
        let held = body(recovery: nil)
        XCTAssertNil(held.recoveryPercent)
        XCTAssertNil(held.recoveryWord)
        XCTAssertTrue(held.recoveryParts.isEmpty)
        XCTAssertEqual(held.sleepLast, 7, "sleep stays, as on the iPhone")
        let usual = body(recovery: recovery)
        XCTAssertEqual(usual.recoveryPercent, 72)
        XCTAssertEqual(usual.recoveryWord, recovery.band.word)
        XCTAssertEqual(usual.recoveryParts.count, 1)
    }

    func testUnratedMinutesAreMinutesNotALoad() {
        let unrated = body(recovery: nil, strain: [.init(minutes: 90, rpe: nil, name: "Practice")])
        XCTAssertEqual(unrated.strainWord, BodyScores.strain([.init(minutes: 90, rpe: nil, name: "Practice")]).shown)
        XCTAssertEqual(unrated.strain, 0)
        XCTAssertEqual(unrated.strainMinutes, 90)
        let rated = body(recovery: nil, strain: [.init(minutes: 90, rpe: 7, name: "Practice")])
        XCTAssertGreaterThan(rated.strain, 5)
        XCTAssertEqual(body(recovery: nil).strainWord, "Nothing logged")
    }
}
