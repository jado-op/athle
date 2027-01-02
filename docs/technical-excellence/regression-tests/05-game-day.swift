// Bug 5, issue #44. PASSES today: the first test shows the shift with today's storage, the others test the proposed `GameDay` (see BUGS.md).
// When the field is added: move `GameDay` to app/Shared/Sources/GameDay.swift (+ tools/engine-sources.sh), the tests to app/ATHLETests/Sources/GameDayTests.swift (+ engine-harness.sh).
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Proposal: a game without a start time keeps its calendar day ("2027-01-09") beside the date.
enum GameDay {
    /// The day to keep, or nil when a start time is known (then the moment itself is right everywhere).
    static func key(for date: Date, calendar: Calendar) -> String? {
        GameClock.hasStartTime(date, calendar: calendar) ? nil : PushUpLog.key(date, calendar: calendar)
    }

    /// The date to work with here: midnight of the kept day in this time zone. Without a kept day, the date as it is.
    static func date(_ stored: Date, day: String?, calendar: Calendar) -> Date {
        day.flatMap { PushUpLog.date($0, calendar: calendar) } ?? stored
    }

    /// The kept day after a backup came in. An older version sends none: this phone's stays while the date is unchanged.
    static func merged(incoming: String?, incomingDate: Date, own: String?, ownDate: Date) -> String? {
        incoming ?? (incomingDate == ownDate ? own : nil)
    }
}

final class GameDayTests: XCTestCase {
    private func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    /// Saturday 9 January 2027 without a time, saved in Berlin as CompetitionViews.swift:749 does.
    private var saturday: Date { calendar("Europe/Berlin").date(from: DateComponents(year: 2027, month: 1, day: 9))! }

    func testTodaysStorageShiftsTheGame() {
        XCTAssertFalse(GameClock.hasStartTime(saturday, calendar: calendar("Europe/Berlin")))
        let west = calendar("America/New_York").dateComponents([.day, .hour], from: saturday)
        XCTAssertEqual([west.day, west.hour], [8, 18], "Friday, 6 pm")
        XCTAssertTrue(GameClock.hasStartTime(saturday, calendar: calendar("America/New_York")), "an invented time")
        let east = calendar("Asia/Tokyo").dateComponents([.day, .hour], from: saturday)
        XCTAssertEqual([east.day, east.hour], [9, 8], "the right day, an invented 8 am")
    }

    func testTheKeptDayStaysSaturdayWithoutATimeEverywhere() {
        let day = GameDay.key(for: saturday, calendar: calendar("Europe/Berlin"))
        XCTAssertEqual(day, "2027-01-09")
        for zone in ["Europe/Berlin", "America/New_York", "Asia/Tokyo", "Pacific/Auckland"] {
            let there = calendar(zone)
            let date = GameDay.date(saturday, day: day, calendar: there)
            XCTAssertEqual(there.component(.day, from: date), 9, zone)
            XCTAssertFalse(GameClock.hasStartTime(date, calendar: there), zone)
        }
    }

    func testAGameWithATimeKeepsItsMoment() {
        let berlin = calendar("Europe/Berlin")
        let kickOff = berlin.date(byAdding: .hour, value: 16, to: saturday)!
        XCTAssertNil(GameDay.key(for: kickOff, calendar: berlin))
        XCTAssertEqual(GameDay.date(kickOff, day: nil, calendar: calendar("America/New_York")), kickOff)
    }

    func testABackupFromAnOlderVersionKeepsTheDayUnlessTheGameMoved() {
        XCTAssertEqual(GameDay.merged(incoming: nil, incomingDate: saturday, own: "2027-01-09", ownDate: saturday), "2027-01-09")
        XCTAssertNil(GameDay.merged(incoming: nil, incomingDate: saturday.addingTimeInterval(86_400), own: "2027-01-09", ownDate: saturday))
        XCTAssertEqual(GameDay.merged(incoming: "2027-01-10", incomingDate: saturday, own: "2027-01-09", ownDate: saturday), "2027-01-10")
    }
}
