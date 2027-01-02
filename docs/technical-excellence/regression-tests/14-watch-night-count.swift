// Bug 14, issue #44. FAILS at 376c191c: nights from months ago count as 'of 14'.
// Once fixed: move to app/ATHLETests/Sources/WatchNightCountTests.swift and add WatchNightCountTests to the test list in tools/engine-harness.sh. The marked function copies the view's line: call the fixed code there instead.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class WatchNightCountTests: XCTestCase {
    /// COPY of BodyScoresViews.swift:110.
    private func shown(_ resting: [HeartNight], now: Date, calendar: Calendar) -> Int {
        Set(HeartSignals.oneSource(resting, now: now, calendar: calendar).map { calendar.startOfDay(for: $0.date) }).count
    }

    func testOnlyNightsTheRuleReadsAreCounted() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 8))!
        func night(_ back: Int) -> HeartNight { HeartNight(date: calendar.date(byAdding: .day, value: -back, to: now)!, value: 52, source: "watch") }
        // Ten nights, five weeks in a drawer, three nights.
        let nights = (39...48).map(night) + (1...3).map(night)
        XCTAssertNil(HeartSignals.usual(nights, before: now, calendar: calendar), "still learning")
        XCTAssertEqual(shown(nights, now: now, calendar: calendar), 3)
    }
}
