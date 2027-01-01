import XCTest
#if canImport(Engine)
@testable import Engine
#else
@testable import ATHLE
#endif

/// The calendar changes today while the athlete isn't looking: one line says what.
final class CalendarTodayTests: XCTestCase {
    private let noon = Date(timeIntervalSince1970: 1_800_000_000)
    private func practice(_ hours: Double) -> CalendarToday.Slot { .init(isGame: false, start: noon.addingTimeInterval(hours * 3600)) }
    private func game(_ hours: Double) -> CalendarToday.Slot { .init(isGame: true, start: noon.addingTimeInterval(hours * 3600)) }

    private func changes(_ was: [CalendarToday.Slot], _ now: [CalendarToday.Slot]) -> [CalendarToday.Change] {
        CalendarToday(day: "2027-01-15", seen: ["team": was]).changes(to: ["team": now], now: noon)
    }

    func testWhatTheCalendarChangedToday() {
        XCTAssertEqual(changes([practice(4)], [practice(4)]), [])
        XCTAssertEqual(changes([practice(4)], []), [.off(practice(4))])
        XCTAssertEqual(changes([], [practice(4)]), [.new(practice(4))])
        XCTAssertEqual(changes([practice(4)], [practice(6)]), [.moved(from: practice(4), to: practice(6))])
        XCTAssertEqual(changes([practice(4)], [game(3)]), [.off(practice(4)), .new(game(3))], "a practice doesn't become a game")
        XCTAssertEqual(changes([practice(1), practice(5)], [practice(5)]), [.off(practice(1))])
    }

    func testWhatIsOverIsNotNews() {
        XCTAssertEqual(changes([practice(-2)], []), [], "this morning's practice was taken out after it happened")
        XCTAssertEqual(changes([], [practice(-2)]), [])
        XCTAssertEqual(changes([practice(-1)], [practice(3)]), [.moved(from: practice(-1), to: practice(3))], "it was put off: worth knowing")
    }

    func testOnlyCalendarsTheAthleteHadBeforeAreCompared() {
        let seen = CalendarToday(day: "2027-01-15", seen: ["team": [practice(4)]])
        XCTAssertEqual(seen.changes(to: ["team": [practice(4)], "new": [game(3)]], now: noon), [], "a calendar connected just now is no news")
        XCTAssertEqual(seen.changes(to: ["new": [game(3)]], now: noon), [], "a calendar let go cancels nothing")
        let two = CalendarToday(day: "2027-01-15", seen: ["a": [practice(4)], "b": [practice(4)]])
        XCTAssertEqual(two.changes(to: ["a": [], "b": [practice(4)]], now: noon), [], "it still stands in the other calendar")
        XCTAssertEqual(two.changes(to: ["a": [practice(6)], "b": [practice(6)]], now: noon), [.moved(from: practice(4), to: practice(6))])
    }

    func testTheLineSaysItInTheSportsWords() {
        func line(_ change: CalendarToday.Change) -> String {
            CalendarToday.line(change, practice: "Training", event: "Race") { $0 == self.practice(4).start ? "4:00 PM" : "6:00 PM" }
        }
        XCTAssertEqual(line(.off(practice(4))), "Training at 4:00 PM is off today")
        XCTAssertEqual(line(.moved(from: practice(4), to: practice(6))), "Training is at 6:00 PM today, not 4:00 PM")
        XCTAssertEqual(line(.new(game(6))), "New today: Race at 6:00 PM")
        XCTAssertEqual(line(.off(.init(isGame: true, start: noon, allDay: true))), "Race is off today")
    }
}
