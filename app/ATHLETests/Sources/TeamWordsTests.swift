import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class TeamWordsTests: XCTestCase {
    private func lines(_ sport: String, games: Int, away: Int = 0, practices: Int = 0, exams: Int = 0) -> [String] {
        ScheduleCountWords.lines(games: games, away: away, practices: practices, exams: exams, language: .of(sport))
    }

    func testOneHasItsOwnSentence() {
        XCTAssertEqual(lines("soccer", games: 1, away: 1, practices: 1, exams: 1), ["1 game, 1 away", "1 practice", "1 exam"])
        XCTAssertEqual(lines("soccer", games: 1), ["1 game"], "a calendar that says nothing about it doesn't say home")
    }

    func testSeveralAndNothing() {
        XCTAssertEqual(lines("soccer", games: 3, away: 1, practices: 24, exams: 2), ["3 games, 1 away", "24 practices", "2 exams"])
        XCTAssertTrue(lines("soccer", games: 0).isEmpty)
    }

    func testEverySportCountsInItsOwnWords() {
        XCTAssertEqual(lines("skiing", games: 4, away: 1, practices: 24), ["4 races", "24 training sessions"])
        for (sport, language) in SportLanguage.table {
            XCTAssertEqual(SportCount.events(2, language), "2 \(language.events)", sport)
            XCTAssertEqual(SportCount.events(1, language), "1 \(language.event)", sport)
            XCTAssertTrue(SportCount.practices(1, language).hasPrefix("1 \(language.practice)"), sport)
        }
    }

    func testCallNumberKeepsDigitsAndLeadingPlus() {
        XCTAssertEqual(CallNumber.url("+49 170 123-4567")?.absoluteString, "tel:+491701234567")
        XCTAssertEqual(CallNumber.url("(555) 010 0199")?.absoluteString, "tel:5550100199")
        XCTAssertEqual(CallNumber.url("1+2+3")?.absoluteString, "tel:123")
        XCTAssertNil(CallNumber.url("12"))
        XCTAssertNil(CallNumber.url(""))
    }
}
