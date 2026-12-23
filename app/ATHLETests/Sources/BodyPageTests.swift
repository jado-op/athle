import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The body page's words (#40, canon 3.4): safety first, one line, nothing empty, words before numbers.
final class BodyPageTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let now = Date(timeIntervalSince1970: 1_800_014_400)
    private func day(_ back: Int) -> Date { calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: now))! }

    private func facts(_ reasons: [PlanReason]? = nil) -> DayFacts {
        var f = DayFacts(minute: 600)
        if let reasons { f.workout = .init(title: "Legs", minutes: 40, reasons: reasons) }
        return f
    }
    private func lines(_ f: DayFacts, came: Bool = false, flat: Bool = false, normal: Bool = true) -> [BodyPage.TopLine] {
        BodyPage.topLines(f, painCameBack: came, flat: flat, feelsNormal: normal)
    }

    func testSafetyLeadsAndPainNeverHidesPain() {
        var f = facts([.twinShortSleep])
        f.pain = .init(today: [.chest, .knee], level: .lot)
        XCTAssertEqual(lines(f).map(\.kind), [.chest])
        f.pain = .init(today: [.knee], level: .lot)
        XCTAssertEqual(lines(f).map(\.kind), [.strongPain])
        f.pain = .init(today: [.knee], level: .little, easing: [.shoulder: 5])
        XCTAssertEqual(lines(f, flat: true).map(\.text), ["Today's workout leaves out what hurts.", "Shoulder: day 5 of 10 back. One set fewer."])
        f.workout = nil
        XCTAssertEqual(lines(f).first?.text, "Still hurts: Knee. If it doesn't go away, get it checked.")
        f.pain = .init()
        f.status = .paused
        XCTAssertEqual(lines(f).map(\.opens), [.headInjury])
        f.status = .sick
        XCTAssertEqual(lines(f).map(\.kind), [.sick])
    }

    func testOnlyHomesOwnReasonAboutTheBodyIsRepeated() {
        XCTAssertEqual(lines(facts([.twinShortSleep])).first?.text, "Easier today, you slept less than usual.")
        XCTAssertEqual(lines(facts([.gameTomorrow])), [], "Home's first reason is a game: no second opinion here")
        XCTAssertEqual(lines(facts([.twinShortSleep]), came: true), [], "the card says it whole")
        XCTAssertEqual(lines(facts([.twinShortSleep]), flat: true).first?.kind, .flat)
    }

    func testLowButNormalNeedsAFullCheckIn() {
        var f = facts([])
        f.recovery = .low
        XCTAssertEqual(lines(f), [])
        f.checkedIn = true
        XCTAssertEqual(lines(f).first?.kind, .lowButNormal)
        XCTAssertEqual(lines(f, normal: false), [])
    }

    func testMusclesSpeakInWords() {
        let some = BodyScores.muscles(GymHistory(daysSince: [.lower: 2, .core: 2, .upper: 5]))
        XCTAssertEqual(BodyPage.muscleLines(some), ["Legs tired"])
        XCTAssertEqual(BodyPage.muscleNumbers(some), "Legs 3 · Core 1 · Upper body 1")
        XCTAssertEqual(BodyPage.muscleLines([]), ["After your first workout"])
        XCTAssertEqual(BodyPage.muscleLines(BodyScores.muscles(GymHistory())), ["Nothing logged lately"])
        XCTAssertEqual(BodyPage.muscleLines(BodyScores.muscles(GymHistory(daysSince: [.lower: 6, .core: 2, .upper: 5]))), ["All ready"])
        XCTAssertEqual(BodyPage.muscleLines(BodyScores.muscles(GymHistory(daysSince: [.lower: 6]))), ["Legs ready"])
        let full = BodyScores.muscles(GymHistory(daysSince: [.upper: 5]), full: [.upper])[2]
        XCTAssertEqual(BodyPage.muscleNote(full, now: now, calendar: calendar), "Enough this week")
    }

    func testTheWaitForRecoveryCountsWhatTheEngineCounts() {
        typealias Wait = BodyPage.RecoveryWait
        XCTAssertEqual(Wait(checkedIn: false, earlier: 0, todayFull: false, watchNights: nil).short, "After a week of full check-ins")
        XCTAssertEqual(Wait(checkedIn: true, earlier: 2, todayFull: true, watchNights: nil).short, "3 of 7 full check-ins")
        XCTAssertEqual(Wait(checkedIn: true, earlier: 2, todayFull: false, watchNights: nil).short, "2 of 7 full check-ins")
        XCTAssertTrue(Wait(checkedIn: true, earlier: 6, todayFull: true, watchNights: nil).lines.contains("7 of 7 full check-ins. You see it tomorrow morning."))
        XCTAssertEqual(Wait(checkedIn: false, earlier: 7, todayFull: false, watchNights: nil).short, "Check in")
        XCTAssertEqual(Wait(checkedIn: true, earlier: 0, todayFull: false, watchNights: 5).short, "Watch: 5 of 14 nights")
    }

    func testTheFirstDaysButton() {
        var f = facts([])
        f.isFirstDay = true
        XCTAssertEqual(BodyPage.nextStep(f, finishedWorkouts: 0, readingsMissing: true, questionsOpen: true), .firstWorkout)
        XCTAssertEqual(BodyPage.nextStep(f, finishedWorkouts: 1, readingsMissing: true, questionsOpen: true), .questions)
        f.isFirstDay = false
        XCTAssertEqual(BodyPage.nextStep(f, finishedWorkouts: 1, readingsMissing: true, questionsOpen: true), .checkIn)
        XCTAssertNil(BodyPage.nextStep(f, finishedWorkouts: 1, readingsMissing: false, questionsOpen: true))
        f.status = .paused
        XCTAssertNil(BodyPage.nextStep(f, finishedWorkouts: 0, readingsMissing: true, questionsOpen: true))
    }

    func testRecoverySaysTheAthletesAnswerFirst() {
        var input = BodyScores.RecoveryInput()
        input.hrvRecent = 60; input.hrvUsual = 60; input.checkInZ = 0
        XCTAssertEqual(BodyPage.recoverySentence(BodyScores.recovery(input)!), "Everything is about as usual.")
        input.hrvRecent = 50
        XCTAssertEqual(BodyPage.recoverySentence(BodyScores.recovery(input)!), "Your HRV is lower than usual.")
        input.checkInZ = -0.8
        XCTAssertEqual(BodyPage.recoverySentence(BodyScores.recovery(input)!), "You feel lower than usual. Other readings are off too.")
        var breath = BodyScores.RecoveryInput()
        breath.checkInZ = 0; breath.breathingRaised = true
        XCTAssertEqual(BodyPage.recoverySentence(BodyScores.recovery(breath)!), "You breathed faster than usual last night.")
    }

    func testOldNightsAreNeverThisWeek() {
        let old = (21..<28).map { TwinPoint(date: day($0), value: 8) }
        XCTAssertTrue(BodyPage.lastWeek(old, now: now, calendar: calendar).isEmpty)
        XCTAssertFalse(BodyPage.isFresh(old, now: now, calendar: calendar))
        XCTAssertEqual(BodyPage.lastWeek([0, 6, 7].map { TwinPoint(date: day($0), value: 8) }, now: now, calendar: calendar).count, 2)
        XCTAssertTrue(BodyPage.isFresh([TwinPoint(date: day(1), value: 60)], now: now, calendar: calendar))
    }

    func testTheWeekIsNeverAPercent() {
        let weeks = [180.0, 170, 200, 250].enumerated().map { TwinPoint(date: day((3 - $0.offset) * 7), value: $0.element) }
        XCTAssertEqual(BodyPage.weekLine(weeks), "This week 4 h 10 min. A usual week for you is about 3 h.")
        XCTAssertNil(BodyPage.weekLine(Array(weeks.suffix(3))))
    }

    private func record(_ id: String, _ name: String, _ values: [Double], unit: String = "kg", higher: Bool = true) -> PerformanceRecord {
        PerformanceRecord(id: id, name: name, unit: unit, higherIsBetter: higher,
                          history: values.enumerated().map { TwinPoint(date: day((values.count - 1 - $0.offset) * 21), value: $0.element) }, source: .custom(id))
    }

    func testOneLiftOneNumber() {
        var input = ChangesInput(now: now)
        input.performances = [record("lift.goblet", "Goblet squat", [22.05, 35.27], unit: "lb"), record("test.sprint", "10 m sprint", [2.05, 2.01], unit: "s", higher: false),
                              record("custom.x", "Beep test", [8, 10], unit: "")]
        let all = TwinChanges.build(input, calendar: calendar)
        let lift = WhatChanged.lift(all)
        XCTAssertEqual(lift?.change, "+13 lb")
        XCTAssertEqual(lift?.line, "best 35 lb, was 22 lb")
        XCTAssertNotEqual(WhatChanged.headline(all, shownLift: lift?.id)?.id, lift?.id)
        XCTAssertEqual(all.first { $0.id == "perf.test.sprint" }?.short, "best 2.01 s", "a time never carries a plus or a minus")
        XCTAssertEqual(all.first { $0.id == "perf.custom.x" }?.fromTo, "8 → 10", "no unit is a number, not yes")
        XCTAssertEqual(all.map { WhatChanged.part(of: $0) }, [.strength, .strength, .strength])
    }

    func testRunningDistanceStartsWithTheFirstRun() {
        func run(_ back: Int, _ km: Double?, _ activity: String = "Run") -> KnowledgeInput.Cardio { .init(date: day(back), activity: activity, minutes: 30, km: km) }
        let weeks = WhatChanged.weeklyRunning([run(0, 5), run(15, 4), run(15, 3), run(8, 20, "Ride"), run(20, nil)], now: now, calendar: calendar)
        XCTAssertEqual(weeks.first?.value, 7)
        XCTAssertEqual(weeks.last?.value, 5)
        XCTAssertTrue(WhatChanged.weeklyRunning([], now: now, calendar: calendar).isEmpty)
    }
}
