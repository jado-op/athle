import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Project 1: "You said → we changed" says what an athlete would do differently, and nothing else.
final class PlanComparisonTests: XCTestCase {
    private let calendar = Calendar.current
    private var today: Date { calendar.startOfDay(for: .now) }
    private func date(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }

    private func exercise(_ slug: String, sets: Int = 3, reps: Int = 8, counts: Bool = true) -> PlanSnapshot.Exercise {
        .init(slug: slug, name: slug.capitalized, dose: Dose(kind: "reps", sets: sets, reps: reps), counts: counts)
    }
    private func workout(_ title: String = "Gym", minutes: Int = 45, exercises: [PlanSnapshot.Exercise]? = nil, equipment: Bool = true,
                         light: Bool = false, reasons: [PlanReason] = []) -> PlanSnapshot.Workout {
        .init(title: title, minutes: minutes, exercises: exercises ?? [exercise("squat"), exercise("row")], needsEquipment: equipment, lightOnLegs: light, reasons: reasons)
    }
    private func plan(_ first: PlanSnapshot.Workout?, then: [PlanSnapshot.Workout?] = []) -> PlanSnapshot {
        PlanSnapshot(days: ([first] + then).enumerated().map { .init(date: date($0), workout: $1) })
    }
    private func said(_ what: DayChange.What, _ offset: Int = 0) -> DayChange { DayChange(what, day: date(offset)) }

    func testTheSameWorkoutIsNoChangeEvenWhenItsReasonsAre() {
        let a = plan(workout(reasons: [.noPracticeToday])), b = plan(workout(reasons: [.availableTimeToday, .noPracticeToday]))
        XCTAssertEqual(PlanComparison.differences(a, b, about: [today]), [], "a new reason with the same workout isn't something the athlete does differently")
    }

    func testAMinuteMoreOrLessIsNotTold() {
        XCTAssertEqual(PlanComparison.differences(plan(workout(minutes: 45)), plan(workout(minutes: 43)), about: [today]), [])
        XCTAssertEqual(PlanComparison.differences(plan(workout(minutes: 45)), plan(workout(minutes: 25)), about: [today]).map(\.kind), [.minutes])
    }

    func testAnotherOrderOrWarmUpIsNotTold() {
        let a = plan(workout(exercises: [exercise("squat"), exercise("row"), exercise("skips", counts: false)]))
        let b = plan(workout(exercises: [exercise("row"), exercise("squat"), exercise("jog", counts: false)]))
        XCTAssertEqual(PlanComparison.differences(a, b, about: [today]), [])
    }

    func testEveryRealDifferenceIsTold() {
        let a = plan(workout("After-practice strength", minutes: 35, exercises: [exercise("squat"), exercise("row"), exercise("press")], light: true))
        let b = plan(workout("Gym development day", minutes: 25, exercises: [exercise("row", sets: 2), exercise("push-up", sets: 2)], equipment: false))
        let told = PlanComparison.differences(a, b, about: [today])
        XCTAssertEqual(told.map(\.kind), [.workout, .minutes, .equipment, .exercises, .sets, .legs])
        XCTAssertEqual(told[1].before, "35 min")
        XCTAssertEqual(told[1].after, "25 min")
        XCTAssertEqual(told[3].after, "1 stay, 1 new")
        XCTAssertEqual(told[4].after, "4")
    }

    func testOtherRepsForTheSameExercises() {
        let a = plan(workout(exercises: [exercise("squat", reps: 5), exercise("row")])), b = plan(workout(exercises: [exercise("squat", reps: 12), exercise("row")]))
        XCTAssertEqual(PlanComparison.differences(a, b, about: [today]).map(\.kind), [.amounts])
    }

