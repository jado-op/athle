import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// "Stalled" is gone (Project Zero 3B): what a lift's logs show, and when "What was it?" is asked.
final class LiftStandingTests: XCTestCase {
    private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func at(_ day: Int, hour: Int = 10) -> Date { Date(timeIntervalSince1970: 1_790_035_200 + Double(day * 24 + hour) * 3600) }
    private func entry(_ day: Int, _ kg: Double, _ reps: [Int] = [8, 8, 8], target: Int? = 8, rated: Bool = true, keeping: Bool = false,
                       lighter: Bool = false, hour: Int = 10) -> LiftEntry {
        LiftEntry(start: at(day, hour: hour), sets: reps.map { LoggedSet(reps: $0, weightKg: kg) }, target: target, rated: rated,
                  keeping: keeping, lighter: lighter)
    }
    private func standing(_ entries: [LiftEntry], today: Int, learning: Bool = false) -> LiftStanding {
        LiftStanding.of(entries, learning: learning, today: at(today), calendar: calendar)
    }
    private func ask(_ entries: [LiftEntry], today: Int, asked: [String: Date] = [:], held: Bool = false) -> LiftQuestion.Ask? {
        LiftQuestion.due(["row": entries], asked: asked, held: held, today: at(today), calendar: calendar)
    }

    // MARK: Where a lift stands

    func testTooFewWorkoutsSayNothing() {
        XCTAssertEqual(standing([entry(0, 40), entry(3, 40), entry(6, 40)], today: 7), .tooEarly(done: 3, needed: 4))
        XCTAssertEqual(standing([entry(0, 40), entry(0, 40, hour: 12), entry(3, 40), entry(6, 40)], today: 7), .tooEarly(done: 3, needed: 4),
                       "two on one day are one workout")
        XCTAssertEqual(standing([], today: 7), .tooEarly(done: 0, needed: 4))
    }

    func testKeepingStrengthNeedsThePlansOwnAimInEveryRecentWorkout() {
        let kept = [entry(0, 40), entry(3, 40, keeping: true), entry(6, 40, keeping: true), entry(9, 40, keeping: true)]
        XCTAssertEqual(standing(kept, today: 10), .keepingStrength)
        var mixed = kept
        mixed[2].keeping = false
        XCTAssertEqual(standing(mixed, today: 10), .repeating, "partly on purpose is not enough to claim it, nor a plateau")
        XCTAssertEqual(standing((0..<4).map { entry($0 * 3, 40) }, today: 10), .possiblePlateau, "the same weight alone is never called keeping strength")
    }

    func testAPlateauIsOnlyPossibleWithRatedNormalWorkouts() {
        XCTAssertEqual(standing((0..<4).map { entry($0 * 3, 40, rated: $0 != 2) }, today: 10), .repeating, "one workout wasn't rated")
        let withLighter = [entry(0, 40), entry(3, 40), entry(6, 40), entry(9, 36, lighter: true), entry(12, 40)]
        XCTAssertEqual(standing(withLighter, today: 13), .repeating, "a lighter week in between")
        XCTAssertEqual(standing((0..<4).map { entry($0 * 3, 40) }, today: 10, learning: true), .gettingSteady)
    }

    func testABreakAndANewBest() {
        XCTAssertEqual(standing((0..<4).map { entry($0 * 3, 40) }, today: 23), .interrupted)
        XCTAssertEqual(standing([entry(0, 40), entry(3, 40), entry(20, 40), entry(23, 40)], today: 24), .interrupted)
        XCTAssertEqual(standing([entry(0, 40), entry(3, 40), entry(6, 40), entry(9, 42.5)], today: 10), .goingUp)
    }

    func testMissingRepsComesBeforeANewBest() {
        XCTAssertEqual(standing([entry(0, 40), entry(3, 40), entry(6, 50, [8, 6, 5]), entry(9, 50, [7, 6, 6])], today: 10), .missingReps(kg: 50))
    }

    // MARK: The question

