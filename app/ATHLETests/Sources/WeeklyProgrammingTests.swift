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
}