    /// "I don't feel like training" on a practice day, "Day off": the card said "Team practice · It already fits what you said".
    func testPracticeThatBecomesADayOffOrIsCalledOffIsAChange() {
        func day(_ items: [TrainingCalendar.Item]) -> PlanSnapshot { PlanSnapshot(days: [.init(date: today, items: items)]) }
        let practice = TrainingCalendar.Item(kind: .practice, state: .planned, title: "Team practice")
        let off = TrainingCalendar.Item(kind: .off, state: .planned, title: PlanRecord.dayOff)
        let game = TrainingCalendar.Item(kind: .game, state: .planned, title: "Match")
        XCTAssertEqual(day([practice, off]).days[0].title, "Day off")
        XCTAssertEqual(day([game, practice, off]).days[0].title, "Match", "a game leads, as in the calendar")
        let told = PlanComparison.differences(day([practice]), day([practice, off]), about: [today])
        XCTAssertEqual(told.map(\.kind), [.otherDay])
        XCTAssertEqual(told[0].before, "Team practice")
        XCTAssertEqual(told[0].after, "Day off")
        XCTAssertEqual(PlanComparison.differences(day([practice]), day([]), about: [today]).first?.after, "Rest day")
        XCTAssertEqual(PlanComparison.differences(day([practice]), day([practice]), about: [today]), [])
        // Of two things said, the one that did it is named.
        let (gym, free) = (said(.noGym), said(.cantTrain))
        let why = PlanComparison.explain(told, in: day([practice, off]), changes: [gym, free], without: [day([practice, off]), day([practice])])
        XCTAssertEqual(why[0].cause, .because(free))
    }

    func testAWorkoutThatComesOrGoes() {
        let gone = PlanComparison.differences(plan(workout()), plan(nil), about: [today])
        XCTAssertEqual(gone.map(\.kind), [.workout])
        XCTAssertEqual(gone[0].after, "Rest day")
        XCTAssertEqual(PlanComparison.differences(plan(nil), plan(workout()), about: [today])[0].after, "Gym · 45 min")
    }

    func testOtherDaysOnlySayWhenTheirWorkoutMoves() {
        let a = plan(workout(), then: [nil, workout("Legs")])
        let b = plan(nil, then: [workout(), workout("Legs", exercises: [exercise("lunge")])])
        let told = PlanComparison.differences(a, b, about: [today])
        XCTAssertEqual(told.map(\.kind), [.workout, .otherDay], "Thursday only swapped an accessory: not told")
        XCTAssertEqual(told[1].day, date(1))
    }

    // MARK: Who did it

    func testOneThingSaidIsTheCause() {
        let a = plan(workout()), b = plan(workout(minutes: 25)), time = said(.minutes(25))
        let told = PlanComparison.explain(PlanComparison.differences(a, b, about: [today]), in: b, changes: [time], without: [])
        XCTAssertEqual(told.first?.cause, .because(time))
    }

    func testEachDifferenceNamesTheOneThingThatDidIt() {
        let time = said(.minutes(25)), gym = said(.noGym)
        let bare = [exercise("push-up"), exercise("lunge")]
        let before = plan(workout()), after = plan(workout(minutes: 25, exercises: bare, equipment: false))
        let withoutTime = plan(workout(minutes: 45, exercises: bare, equipment: false)), withoutGym = plan(workout(minutes: 25))
        let told = PlanComparison.explain(PlanComparison.differences(before, after, about: [today]), in: after, changes: [time, gym], without: [withoutTime, withoutGym])
        XCTAssertEqual(told.first { $0.kind == .minutes }?.cause, .because(time))
        XCTAssertEqual(told.first { $0.kind == .equipment }?.cause, .because(gym))
    }

    func testWhatOnlySeveralThingsTogetherExplainSaysSo() {
        let off = said(.practice(on: false)), gym = said(.noGym)
        let before = plan(workout()), after = plan(nil)
        // Either alone already ends the workout: naming one of them would be a guess.
        let either = PlanComparison.explain(PlanComparison.differences(before, after, about: [today]), in: after, changes: [off, gym], without: [after, after])
        XCTAssertEqual(either.first?.cause, .together([off, gym]))
        // Both are needed.
        let both = PlanComparison.explain(PlanComparison.differences(before, after, about: [today]), in: after, changes: [off, gym], without: [before, before])
        XCTAssertEqual(both.first?.cause, .together([off, gym]))
    }

