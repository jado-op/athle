import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The one gate before every guided workout and what pain does to the next weight (Project Zero stage 1C, N5 and N6), on the
/// real exercise library. Both sides: a restriction can't be walked around, and an athlete without one is left alone.
final class TrainingGateTests: XCTestCase {
    private let calendar: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()

    private func library() throws -> Catalogue {
        let path = ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"]
            ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("content/dist").path
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path), "content/dist isn't built")
        return CatalogueLoader.load(from: URL(fileURLWithPath: path))
    }

    private func plan(_ slugs: [String], sets: Int = 3) -> [GeneratedPlannedItem] {
        slugs.enumerated().map { GeneratedPlannedItem(itemSlug: $1, order: $0, dose: Dose(kind: "reps", sets: sets, reps: 8), restSec: 60, rationale: "", quality: "") }
    }

    private func hold(_ change: (inout PlanningContext) -> Void = { _ in }, sick: Bool = false, disabled: Set<String> = []) -> TrainingHold? {
        var context = PlanningContext()
        change(&context)
        return TrainingGate.hold(PlanningRules.evaluate(context, disabled: disabled), sickToday: sick)
    }

    private func check(_ items: [GeneratedPlannedItem], _ library: Catalogue, type: SessionType? = nil, source: WorkoutSource = .own, hold: TrainingHold? = nil,
                       hurting: Set<PainArea> = [], easing: [PainArea: Int] = [:], age: Int = 17, coached: Bool = false, done: Set<Int> = []) -> StartCheck {
        TrainingGate.check(items, type: type, source: source, hold: hold, hurting: hurting, easing: easing, age: age,
                           trainsUnderCoach: coached, done: done, catalogue: library)
    }

    /// Real exercises by what they do, so the tests don't depend on one name.
    private func pick(_ library: Catalogue, _ count: Int = 1, where matches: (CatalogueItem) -> Bool) throws -> [String] {
        let found = library.itemsBySlug.values.filter { $0.profile != nil && !$0.isCoached && $0.minAge <= 13 && matches($0) }.map(\.slug).sorted()
        try XCTSkipIf(found.count < count, "the library changed")
        return Array(found.prefix(count))
    }
    private func squats(_ l: Catalogue, _ n: Int = 1) throws -> [String] { try pick(l, n) { $0.planProfile.isLower && $0.planProfile.role == "primary" && $0.planProfile.impact == 0 } }
    private func presses(_ l: Catalogue, _ n: Int = 1) throws -> [String] {
        try pick(l, n) { $0.planProfile.regions == ["upper"] && $0.planProfile.role == "primary" && !PainFilter.loads($0, areas: [.knee]) && !PainFilter.loads($0, areas: [.ankle]) && PainFilter.loads($0, areas: [.shoulder]) }
    }
    private func gentle(_ l: Catalogue, _ n: Int = 2) throws -> [String] { try pick(l, n) { TrainingGate.isGentle($0) && !PainFilter.loads($0, areas: [.knee]) } }

    // MARK: The hold

    func testEachHealthRuleHoldsTrainingWithItsOwnWords() {
        XCTAssertNil(hold(), "a healthy athlete is never held")
        XCTAssertEqual(hold { $0.headPainToday = true }?.reason, .headInjury)
        XCTAssertEqual(hold { $0.trainingPausedAfterHeadInjury = true }?.allowsGentle, false)
        XCTAssertEqual(hold(sick: true)?.reason, .sick)
        XCTAssertEqual(hold { $0.illness = .yes }?.reason, .illness)
        XCTAssertEqual(hold { $0.illness = .yes }?.explanation, PlanningRules.all.first { $0.id == "SAFE-ILLNESS-02" }?.explanation)
        XCTAssertEqual(hold { $0.returningFromIllnessDay = 2 }?.reason, .backFromIllness)
        XCTAssertNil(hold { $0.returningFromIllnessDay = 3 }, "day three is a lighter day, not a hold")
        XCTAssertEqual(hold { $0.painToday = PainReport(day: "2026-12-01", areas: [.knee], level: .lot) }?.reason, .strongPain)
        XCTAssertNil(hold { $0.painToday = PainReport(day: "2026-12-01", areas: [.knee], level: .some) }, "some pain leaves the rest of the body to train")
        XCTAssertNil(hold { $0.illness = .no })
        // Chest pain is never "a little" to train around: it holds everything, stretching too (owner decision 8).
        for level in [PainLevel.little, .some, .lot] {
            let chest = hold { $0.painToday = PainReport(day: "2026-12-01", areas: [.knee, .chest], level: level) }
            XCTAssertEqual(chest?.explanation, "Chest pain needs checking. Tell an adult now. No training today.")
            XCTAssertEqual(chest?.allowsGentle, false)
        }
    }

    func testTheStrictestReasonWins() {
        XCTAssertEqual(hold({ $0.illness = .yes; $0.painToday = PainReport(day: "2026-12-01", areas: [.knee], level: .lot) })?.allowsGentle, false,
                       "ill and in a lot of pain: easy mobility isn't open either")
        XCTAssertEqual(hold({ $0.illness = .yes }, sick: true)?.allowsGentle, false)
    }

    func testScheduleRulesNeverHoldTheAthletesOwnChoice() {
        XCTAssertNil(hold { $0.competitionToday = true })
        XCTAssertNil(hold { $0.practiceToday = true; $0.competitionTomorrow = true })
        XCTAssertNil(hold { $0.daysTrainedInARow = 9 })
    }

    func testARuleSwitchedOffInTheReleaseIsOffHereTooButSafetyNever() {
        XCTAssertNil(hold({ $0.returningFromIllnessDay = 1 }, disabled: ["RETURN-ILLNESS-08"]))
        XCTAssertNotNil(hold({ $0.illness = .yes }, disabled: ["SAFE-ILLNESS-02"]))
    }

    func testTheFullVersionIsOnlyOfferedWhenItWouldChangeSomething() {
        func offers(_ illness: IllnessAnswer?, hurting: Set<PainArea> = [], easing: [PainArea: Int] = [:], back: Bool = false, hold: TrainingHold? = nil) -> Bool {
            TrainingGate.offersFullVersion(illness: illness, hurting: hurting, easing: easing, backFromIllness: back, hold: hold)
        }
        XCTAssertFalse(offers(.unsure), "not sure about being ill: the day stays light whatever is tapped")
        XCTAssertFalse(offers(.yes))
        XCTAssertTrue(offers(.no))
        XCTAssertTrue(offers(nil), "no answer isn't doubt")
        XCTAssertFalse(offers(.no, hurting: [.knee]))
        XCTAssertFalse(offers(.no, easing: [.knee: 4]))
        XCTAssertFalse(offers(.no, back: true))
        XCTAssertFalse(offers(.no, hold: hold(sick: true)))
    }

    // MARK: Workouts

    func testIllnessStopsEverySourceButLeavesEasyMobility() throws {
        let library = try library(), ill = hold { $0.illness = .yes }
        let hard = plan(try squats(library, 2) + presses(library))
        for source in [WorkoutSource.engine, .own, .coach] {
            XCTAssertEqual(check(hard, library, source: source, hold: ill).hold, ill, "an ill athlete could start a \(source.rawValue) workout")
        }
        let easy = plan(try gentle(library))
        XCTAssertFalse(check(easy, library, hold: ill).isBlocked, "easy mobility stays open")
        XCTAssertTrue(check(easy + hard, library, hold: ill).isBlocked, "one hard exercise hidden in a mobility list")
        XCTAssertTrue(check(plan(["not-in-the-library"]), library, hold: ill).isBlocked, "unknown is never easy")
        XCTAssertTrue(check([], library, hold: ill).isBlocked)
        XCTAssertFalse(TrainingGate.isGentle(nil), "an exercise ATHLE doesn't know never counts as easy")
        for reason in [hold { $0.headPainToday = true }, hold(sick: true)] {
            XCTAssertTrue(check(easy, library, hold: reason).isBlocked, "\(reason!.reason.rawValue): not even mobility")
        }
    }

    func testTheEnginesRecoverySessionIsOpenOnTheFirstDaysBackOnly() throws {
        let library = try library(), bike = plan(["easy-bike-ride"])
        try XCTSkipIf(library.item("easy-bike-ride") == nil, "the library changed")
        let back = hold { $0.returningFromIllnessDay = 1 }
        XCTAssertFalse(check(bike, library, type: .recovery, source: .engine, hold: back).isBlocked)
        XCTAssertTrue(check(bike, library, source: .own, hold: back).isBlocked)
        XCTAssertTrue(check(bike, library, type: .recovery, source: .engine, hold: hold { $0.illness = .yes }).isBlocked, "still ill: no ride")
    }

    func testAHealthyAthletesWorkoutIsNeverTouched() throws {
        let library = try library()
        let all = library.itemsBySlug.values.filter { !$0.isCoached && $0.minAge <= 17 }.map(\.slug).sorted()
        let items = plan(all)
        for source in [WorkoutSource.engine, .own, .coach] {
            XCTAssertEqual(check(items, library, source: source), StartCheck(items: items), "\(source.rawValue): something was changed without a reason")
        }
    }

    func testWhatHurtsIsLeftOutOfEverySourceAndTheRestStays() throws {
        let library = try library()
        let items = plan(try squats(library, 2) + presses(library))
        for source in [WorkoutSource.engine, .own, .coach] {
            let result = check(items, library, source: source, hurting: [.knee])
            XCTAssertEqual(Set(result.leftOut.keys), [0, 1], "\(source.rawValue)")
            XCTAssertEqual(result.leftOut[0], .pain)
            XCTAssertFalse(result.isBlocked)
        }
        let both = check(items, library, hurting: [.knee, .shoulder])
        XCTAssertEqual(both.leftOut.count, 3, "two painful areas, both count")
        XCTAssertEqual(both.nothingLeft, .pain)
        XCTAssertNotNil(both.sentence)
    }

    func testAnUnknownExerciseIsLeftOutWhileSomethingHurts() throws {
        let library = try library()
        XCTAssertEqual(check(plan(["not-in-the-library"]), library, hurting: [.knee]).leftOut[0], .unknownProfile)
        XCTAssertFalse(check(plan(["not-in-the-library"]), library).isBlocked, "without a restriction it stays the athlete's choice")
    }

    func testWhatIsAlreadyDoneStaysDone() throws {
        let library = try library()
        let items = plan(try squats(library, 2) + presses(library))
        let result = check(items, library, hurting: [.knee], done: [0])
        XCTAssertEqual(Set(result.leftOut.keys), [1], "a finished exercise is history")
        XCTAssertFalse(check(items, library, hurting: [.knee, .shoulder], done: [0, 1, 2]).isBlocked, "everything done: it can be saved")
    }

    func testAnAreaEasingBackInGetsItsLighterDoseOnce() throws {
        let library = try library()
        let press = try pick(library) { $0.planProfile.role == "primary" && PainFilter.loads($0, areas: [.shoulder]) && !PainReturn.tooHard($0, stage: .moderate) && $0.planProfile.impact == 0 }
        let items = plan(press)
        let once = check(items, library, easing: [.shoulder: 5])
        XCTAssertEqual(once.items[0].dose.sets, 2, "one set fewer on days four to seven")
        XCTAssertEqual(check(once.items, library, easing: [.shoulder: 5]).items, once.items, "carrying the workout on takes no second set away")
        XCTAssertEqual(check(items, library, source: .engine, easing: [.shoulder: 5]).items, items, "the engine has already done it")
        let heavy = try pick(library) { PainFilter.loads($0, areas: [.shoulder]) && PainReturn.tooHard($0, stage: .light) }
        XCTAssertEqual(check(plan(heavy), library, source: .coach, easing: [.shoulder: 1]).nothingLeft, .painReturn)
    }

    func testASharedWorkoutKeepsTheAgeAndCoachingRules() throws {
        let library = try library()
        guard let coached = library.itemsBySlug.values.filter({ $0.isCoached && $0.minAge <= 17 }).map(\.slug).min() else { throw XCTSkip("none") }
        let items = plan([coached] + (try presses(library)))
        XCTAssertEqual(check(items, library).leftOut[0], .needsCoach)
        XCTAssertNil(check(items, library, coached: true).leftOut[0])
        XCTAssertNil(check(items, library, source: .coach).leftOut[0], "the coach who set it answers for it")
    }

    // MARK: Pain in the middle of a workout

    /// The live workout's list after the gate answered, as `LiveSessionView.recheck` does it.
    private func ask(_ queue: inout LiveQueue, _ library: Catalogue, hurting: Set<PainArea>) -> [Int] {
        let answer = check(queue.items, library, hurting: hurting, done: queue.donePositions)
        return queue.apply(items: answer.items, leftOut: answer.leftOut)
    }

    func testSkippingThePainfulExerciseLeavesTheNextOneAlone() throws {
        let library = try library()
        var queue = LiveQueue(items: plan(try squats(library) + presses(library)))
        // "Skip this exercise" with a painful knee: the squat is out for the whole workout, the press is next and open.
        queue.stop(0, hurt: .knee)
        _ = ask(&queue, library, hurting: [.knee])
        XCTAssertEqual(queue.entry(0)?.isClosed, true)
        XCTAssertEqual(queue.next(after: 0)?.id, 1, "the harmless press was skipped too")
        XCTAssertEqual(queue.entry(1)?.isClosed, false)
        XCTAssertFalse(queue.select(0), "the painful squat opens again from the list")
    }

    func testUndoNeverReopensAnExerciseThatLoadsWhatHurts() throws {
        let library = try library()
        var queue = LiveQueue(items: plan(try squats(library) + presses(library)))
        let sets = try XCTUnwrap(queue.entry(0)).sets
        for _ in 0..<sets { queue.log(0) }
        // Finished, then the knee: history, so it isn't left out. Undo takes the set back: it's open again and must be.
        XCTAssertEqual(ask(&queue, library, hurting: [.knee]), [])
        queue.unlog(0)
        XCTAssertEqual(ask(&queue, library, hurting: [.knee]), [0], "Undo brought the squat back with a painful knee")
        XCTAssertFalse(queue.select(0))
        XCTAssertEqual(queue.entry(1)?.isClosed, false)
        // Without pain Undo reopens it as before.
        XCTAssertEqual(ask(&queue, library, hurting: []), [])
        XCTAssertTrue(queue.select(0))
    }

    func testOneMoreSetNeverReopensAnExerciseThatLoadsWhatHurts() throws {
        let library = try library()
        var queue = LiveQueue(items: plan(try squats(library) + presses(library)))
        let sets = try XCTUnwrap(queue.entry(0)).sets
        for _ in 0..<sets { queue.log(0) }
        queue.addSets(0, 2)
        XCTAssertEqual(ask(&queue, library, hurting: [.knee]), [0], "\"two more\" brought the squat back with a painful knee")
    }

    func testWhileIllOnlyEasyMovementCanBeAddedOrSwappedIn() throws {
        let library = try library(), ill = hold { $0.illness = .yes }, back = hold { $0.returningFromIllnessDay = 1 }
        for slug in ["goblet-squat", "box-jump", "burpee"] {
            guard let item = library.item(slug) else { continue }
            XCTAssertEqual(TrainingGate.pickRefusal(item, hold: ill), .resting, "ill, and \(slug) could be added to an easy workout")
            XCTAssertEqual(TrainingGate.pickRefusal(item, hold: back), .resting)
            XCTAssertNil(TrainingGate.pickRefusal(item, hold: nil), "a healthy athlete adds what they like")
        }
        let squat = try XCTUnwrap(library.item(try squats(library)[0])), easy = try XCTUnwrap(library.item(try gentle(library)[0]))
        XCTAssertEqual(TrainingGate.pickRefusal(squat, hold: ill), .resting)
        XCTAssertNil(TrainingGate.pickRefusal(easy, hold: ill), "easy mobility stays open")
        XCTAssertEqual(TrainingGate.pickRefusal(easy, hold: hold(sick: true)), .resting, "a sick day: nothing goes in")
    }

    // MARK: Performance tests

    func testNoAllOutTestDuringAHoldOrWithPainInWhatItLoads() {
        let ids = ["jump", "sprint10", "sprint30", "plank", "pushups", "sport.soccer", "sport.ice-hockey"]
        for id in ids {
            XCTAssertNil(TestGate.refusal(id, hold: nil, hurting: [], easing: [:]), "\(id): a healthy athlete was stopped")
            for reason in [hold { $0.headPainToday = true }, hold { $0.illness = .yes }, hold(sick: true), hold { $0.returningFromIllnessDay = 1 }] {
                XCTAssertNotNil(reason)
                XCTAssertEqual(TestGate.refusal(id, hold: reason, hurting: [], easing: [:])?.hold, reason, "\(id) ran during \(reason!.reason.rawValue)")
            }
            XCTAssertEqual(TestGate.refusal(id, hold: nil, hurting: [.other], easing: [:])?.nothingLeft, .pain)
        }
        for id in ["jump", "sprint10", "sprint30"] {
            for area in [PainArea.hip, .leg, .knee, .ankle] {
                XCTAssertEqual(TestGate.refusal(id, hold: nil, hurting: [area], easing: [:])?.nothingLeft, .pain, "\(id) with a painful \(area.rawValue)")
                XCTAssertEqual(TestGate.refusal(id, hold: nil, hurting: [], easing: [area: 9])?.nothingLeft, .painReturn, "\(id): no max effort on day nine")
            }
            XCTAssertNil(TestGate.refusal(id, hold: nil, hurting: [.shoulder], easing: [:]))
        }
        for area in [PainArea.shoulder, .arm, .chest] { XCTAssertEqual(TestGate.refusal("pushups", hold: nil, hurting: [area], easing: [:])?.nothingLeft, .pain) }
        XCTAssertNil(TestGate.refusal("pushups", hold: nil, hurting: [.knee], easing: [:]))
        XCTAssertNotNil(TestGate.refusal("sport.ice-hockey", hold: nil, hurting: [.knee], easing: [:]), "skater hops")
    }

    // MARK: The next weight

    private func steadySessions(_ start: Date, days: [Int], kg: Double = 60) -> [ProgressionSession] {
        days.map { ProgressionSession(start: calendar.date(byAdding: .day, value: $0, to: start)!, sets: Array(repeating: LoggedSet(reps: 8, weightKg: kg), count: 3), rpe: 6, deload: false) }
    }

    private func next(_ history: [ProgressionSession], _ pain: PainProgression, deload: Bool = false) -> ProgressionTarget? {
        guard let read = ProgressionReference.from(history)?.since(pain: pain.lastPainDay, calendar: calendar) else { return nil }
        var pain = pain
        pain.earnedBefore = read.heldBack
        let reference = read.reference
        return ProgressionEngine.next(last: reference.last, dose: Dose(kind: "reps", sets: 3, reps: 8), sessionRPE: reference.lastRPE, isYouth: false,
                                      stepKg: 2.5, deload: deload, previous: reference.previous, previousRPE: reference.previousRPE, pain: pain)
    }

    func testNoStepUpOnAnyDayWhileTheAreaEasesBackIn() throws {
        let library = try library(), squat = library.item(try squats(library)[0])
        let day0 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 2))!
        let history = steadySessions(day0, days: [0, 3])
        XCTAssertEqual(next(history, .none)?.weightKg, 62.5, "without pain two steady sessions earn a step")
        for ramp in 1...10 {
            let pain = PainProgression.of(squat, hurting: [], easing: [.knee: ramp], reports: [], calendar: calendar)
            let target = next(history, pain)
            XCTAssertEqual(target?.weightKg, 60, "ramp day \(ramp): a knee easing back in got more weight")
            XCTAssertEqual(target?.state, .pauseForReview)
        }
        let open = PainProgression.of(squat, hurting: [.knee], easing: [:], reports: [], calendar: calendar)
        XCTAssertEqual(next(history, open)?.weightKg, 60)
        let deload = PainProgression.of(squat, hurting: [], easing: [.knee: 5], reports: [], calendar: calendar)
        XCTAssertLessThan(next(history, deload, deload: true)?.weightKg ?? 99, 60, "the lighter week stays lighter")
    }

    func testTheOtherHalfOfTheBodyKeepsGoingUp() throws {
        let library = try library(), press = library.item(try presses(library)[0])
        let history = steadySessions(calendar.date(from: DateComponents(year: 2026, month: 11, day: 2))!, days: [0, 3])
        let pain = PainProgression.of(press, hurting: [], easing: [.knee: 2], reports: [.init(day: "2026-11-04", areas: [.knee])], calendar: calendar)
        XCTAssertEqual(next(history, pain)?.weightKg, 62.5, "a knee easing back in doesn't hold a press that doesn't load it")
    }

    func testAfterTheRampTheStepHasToBeEarnedAgain() throws {
        let library = try library(), squat = library.item(try squats(library)[0])
        let day0 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 2))!
        let reports = [PainReturn.Report(day: "2026-11-06", areas: [.knee])]
        let pain = PainProgression.of(squat, hurting: [], easing: [:], reports: reports, calendar: calendar)
        XCTAssertEqual(next(steadySessions(day0, days: [0, 3]), pain)?.weightKg, 60, "both good sessions were before the pain")
        XCTAssertEqual(next(steadySessions(day0, days: [0, 3, 20]), pain)?.weightKg, 60, "one since")
        XCTAssertEqual(next(steadySessions(day0, days: [0, 17, 20]), pain)?.weightKg, 62.5, "two since: earned")
    }

    func testCompoundOneSidedAndSupportingLiftsCountToo() throws {
        let library = try library()
        for item in library.itemsBySlug.values where item.profile != nil {
            for area in [PainArea.knee, .shoulder, .back] where PainFilter.loads(item, areas: [area]) {
                XCTAssertEqual(PainProgression.of(item, hurting: [], easing: [area: 9], reports: []).easing, area, "\(item.slug) loads the \(area.rawValue) but could step up")
            }
        }
        XCTAssertEqual(PainProgression.of(nil, hurting: [], easing: [.knee: 2], reports: []).easing, .knee, "an exercise ATHLE doesn't know")
        let squat = library.item(try squats(library)[0])
        XCTAssertEqual(PainProgression.of(squat, hurting: [], easing: [.hip: 9, .knee: 2], reports: []).stage, .light, "two areas: the more careful one")
    }

    func testAReducedDoseIsNotOvergrownByTheLastTime() {
        let easing = PainProgression(open: false, easing: .knee, stage: .light, lastPainDay: nil)
        XCTAssertEqual(easing.capped(60, plan: 30), 30)
        XCTAssertEqual(easing.capped(20, plan: 30), 20)
        XCTAssertEqual(PainProgression.none.capped(60, plan: 30), 60, "without pain the last time stays the start")
    }

    // MARK: The Watch on its own

    func testPainSaidOnTheWatchCountsThereBeforeThePhoneAnswers() throws {
        let library = try library()
        let loads = (try squats(library) + presses(library)).map { WatchGate.areas(library.item($0)) as [String]? }
        XCTAssertEqual(WatchGate.start(loads: loads, hold: nil, reported: [], reportedAt: nil, acknowledged: nil), .init(leftOut: [], blocked: nil))
        XCTAssertEqual(WatchGate.start(loads: loads, hold: nil, reported: [.knee], reportedAt: 10, acknowledged: nil).leftOut, [0])
        XCTAssertNotNil(WatchGate.start(loads: loads, hold: nil, reported: [.head], reportedAt: 10, acknowledged: 5).blocked)
        XCTAssertEqual(WatchGate.start(loads: loads, hold: nil, reported: [.head], reportedAt: 10, acknowledged: 10).blocked, nil, "the phone's plan decides from here")
        // Chest pain closes the start on the wrist as it does on the phone, whatever the workout loads.
        XCTAssertEqual(WatchGate.start(loads: loads, hold: nil, reported: [.chest], reportedAt: 10, acknowledged: 5),
                       .init(leftOut: [], blocked: "Chest pain needs checking. Tell an adult now. No training today."))
        XCTAssertEqual(WatchGate.start(loads: [nil], hold: nil, reported: [.knee], reportedAt: 10, acknowledged: nil).leftOut, [0], "an older plan doesn't say what it loads")
        XCTAssertNotNil(WatchGate.start(loads: loads, hold: hold(sick: true), reported: [], reportedAt: nil, acknowledged: nil).blocked)
    }

    func testARunningWatchWorkoutStopsWhenIllnessIsSaidOnThePhone() {
        let ill = hold { $0.illness = .yes }, back = hold { $0.returningFromIllnessDay = 1 }
        XCTAssertFalse(WatchGate.stopsRunning(hold: nil, plan: [], running: ["goblet-squat"]))
        XCTAssertTrue(WatchGate.stopsRunning(hold: ill, plan: [], running: ["goblet-squat"]), "\"I'm ill\" on the phone, and the full workout went on")
        XCTAssertTrue(WatchGate.stopsRunning(hold: back, plan: ["easy-bike-ride"], running: ["goblet-squat"]), "a recovery plan doesn't cover the old workout")
        XCTAssertFalse(WatchGate.stopsRunning(hold: back, plan: ["easy-bike-ride"], running: ["easy-bike-ride"]))
        XCTAssertTrue(WatchGate.stopsRunning(hold: hold(sick: true), plan: ["easy-bike-ride"], running: ["easy-bike-ride"]))
    }

    func testOnlyTheHeadAndTheChestEndAWorkoutOnTheWatch() {
        XCTAssertEqual(PainArea.allCases.filter { WatchGate.endsWorkout($0) }.sorted { $0.rawValue < $1.rawValue }, [.chest, .head])
    }

    /// The effort page's "Keep training" and the next start read the same answer.
    func testAHeadSaidOnTheWatchHoldsTheRunningWorkoutBeforeThePhoneAnswers() {
        for area in PainArea.allCases {
            let start = WatchGate.start(loads: [[]], hold: nil, reported: [area], reportedAt: 10, acknowledged: nil)
            XCTAssertEqual(WatchGate.stopReason([area]), [.head, .chest].contains(area) ? start.blocked : nil, "\(area.rawValue)")
        }
        XCTAssertNotNil(WatchGate.stopReason([.knee, .head]))
        XCTAssertNil(WatchGate.stopReason([]))
    }

    /// Everything said stays: "Somewhere else" can't be placed, so it keeps holding every exercise.
    func testASecondAreaFromTheWatchNeverDropsSomewhereElse() throws {
        let library = try library()
        let said = PainReport.joining(PainReport(day: "2026-12-28", areas: [.other], level: .lot), day: "2026-12-28", areas: [.knee], level: .some)
        XCTAssertEqual(Set(said.areas), [.knee, .other])
        XCTAssertEqual(said.level, .lot)
        let press = try XCTUnwrap(library.item(try presses(library)[0]))
        XCTAssertTrue(PainFilter.loads(press, areas: Set(said.areas)), "the press opened again")
    }

    func testAHeadInjuryNeverEndsBeingSick() {
        let monday = Date(timeIntervalSince1970: 1_000_000), friday = monday.addingTimeInterval(4 * 86_400), sunday = monday.addingTimeInterval(6 * 86_400)
        let sick = IllnessDuringPause(from: monday, until: friday), open = IllnessDuringPause(from: friday, until: nil)
        XCTAssertNil(IllnessDuringPause.joined(nil, nil))
        XCTAssertEqual(IllnessDuringPause.joined(sick, nil), sick, "the pause was set again: the note stays")
        XCTAssertEqual(IllnessDuringPause.joined(nil, sick), sick)
        XCTAssertEqual(IllnessDuringPause.joined(sick, IllnessDuringPause(from: friday, until: sunday)), IllnessDuringPause(from: monday, until: sunday))
        XCTAssertEqual(IllnessDuringPause.joined(IllnessDuringPause(from: monday, until: sunday), sick)?.until, sunday)
        XCTAssertEqual(IllnessDuringPause.joined(sick, open), IllnessDuringPause(from: monday, until: nil), "until they say they are well")
        XCTAssertEqual(IllnessDuringPause.joined(open, sick)?.until, nil)
    }

    /// Log out on the phone: the Watch forgets the athlete, but not pain the phone never got.
    func testLogOutKeepsUnsentPainForTheSameAthleteOnly() throws {
        let kept = try XCTUnwrap(WatchGate.afterLogOut(.init(areas: [.head], at: 1_000, athlete: nil), athlete: "a"))
        XCTAssertEqual(kept, .init(areas: [.head], at: 1_000, athlete: "a"))
        XCTAssertEqual(WatchGate.standing(kept, athletes: ["a"], acknowledged: nil), .open)
        XCTAssertEqual(WatchGate.standing(kept, athletes: ["b"], acknowledged: nil), .someoneElse)
        XCTAssertNil(WatchGate.afterLogOut(.init(areas: [.knee], at: 1_000, athlete: nil), athlete: nil), "nobody knows whose it was")
        XCTAssertTrue(WatchGate.isNewAthlete(last: "a", athletes: ["b"]), "\"I'm sick\" of the last athlete held the next one")
        XCTAssertFalse(WatchGate.isNewAthlete(last: "a", athletes: ["a", "account"]), "a guest who signed in is still sick")
        XCTAssertFalse(WatchGate.isNewAthlete(last: nil, athletes: ["a"]))
    }

    func testPainFromTheWatchStaysWithTheAthleteWhoSaidIt() {
        let head = WatchGate.Report(areas: [.head], at: 1_000, athlete: "a")
        XCTAssertEqual(WatchGate.standing(head, athletes: ["a"], acknowledged: nil), .open)
        XCTAssertEqual(WatchGate.standing(head, athletes: nil, acknowledged: nil), .open, "no plan yet: it still counts on the wrist")
        XCTAssertEqual(WatchGate.standing(head, athletes: ["a"], acknowledged: 1_000), .filed)
        XCTAssertEqual(WatchGate.standing(head, athletes: ["b"], acknowledged: nil), .someoneElse, "another athlete's head injury paused this one")
        XCTAssertEqual(WatchGate.standing(head, athletes: ["a", "account"], acknowledged: nil), .open, "signing in gives a guest a new id: still their pain")
        // The phone.
        XCTAssertTrue(WatchGate.accepts(from: "a", athletes: ["a"]))
        XCTAssertFalse(WatchGate.accepts(from: "a", athletes: ["b"]))
        XCTAssertFalse(WatchGate.accepts(from: "a", athletes: []), "logged out: nobody to file it for")
        XCTAssertFalse(WatchGate.accepts(from: nil, athletes: []))
        XCTAssertTrue(WatchGate.accepts(from: "a", athletes: nil), "just updated: pain is never dropped for that")
        XCTAssertTrue(WatchGate.accepts(from: nil, athletes: ["b"]), "an older Watch build sends no name")
        // Sent again.
        XCTAssertTrue(WatchGate.resends(head, now: 1_000 + 5 * 86_400), "a head injury the phone never got must still arrive")
        let nobody = WatchGate.Report(areas: [.knee], at: 1_000, athlete: nil)
        XCTAssertTrue(WatchGate.resends(nobody, now: 1_000 + 86_400))
        XCTAssertFalse(WatchGate.resends(nobody, now: 1_000 + 2 * 86_400))
    }
}
