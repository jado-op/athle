import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The next season is offered, never assumed (Project Zero 3B, decision 4).
final class NextSeasonTests: XCTestCase {
    private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Berlin")!; return c }
    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date { calendar.date(from: DateComponents(year: y, month: m, day: d))! }
    private func offer(_ start: Date, _ end: Date, today: Date, games: [Date] = [], quiet: Date? = nil) -> NextSeason.Offer? {
        NextSeason.offer(start: start, end: end, games: games, quietSince: quiet, today: today, calendar: calendar)
    }

    func testOfferedOnlyAfterTheRecoveryWeeks() {
        let start = day(2026, 8, 15), end = day(2026, 11, 30)
        XCTAssertNil(offer(start, end, today: day(2026, 11, 30)), "the last day is still the season")
        XCTAssertNil(offer(start, end, today: day(2026, 12, 30)))
        XCTAssertEqual(offer(start, end, today: day(2026, 12, 31)), .next(DateInterval(start: day(2027, 8, 15), end: day(2027, 11, 30))))
    }

    /// Confirming the dates must not end the recovery weeks early: the phase is the same before and after.
    func testConfirmingTheDatesKeepsTodaysPhase() throws {
        for (start, end) in [(day(2026, 8, 15), day(2026, 11, 30)), (day(2026, 11, 1), day(2027, 3, 31)), (day(2026, 2, 1), day(2026, 7, 31))] {
            let today = calendar.date(byAdding: .day, value: 31, to: end)!
            guard case .next(let dates?) = offer(start, end, today: today) else { return XCTFail("no offer") }
            let before = PhaseCalculator.phase(today: today, seasonStart: start, seasonEnd: end, calendar: calendar, preSeasonStart: nil)
            let after = PhaseCalculator.phase(today: today, seasonStart: dates.start, seasonEnd: dates.end, calendar: calendar, preSeasonStart: nil)
            XCTAssertEqual(before, .offSeason)
            XCTAssertEqual(after, .offSeason)
        }
    }

    func testDatesForgottenForYearsMoveToTheComingSeason() {
        XCTAssertEqual(offer(day(2022, 11, 1), day(2023, 3, 31), today: day(2026, 6, 1)), .next(DateInterval(start: day(2026, 11, 1), end: day(2027, 3, 31))))
        XCTAssertEqual(offer(day(2024, 11, 1), day(2025, 3, 31), today: day(2027, 1, 10)), .next(DateInterval(start: day(2026, 11, 1), end: day(2027, 3, 31))),
                       "already in the next season: that one, not the one after")
    }

    func testAGameAfterTheSeasonAsksWhetherItIsStillOn() {
        let start = day(2026, 8, 15), end = day(2026, 11, 30), game = day(2026, 12, 12)
        XCTAssertEqual(offer(start, end, today: day(2026, 12, 3), games: [game]), .stillCompeting(game))
        XCTAssertNil(offer(start, end, today: day(2026, 12, 3), games: [day(2027, 2, 1)]), "far away: no hurry")
        XCTAssertNil(offer(start, end, today: day(2026, 11, 20), games: [game]), "the season is still on")
    }

    func testNotSureYetIsRespected() {
        let start = day(2026, 8, 15), end = day(2026, 11, 30)
        XCTAssertNil(offer(start, end, today: day(2027, 1, 20), games: [day(2027, 1, 22)], quiet: day(2027, 1, 5)))
        XCTAssertNotNil(offer(start, end, today: day(2027, 2, 2), quiet: day(2027, 1, 5)))
    }

    func testNoGuessForAYearRoundSeason() {
        XCTAssertEqual(offer(day(2025, 9, 1), day(2026, 8, 20), today: day(2026, 10, 1)), .next(nil))
        XCTAssertEqual(offer(day(2026, 5, 1), day(2026, 5, 3), today: day(2026, 7, 1)), .next(nil), "one weekend isn't a season")
    }
}