    /// One of two answers went: what came back is the earlier change leaving, not the doing of the answer that stays.
    func testWhatComesBackWhenAnAnswerGoesSaysSo() {
        let time = said(.minutes(25)), bare = [exercise("push-up")]
        let kept = plan(workout(minutes: 25, exercises: bare, equipment: false)), now = plan(workout(minutes: 25)), nothing = plan(workout())
        let told = PlanComparison.explain(PlanComparison.differences(kept, now, about: [today]), in: now, changes: [time], without: [nothing], replaces: true)
        XCTAssertEqual(told.first { $0.kind == .equipment }?.cause, .takenBack)
        XCTAssertFalse(told.contains { $0.cause == .because(time) }, "the minutes stayed, so nothing here is their doing")
    }

    func testRulesThatStillHoldAreSaid() {
        let a = plan(workout(reasons: [.gameTomorrow])), b = plan(workout(minutes: 25, reasons: [.gameTomorrow, .availableTimeToday]))
        XCTAssertEqual(PlanComparison.stillCounts(a, b, about: [today], event: "Match"), ["Match tomorrow"])
        XCTAssertEqual(PlanComparison.stillCounts(a, plan(workout()), about: [today]), [])
    }

    func testOpenPainIsNamedFirst() {
        let a = plan(workout(reasons: [.gameTomorrow, .painReported, .belowNormalReadiness]))
        XCTAssertEqual(PlanComparison.stillCounts(a, a, about: [today], event: "Match", pain: "Pain: Knee"), ["Pain: Knee", "Match tomorrow"])
        XCTAssertEqual(PlanComparison.stillCounts(a, a, about: [today], event: "Match"), ["Match tomorrow", "A bit below your normal"])
        // A day the pain didn't shape doesn't claim it did.
        XCTAssertEqual(PlanComparison.stillCounts(a, plan(workout()), about: [today], pain: "Pain: Knee"), [])
    }

    /// Seen in the film of the page: "Pain: Knee" went away as soon as the preview was the team practice, with the knee still sore.
    func testOpenPainStaysNamedOnAPracticeOrGameDay() {
        for kind in [TrainingCalendar.Item.Kind.practice, .game] {
            let day = PlanSnapshot(days: [.init(date: today, items: [.init(kind: kind, state: .planned, title: "Team practice")])])
            XCTAssertEqual(PlanComparison.stillCounts(day, day, about: [today], pain: "Pain: Knee"), ["Pain: Knee"])
            XCTAssertEqual(PlanComparison.stillCounts(day, day, about: [today]), [])
        }
        let rest = plan(nil)
        XCTAssertEqual(PlanComparison.stillCounts(rest, rest, about: [today], pain: "Pain: Knee"), [])
    }

    func testALaterAnswerReplacesTheEarlierOne() {
        XCTAssertEqual(said(.minutes(25)).id, said(.minutes(40)).id)
        XCTAssertEqual(said(.noGym).id, said(.equipment(["band"])).id)
        XCTAssertNotEqual(said(.minutes(25)).id, said(.minutes(25), 1).id)
    }

    /// A day without a workout says what it is, in the words the calendar uses.
    func testADayWithoutAWorkoutSaysWhatItIs() {
        let rest = PlanSnapshot.Day(date: .now)
        XCTAssertEqual(rest.title, "Rest day")
        XCTAssertTrue(rest.isRest)
        let moved = PlanSnapshot.Day(date: .now, items: [.init(kind: .mobility, state: .done, title: "Mobility")])
        XCTAssertEqual(moved.title, "Rest day")
        XCTAssertTrue(moved.isRest)
        let practice = PlanSnapshot.Day(date: .now, items: [.init(kind: .practice, state: .planned, title: "Team practice")])
        XCTAssertEqual(practice.title, "Team practice")
        XCTAssertFalse(practice.isRest)
        XCTAssertEqual(PlanSnapshot.Day(date: .now, items: [.init(kind: .off, state: .planned, title: PlanRecord.dayOff)]).title, "Day off")
    }
}
