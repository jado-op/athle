import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The first days and workouts, the level under 14, an easy run beside the day's strength (owner decisions 5 and 11, #40).
final class StarterRulesTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()
    private static let gym: Set<String> = ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "cones", "kettlebell",
                                           "weight-plate", "trap-bar", "cable-machine", "lat-pulldown", "foam-roller", "jump-rope", "space-run",
                                           "space-jump", "space-throw"]
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func day(age: Int = 16, _ experience: TrainingExperience = .intermediate, phase: SeasonPhase = .offSeason, finished: Int?,
                     practice: PracticeIntensity? = nil, length: GymLength? = .full, gymDay: Bool = true) -> TrainingDay {
        var day = TrainingDay(date: date(2026, 9, 21), phase: phase, age: age, experience: experience,
                              demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug["soccer"], position: nil),
                              practice: practice, plannedGymDay: gymDay)
        day.finishedWorkouts = finished
        day.hasTrainedBefore = (finished ?? 1) > 0
        day.gymComeback = finished == 0
        if let length { day.gym = GymRequest(focus: .full, length: length, anchorSeed: "a|1") }
        return day
    }

    private func build(_ day: TrainingDay, requested: SessionType? = nil, equipment: Set<String> = StarterRulesTests.gym) -> (SessionDecision, GeneratedSession) {
        let decision = SessionPlanner.decide(day, requested: requested)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: equipment, seed: "t")
        return (decision, SessionBuilder.build(decision, day: day, kit: kit))
    }

    // MARK: The level

    func testUnder14EveryAnswerIsTheStartingLevel() {
        let born = date(2013, 6, 1)
        for answer in [TrainingExperience.beginner, .intermediate, .experienced] {
            XCTAssertEqual(TrainingExperience.level(answer: answer, birthDate: born, today: date(2026, 9, 21), hasTrained: true, calendar: calendar), .beginner)
            XCTAssertEqual(day(age: 13, answer, finished: 20).experience, .beginner, "whoever builds the day")
        }
        // Turned 14: the old answer counts only once it is given again.
        let today = date(2027, 6, 2)
        XCTAssertEqual(TrainingExperience.level(answer: .experienced, answeredOn: date(2026, 9, 1), birthDate: born, today: today, hasTrained: true, calendar: calendar), .beginner)
        XCTAssertEqual(TrainingExperience.level(answer: .experienced, answeredOn: today, birthDate: born, today: today, hasTrained: true, calendar: calendar), .experienced)
    }

    func testNotSureStartsLightAndAnAthleteFromBeforeKeepsTheirPlan() {
        let born = date(2009, 1, 1), today = date(2026, 9, 21)
        XCTAssertEqual(TrainingExperience.level(answer: nil, unsure: true, birthDate: born, today: today, hasTrained: true, calendar: calendar), .beginner)
        XCTAssertEqual(TrainingExperience.level(answer: nil, birthDate: born, today: today, hasTrained: false, calendar: calendar), .beginner)
        XCTAssertEqual(TrainingExperience.level(answer: nil, birthDate: born, today: today, hasTrained: true, calendar: calendar), .intermediate)
    }

    func testWhenTheQuestionIsAsked() {
        let born = date(2009, 1, 1), today = date(2026, 9, 21)
        func due(_ answer: TrainingExperience?, since: Date? = nil, workouts: Int, pain: Bool = false, kept: Date? = nil) -> ExperienceQuestion? {
            ExperienceQuestion.due(answer: answer, unsure: false, answeredOn: since, trainingSince: since, birthDate: born, today: today,
                                   strengthWorkouts: workouts, later: false, keptOn: kept, openPain: pain, sick: false, calendar: calendar)
        }
        XCTAssertNil(due(nil, workouts: 0), "never before the first finished workout")
        XCTAssertEqual(due(nil, workouts: 1), .ask)
        XCTAssertNil(due(nil, workouts: 1, pain: true))
        XCTAssertNil(due(.beginner, since: date(2026, 3, 1), workouts: 29), "26 weeks and 30 workouts, both")
        XCTAssertEqual(due(.beginner, since: date(2026, 3, 1), workouts: 30), .readyForMoreFromNew)
        XCTAssertNil(due(.beginner, since: date(2026, 5, 1), workouts: 60))
        XCTAssertNil(due(.beginner, since: date(2026, 3, 1), workouts: 30, kept: date(2026, 9, 1)), "quiet for twelve weeks")
    }

    // MARK: The first workouts

    func testTheFirstTwoWorkoutsTakeHalfAnHourWhateverWasPicked() {
        for experience in TrainingExperience.allCases {
            for finished in 0..<2 {
                let (decision, session) = build(day(experience, finished: finished), requested: .gymDevelopment)
                XCTAssertLessThanOrEqual(decision.durationTarget, 30, "\(experience) \(finished)")
                XCTAssertLessThanOrEqual(session.estimatedMinutes, 30, "\(experience) \(finished)")
                XCTAssertTrue(decision.starts(.firstWorkouts))
            }
        }
        XCTAssertGreaterThan(SessionPlanner.decide(day(.experienced, finished: 2), requested: .gymDevelopment).durationTarget, 30, "the third is a normal one")
        XCTAssertGreaterThan(SessionPlanner.decide(day(.experienced, finished: nil), requested: .gymDevelopment).durationTarget, 30, "unknown: no rule")
    }

    func testANewLiftersFirstThreeStaySmall() {
        for finished in 0..<3 {
            let session = build(day(.beginner, finished: finished), requested: .gymDevelopment).1
            XCTAssertLessThanOrEqual(SessionPart.exercises(session.items), 5)
            for item in session.items where item.block?.part == .workout { XCTAssertLessThanOrEqual(item.dose.sets, 2, item.itemSlug) }
            XCTAssertFalse(session.items.contains { $0.block == .power || $0.block == .conditioning })
        }
    }

    func testRightHereNeedsNothingAndTakesAQuarterOfAnHour() {
        var first = day(.beginner, finished: 0, length: .quick)
        first.rightHere = true
        let (decision, session) = build(first)
        XCTAssertEqual(decision.sessionType, .travel)
        XCTAssertEqual(session.title, "Full body")
        XCTAssertLessThanOrEqual(session.estimatedMinutes, 15)
        XCTAssertGreaterThanOrEqual(session.items.count, 5, "\(session.items.map(\.itemSlug))")
        for item in session.items {
            guard let info = Self.catalogue.item(item.itemSlug) else { return XCTFail(item.itemSlug) }
            XCTAssertTrue(PlanGenerator.hasEquipment(info, available: ["none"]), "\(item.itemSlug) needs \(info.equipment)")
            XCTAssertLessThan(info.planProfile.impact, 2, item.itemSlug)
        }
        // A sore knee: nothing that bends it under load.
        first.painAreas = [.knee]
        for item in build(first).1.items {
            XCTAssertFalse(Self.catalogue.item(item.itemSlug).map { PainFilter.loads($0, areas: [.knee]) } ?? true, item.itemSlug)
        }
        // Whoever asks for the gym gets the gym.
        first.painAreas = []
        XCTAssertEqual(SessionPlanner.decide(first, requested: .gymDevelopment).sessionType, .gymDevelopment)
    }

    func testWhoStartsRightHere() {
        XCTAssertTrue(StarterRules.startsRightHere(finishedWorkouts: 0, experience: .beginner, daysSinceJoining: 0, daysToNextGame: nil))
        XCTAssertFalse(StarterRules.startsRightHere(finishedWorkouts: 0, experience: .experienced, daysSinceJoining: 0, daysToNextGame: nil))
        XCTAssertFalse(StarterRules.startsRightHere(finishedWorkouts: 1, experience: .beginner, daysSinceJoining: 0, daysToNextGame: nil))
        XCTAssertFalse(StarterRules.startsRightHere(finishedWorkouts: 0, experience: .beginner, daysSinceJoining: 20, daysToNextGame: nil))
        XCTAssertFalse(StarterRules.startsRightHere(finishedWorkouts: 0, experience: .beginner, daysSinceJoining: 0, daysToNextGame: 1), "legs stay fresh")
    }

    func testAnUnknownSeasonMeansTwoShortDays() {
        XCTAssertEqual(StarterRules.gymDays(own: nil, seasonUnknown: true, planned: 6), 2)
        XCTAssertEqual(StarterRules.gymDays(own: 4, seasonUnknown: true, planned: 6), 4, "the athlete's own number wins")
        XCTAssertEqual(StarterRules.gymDays(own: nil, seasonUnknown: false, planned: 6), 6)
        var unknown = day(.experienced, finished: 10)
        unknown.seasonUnknown = true
        XCTAssertLessThanOrEqual(SessionPlanner.decide(unknown, requested: .gymDevelopment).durationTarget, 30)
        unknown.gymLengthChosen = true
        XCTAssertGreaterThan(SessionPlanner.decide(unknown, requested: .gymDevelopment).durationTarget, 30, "their own length counts")
        unknown.finishedWorkouts = 0
        XCTAssertLessThanOrEqual(SessionPlanner.decide(unknown, requested: .gymDevelopment).durationTarget, 30, "never over the first two")
    }

    // "20 min" in Change today: the time the athlete said is the time it takes, at every level.
    func testTwentyMinutesTakeTwentyMinutes() {
        for (age, experience) in [(13, TrainingExperience.beginner), (15, .intermediate), (17, .experienced), (21, .experienced)] {
            for focus in [GymFocus.upper, .lower, .full, .core] {
                var short = day(age: age, experience, finished: nil, length: .quick)
                short.gym?.focus = focus
                short.context.minutes = 20
                let session = build(short, requested: .gymDevelopment).1
                XCTAssertLessThanOrEqual(session.estimatedMinutes, 20, "\(age) \(focus): \(session.items.map(\.itemSlug))")
                if focus != .core { XCTAssertTrue(session.items.contains { $0.block == .primaryStrength }, "\(age) \(focus)") }
            }
        }
    }

    // MARK: The week of joining (F311)

    func testTheFirstWeekStartsOnTheDayOfJoining() {
        let monday = date(2026, 9, 21, hour: 0)
        let sessions = (0..<3).map { GeneratedSession(date: calendar.date(byAdding: .day, value: $0 * 2, to: monday)!, title: "\($0)", focusQualities: [], estimatedMinutes: 30, items: []) }
        let week = GeneratedWeek(phase: .offSeason, weekStart: monday, sessions: sessions)
        func days(joined: Date, practice: Set<Int> = [], games: [Date] = [], isNew: Bool = true) -> [Int] {
            WeekPlacement.joinWeek(week, joined: joined, isNew: isNew, isPracticeDay: { practice.contains(self.calendar.component(.weekday, from: $0)) },
                                   gameDays: games, calendar: calendar).sessions.map { calendar.component(.day, from: $0.date) }
        }
        XCTAssertEqual(days(joined: date(2026, 9, 23)), [23, 25, 27], "Wednesday, never a day before")
        XCTAssertEqual(days(joined: date(2026, 9, 23, hour: 22)), [24, 26], "late in the evening: from the next day")
        XCTAssertEqual(days(joined: date(2026, 9, 25), games: [date(2026, 9, 26)]), [], "a game tomorrow, and the day after it")
        XCTAssertEqual(days(joined: date(2026, 9, 25), practice: [6, 7, 1]), [], "new: never after practice")
        XCTAssertEqual(days(joined: date(2026, 9, 25), practice: [6, 7, 1], isNew: false), [25, 27])
    }

    // MARK: Is today's training done? (B220, decision 11)

    func testWhatEndsTheDay() {
        func done(_ kind: DayDone.Finished.Kind, _ minutes: Int = 30, _ effort: Int? = nil, light: Bool = false, planned: Bool = true) -> Bool {
            DayDone.isDone([.init(kind: kind, minutes: minutes, effort: effort)], lightWasThePlan: light, strengthPlanned: planned)
        }
        XCTAssertFalse(DayDone.isDone([], lightWasThePlan: true, strengthPlanned: true))
        XCTAssertTrue(done(.workout))
        XCTAssertFalse(done(.mobility))
        XCTAssertTrue(done(.mobility, light: true), "something light was the plan")
        XCTAssertTrue(done(.cardio, 40, 7), "a hard run")
        XCTAssertTrue(done(.cardio, 80, 3), "a long one")
        XCTAssertTrue(done(.cardio, 40, nil), "effort unknown: the careful way round")
        XCTAssertTrue(done(.cardio, 40, 3, planned: false), "no strength planned: the run is the day's training")
        XCTAssertEqual(done(.cardio, 40, 3), !DayDone.easyCardioKeepsWorkout)
    }

    // MARK: How hard (F105, F301)

    func testOneEffortForTheCardAndTheWhy() {
        let (_, session) = build(day(.experienced, finished: nil), requested: .gymDevelopment)
        let lift = session.items.first { $0.block == .primaryStrength }
        XCTAssertEqual(lift?.effort, session.explanation?.howHard)
        XCTAssertEqual(StrengthEffort.of(day: day(age: 17, .experienced, finished: nil), stage: .performance, primary: true, easier: false), .two)
        XCTAssertEqual(StrengthEffort.of(day: day(age: 18, .experienced, finished: nil), stage: .performance, primary: true, easier: false), .oneOrTwo)
        XCTAssertEqual(StrengthEffort.of(day: day(age: 18, .experienced, finished: nil), stage: .performance, primary: true, easier: true), .threeOrFour)
    }

    func testNobodyIsBackWhoWasNeverHere() {
        let first = build(day(.beginner, finished: 0), requested: .gymDevelopment).1
        let text = (first.items.compactMap(\.effort) + (first.explanation?.parts.map(\.answer) ?? [])).joined(separator: " ")
        XCTAssertFalse(text.contains("break"), text)
        var back = day(.intermediate, finished: 12)
        back.gymComeback = true
        XCTAssertTrue(build(back, requested: .gymDevelopment).1.items.contains { $0.effort?.contains("after your break") ?? false })
    }

    // MARK: The coach switch

    func testWhichBarsAreOverTheBody() {
        func over(_ slug: String) -> Bool? { Self.catalogue.item(slug).map(StarterRules.isBarOverBody) }
        XCTAssertEqual(over("bench-press"), true)
        XCTAssertEqual(over("barbell-back-squat"), true)
        XCTAssertEqual(over("landmine-press"), false)
        XCTAssertEqual(over("trap-bar-deadlift"), false)
        XCTAssertEqual(over("dumbbell-bench-press"), false)
        XCTAssertFalse(StarterRules.noBarOverBodyAlone, "only after a strength coach has read it (coach-review.md)")
    }
}
