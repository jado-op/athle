import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class WinterIconOfferTests: XCTestCase {
    private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    private func day(_ d: Int, month: Int = 12) -> Date { cal.date(from: DateComponents(year: 2026, month: month, day: d, hour: 10))! }

    func testNotBeforeTheThirdDay() {
        XCTAssertEqual(WinterIconOffer.decide(isWinter: true, choice: nil, answered: false, firstSeen: day(10), now: day(11), calendar: cal), .notYet)
        XCTAssertEqual(WinterIconOffer.decide(isWinter: true, choice: nil, answered: false, firstSeen: day(10), now: day(12), calendar: cal), .offer)
    }

    func testFirstLookOnlyRemembers() {
        XCTAssertEqual(WinterIconOffer.decide(isWinter: true, choice: nil, answered: false, firstSeen: nil, now: day(10), calendar: cal), .notYet)
    }

    func testOnceAnsweredOrChosenNeverAgain() {
        XCTAssertEqual(WinterIconOffer.decide(isWinter: true, choice: nil, answered: true, firstSeen: day(1), now: day(20), calendar: cal), .never)
        XCTAssertEqual(WinterIconOffer.decide(isWinter: true, choice: false, answered: false, firstSeen: day(1), now: day(20), calendar: cal), .never)
    }

    func testOnlyInWinter() {
        XCTAssertEqual(WinterIconOffer.decide(isWinter: false, choice: nil, answered: false, firstSeen: day(1, month: 6), now: day(20, month: 6), calendar: cal), .notYet)
    }
}
