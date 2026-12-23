import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class SeasonOutlineTests: XCTestCase {
    /// A zone with clock changes: borders fall on calendar days.
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func parts(_ today: Date, _ start: Date, _ end: Date) -> [SeasonOutline.Part] {
        SeasonOutline.parts(today: today, seasonStart: start, seasonEnd: end, calendar: calendar)
    }

    /// The audit's case (N003, N028): the season ended on 30 November, today is 22 December.
    func testAFinishedSeasonStartsInRecoveryAndBuildsUpToTheNextOne() {
        let parts = parts(date(2026, 12, 22), date(2026, 8, 1), date(2026, 11, 30))
        XCTAssertEqual(parts.map(\.phase), [.postSeason, .offSeason, .preSeason, .inSeason])
        XCTAssertEqual(parts[0].to, SeasonOutline.minimumFirst, accuracy: 0.0001, "six days left, still readable")
    }

    func testLongAfterTheSeasonItStartsInTheBuildUp() {
        XCTAssertEqual(parts(date(2027, 2, 15), date(2026, 8, 1), date(2026, 11, 30)).map(\.phase),
                       [.offSeason, .preSeason, .inSeason, .postSeason])
    }

    func testDuringTheSeasonItStartsInTheSeason() {
        XCTAssertEqual(parts(date(2026, 10, 1), date(2026, 8, 1), date(2026, 11, 30)).map(\.phase), [.inSeason, .postSeason])
        XCTAssertEqual(parts(date(2026, 11, 30), date(2026, 8, 1), date(2026, 11, 30)).first?.phase, .inSeason, "the last day still counts")
    }

    func testTheFirstPartIsTodaysPhaseOnEveryDayAndThePartsFillTheWidth() {
        for offset in 0..<800 {
            let today = calendar.date(byAdding: .day, value: offset, to: date(2026, 6, 1))!
            let start = date(2026, 8, 20), end = date(2026, 11, 30)
            let parts = parts(today, start, end)
            if today <= date(2027, 6, 1) {
                XCTAssertEqual(parts.first?.phase, phase(today, start, end), "day \(offset)")
            }
            XCTAssertEqual(parts.first?.from, 0)
            XCTAssertEqual(parts.last?.to ?? 0, 1, accuracy: 0.0001)
            for (a, b) in zip(parts, parts.dropFirst()) {
                XCTAssertEqual(a.to, b.from, accuracy: 0.0001)
                XCTAssertLessThan(b.from, b.to)
            }
        }
    }

    /// `PhaseCalculator` keeps the entered dates; next year's pre-season only starts for it once those are moved on.
    private func phase(_ today: Date, _ start: Date, _ end: Date) -> SeasonPhase {
        PhaseCalculator.phase(today: today, seasonStart: start, seasonEnd: end, calendar: calendar, preSeasonStart: nil)
    }
}
