// Bug 7, issue #44. FAILS at 376c191c: departure and dates are read as the kick-off.
// Once fixed: move to app/ATHLETests/Sources/TellKickOffTests.swift and add TellKickOffTests to the test list in tools/engine-harness.sh.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class TellKickOffTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func competitions(_ text: String, now: Date) -> [(date: Date, hasTime: Bool)] {
        TellParser.parse(text, now: now, calendar: calendar).proposals.compactMap {
            if case .competition(let date, _, _, let hasTime) = $0 { (date, hasTime) } else { nil }
        }
    }

    /// Wednesday 18 November 2026.
    func testTheKickOffWinsOverTheDeparture() {
        for text in ["Samstag Spiel, Abfahrt 8:00, Anpfiff 10:30", "Samstag Spiel, Treffpunkt 9:00, Anstoß 10:30"] {
            let found = competitions(text, now: date(2026, 11, 18, 18))
            XCTAssertEqual(found.map(\.date), [date(2026, 11, 21, 10, 30)], text)
        }
    }

    /// Wednesday 6 January 2027, a game on the 16th moved to the 19th: no clock time was said.
    func testTheNewDateIsNeverReadAsATime() {
        let result = TellParser.parse("Das Spiel wird auf den 19.01. verlegt", now: date(2027, 1, 6, 18), calendar: calendar)
        XCTAssertEqual(result.moves.map(\.to), [date(2027, 1, 19)])
        XCTAssertEqual(result.moves.map(\.hasTime), [false])
    }
}
