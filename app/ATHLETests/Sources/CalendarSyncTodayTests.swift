import SwiftData
import XCTest

/// A linked calendar changes today's practice: it is read after half an hour, the plan hears about it at once and Home has
/// one line for it. Invented events, no network.
@MainActor
final class CalendarSyncTodayTests: XCTestCase {
    private var feeds: [CalendarFeed] = []
    private var imported = ImportedSchedule()
    private var hidden: Set<String> = []
    private var today: Data?
    private var ownWord: Bool?
    private let calendar = Calendar.current
    private var noon: Date { calendar.date(bySettingHour: 12, minute: 0, second: 0, of: .now)! }
    private func at(_ hour: Int) -> Date { calendar.date(bySettingHour: hour, minute: 0, second: 0, of: .now)! }

    override func setUp() async throws {
        (feeds, imported, hidden) = (ScheduleStore.feeds, ScheduleStore.imported, ScheduleStore.hiddenGameIDs)
        today = UserDefaults.standard.data(forKey: CalendarSync.todayKey)
        ownWord = PracticeOverride.hasPractice(on: DayKey.of(noon))
        UserDefaults.standard.removeObject(forKey: CalendarSync.todayKey)
        PracticeOverride.set(nil, on: DayKey.of(noon))
        ScheduleStore.feeds = [CalendarFeed(id: "team", url: "https://calendar.example/team.ics", name: "Team", role: .team)]
        ScheduleStore.hiddenGameIDs = []
    }

    override func tearDown() async throws {
        (ScheduleStore.feeds, ScheduleStore.imported, ScheduleStore.hiddenGameIDs) = (feeds, imported, hidden)
        UserDefaults.standard.set(today, forKey: CalendarSync.todayKey)
        PracticeOverride.set(ownWord, on: DayKey.of(noon))
        StubURLProtocol.handler = nil
    }

