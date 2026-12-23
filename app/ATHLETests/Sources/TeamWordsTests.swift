import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class TeamWordsTests: XCTestCase {
    func testOneGameHasItsOwnSentence() {
        XCTAssertEqual(ScheduleCountWords.lines(games: 1, away: 1, practices: 1, exams: 1),
                       ["1 game (away)", "1 practice", "1 exam"])
        XCTAssertEqual(ScheduleCountWords.lines(games: 1, away: 0, practices: 0, exams: 0), ["1 game (home)"])
    }

    func testSeveralGamesAndNothing() {
        XCTAssertEqual(ScheduleCountWords.lines(games: 3, away: 1, practices: 24, exams: 2, short: true),
                       ["3 games (1 away)", "24 practices", "2 exams"])
        XCTAssertEqual(ScheduleCountWords.lines(games: 9, away: 4, practices: 0, exams: 0), ["9 games — 4 away"])
        XCTAssertTrue(ScheduleCountWords.lines(games: 0, away: 0, practices: 0, exams: 0).isEmpty)
    }

    func testCallNumberKeepsDigitsAndLeadingPlus() {
        XCTAssertEqual(CallNumber.url("+49 170 123-4567")?.absoluteString, "tel:+491701234567")
        XCTAssertEqual(CallNumber.url("(555) 010 0199")?.absoluteString, "tel:5550100199")
        XCTAssertEqual(CallNumber.url("1+2+3")?.absoluteString, "tel:123")
        XCTAssertNil(CallNumber.url("12"))
        XCTAssertNil(CallNumber.url(""))
    }
}
