import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The Workout tab's card, week strip and "See exercises" (#40, canon 3.2).
final class WorkoutPageTests: XCTestCase {
    private let upper = DayFacts.Workout(title: "Upper body", minutes: 30)
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }

    private func facts(_ minute: Int, _ change: (inout DayFacts) -> Void) -> DayFacts {
        var f = DayFacts(minute: minute)
        change(&f)
        return f
    }

    // MARK: The card

    func testTheTabShowsTrainingInPlaceOfHomesQuestions() {
        // No check-in yet, at night, after practice and in the evening: the workout, never the question.
        XCTAssertEqual(NowCard.forWorkoutTab(facts(10 * 60) { $0.workout = self.upper }).state, .workout)
        XCTAssertEqual(NowCard.forWorkoutTab(facts(60) { $0.workout = self.upper }).state, .workout)
        XCTAssertEqual(NowCard.forWorkoutTab(facts(18 * 60) { $0.workout = self.upper; $0.practice = .init(start: 15 * 60) }).state, .workout)
        XCTAssertEqual(NowCard.forWorkoutTab(facts(20 * 60) { $0.workoutDone = true }).state, .done)
    }

    func testAnOpenWorkoutStaysUntilMidnight() {
        let late = facts(22 * 60 + 30) { $0.checkedIn = true; $0.workout = self.upper }
        XCTAssertNotEqual(NowCard.decide(late).state, .workout)
        XCTAssertEqual(NowCard.forWorkoutTab(late).state, .workout)
        // Not when it is done, and practice going on at 22:30 still says so.
        XCTAssertEqual(NowCard.forWorkoutTab(facts(22 * 60 + 30) { $0.workout = self.upper; $0.workoutDone = true }).state, .done)
        XCTAssertEqual(NowCard.forWorkoutTab(facts(22 * 60) { $0.workout = self.upper; $0.practice = .init(start: 21 * 60 + 30) }).state, .practiceSoon)
    }

    func testSafetyWinsOnThisTabToo() {
        for change in [{ $0.status = .paused }, { $0.status = .sick }, { $0.pain = .init(today: [.chest], level: .lot) }] as [(inout DayFacts) -> Void] {
            for minute in [60, 10 * 60, 22 * 60] {
                let card = NowCard.forWorkoutTab(facts(minute) { $0.workout = self.upper; change(&$0) })
                XCTAssertTrue([.paused, .sick, .strongPain].contains(card.state), "\(card.state)")
                XCTAssertFalse(card.buttons.contains { $0.action == .start })
            }
        }
    }

    func testADoneDayHasNoStart() {
        let card = NowCard.forWorkoutTab(facts(12 * 60) { $0.workoutDone = true; $0.workout = self.upper })
        XCTAssertFalse(card.buttons.contains { $0.action == .start })
    }

    // MARK: The week

    func testTheWeekHasSevenDaysAndNothingBeforeJoining() {
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 9))!
        let joined = calendar.date(byAdding: .day, value: -1, to: now)!
        let week = WeekStripDay.week(now: now, joined: joined, calendar: calendar) { _ in [] }
        XCTAssertEqual(week.count, 7)
        XCTAssertEqual(calendar.component(.weekday, from: week[0].date), 2)
        XCTAssertEqual(week.map(\.beforeJoining), [true, false, false, false, false, false, false])
        XCTAssertEqual(week.firstIndex { $0.isToday }, 2)
        // A workout that really happened before is shown.
        let done = TrainingCalendar.Item(kind: .workout, state: .done, title: "Run")
        XCTAssertFalse(WeekStripDay.week(now: now, joined: joined, calendar: calendar) { _ in [done] }[0].beforeJoining)
    }

    func testADayIsSaidInWordsThatAreLookedUpOneByOne() {
        XCTAssertEqual(WeekStripDay.words([]), "Rest day")
        XCTAssertEqual(WeekStripDay.words([.init(kind: .workout, state: .planned, title: "Upper body", detail: "About 20 min"),
                                           .init(kind: .practice, state: .planned, title: "Team practice")]), "Upper body, About 20 min. Team practice")
    }

    func testTheWeekFollowsThePhonesFirstDay() {
        var sunday = calendar
        sunday.firstWeekday = 1
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 9))!
        let week = WeekStripDay.week(now: now, joined: .distantPast, calendar: sunday) { _ in [] }
        XCTAssertEqual(sunday.component(.weekday, from: week[0].date), 1)
    }

    func testNextIsAfterTodayAndNeverADayOff() {
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 9))!
        func day(_ offset: Int, _ items: [TrainingCalendar.Item]) -> PlannedDay {
            PlannedDay(date: calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!, items: items)
        }
        let practice = TrainingCalendar.Item(kind: .practice, state: .planned, title: "Team practice")
        let off = TrainingCalendar.Item(kind: .off, state: .planned, title: "Can't train")
        XCTAssertEqual(WeekStripDay.next([day(0, [practice]), day(1, [off]), day(2, []), day(3, [practice])], after: now, calendar: calendar)?.date, day(3, []).date)
        XCTAssertNil(WeekStripDay.next([day(0, [practice])], after: now, calendar: calendar))
    }

    // MARK: The preview

    private func item(_ slug: String, _ block: SessionBlock, sets: Int = 3, reps: Int = 8, effort: String? = nil) -> GeneratedPlannedItem {
        var item = GeneratedPlannedItem(itemSlug: slug, order: 0, dose: Dose(kind: "reps", sets: sets, reps: reps), restSec: 60, rationale: "why", quality: "strength")
        item.block = block
        item.effort = effort
        return item
    }

    private func session(_ items: [GeneratedPlannedItem], minutes: Int = 30) -> GeneratedSession {
        let numbered = items.enumerated().map { index, old in
            var next = GeneratedPlannedItem(itemSlug: old.itemSlug, order: index, dose: old.dose, restSec: old.restSec, rationale: old.rationale, quality: old.quality)
            next.block = old.block
            next.effort = old.effort
            return next
        }
        return GeneratedSession(date: Date(timeIntervalSince1970: 0), title: "Upper body", focusQualities: [], estimatedMinutes: minutes, items: numbered)
    }

    func testOnlyTheMiddlePartIsCounted() {
        let items = [item("a", .prep), item("b", .primaryStrength), item("c", .accessory), item("d", .cooldown)]
        XCTAssertEqual(PreviewWords.size(minutes: 30, items: items), "30 min · 2 exercises")
        XCTAssertEqual(PreviewWords.size(minutes: 8, items: [item("a", .prep)]), "8 min")
        XCTAssertEqual(PreviewWords.setsSentence([item("a", .prep, sets: 2, reps: 5), item("b", .primaryStrength)]),
                       "3 sets of 8: do it 8 times, rest, 3 times in all.")
        XCTAssertNil(PreviewWords.setsSentence([item("a", .prep)]))
        XCTAssertEqual(PreviewWords.needs([["dumbbell", "none"], ["bench", "dumbbell"]], names: ["dumbbell": "dumbbells", "bench": "bench"]), ["dumbbells", "bench"])
    }

    func testTheSwitchIsHiddenWhenBothVersionsAreTheSame() {
        let easier = session([item("a", .primaryStrength, sets: 2, effort: "x")])
        XCTAssertNil(FullVersion.compare(easier: easier, full: session([item("a", .primaryStrength, sets: 2, effort: "y")])))
        XCTAssertEqual(FullVersion.compare(easier: easier, full: session([item("a", .primaryStrength, sets: 3, effort: "x")], minutes: 40))?.lines,
                       ["40 min instead of 30.", "3 sets in all instead of 2."])
    }

    // MARK: Edits

    func testASwapKeepsItsPlaceAndPartAndLosesTheEnginesDecision() {
        let base = session([item("a", .prep), item("row", .primaryStrength, effort: "Stop early."), item("d", .cooldown)])
        let original = CustomWorkout(session: base)
        var edited = original
        edited.items[1].itemSlug = "band-row"
        let out = SessionEdit.apply(edited, original: original, to: base, catalogue: Catalogue())
        XCTAssertEqual(out.items.map(\.itemSlug), ["a", "band-row", "d"])
        XCTAssertEqual(out.items[1].block, .primaryStrength)
        XCTAssertEqual(out.items[1].origin, .athleteSwap)
        XCTAssertEqual(out.estimatedMinutes, 30)
        XCTAssertNil(out.decision)
        let changes = SessionEdit.changes(from: original, to: edited)
        XCTAssertEqual(changes, [.swapped(from: "row", to: "band-row")])
        XCTAssertEqual(SessionEdit.line(changes) { $0 }, "row → band-row. Just for today.")
    }

    func testSomethingAddedIsTrainingNotCoolDown() {
        let base = session([item("a", .primaryStrength), item("d", .cooldown)])
        let original = CustomWorkout(session: base)
        var edited = original
        edited.items.append(CustomItem(itemSlug: "new", dose: Dose(kind: "reps", sets: 3, reps: 10), restSec: 60))
        let out = SessionEdit.apply(edited, original: original, to: base, catalogue: Catalogue())
        XCTAssertEqual(out.items.map(\.itemSlug), ["a", "new", "d"])
        XCTAssertEqual(out.items.map(\.order), [0, 1, 2])
        XCTAssertGreaterThan(out.estimatedMinutes, 30)
        XCTAssertEqual(SessionEdit.changes(from: original, to: edited), [.added("new")])
        // Nothing changed: no strip.
        XCTAssertNil(SessionEdit.line(SessionEdit.changes(from: original, to: original)) { $0 })
    }

    func testWhatHurtsStaysOutOfAnEditedWorkout() {
        // The athlete's own version goes through the same gate: with pain an exercise ATHLE can't judge is left out.
        let base = session([item("a", .primaryStrength)])
        let out = SessionEdit.apply(CustomWorkout(session: base), original: CustomWorkout(session: base), to: base, catalogue: Catalogue())
        let check = TrainingGate.check(out.items, source: .own, hold: nil, hurting: [.knee], easing: [:], age: 16, trainsUnderCoach: false, catalogue: Catalogue())
        XCTAssertTrue(check.isBlocked)
    }

    func testOtherTrainingFollowsTheGate() {
        XCTAssertTrue(OtherTraining.rows(held: true, gentleOnly: false).isEmpty)
        XCTAssertEqual(OtherTraining.rows(held: false, gentleOnly: true), [.stretching])
        XCTAssertEqual(OtherTraining.rows(held: false, gentleOnly: false).count, 6)
        XCTAssertEqual(OtherTraining.line(pain: true, trained: true), "All of these leave out what hurts.")
    }
}
