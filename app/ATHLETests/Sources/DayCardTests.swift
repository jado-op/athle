import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// F277 (#40): one text for the day outside the app.
final class DayCardTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func at(_ day: Int, _ hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    private func snapshot(day: Int = 14) -> WidgetSnapshot {
        WidgetSnapshot(day: at(day), sportName: "Soccer", sessionTitle: nil, sessionMinutes: nil, exerciseCount: 0,
                       isGameDay: false, checkedIn: true, readiness: nil, nextGameDate: nil, sessionsThisWeek: 0, plannedThisWeek: 0)
    }

    func testNoSnapshotSaysOpenAthle() {
        let card = DayCard.make(nil, at: at(14), calendar: calendar)
        XCTAssertEqual(card.kind, .none)
        XCTAssertEqual(card.title, "Open ATHLE")
        XCTAssertEqual(card.link, DayCard.todayLink)
    }

    func testWorkoutNamesTheWorkoutFirstAndCountsDownToTheGame() {
        var s = snapshot()
        s.sessionTitle = "Legs"; s.sessionMinutes = 30; s.exerciseCount = 6
        s.nextGameDate = at(16)
        s.eventWord = "Match"
        let card = DayCard.make(s, at: at(14), calendar: calendar)
        XCTAssertEqual(card.kind, .workout)
        XCTAssertEqual(card.title, "Legs · 30 min")
        XCTAssertEqual(card.line, "Match in 2 days")
        XCTAssertEqual(card.link, DayCard.workoutLink)
        s.checkedIn = false
        XCTAssertEqual(DayCard.make(s, at: at(14), calendar: calendar).link, DayCard.checkInLink)
    }

    func testPracticeAloneIsTodaysTrainingNotARestDay() {
        var s = snapshot()
        s.practiceTitle = "Practice"
        let card = DayCard.make(s, at: at(14), calendar: calendar)
        XCTAssertEqual(card.kind, .practice)
        XCTAssertTrue(card.title.hasPrefix("Practice"))
        XCTAssertEqual(card.line, "That's today's training.")
        XCTAssertNotEqual(card.title, "Rest day")
    }

    func testDoneDayIsNotReadOutAgain() {
        var s = snapshot()
        s.sessionTitle = "Legs"; s.sessionMinutes = 45; s.doneToday = true
        s.tomorrowTitle = "Practice"
        let card = DayCard.make(s, at: at(14), calendar: calendar)
        XCTAssertEqual(card.kind, .done)
        XCTAssertEqual(card.title, "Done for today")
        XCTAssertEqual(card.line, "Tomorrow: Practice")
        XCTAssertTrue(card.spoken.hasPrefix("Done for today"))
    }

    func testGameDayUsesTheSportsWord() {
        var s = snapshot()
        s.isGameDay = true; s.eventWord = "Race"
        XCTAssertEqual(DayCard.make(s, at: at(14), calendar: calendar).title, "Race day")
    }

    func testSickOrAwayDayShowsOnlyRestDay() {
        var s = snapshot()
        s.todayIsOff = true; s.practiceTitle = "Practice"
        let card = DayCard.make(s, at: at(14), calendar: calendar)
        XCTAssertEqual(card.title, "Rest day")
        XCTAssertNil(card.line)
    }

    func testAfterMidnightTomorrowsCardLeads() {
        var s = snapshot(day: 14)
        s.tomorrowDay = at(15, 0); s.tomorrowTitle = "Legs"; s.tomorrowMinutes = 30
        let card = DayCard.make(s, at: at(15, 1), calendar: calendar)
        XCTAssertEqual(card.title, "Legs · 30 min")
        // Two days on there is no card.
        XCTAssertEqual(DayCard.make(s, at: at(16, 1), calendar: calendar).kind, .none)
    }

    func testMondayFirstCalendar() {
        XCTAssertEqual(Calendar.mondayFirst.firstWeekday, 2)
    }

    /// The widget's week is the app's "This week": it begins where the phone's week begins, and every dot keeps its own letter.
    func testTheWidgetsWeekBeginsWhereThePhonesWeekBegins() {
        let marks = ["a", "b", "c", "d", "e", "f", "g"]
        for (first, weekdays) in [(nil, [2, 3, 4, 5, 6, 7, 1]), (2, [2, 3, 4, 5, 6, 7, 1]), (1, [1, 2, 3, 4, 5, 6, 7]), (7, [7, 1, 2, 3, 4, 5, 6])] as [(Int?, [Int])] {
            var s = snapshot(day: 14)
            (s.weekMarks, s.weekFirst) = (marks, first)
            let shown = s.marks(at: at(14), calendar: calendar)
            XCTAssertEqual(shown.map(\.weekday), weekdays)
            XCTAssertEqual(shown.map(\.mark), marks)
            // Shown for as long as its week lasts, never into the next one.
            var week = calendar
            week.firstWeekday = first ?? 2
            for day in 14...21 {
                XCTAssertEqual(s.marks(at: at(day), calendar: calendar).isEmpty, !week.isDate(at(day), equalTo: at(14), toGranularity: .weekOfYear), "day \(day)")
            }
        }
        XCTAssertTrue(snapshot().marks(at: at(14), calendar: calendar).isEmpty)
    }

    func testAnOlderSnapshotWithoutTheNewFieldsStillDecodes() throws {
        let json = """
        {"day": 0, "sportName": "Soccer", "exerciseCount": 0, "isGameDay": false, "checkedIn": false,
         "sessionsThisWeek": 0, "plannedThisWeek": 0}
        """
        let decoded = try JSONDecoder().decode(WidgetSnapshot.self, from: Data(json.utf8))
        XCTAssertNil(decoded.language)
        XCTAssertNil(decoded.practiceTitle)
    }

    func testASickOrPausedGameDaySaysOnlyRestDay() {
        var s = snapshot()
        s.isGameDay = true
        s.todayIsOff = true
        let card = DayCard.make(s, at: at(14), calendar: calendar)
        XCTAssertEqual(card.kind, .rest)
        XCTAssertNil(card.line)
    }

    func testDayOffAndOpenPracticeFromThePlanOfRecord() {
        func item(_ kind: TrainingCalendar.Item.Kind, _ state: TrainingCalendar.Item.State = .planned) -> TrainingCalendar.Item {
            TrainingCalendar.Item(kind: kind, state: state, title: kind.rawValue, detail: nil)
        }
        XCTAssertNotNil(PlannedDay(date: at(14), items: [item(.practice)]).openPractice)
        XCTAssertNil(PlannedDay(date: at(14), items: [item(.practice, .done)]).openPractice, "already logged")
        let off = PlannedDay(date: at(14), items: [item(.practice), item(.off)])
        XCTAssertTrue(off.isDayOff)
        XCTAssertNil(off.openPractice, "a day off is never called a practice day")
        XCTAssertFalse(PlannedDay(date: at(14), items: [item(.game), item(.off)]).isDayOff, "a game leads the day")
    }
}

/// N060: one duration style.
final class TimeTextTests: XCTestCase {
    func testDurationsNeverReadNineHZeroM() {
        XCTAssertEqual(TimeText.duration(minutes: 540), "9 h")
        XCTAssertEqual(TimeText.duration(minutes: 510), "8 h 30 min")
        XCTAssertEqual(TimeText.duration(minutes: 45), "45 min")
        XCTAssertEqual(TimeText.duration(hours: 7.5), "7 h 30 min")
    }
}
