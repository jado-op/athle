import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class LiveWordsTests: XCTestCase {
    func testWhatToDoInOneSentence() {
        func line(_ sets: Int, side: Bool = false) -> String {
            LiveWords.doIt(kind: "reps", sets: sets, reps: 8, distance: "", contacts: 0, perSide: side, clock: .hold)
        }
        XCTAssertEqual(line(1), "Do it 8 times, then tap Done.")
        XCTAssertEqual(line(2), "Do it 8 times, rest, do it again.")
        XCTAssertEqual(line(3), "Do it 8 times, then rest. 3 sets in all.")
        XCTAssertEqual(line(3, side: true), "First one side, then the other. Then tap Done.")
        XCTAssertEqual(LiveWords.doIt(kind: "time", sets: 1, reps: 0, distance: "", contacts: 0, perSide: false, clock: .interval), "Go until the clock shows 0.")
    }

    func testEffortInPlainWords() {
        XCTAssertEqual(LiveWords.effort("Stop each set with 2 good reps left."), "Stop when you could still do 2 more.")
        XCTAssertEqual(LiveWords.effort("Go light and move well. Stop when you could still do 3 or 4 more.", limit: 8),
                       "8 at most. Stop when you could still do 3 or 4 more.")
        XCTAssertEqual(LiveWords.effort("Stop when you could still do 3 or 4 more.", limit: 8), "8 at most. Stop when you could still do 3 or 4 more.")
        XCTAssertEqual(LiveWords.effort("Race in two days: stop each set with 3 reps left."), "Race in two days. Stop when you could still do 3 more.")
        // A text without a plain version stays as it is; no text, no line.
        XCTAssertEqual(LiveWords.effort("Something new."), "Something new.")
        XCTAssertNil(LiveWords.effort(nil))
    }

    func testTheReasonForTheNumberPainFirst() {
        let light = PainProgression(open: false, easing: .knee, stage: .light, lastPainDay: nil)
        let steady = PainProgression(open: false, easing: .knee, stage: .steady, lastPainDay: nil)
        var before = PainProgression.none
        before.earnedBefore = true
        XCTAssertEqual(LiveWords.reason(.init(note: LiveWords.steadyUpNote, pain: light, lastWeight: "40 kg", step: "2.5 kg")),
                       "Easing back in: Knee. 40 kg at most. Not sure? Take less.")
        XCTAssertEqual(LiveWords.reason(.init(note: nil, pain: steady, lastWeight: "40 kg")), "Easing back in: Knee. 40 kg at most.")
        XCTAssertEqual(LiveWords.reason(.init(note: nil, pain: before, lastWeight: "40 kg")),
                       "Same weight as before the pain. Take less if it feels heavy.")
        XCTAssertEqual(LiveWords.reason(.init(note: LiveWords.steadyUpNote, lastWeight: "60 kg", step: "2.5 kg")),
                       "2.5 kg more. Your last two workouts were steady.")
        XCTAssertEqual(LiveWords.reason(.init(note: nil, lastWeight: "60 kg", lastTime: "60 kg × 8")), "Last time 60 kg × 8")
        XCTAssertNil(LiveWords.reason(.init(note: nil)))
    }

    /// The notes these lines are read from are still the engine's own words.
    func testNotesMatchTheEngine() {
        let dose = Dose(kind: "reps", sets: 2, reps: 8)
        let sets = [LoggedSet(reps: 8, weightKg: 60), LoggedSet(reps: 8, weightKg: 60)]
        let up = ProgressionEngine.next(last: sets, dose: dose, sessionRPE: 6, isYouth: false, stepKg: 2.5, previous: sets, previousRPE: 6)
        XCTAssertEqual(up?.note, LiveWords.steadyUpNote)
        let short = ProgressionEngine.next(last: sets, dose: dose, sessionRPE: 6, isYouth: false, stepKg: 2.5, previous: sets, previousRPE: 6, shortSleep: true)
        XCTAssertEqual(short?.note, LiveWords.shortSleepNote)
        let deload = ProgressionEngine.next(last: sets, dose: dose, sessionRPE: 6, isYouth: false, stepKg: 2.5, deload: true)
        XCTAssertTrue(deload.map { LiveWords.deloadNotes.contains($0.note) } ?? false)
    }

    func testFiveEffortWordsFitTheEnginesLines() {
        XCTAssertEqual(EffortWord.allCases.map(\.rawValue), [2, 3, 5, 7, 9])
        for rating in 0...10 {
            let word = EffortWord.of(rating)
            XCTAssertEqual(rating >= 7, word.rawValue >= 7, "\(rating)")
            XCTAssertEqual(rating <= 3, word.rawValue <= 3, "\(rating)")
        }
    }

    func testAtMostTwoLinesAndEasingNeverMakesRoom() {
        typealias F = LiveWords.SetFacts
        XCTAssertEqual(LiveWords.lines(F(done: 0, sets: 1, doIt: "Do it.", effort: "E", next: "Row")), ["Do it."])
        XCTAssertEqual(LiveWords.lines(F(done: 0, sets: 3, doIt: "Do it.", effort: "E", easing: "Easing")), ["Easing", "Do it."])
        XCTAssertEqual(LiveWords.lines(F(done: 0, sets: 3, reason: "R", effort: "E", lighterSets: 2)), ["R", "Do 2 lighter sets first. Don't count them."])
        XCTAssertEqual(LiveWords.lines(F(done: 0, sets: 3, reason: "R", effort: "E")), ["R"])
        XCTAssertEqual(LiveWords.lines(F(done: 1, sets: 3, reason: "R", effort: "E")), ["E"])
        XCTAssertEqual(LiveWords.lines(F(done: 1, sets: 3, effort: "E", easing: "Easing")), ["Easing"])
        XCTAssertEqual(LiveWords.lines(F(done: 2, sets: 3, effort: "E", next: "Row")), ["E", "Last set. Then: Row."])
        // The last exercise promises neither a rest nor another exercise.
        XCTAssertEqual(LiveWords.lines(F(done: 2, sets: 3, effort: "E")), ["E", "Last set."])
    }

    func testWhatTheNextExerciseNeeds() {
        XCTAssertEqual(LiveWords.need(next: ["lat-pulldown"], now: ["dumbbell"]), "You need: pulldown machine")
        XCTAssertEqual(LiveWords.need(next: ["none"], now: ["dumbbell"]), "You have everything.")
        XCTAssertEqual(LiveWords.need(next: ["dumbbell", "bench"], now: ["dumbbell"]), "You need: bench")
    }

    func testTheEnd() {
        XCTAssertEqual(LiveEnd.title(finishedBefore: 0, everythingDone: true, pain: false), .first)
        XCTAssertEqual(LiveEnd.title(finishedBefore: 4, everythingDone: true, pain: false), .done)
        XCTAssertEqual(LiveEnd.title(finishedBefore: 0, everythingDone: false, pain: false), .saved)
        XCTAssertEqual(LiveEnd.title(finishedBefore: 4, everythingDone: true, pain: true), .saved)
        XCTAssertEqual(LiveEnd.summary(minutes: 15, exercises: 5), "15 min · 5 exercises")
        XCTAssertEqual(LiveEnd.next(day: "Thursday", title: "Legs", minutes: 25), "Next: Thursday, Legs, 25 min")
        XCTAssertEqual(LiveEnd.change(weight: "7.5 kg", before: nil, wentUp: false), "7.5 kg, saved for next time")
        XCTAssertEqual(LiveEnd.change(weight: "22.5 kg", before: "20 kg", wentUp: true), "20 kg to 22.5 kg")
        XCTAssertNil(LiveEnd.change(weight: "20 kg", before: "20 kg", wentUp: false))
    }

    func testFourStepsAtMostButNeverWithoutTheOtherSide() {
        let six = ["1", "2", "3", "4", "5", "Then the other side."]
        XCTAssertEqual(ExerciseSteps.visible(six, perSide: false).count, 4)
        XCTAssertEqual(ExerciseSteps.visible(six, perSide: true), six)
        XCTAssertEqual(ExerciseSteps.visible(["1"], perSide: false), ["1"])
    }
}
