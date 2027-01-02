import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Project Zero stage 3B, T13: which two workouts earn a heavier weight. A workout qualifies when every set reached the
/// target, it wasn't rated above 8, at most one planned set is missing, and all but one of the planned sets were done at the
/// day's working weight (the heaviest). Two of them, on different days and at the same working weight, earn one step.
final class ProgressionQualifyingTests: XCTestCase {
    private let dose = Dose(kind: "reps", sets: 3, reps: 8)
    private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func at(_ day: Int, hour: Int = 0) -> Date { Date(timeIntervalSince1970: 1_790_035_200 + Double(day * 24 + hour) * 3600) }
    private func sets(_ kg: Double?, reps: Int = 8, count: Int = 3) -> [LoggedSet] { Array(repeating: LoggedSet(reps: reps, weightKg: kg), count: count) }
    private func workout(_ day: Int, _ sets: [LoggedSet], rpe: Int? = 7, hour: Int = 0) -> ProgressionSession {
        ProgressionSession(start: at(day, hour: hour), sets: sets, rpe: rpe, deload: false)
    }
    /// The next target after these workouts, read the way the app reads them.
    private func next(_ history: [ProgressionSession], dose: Dose? = nil, step: Double = 2.5, learning: Bool = false, shortSleep: Bool = false,
                      maintain: Bool = false, reduced: Bool = false, comeback: Bool = false, pain: PainProgression = .none) throws -> ProgressionTarget {
        let read = try XCTUnwrap(ProgressionReference.from(history, calendar: calendar))
        return try XCTUnwrap(ProgressionEngine.next(last: read.last, dose: dose ?? self.dose, sessionRPE: read.lastRPE, isYouth: true, stepKg: step,
                                                    previous: read.previous, previousRPE: read.previousRPE, painInArea: pain.open, shortSleep: shortSleep,
                                                    maintain: maintain, learning: learning, firstAfterDeload: read.firstAfterDeload,
                                                    reduced: reduced, comeback: comeback, pain: pain))
    }
    /// Every rep done, rated 7, two days apart: the weight of each workout.
    private func climb(from kg: Double, workouts: Int, step: Double = 2.5) throws -> [Double] {
        var history: [ProgressionSession] = [], weights = [kg]
        for n in 0..<(workouts - 1) {
            history.append(workout(n * 2, sets(weights.last!)))
            weights.append(try XCTUnwrap(next(history, step: step).weightKg))
        }
        return weights
    }

    // MARK: The defect

    func testEachWeightIsEarnedByTwoWorkoutsAtThatWeight() throws {
        XCTAssertEqual(try climb(from: 20, workouts: 10), [20, 20, 22.5, 22.5, 25, 25, 27.5, 27.5, 30, 30],
                       "the first good workout at a new weight was counted together with the last one at the old weight")
        XCTAssertEqual(try climb(from: 80, workouts: 6), [80, 80, 82.5, 82.5, 85, 85])
    }