    func testAskedAfterTwoWorkoutsAtOneWeightNeverAfterOne() {
        XCTAssertNil(ask([entry(0, 40), entry(3, 40, [8, 7, 6])], today: 3))
        XCTAssertEqual(ask([entry(0, 40, [8, 8, 7]), entry(3, 40, [8, 7, 6])], today: 3)?.kg, 40)
        XCTAssertNil(ask([entry(3, 40, [8, 8, 7]), entry(3, 40, [7, 7, 6], hour: 15)], today: 3), "two on one day are one workout")
        XCTAssertNil(ask([entry(0, 40, [8, 8, 7]), entry(3, 35, [8, 7, 6])], today: 3), "the athlete already went down")
        XCTAssertNil(ask([entry(0, 40, [8, 8, 7]), entry(3, 40)], today: 3), "all reps done the last time")
    }

    func testNotAskedWithoutKnowing() {
        XCTAssertNil(ask([entry(0, 40, [8, 8, 7], target: nil), entry(3, 40, [8, 7, 6])], today: 3), "no target known")
        XCTAssertNil(ask([entry(0, 40, [8, 8]), entry(3, 40, [8, 8])], today: 3), "a set left out isn't a missed rep")
        let bodyweight = LiftEntry(start: at(0), sets: [LoggedSet(reps: 5)], target: 8)
        XCTAssertNil(ask([bodyweight, LiftEntry(start: at(3), sets: [LoggedSet(reps: 5)], target: 8)], today: 3), "no weight to talk about")
        let warmUp = [LoggedSet(reps: 5, weightKg: 20), LoggedSet(reps: 8, weightKg: 40), LoggedSet(reps: 8, weightKg: 40)]
        XCTAssertNil(ask([LiftEntry(start: at(0), sets: warmUp, target: 8), LiftEntry(start: at(3), sets: warmUp, target: 8)], today: 3),
                     "a short warm-up set isn't a missed rep")
    }

    func testLighterWorkoutsAreNeverAskedAbout() {
        XCTAssertNil(ask([entry(0, 40, [8, 7, 6]), entry(3, 40, [8, 7, 6], lighter: true)], today: 3))
        XCTAssertNotNil(ask([entry(0, 40, [8, 7, 6]), entry(3, 36, lighter: true), entry(6, 40, [8, 7, 6])], today: 6))
    }

    func testRareAndNeverDuringPainOrIllness() {
        let missed = [entry(27, 40, [8, 8, 7]), entry(30, 40, [8, 7, 6])]
        XCTAssertNotNil(ask(missed, today: 32))
        XCTAssertNil(ask(missed, today: 33), "no longer fresh")
        XCTAssertNil(ask(missed, today: 30, held: true))
        XCTAssertNil(ask(missed, today: 30, asked: ["squat": at(24)]), "one question a week")
        XCTAssertNotNil(ask(missed, today: 30, asked: ["squat": at(23)]))
        XCTAssertNil(ask(missed, today: 30, asked: ["row": at(3)]), "the same lift rests for four weeks")
        XCTAssertNotNil(ask(missed, today: 30, asked: ["row": at(2)]))
    }

    func testOneQuestionTheNewestLift() {
        let older = [entry(0, 40, [7, 7, 7]), entry(3, 40, [7, 7, 7])], newer = [entry(1, 60, [7, 7, 7]), entry(4, 60, [7, 7, 7])]
        XCTAssertEqual(LiftQuestion.due(["row": older, "squat": newer], asked: [:], held: false, today: at(4), calendar: calendar)?.slug, "squat")
        XCTAssertEqual(LiftQuestion.due(["b": older, "a": older], asked: [:], held: false, today: at(4), calendar: calendar)?.slug, "a", "always the same one")
    }

    func testTheOwnWeightIsNeverHeavier() {
        XCTAssertEqual(LiftQuestion.ownWeight(42.5, missedAt: 40), 40)
        XCTAssertEqual(LiftQuestion.ownWeight(35, missedAt: 40), 35)
        XCTAssertEqual(LiftQuestion.ownWeight(-2.5, missedAt: 1), 0)
    }
}
