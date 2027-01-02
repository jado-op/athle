// Bug 6, issue #44. FAILS at 376c191c: on a Sunday with a US calendar 'Exams next week' marks the week after the coming one.
// Once fixed: move to app/ATHLETests/Sources/ExamsNextWeekTests.swift and add ExamsNextWeekTests to the test list in tools/engine-harness.sh. The marked function copies the view's line: call the fixed code there instead.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class ExamsNextWeekTests: XCTestCase {
    /// COPY of ScheduleViews.swift:38 (the same sum: :17, TellQuestionViews.swift:406).
    private func nextWeek(_ now: Date, _ calendar: Calendar) -> Date { calendar.date(byAdding: .day, value: 7, to: now) ?? now }

    /// The Monday a week is kept under (`ScheduleStore.mondayKey`, CalendarImport.swift:509).
    private func monday(_ date: Date, _ calendar: Calendar) -> Date? {
        let start = calendar.dateInterval(of: .weekOfYear, for: date)!.start
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.first { calendar.component(.weekday, from: $0) == 2 }
    }

    func testNextWeekIsTheSameWeekHoweverItIsSaid() {
        for first in [1, 2] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "UTC")!
            calendar.firstWeekday = first
            // Sunday 3 January 2027 and the six days after it.
            for offset in 0..<7 {
                let now = calendar.date(from: DateComponents(year: 2027, month: 1, day: 3 + offset, hour: 12))!
                XCTAssertEqual(monday(nextWeek(now, calendar), calendar), monday(TellParser.nextWeekStart(now, calendar), calendar),
                               "week starts on weekday \(first), 3 January + \(offset)")
            }
        }
    }
}