    func testAWeightTheAthleteChangedStartsOver() throws {
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, sets(50))]).weightKg, 50, "went up alone: 50 has been done once")
        XCTAssertEqual(try next([workout(0, sets(50)), workout(2, sets(40))]).weightKg, 40, "went down alone: 40 has been done once")
        XCTAssertEqual(try next([workout(0, sets(50)), workout(2, sets(40)), workout(4, sets(40))]).weightKg, 42.5)
    }

    // MARK: What counts as the working weight

    func testWarmUpSetsDoNotQualify() throws {
        let ramp = [LoggedSet(reps: 8, weightKg: 20), LoggedSet(reps: 8, weightKg: 30), LoggedSet(reps: 8, weightKg: 40)]
        XCTAssertEqual(try next([workout(0, ramp), workout(2, ramp)]).weightKg, 40, "one set at 40 after two warm-ups is not a workout at 40")
        XCTAssertEqual(try next([workout(0, ramp), workout(2, sets(40))]).weightKg, 40, "the first of the two was mostly warm-ups")
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, ramp)]).weightKg, 40, "the second of the two was mostly warm-ups")
        XCTAssertEqual(try next([workout(0, ramp), workout(2, ramp)]).note, "Same weight: aim for 8 on every set.", "no promise of a step it hasn't earned")
        let warm = [LoggedSet(reps: 8, weightKg: 20)] + sets(40)
        XCTAssertEqual(try next([workout(0, warm), workout(2, warm)]).weightKg, 42.5, "a warm-up before the full work doesn't spoil it")
        let oneShort = [LoggedSet(reps: 8, weightKg: 20)] + sets(40, count: 2)
        XCTAssertEqual(try next([workout(0, oneShort), workout(2, oneShort)]).weightKg, 42.5, "all but one planned set, as before")
    }

    func testALighterLastSetIsNoReasonToStepUpAtOnce() throws {
        let backOff = sets(40, count: 2) + [LoggedSet(reps: 12, weightKg: 25)]
        XCTAssertEqual(try next([workout(0, backOff)]).weightKg, 40, "twelve reps with 25 kg say nothing about 40 kg")
        let clearlyLight = sets(40, count: 2) + [LoggedSet(reps: 10, weightKg: 40)]
        XCTAssertEqual(try next([workout(0, clearlyLight)]).weightKg, 42.5, "two reps past the target at the working weight still steps up")
    }

    func testPoundsAndKilogramsAreTheSameWeight() throws {
        let lb = 0.45359237
        // 40 kg shown as 88 lb and typed back; 100 lb stored as kilograms with a rounding.
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, sets(88 * lb))], step: 5 * lb).weightKg ?? 0, 93 * lb, accuracy: 0.01)
        XCTAssertEqual(try next([workout(0, sets(100 * lb)), workout(2, sets(45.4))], step: 5 * lb).weightKg ?? 0, 45.4 + 5 * lb, accuracy: 0.01)
        // One 5 lb step is a different weight.
        XCTAssertEqual(try next([workout(0, sets(100 * lb)), workout(2, sets(105 * lb))], step: 5 * lb).weightKg ?? 0, 105 * lb, accuracy: 0.01)
    }

    func testASetWithoutAWeightIsNotTheSameWeight() throws {
        XCTAssertNil(try next([workout(0, sets(40)), workout(2, sets(nil))]).weightKg)
        XCTAssertNotEqual(try next([workout(0, sets(40)), workout(2, sets(nil))]).state, .progress, "logged on the Watch without a weight: unknown, not earned")
        XCTAssertEqual(try next([workout(0, sets(nil)), workout(2, sets(40))]).weightKg, 40)
    }

    // MARK: Two workouts, not one twice

    func testTheSameWorkoutNeverCountsTwice() throws {
        let once = workout(0, sets(40))
        XCTAssertEqual(try next([once, once]).weightKg, 40, "a second copy of the same workout")
        XCTAssertEqual(try next([workout(0, sets(40)), workout(0, sets(40), hour: 1)]).weightKg, 40, "closed and started again an hour later")
        XCTAssertEqual(try next([once, once, workout(2, sets(40))]).weightKg, 42.5, "two different days")
        XCTAssertEqual(try next([workout(-2, sets(40, reps: 6)), once, once]).weightKg, 40, "a copy hid the workout with missed reps before it")
    }

    func testAWorkoutCarriedOnTheSameDayIsOneWorkout() throws {
        let morning = workout(2, sets(40, count: 1)), evening = workout(2, sets(40, count: 2), hour: 5)
        XCTAssertEqual(try next([workout(0, sets(40)), morning, evening]).weightKg, 42.5, "one set, then the other two: one full workout")
        let missed = workout(2, sets(40, reps: 5, count: 1))
        XCTAssertEqual(try next([workout(0, sets(40)), missed, evening]).weightKg, 40, "the missed set of that day still counts")
    }

    func testAnExerciseOnlyNamedInAHealthWorkoutIsNotAMeasuredSet() throws {
        let named = [LoggedSet()]
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, sets(40)), workout(2, named, hour: 1)]).weightKg, 42.5, "the same day's real sets count")
        XCTAssertNotEqual(try next([workout(0, sets(40)), workout(2, sets(40)), workout(4, named)]).state, .progress, "done, but nobody knows how")
    }

    // MARK: Everything that held before still holds

    func testMissedIncompleteOrTooHardWorkoutsDoNotQualify() throws {
        XCTAssertEqual(try next([workout(0, sets(40, reps: 6)), workout(2, sets(40))]).weightKg, 40)
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, sets(40, reps: 6))]).weightKg, 40)
        XCTAssertEqual(try next([workout(0, sets(40, count: 1)), workout(2, sets(40))]).weightKg, 40, "stopped after one of three sets")
        XCTAssertEqual(try next([workout(0, sets(40), rpe: 9), workout(2, sets(40))]).weightKg, 40)
    }

    func testAMissingRating() throws {
        let unrated = [workout(0, sets(40), rpe: nil), workout(2, sets(40), rpe: nil)]
        XCTAssertEqual(try next(unrated).weightKg, 42.5, "unchanged: with some experience an unrated workout counts (decision L2)")
        XCTAssertEqual(try next(unrated, learning: true).weightKg, 40, "new to lifting: both need the athlete's own rating")
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, sets(40), rpe: nil)], learning: true).weightKg, 40)
        XCTAssertEqual(try next([workout(0, sets(40)), workout(2, sets(40))], learning: true).weightKg, 42.5)
    }

    func testTheOtherReasonsToHoldComeFirst() throws {
        let earned = [workout(0, sets(40)), workout(2, sets(40))]
        XCTAssertEqual(try next(earned).weightKg, 42.5)
        XCTAssertEqual(try next(earned, shortSleep: true).weightKg, 40)
        XCTAssertEqual(try next(earned, maintain: true).weightKg, 40, "keeping strength in season")
        XCTAssertEqual(try next(earned, reduced: true).weightKg, 40, "taper or an easier day")
        XCTAssertEqual(try next(earned, comeback: true).weightKg, 40, "after a break")
        var pain = PainProgression.none; pain.open = true
        XCTAssertEqual(try next(earned, pain: pain).weightKg, 40)
        pain = .none; pain.easing = .knee; pain.stage = .light
        XCTAssertEqual(try next(earned, pain: pain).weightKg, 40)
        pain = .none; pain.earnedBefore = true
        XCTAssertEqual(try next(earned, pain: pain).weightKg, 40)
    }

    /// Repetitions and seconds are outside this correction: they behave as before (a finding of its own, T14).
    func testBodyweightRepsAndHoldsAreUnchanged() throws {
        XCTAssertEqual(try next([workout(0, sets(nil, reps: 10)), workout(2, sets(nil, reps: 11))], dose: Dose(kind: "reps", sets: 3, reps: 10)).reps, 12)
        let holds = [30, 35].enumerated().map { workout($0.offset * 2, Array(repeating: LoggedSet(seconds: $0.element), count: 3)) }
        XCTAssertEqual(try next(holds, dose: Dose(kind: "time", sets: 3, seconds: 30)).seconds, 40)
    }
}
