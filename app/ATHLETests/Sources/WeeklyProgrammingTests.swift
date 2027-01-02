import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 2.2c: the week keeps its development sessions and its day off.
final class WeeklyProgrammingTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }

    /// Monday 6 January 2031.
    private var monday: Date { calendar.date(from: DateComponents(year: 2031, month: 1, day: 6))! }

    private func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: monday)! }

    private func week(sessions: Int) -> GeneratedWeek {
        GeneratedWeek(phase: .preSeason, weekStart: monday, sessions: (0..<sessions).map {
            GeneratedSession(date: day($0), title: "Gym \($0)", focusQualities: [], estimatedMinutes: 45, items: [])
        })
    }

    private func weekday(_ date: Date) -> Int { calendar.dateComponents([.day], from: monday, to: date).day ?? -1 }

    /// Practice Monday to Friday, three gym sessions: the old placement filled
    /// Saturday and Sunday, the seventh day turned into recovery and the
    /// session was lost. Now one moves after a practice and Sunday stays free.
    func testThreeSessionsAroundAFiveDayPracticeWeekKeepADayOff() {
        let practice: Set<Int> = [0, 1, 2, 3, 4]
        let placed = WeekPlacement.align(week(sessions: 3), isPracticeDay: { practice.contains(self.weekday($0)) },
                                         preferredDays: [], gameDays: [], calendar: calendar)!
        let days = placed.sessions.map { weekday($0.date) }
        XCTAssertEqual(days.count, 3, "no session is lost")
        let busy = practice.union(days)
        XCTAssertLessThan(busy.count, 7, "the week keeps a day off")
        XCTAssertTrue(days.contains(5), "the free Saturday still gets its session")
        XCTAssertFalse(days.contains(6), "Sunday, the latest free day, is the one kept free")
    }

    /// Practice is off on Tuesday, but the day holds only easy movement (pain, no gym): the week's gym days go back to
    /// where they were, and the easy movement stays as an extra that isn't one of them.
    func testAFreedDayWithOnlyEasyMovementGivesTheGymDayBack() {
        func session(_ offset: Int, _ type: SessionType, slot: Int) -> GeneratedSession {
            var session = GeneratedSession(date: day(offset), title: "\(type)", focusQualities: [], estimatedMinutes: 20, items: [])
            session.decision = SessionDecision(sessionType: type, durationTarget: 20, primaryTargets: [], maintain: [], avoidToday: [],
                                               reasons: [], conditioningMinutes: 0, legBudget: 0)
            session.slot = slot
            return session
        }
        for type in [SessionType.mobility, .recovery, .rest] { XCTAssertTrue(WeekPlacement.isEasy(session(1, type, slot: 0))) }
        for type in [SessionType.gymDevelopment, .afterPractice, .primer, .conditioning, .travel] {
            XCTAssertFalse(WeekPlacement.isEasy(session(1, type, slot: 0)), "\(type) is training")
        }
        let usual = GeneratedWeek(phase: .inSeason, weekStart: monday, sessions: [session(2, .afterPractice, slot: 0), session(5, .gymDevelopment, slot: 1)])
        let easy = session(1, .mobility, slot: 0)
        let week = WeekPlacement.giveBack(usual, easy: [easy], calendar: calendar)
        XCTAssertEqual(week.sessions.map { weekday($0.date) }, [1, 2, 5])
        XCTAssertEqual(week.sessions.map(\.slot), [nil, 0, 1])
        XCTAssertEqual(WeekPlacement.giveBack(week, easy: [easy], calendar: calendar).sessions.count, 3, "never two on one day")
    }

    /// Practice Monday to Friday and a game Saturday: the one gym session goes
    /// after a practice away from the game, never onto Sunday as the seventh day.
    func testAGameWeekNeverPutsTheGymOnTheSeventhDay() {
        let practice: Set<Int> = [0, 1, 2, 3, 4]
        let placed = WeekPlacement.align(week(sessions: 1), isPracticeDay: { practice.contains(self.weekday($0)) },
                                         preferredDays: [], gameDays: [day(5)], calendar: calendar)!
        let days = placed.sessions.map { weekday($0.date) }
        XCTAssertEqual(days.count, 1)
        XCTAssertNotEqual(days.first, 6)
        XCTAssertTrue(practice.contains(days.first ?? -1))
    }

    /// A week that already has a free day is left alone.
    func testAWeekWithAFreeDayIsUnchanged() {
        let practice: Set<Int> = [0, 2, 4]
        let placed = WeekPlacement.align(week(sessions: 2), isPracticeDay: { practice.contains(self.weekday($0)) },
                                         preferredDays: [], gameDays: [], calendar: calendar)!
        let days = placed.sessions.map { weekday($0.date) }
        XCTAssertEqual(days.count, 2)
        XCTAssertTrue(days.allSatisfy { !practice.contains($0) }, "free days still come first")
    }

    /// A cancelled practice's day keeps its gym session even when the week is full.
    func testACancelledPracticeDayIsNeverMoved() {
        let practice: Set<Int> = [0, 1, 2, 3, 4]
        let placed = WeekPlacement.align(week(sessions: 3), isPracticeDay: { practice.contains(self.weekday($0)) },
                                         preferredDays: [day(6)], gameDays: [], calendar: calendar)!
        let days = placed.sessions.map { weekday($0.date) }
        XCTAssertTrue(days.contains(6))
        XCTAssertEqual(days.count, 3)
    }

    private func profile(_ role: String, fatigue: Int = 1, impact: Int = 0) -> ExerciseProfile {
        ExerciseProfile(pattern: role, role: role, regions: ["lower"], fatigue: fatigue, impact: impact, technique: 1,
                        legLoad: 0, group: role)
    }

    /// Easy movement is part of resting; anything with real or unknown work counts.
    func testOnlyAWhollyRestfulSessionLeavesTheStreak() {
        XCTAssertFalse(TrainingStreak.counts([profile("mobility"), profile("recovery"), profile("prep")]))
        XCTAssertFalse(TrainingStreak.counts([profile("conditioning"), profile("mobility")]), "an easy flush is recovery")
        XCTAssertTrue(TrainingStreak.counts([profile("conditioning", fatigue: 3, impact: 2)]), "hard conditioning counts")
        XCTAssertTrue(TrainingStreak.counts([profile("mobility"), profile("primary", fatigue: 3)]))
        XCTAssertTrue(TrainingStreak.counts([profile("mobility"), nil]), "an unknown exercise counts as training")
        XCTAssertTrue(TrainingStreak.counts([]), "a Health or told workout without sets counts")
    }

    // MARK: Demanding days in a row (one count for the planner, the gate and the simulation)

    /// Completed demanding days, marked by days back (1 = yesterday).
    private func streak(_ demandingBack: Set<Int>) -> Int {
        TrainingStreak.completedInARow { demandingBack.contains($0) }
    }

    private func planDay(inARow: Int, practice: PracticeIntensity? = nil, planned: Bool = true) -> TrainingDay {
        var day = TrainingDay(date: day(2), phase: .offSeason, age: 17, experience: .intermediate,
                              demands: SportDemandsTable.demands(sport: nil, position: nil), practice: practice,
                              plannedGymDay: planned)
        day.daysTrainedInARow = inARow
        return day
    }

    private func gate(_ inARow: Int) -> PlanDecision {
        var context = PlanningContext()
        context.checkedInToday = true
        context.daysTrainedInARow = inARow
        return PlanningRules.evaluate(context).decision
    }

    /// Five completed demanding days: a sixth may be planned — by the planner and the gate alike.
    func testFiveCompletedDaysAllowASixth() {
        let count = streak([1, 2, 3, 4, 5])
        XCTAssertEqual(count, 5)
        XCTAssertFalse(TrainingStreak.restNeeded(completedInARow: count))
        let decision = SessionPlanner.decide(planDay(inARow: count))
        XCTAssertFalse(decision.reasons.contains(.manyDaysInARow))
        XCTAssertNotEqual(decision.sessionType, .mobility)
        XCTAssertNotEqual(gate(count), .noExtraTraining)
    }

    /// Six completed demanding days: no seventh is prescribed — both paths agree.
    func testSixCompletedDaysPreventASeventh() {
        let count = streak([1, 2, 3, 4, 5, 6])
        XCTAssertEqual(count, 6)
        XCTAssertTrue(TrainingStreak.restNeeded(completedInARow: count))
        let decision = SessionPlanner.decide(planDay(inARow: count))
        XCTAssertTrue(decision.reasons.contains(.manyDaysInARow))
        XCTAssertTrue([SessionType.mobility, .recovery, .rest].contains(decision.sessionType), "nothing demanding on day seven")
        XCTAssertEqual(gate(count), .noExtraTraining)
        let afterPractice = SessionPlanner.decide(planDay(inARow: count, practice: .normal))
        XCTAssertNotEqual(afterPractice.sessionType, .afterPractice, "practice on day seven gets nothing added")
    }

    /// Today never counts itself: the count is the same whatever today holds.
    func testTodayIsNeverPartOfTheCount() {
        XCTAssertEqual(TrainingStreak.completedInARow(before: day(6), calendar: calendar) { (0..<6).contains(self.weekday($0)) }, 6)
        XCTAssertEqual(TrainingStreak.completedInARow(before: day(6), calendar: calendar) { _ in true }, 14, "bounded")
    }

    /// A genuine day of rest resets the count.
    func testARecoveryDayResetsTheStreak() {
        XCTAssertEqual(streak([1, 2, 4, 5, 6, 7, 8]), 2)
        XCTAssertEqual(streak([2, 3, 4, 5, 6, 7]), 0, "yesterday off: nothing in a row")
    }

    /// The count runs across the weekend into a new week: Sunday → Monday is no reset.
    func testTheStreakCrossesSundayIntoMonday() {
        // Today Wednesday 15 Jan; demanding Thu 9 → Tue 14, so Sunday and Monday are in the middle.
        let today = day(9)
        let count = TrainingStreak.completedInARow(before: today, calendar: calendar) { date in
            (3...8).contains(self.weekday(date))
        }
        XCTAssertEqual(count, 6)
        XCTAssertTrue(TrainingStreak.restNeeded(completedInARow: count))
    }

    /// Mobility after a hard practice doesn't make the day rest: the practice still counts.
    /// (The day is demanding when any of its parts is — the practice here.)
    func testMobilityOnAPracticeDayIsStillATrainingDay() {
        let mobility = [profile("mobility"), profile("recovery")]
        XCTAssertFalse(TrainingStreak.counts(mobility), "the mobility session alone is rest")
        // Yesterday: hard practice + mobility; the days before: practice. Same rule as `TodayEngine.demandingDay`.
        let practiceBack: Set<Int> = [1, 2, 3, 4, 5, 6]
        let count = TrainingStreak.completedInARow { back in
            practiceBack.contains(back) || (back == 1 && TrainingStreak.counts(mobility))
        }
        XCTAssertEqual(count, 6, "mobility after practice doesn't turn the day into rest")
    }

    /// An outside workout (Health or told, no sets) counts; a low effort rating never undoes content.
    func testExternalWorkoutsCountAndLowEffortDoesNotUndoContent() {
        XCTAssertTrue(TrainingStreak.counts([], minutes: 40), "a Health run without sets counts")
        XCTAssertTrue(TrainingStreak.counts([profile("primary", fatigue: 3)], minutes: 20),
                      "a short heavy session is training whatever it was rated")
    }

    /// An easy flush is recovery only while it stays short.
    func testALongEasyFlushIsTraining() {
        XCTAssertFalse(TrainingStreak.counts([profile("conditioning")], minutes: 25))
        XCTAssertTrue(TrainingStreak.counts([profile("conditioning")], minutes: 50), "50 easy minutes are training")
        XCTAssertFalse(TrainingStreak.counts([profile("recovery")], minutes: 50), "long stretching stays rest")
    }

    // MARK: After practice needs a reason (owner, Phase 2.2c: "Practice is already training")

    /// An ordinary practice day with no gym day planned: nothing is added.
    func testAnOrdinaryPracticeDayGetsNothingAdded() {
        let decision = SessionPlanner.decide(planDay(inARow: 2, practice: .normal, planned: false))
        XCTAssertEqual(decision.sessionType, .rest)
        XCTAssertTrue(decision.reasons.contains(.supplementalNotNeeded))
        XCTAssertTrue(decision.reasons.contains(.practiceToday))
    }

    /// The week plan put its gym day after practice: that development session stays.
    func testAPlannedAfterPracticeSessionStays() {
        let decision = SessionPlanner.decide(planDay(inARow: 2, practice: .normal, planned: true), requested: .afterPractice)
        XCTAssertEqual(decision.sessionType, .afterPractice)
        XCTAssertFalse(decision.reasons.contains(.supplementalNotNeeded))
    }

    /// The athlete asks for after-practice work: the same engine decides, and agrees on an ordinary day.
    func testAnExplicitRequestGoesThroughTheEngine() {
        let decision = SessionPlanner.decide(planDay(inARow: 2, practice: .normal, planned: false), requested: .afterPractice)
        XCTAssertEqual(decision.sessionType, .afterPractice)
        XCTAssertTrue(decision.reasons.contains(.askedAfterPractice))
        XCTAssertFalse(decision.reasons.contains(.supplementalNotNeeded))
        XCTAssertTrue(decision.avoids(.hardConditioning), "practice already gave the conditioning")
    }

    /// An explicit request never overrides safety, recovery or the game.
    func testAnExplicitRequestIsBlockedBySafetyRecoveryAndTheGame() {
        var low = planDay(inARow: 2, practice: .normal, planned: false)
        low.readiness = .low
        XCTAssertNotEqual(SessionPlanner.decide(low, requested: .afterPractice).sessionType, .afterPractice)
        let seventh = planDay(inARow: 6, practice: .normal, planned: false)
        XCTAssertNotEqual(SessionPlanner.decide(seventh, requested: .afterPractice).sessionType, .afterPractice)
        var gameEve = planDay(inARow: 2, practice: .normal, planned: false)
        gameEve.daysToNextGame = 1
        let eve = SessionPlanner.decide(gameEve, requested: .afterPractice)
        XCTAssertEqual(eve.sessionType, .mobility, "the day before a game, preparation comes first")
        XCTAssertFalse(eve.reasons.contains(.askedAfterPractice))
    }

    /// The athlete saying "gym" is a reason too.
    func testSayingGymIsAReason() {
        var day = planDay(inARow: 2, practice: .normal, planned: false)
        day.said = [.gym]
        XCTAssertNotEqual(SessionPlanner.decide(day).sessionType, .rest)
    }

    // MARK: Placement that can say no (Phase 2.2c: "move or remove a session; never compensate")

    /// A session moved to keep the day off never lands after a hard practice.
    func testAMovedSessionSkipsAHardPracticeDay() {
        let practice: Set<Int> = [0, 1, 2, 3, 4]
        let hard: Set<Int> = [2, 3]
        let result = WeekPlacement.placed(week(sessions: 3), isPracticeDay: { practice.contains(self.weekday($0)) },
                                          preferredDays: [], gameDays: [],
                                          isHardPracticeDay: { hard.contains(self.weekday($0)) }, calendar: calendar)
        let days = result.week!.sessions.map { weekday($0.date) }
        XCTAssertEqual(days.count, 3)
        XCTAssertTrue(result.removed.isEmpty)
        XCTAssertTrue(hard.isDisjoint(with: days), "no gym after Wednesday's or Thursday's hard practice")
        XCTAssertLessThan(practice.union(days).count, 7, "the week keeps a day off")
    }

    /// A gymnast-like week (practice Mon–Fri, hard Mon, Wed, Fri): gym days go after the easier practices.
    func testGymDaysPreferTheEasierPractices() {
        let practice: Set<Int> = [0, 1, 2, 3, 4]
        let hard: Set<Int> = [0, 2, 4]
        let placed = WeekPlacement.align(week(sessions: 3), isPracticeDay: { practice.contains(self.weekday($0)) },
                                         preferredDays: [], gameDays: [],
                                         isHardPracticeDay: { hard.contains(self.weekday($0)) }, calendar: calendar)!
        let days = placed.sessions.map { weekday($0.date) }
        XCTAssertEqual(days.count, 3)
        XCTAssertTrue(hard.isDisjoint(with: days), "no gym day after a hard practice while an easier one is free")
    }

    /// Hockey-like week: practice Mon, Tue, Thu, games Wed, Fri, Sat. The Sunday session
    /// could only be a seventh day, and no practice day can take it: it is removed with
    /// its reason, and nothing is added anywhere else in its place.
    func testASessionWithNoSuitableDayIsRemovedNotMoved() {
        let practice: Set<Int> = [0, 1, 3]
        let games = [day(2), day(4), day(5)]
        let result = WeekPlacement.placed(week(sessions: 2), isPracticeDay: { practice.contains(self.weekday($0)) },
                                          preferredDays: [], gameDays: games, calendar: calendar)
        let days = result.week!.sessions.map { weekday($0.date) }
        XCTAssertEqual(days, [0], "Monday, after practice two days from the game, keeps its session")
        XCTAssertEqual(result.removed.map { weekday($0.date) }, [6])
        XCTAssertEqual(result.removed.first?.reason, WeekPlacement.noDayOffLeft)
        XCTAssertEqual(WeekPlacement.align(week(sessions: 2), isPracticeDay: { practice.contains(self.weekday($0)) },
                                           preferredDays: [], gameDays: games, calendar: calendar)?.sessions.count, 1,
                       "the app's plan and the internal report agree")
    }

    // MARK: Legs two days before a game in a congested week (A6)

    private func congestedDay(nextGame: Int?, lastGame: Int?, practice: PracticeIntensity = .normal) -> TrainingDay {
        var day = TrainingDay(date: day(0), phase: .inSeason, age: 17, experience: .intermediate,
                              demands: SportDemandsTable.demands(sport: nil, position: nil), practice: practice,
                              daysToNextGame: nextGame, daysSinceLastGame: lastGame,
                              recent: RecentLoad(days: (1...7).map { DayLoad(daysAgo: $0, practice: .normal, game: [2, 3, 5].contains($0)) }),
                              plannedGymDay: true)
        day.daysTrainedInARow = 2
        return day
    }

    /// Games every few days: two days before the next one, after a normal practice and two
    /// days after the last game, the week's leg lift happens — short.
    func testACongestedWeekGetsShortLegsTwoDaysOut() {
        let decision = SessionPlanner.decide(congestedDay(nextGame: 2, lastGame: 2), requested: .afterPractice)
        XCTAssertTrue(decision.reasons.contains(.weeklyHeavyLegs))
        XCTAssertTrue(decision.reasons.contains(.legsShortBeforeGame))
        XCTAssertTrue(decision.avoids(.highVolumeLowerBody))
    }

    /// Not the day after a game (games ≤ 3 days apart: primers only), not after a hard practice,
    /// and never the day before the game.
    func testNoShortLegsAfterYesterdaysGameAHardPracticeOrOnTheEve() {
        for day in [congestedDay(nextGame: 2, lastGame: 1), congestedDay(nextGame: 2, lastGame: 2, practice: .hard),
                    congestedDay(nextGame: 1, lastGame: 2)] {
            let decision = SessionPlanner.decide(day, requested: .afterPractice)
            XCTAssertFalse(decision.reasons.contains(.legsShortBeforeGame))
            XCTAssertFalse(decision.reasons.contains(.weeklyHeavyLegs))
        }
    }

    // MARK: Development accounting (internal; never athlete-facing)

    /// Rows as in `SportDemandsTable` (cross country 3 aerobic-base, soccer 3 repeated-sprint, golf 0 none).
    private func demands(_ sport: String) -> SportDemands {
        let all = Dictionary(uniqueKeysWithValues: Capacity.allCases.map { ($0, 0.3) })
        switch sport {
        case "cross-country":
            return SportDemands(practiceConditioning: 3, practiceConditioningType: .aerobicBase, practiceLegLoad: 3, need: .aerobicBase,
                                weeklyMinutesWithoutPractice: 0, weights: all.merging([.aerobic: 1, .strength: 0.6]) { $1 })
        case "golf":
            return SportDemands(practiceConditioning: 0, practiceConditioningType: nil, practiceLegLoad: 0, need: .aerobicBase,
                                weeklyMinutesWithoutPractice: 60, weights: all.merging([.power: 0.8, .mobility: 0.9]) { $1 })
        default:
            return SportDemands(practiceConditioning: 3, practiceConditioningType: .repeatedSprint, practiceLegLoad: 3, need: .aerobicPower,
                                weeklyMinutesWithoutPractice: 60, weights: all.merging([.strength: 0.8, .speed: 0.9, .repeatedEffort: 1]) { $1 })
        }
    }

    /// Nothing known: no guess.
    func testNoPhaseOrSportIsInsufficientInformation() {
        let facts = WeekDevelopmentFacts(phase: nil, demands: nil, practiceDays: 3)
        XCTAssertTrue(WeekDevelopment.statuses(facts).values.allSatisfy { $0 == .insufficientInformation })
    }

    /// Cross-country practice is the conditioning: never "development required" for aerobic work on top.
    func testConditioningFromPracticeIsAddressedThroughSport() {
        let facts = WeekDevelopmentFacts(phase: .inSeason, demands: demands("cross-country"), practiceDays: 5)
        XCTAssertEqual(WeekDevelopment.status(.aerobic, facts), .addressedThroughSport)
        XCTAssertEqual(WeekDevelopment.status(.repeatedEffort, facts), .addressedThroughSport)
    }

    /// Safety comes first, then a lighter week, then the season.
    func testRestrictionsAndLighterWeeksComeBeforeDevelopment() {
        let base = WeekDevelopmentFacts(phase: .offSeason, demands: demands("soccer"), practiceDays: 0)
        XCTAssertEqual(WeekDevelopment.status(.strength, base), .developmentRequired)
        var painful = base
        painful.restricted = WeekDevelopment.restricted(lowerBodyPain: true, illnessOrHead: false)
        XCTAssertEqual(WeekDevelopment.status(.strength, painful), .restrictedByRecoveryOrSafety)
        XCTAssertEqual(WeekDevelopment.status(.speed, painful), .restrictedByRecoveryOrSafety)
        var ill = base
        ill.restricted = WeekDevelopment.restricted(lowerBodyPain: false, illnessOrHead: true)
        XCTAssertNotEqual(WeekDevelopment.status(.mobility, ill), .restrictedByRecoveryOrSafety, "easy mobility is never held back")
        XCTAssertEqual(WeekDevelopment.status(.aerobic, ill), .restrictedByRecoveryOrSafety)
        var taper = base
        taper.lighterWeek = true
        XCTAssertEqual(WeekDevelopment.status(.strength, taper), .temporarilyDeprioritized)
        XCTAssertNotEqual(WeekDevelopment.status(.mobility, taper), .temporarilyDeprioritized)
    }

    /// In season, strength is kept, not built; a capacity the sport hardly needs is maintenance all year.
    func testInSeasonIsMaintenanceAndMinorQualitiesAreMaintenance() {
        let inSeason = WeekDevelopmentFacts(phase: .inSeason, demands: demands("soccer"), practiceDays: 4)
        XCTAssertEqual(WeekDevelopment.status(.strength, inSeason), .maintenanceAppropriate)
        let golf = WeekDevelopmentFacts(phase: .offSeason, demands: demands("golf"), practiceDays: 0)
        XCTAssertEqual(WeekDevelopment.status(.repeatedEffort, golf), .maintenanceAppropriate)
    }

    /// "Monday to Saturday, Sunday off" on every iPhone: a US week begins on Sunday, others on Monday or Saturday.
    func testGymDaysAreTheSameWeekdaysWhereverTheWeekBegins() {
        for first in [1, 2, 7] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            calendar.firstWeekday = first
            let week = calendar.dateInterval(of: .weekOfYear, for: Date(timeIntervalSince1970: 1_798_848_000))!
            for (count, weekdays) in [(6, [2, 3, 4, 5, 6, 7]), (4, [2, 3, 5, 6]), (3, [2, 4, 6]), (2, [2, 5]), (1, [2])] {
                let days = PlanGenerator.trainingDates(count: count, weekStart: week.start, calendar: calendar)
                XCTAssertEqual(days.map { calendar.component(.weekday, from: $0) }.sorted(), weekdays, "\(count) days, week begins on \(first)")
                XCTAssertEqual(days, days.sorted())
                XCTAssertTrue(days.allSatisfy { $0 >= week.start && $0 < week.end }, "a gym day outside its week")
            }
        }
    }

    /// The team's own lifts count toward the week's gym days: never more added, never below none.
    func testTeamLiftsTakeThePlaceOfGymDays() {
        let planned = week(sessions: 3)
        XCTAssertEqual(WeekPlacement.afterTeamLifts(0, in: planned).sessions.count, 3)
        XCTAssertEqual(WeekPlacement.afterTeamLifts(2, in: planned).sessions.map(\.title), planned.sessions.prefix(1).map(\.title))
        XCTAssertEqual(WeekPlacement.afterTeamLifts(5, in: planned).sessions.count, 0)
    }
}
