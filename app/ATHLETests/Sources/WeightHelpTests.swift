import XCTest
#if canImport(Engine)
@testable import Engine
#else
@testable import ATHLE
#endif

final class WeightHelpTests: XCTestCase {
    private let dose = Dose(kind: "reps", sets: 3, reps: 10)

    private func allowed(pain: PainProgression = .none, deload: Bool = false, shortSleep: Bool = false, reduced: Bool = false, comeback: Bool = false) -> Bool {
        WeightHelp.stepAllowed(dose: dose, weightKg: 10, stepKg: 2.5, deload: deload, shortSleep: shortSleep, firstAfterDeload: false,
                               reduced: reduced, comeback: comeback, pain: pain)
    }

    func testOffUntilACoachReadIt() {
        XCTAssertFalse(WeightHelp.isApprovedByCoach)
        XCTAssertFalse(WeightHelp.asks(weightKg: 10, setsLeft: 1, settledKg: nil, pain: .none))
    }

    func testOneRuleForEveryStep() {
        XCTAssertTrue(allowed())
        XCTAssertFalse(allowed(pain: PainProgression(open: true, easing: nil, stage: nil, lastPainDay: nil)))
        XCTAssertFalse(allowed(pain: PainProgression(open: false, easing: .knee, stage: .steady, lastPainDay: nil)))
        XCTAssertFalse(allowed(deload: true))
        XCTAssertFalse(allowed(shortSleep: true))
        XCTAssertFalse(allowed(reduced: true))
        XCTAssertFalse(allowed(comeback: true))
    }

    func testAnswers() {
        let up = WeightHelp.reply(.tooLight, weightKg: 5, stepKg: 2.5, allowed: true, stepsTaken: 0, startingLevel: true)
        XCTAssertEqual(up.weightKg, 7.5)
        XCTAssertTrue(up.steppedUp)
        // One step per exercise and workout at the starting level, two for others.
        XCTAssertEqual(WeightHelp.reply(.tooLight, weightKg: 7.5, stepKg: 2.5, allowed: true, stepsTaken: 1, startingLevel: true).line, .stay)
        XCTAssertTrue(WeightHelp.reply(.tooLight, weightKg: 7.5, stepKg: 2.5, allowed: true, stepsTaken: 1, startingLevel: false).steppedUp)
        XCTAssertEqual(WeightHelp.reply(.tooLight, weightKg: 5, stepKg: 2.5, allowed: false, stepsTaken: 0, startingLevel: false).line, .stay)
        XCTAssertEqual(WeightHelp.reply(.tooHeavy, weightKg: 10, stepKg: 2.5, allowed: true, stepsTaken: 0, startingLevel: true).weightKg, 5)
        XCTAssertNil(WeightHelp.reply(.tooHeavy, weightKg: 2.5, stepKg: 2.5, allowed: true, stepsTaken: 0, startingLevel: true).weightKg)
        XCTAssertTrue(WeightHelp.reply(.justRight, weightKg: 10, stepKg: 2.5, allowed: true, stepsTaken: 0, startingLevel: true).settled)
    }

    func testWhatTheNumberMeans() {
        XCTAssertEqual(WeightHelp.kind(slug: "dumbbell-row", equipment: ["dumbbell", "bench"]), .one)
        XCTAssertEqual(WeightHelp.kind(slug: "dumbbell-bench-press", equipment: ["dumbbell", "bench"]), .pair)
        XCTAssertEqual(WeightHelp.kind(slug: "lat-pulldown", equipment: ["lat-pulldown"]), .pin)
        XCTAssertNil(WeightHelp.kind(slug: "push-up", equipment: ["none"]))
    }

    func testSettledWeightIsRemembered() {
        let defaults = UserDefaults(suiteName: "WeightHelpTests")!
        defaults.removePersistentDomain(forName: "WeightHelpTests")
        XCTAssertNil(WeightSettled.kg("a", defaults))
        WeightSettled.set(7.5, for: "a", defaults)
        WeightSettled.set(5, for: "b", defaults)
        XCTAssertEqual(WeightSettled.kg("a", defaults), 7.5)
    }
}
