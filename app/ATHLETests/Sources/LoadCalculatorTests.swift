import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class LoadCalculatorTests: XCTestCase {
    private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()

    func testSaysMinutesNeverAPercent() {
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12))!
        var samples: [LoadSample] = []
        // Three earlier weeks of 180 minutes, then 250 minutes this week.
        for week in 1...3 { samples.append(LoadSample(date: cal.date(byAdding: .day, value: -7 * week - 1, to: now)!, minutes: 180, rpe: 5)) }
        samples.append(LoadSample(date: cal.date(byAdding: .day, value: -2, to: now)!, minutes: 250, rpe: 7))
        let summary = LoadCalculator.summarize(samples, now: now, calendar: cal)
        XCTAssertEqual(summary.weekMinutes, 250)
        let line = summary.message ?? ""
        XCTAssertTrue(line.contains("4 h"), line)
        XCTAssertFalse(line.contains("%"), "rule A28: no percent of a four-week average")
        XCTAssertFalse(line.lowercased().contains("jump"))
    }

    func testNothingBeforeAUsualWeekIsKnown() {
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12))!
        let summary = LoadCalculator.summarize([LoadSample(date: now, minutes: 60, rpe: 5)], now: now, calendar: cal)
        XCTAssertNil(summary.message)
    }
}
