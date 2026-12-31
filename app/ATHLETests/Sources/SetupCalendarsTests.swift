import SwiftData
import XCTest

/// The calendar picked in the setup, from the first look to the plan and out again. Invented events only.
@MainActor
final class SetupCalendarsTests: XCTestCase {
    private var feeds: [CalendarFeed] = []
    private var imported = ImportedSchedule()
    private var hidden: Set<String> = []

    override func setUp() async throws {
        (feeds, imported, hidden) = (ScheduleStore.feeds, ScheduleStore.imported, ScheduleStore.hiddenGameIDs)
        (ScheduleStore.feeds, ScheduleStore.imported, ScheduleStore.hiddenGameIDs) = ([], ImportedSchedule(), [])
        SetupCalendars.clear()
    }

    override func tearDown() async throws {
        (ScheduleStore.feeds, ScheduleStore.imported, ScheduleStore.hiddenGameIDs) = (feeds, imported, hidden)
        SetupCalendars.clear()
    }

    private func day(_ offset: Int) -> Date { Calendar.current.date(byAdding: .day, value: offset, to: Calendar.current.startOfDay(for: .now))! }

    private func event(_ id: String, _ kind: ScheduleEvent.Kind, _ offset: Int) -> ScheduleEvent {
        ScheduleEvent(id: id, title: kind == .game ? "Game vs. Tigers" : "Practice", start: day(offset).addingTimeInterval(17 * 3600), kind: kind)
    }

    private func feed(_ id: String, _ name: String) -> CalendarFeed { CalendarFeed(id: id, url: "phone:\(id)", name: name, role: .team) }

    private func athlete() throws -> (Athlete, ModelContext) {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "setup-calendar", birthDate: Calendar.current.date(byAdding: .year, value: -16, to: .now)!)
        context.insert(athlete)
        let season = SeasonDefaults.dates(for: allSportsBySlug["soccer"]!, now: .now)
        context.insert(AthleteSport(sportSlug: "soccer", seasonStart: season.start, seasonEnd: season.end, isPrimary: true, athlete: athlete))
        try context.save()
        return (athlete, context)
    }

    func testACalendarTakenOutAfterThePlanIsDisconnectedAlsoWithoutAPracticeAnswer() throws {
        let (athlete, context) = try athlete()
        let ours = feed("a", "Team"), events = [event("a-1", .practice, 1), event("a-2", .game, 3)]
        SetupCalendars.pick(ours, events, athleteID: athlete.id)
        var week = LivingWeek()
        week.link(SetupCalendars.reading(ours, events))
        XCTAssertTrue(ScheduleStore.feeds.isEmpty, "nothing is connected before the plan is built")
        SetupCalendars.connect(week, athlete: athlete, context: context)
        XCTAssertEqual(ScheduleStore.feeds.map(\.id), ["a"])
        XCTAssertEqual(athlete.competitions.count, 1)
        week.unlink()
        XCTAssertFalse(week.practiceAnswered)
        SetupCalendars.connect(week, athlete: athlete, context: context)
        try context.save()
        XCTAssertTrue(ScheduleStore.feeds.isEmpty)
        XCTAssertTrue(athlete.competitions.isEmpty)
    }

    func testSigningInHalfWayKeepsTheCalendarPicked() {
        let ours = feed("a", "Team"), events = [event("a-1", .practice, 1)]
        SetupCalendars.pick(ours, events, athleteID: "before")
        SetupCalendars.move(from: "before", to: "account")
        XCTAssertEqual(SetupCalendars.all(athleteID: "account").map(\.feed.id), ["a"])
        XCTAssertTrue(SetupCalendars.all(athleteID: "before").isEmpty)
        SetupCalendars.move(from: "nobody", to: "someone")
        XCTAssertEqual(SetupCalendars.all(athleteID: "account").count, 1, "somebody else's calendars are never taken over")
    }

    func testAnAccountWithCalendarsShowsThemAllInItsWeek() {
        ScheduleStore.feeds = [feed("a", "Team"), feed("b", "Club")]
        ScheduleStore.imported = ImportedSchedule(byFeed: ["a": [event("a-1", .practice, 1)], "b": [event("b-1", .game, 2)]])
        let week = SetupCalendars.renewed(LivingWeek(), athleteID: "account")
        XCTAssertEqual(week.linked?.name, "Team, Club")
        XCTAssertEqual(week.practice(on: day(1)), .once)
        XCTAssertTrue(week.hasGame(on: day(2)))
    }

    func testTheWeekIsReadAgainFromTheCalendarAsItIsNow() {
        let ours = feed("a", "Team")
        SetupCalendars.pick(ours, [event("a-1", .practice, 1), event("a-2", .game, 3)], athleteID: "x")
        var old = LivingWeek()
        old.link(SetupCalendars.reading(ours, [event("a-1", .practice, 1), event("a-2", .game, 3)]))
        SetupCalendars.pick(ours, [event("a-1", .practice, 1)], athleteID: "x")
        XCTAssertFalse(SetupCalendars.renewed(old, athleteID: "x").hasGame(on: day(3)), "Undo doesn't bring back a cancelled game")
        var out = old
        out.unlink()
        XCTAssertNil(SetupCalendars.renewed(out, athleteID: "x").linked, "one the athlete took out isn't put back")
    }

    /// The athlete's own match, the same one in the calendar, and the calendar taken out again: one match at every step.
    func testTheAthletesOwnGameIsInThePlanAgainWithoutTheCalendar() throws {
        let (athlete, context) = try athlete()
        let ours = feed("a", "Team"), events = [event("a-1", .practice, 1), event("a-2", .game, 3)]
        var week = LivingWeek(), written: [String: String] = [:]
        func save() throws {
            written = SetupCalendars.saveGames(week, written: written, sport: "soccer", kind: .game, athlete: athlete, context: context)
            try context.save()
        }
        week.setGame(true, on: day(3))
        try save()
        XCTAssertEqual(athlete.competitions.count, 1)
        SetupCalendars.pick(ours, events, athleteID: athlete.id)
        week.link(SetupCalendars.reading(ours, events))
        try save()
        XCTAssertEqual(athlete.competitions.map { CalendarSync.isFromCalendar($0.id) }, [true])
        week.unlink()
        try save()
        XCTAssertEqual(athlete.competitions.map { CalendarSync.isFromCalendar($0.id) }, [false], "in the week, so in the plan")
        XCTAssertEqual(athlete.competitions.map { DayKey.of($0.date) }, [DayKey.of(day(3))])
        try save()
        XCTAssertEqual(athlete.competitions.count, 1)
    }

    func testAGameTakenOutOfOneOfTwoCalendarsIsOutOfTheWeek() {
        ScheduleStore.feeds = [feed("a", "Team"), feed("b", "Club")]
        let first = event("a-1", .game, 2)
        ScheduleStore.imported = ImportedSchedule(byFeed: ["a": [first], "b": [event("b-1", .game, 2)]])
        ScheduleStore.hiddenGameIDs = [CalendarSync.competitionID(for: first)]
        XCTAssertFalse(SetupCalendars.renewed(LivingWeek(), athleteID: "account").hasGame(on: day(2)))
    }
}
