import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The first-week and monthly letters (F119, F316): real counts only, at most two lines, one next thing.
final class TwinLetterTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let now = Date(timeIntervalSince1970: 1_799_064_000) // 2027-01-04 12:00 UTC
    private func line(_ id: String, safety: Bool = false) -> KnowledgeLine {
        KnowledgeLine(id: id, area: .habits, text: "Line \(id).", basis: "", safety: safety)
    }
    private let sleep = LearningItem(id: "habits.sleep", area: .habits, question: "How much you usually sleep", have: 12, need: 14, unit: "nights")

    private func first(days: Int, seen: Bool = false, closed: Bool = false, counts: TwinLetters.WeekCounts = .init(checkIns: 5, workouts: 2, practices: 1),
                       lines: [KnowledgeLine] = []) -> TwinLetter? {
        TwinLetters.firstWeek(daysSinceJoining: days, seen: seen, closed: closed, counts: counts, lines: lines, learning: [sleep])
    }

    func testFirstWeekStartsOnDaySevenAndStaysUntilClosed() {
        XCTAssertNil(first(days: 6))
        XCTAssertNotNil(first(days: 7))
        XCTAssertNotNil(first(days: 21), "the first visit can be late")
        XCTAssertNil(first(days: 22), "an athlete of months gets no first-week letter with the update")
        XCTAssertNotNil(first(days: 30, seen: true), "seen, not closed: it stays")
        XCTAssertNil(first(days: 9, seen: true, closed: true))
    }

    func testCountsNeverNameAZero() {
        XCTAssertEqual(first(days: 7)?.counts, "5 check-ins · 2 workouts · 1 practice")
        XCTAssertEqual(first(days: 7, counts: .init(checkIns: 1))?.counts, "1 check-in")
        XCTAssertNil(first(days: 7, counts: .init()), "nothing done: no card and no comment")
        XCTAssertEqual(TwinLetters.WeekCounts(events: 2).text(event: "race", events: "races"), "2 races")
    }

    func testTheFactIsALineOrATrueNearlyThere() {
        XCTAssertEqual(first(days: 7)?.fact, "2 more nights and ATHLE knows your usual sleep.")
        let lines = [line("body.pain.knee", safety: true), line("body.hrv"), line("habits.sleep"), line("training.rhythm"), line("habits.bedtime")]
        let letter = first(days: 7, lines: lines)
        XCTAssertEqual(letter?.fact, "Line habits.sleep.")
        XCTAssertEqual(letter?.learned.map(\.id), ["habits.sleep", "training.rhythm"], "two lines at most; pain has its own path")
    }

    func testNoMonthlyLetterWhenNothingWasLearned() {
        let december = calendar.date(byAdding: .day, value: -10, to: now)!, october = calendar.date(byAdding: .day, value: -80, to: now)!
        let lines = [line("habits.sleep"), line("training.rhythm")]
        XCTAssertNil(TwinLetters.monthly(lines: lines, firstSeen: ["habits.sleep": october], learning: [sleep], closed: nil, now: now, calendar: calendar))
        let letter = TwinLetters.monthly(lines: lines, firstSeen: ["habits.sleep": october, "training.rhythm": december], learning: [], closed: nil,
                                         now: now, calendar: calendar)
        XCTAssertEqual(letter?.month, "2026-12")
        XCTAssertEqual(letter?.learned.map(\.id), ["training.rhythm"])
        XCTAssertNil(TwinLetters.monthly(lines: lines, firstSeen: ["training.rhythm": december], learning: [], closed: "2026-12", now: now, calendar: calendar))
    }

    /// B253: the month in the athlete's language.
    func testTheMonthIsInTheAthletesLanguage() {
        let before = AppLanguage.chosen
        defer { AppLanguage.set(before) }
        AppLanguage.set("de")
        let december = calendar.date(byAdding: .day, value: -10, to: now)!
        let letter = TwinLetters.monthly(lines: [line("a")], firstSeen: ["a": december], learning: [], closed: nil, now: now, calendar: calendar)
        XCTAssertTrue(letter?.title.contains("Dezember") ?? false, letter?.title ?? "")
    }
}