    private func athlete() throws -> (Athlete, ModelContext) {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "calendar-today", birthDate: calendar.date(byAdding: .year, value: -17, to: .now)!)
        context.insert(athlete)
        let season = SeasonDefaults.dates(for: allSportsBySlug["basketball"]!, now: .now)
        context.insert(AthleteSport(sportSlug: "basketball", seasonStart: season.start, seasonEnd: season.end, isPrimary: true, athlete: athlete))
        try context.save()
        return (athlete, context)
    }

    /// What the team's link answers from now on.
    private func serve(_ events: [(title: String, start: Date, cancelled: Bool)]) {
        let stamp = DateFormatter()
        stamp.locale = Locale(identifier: "en_US_POSIX")
        stamp.timeZone = TimeZone(identifier: "UTC")
        stamp.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        let body = events.enumerated().map { index, event in
            ["BEGIN:VEVENT", "UID:event-\(index)", "DTSTART:\(stamp.string(from: event.start))"]
                + (event.cancelled ? ["STATUS:CANCELLED"] : []) + ["SUMMARY:\(event.title)", "END:VEVENT"]
        }.flatMap { $0 }
        let text = (["BEGIN:VCALENDAR", "VERSION:2.0"] + body + ["END:VCALENDAR", ""]).joined(separator: "\r\n")
        StubURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(text.utf8))
        }
    }

    private func lines(_ athlete: Athlete, _ now: Date) -> [String] {
        CalendarSync.todayLines(athlete: athlete, words: SportLanguage.of("basketball"), now: now)
    }
    private func time(_ hour: Int) -> String { at(hour).formatted(date: .omitted, time: .shortened) }

    func testACancelledPracticeIsReadAfterHalfAnHourAndSaidOnce() async throws {
        let (athlete, context) = try athlete(), session = StubURLProtocol.makeSession()
        serve([("Practice", at(16), false)])
        let first = await CalendarSync.refresh(athlete: athlete, context: context, session: session, now: noon)
        XCTAssertTrue(first)
        XCTAssertEqual(lines(athlete, noon), [], "the first reading is no news")
        XCTAssertTrue(PracticeSchedule.hasPractice(on: noon))

        serve([("Practice", at(16), true)])
        let soon = await CalendarSync.refresh(athlete: athlete, context: context, session: session, now: noon.addingTimeInterval(600))
        XCTAssertFalse(soon, "ten minutes later nothing is downloaded")
        let told = expectation(forNotification: WeeklyPlan.inputsChanged, object: nil)
        let later = noon.addingTimeInterval(2400)
        let changed = await CalendarSync.refresh(athlete: athlete, context: context, session: session, now: later)
        XCTAssertTrue(changed)
        await fulfillment(of: [told], timeout: 2)
        XCTAssertFalse(PracticeSchedule.hasPractice(on: noon))
        XCTAssertEqual(lines(athlete, later), ["Practice at \(time(16)) is off today"])

        CalendarSync.todaySeen(now: later)
        XCTAssertEqual(lines(athlete, later), [], "closed is closed")
        let evening = later.addingTimeInterval(2400)
        serve([("Practice", at(18), false)])
        _ = await CalendarSync.refresh(athlete: athlete, context: context, session: session, now: evening)
        XCTAssertEqual(lines(athlete, evening), ["New today: Practice at \(time(18))"])
        PracticeOverride.set(false, on: DayKey.of(noon))
        XCTAssertEqual(lines(athlete, evening), [], "the athlete said there is none: their word goes first")
    }

    func testAPracticeOffAndOnAgainIsNoChangeAndANewTimeIsOne() async throws {
        let (athlete, context) = try athlete(), session = StubURLProtocol.makeSession()
        for (minute, cancelled) in [false, true, false].enumerated() {
            serve([("Practice", at(16), cancelled)])
            _ = await CalendarSync.refresh(athlete: athlete, context: context, force: true, session: session, now: noon.addingTimeInterval(Double(minute) * 60))
        }
        XCTAssertEqual(lines(athlete, noon), [])
        serve([("Practice", at(18), false)])
        _ = await CalendarSync.refresh(athlete: athlete, context: context, force: true, session: session, now: noon.addingTimeInterval(300))
        XCTAssertEqual(lines(athlete, noon), ["Practice is at \(time(18)) today, not \(time(16))"])
    }

    func testAGameTheAthleteHadPutInIsNoNewsWhenTheCalendarBringsIt() async throws {
        let (athlete, context) = try athlete(), session = StubURLProtocol.makeSession()
        serve([("Practice", at(10), false)])
        _ = await CalendarSync.refresh(athlete: athlete, context: context, force: true, session: session, now: noon)
        context.insert(Competition(sportSlug: "basketball", date: at(17), kind: .game, athlete: athlete))
        try context.save()
        serve([("Practice", at(10), false), ("Game vs. Tigers", at(17), false)])
        _ = await CalendarSync.refresh(athlete: athlete, context: context, force: true, session: session, now: noon.addingTimeInterval(60))
        XCTAssertEqual(lines(athlete, noon), [])
    }

    func testNoSignalKeepsTheLastReading() async throws {
        let (athlete, context) = try athlete(), session = StubURLProtocol.makeSession()
        serve([("Practice", at(16), false)])
        _ = await CalendarSync.refresh(athlete: athlete, context: context, session: session, now: noon)
        StubURLProtocol.handler = nil
        let changed = await CalendarSync.refresh(athlete: athlete, context: context, force: true, session: session, now: noon.addingTimeInterval(3600))
        XCTAssertFalse(changed)
        XCTAssertTrue(PracticeSchedule.hasPractice(on: noon))
        XCTAssertEqual(ScheduleStore.imported.fetchedAt, noon, "it is as old as it was, so the next look tries again")
        XCTAssertEqual(lines(athlete, noon), [])
    }

    /// B151: a calendar that couldn't be read says nothing about its games. Only one that was read and no longer has them does.
    func testACalendarThatCantBeReadKeepsItsGames() throws {
        let (athlete, context) = try athlete()
        ScheduleStore.feeds = ["a", "b"].map { CalendarFeed(id: $0, url: "https://calendar.example/\($0).ics", name: $0, role: .team) }
        let game = ScheduleEvent(id: "b-1", title: "Game vs. Tigers", start: at(18).addingTimeInterval(3 * 86_400), kind: .game)
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["a": [], "b": [game]]), athlete: athlete, context: context, now: noon)
        try context.save()
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["a": []]), athlete: athlete, context: context, now: noon)
        try context.save()
        XCTAssertEqual(athlete.competitions.count, 1, "calendar b was not read, its game stays")
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["a": [], "b": []]), athlete: athlete, context: context, now: noon)
        try context.save()
        XCTAssertEqual(athlete.competitions.count, 0, "read and empty: the game really is off")
    }
}
