import UIKit
import XCTest

/// A symbol name that doesn't exist draws nothing and says nothing: every mark of a week is checked by name.
@MainActor
final class MarkSymbolTests: XCTestCase {
    private func exists(_ name: String) -> Bool { UIImage(systemName: name) != nil }

    func testEverySportHasASymbolThatExists() {
        XCTAssertTrue(exists(SportIcon.general))
        for (sport, name) in SportIcon.exact { XCTAssertTrue(exists(name), "\(sport): \(name)") }
        for sport in allSports { XCTAssertTrue(exists(SportIcon.name(for: sport.slug)), sport.slug) }
    }

    func testEveryMarkOfTheWeekIsDrawn() {
        let hands: [LivingMark.Hand] = [.said, .asked, .done, .suggested(open: false), .suggested(open: true)]
        for kind in [LivingMark.Kind.practice, .game, .workout, .off] {
            for hand in hands {
                for easy in [false, true] {
                    let mark = LivingMark(kind: kind, hand: hand, isEasy: easy)
                    XCTAssertTrue(exists(mark.symbol("skiing")), "\(kind) \(hand)")
                    XCTAssertTrue(exists(mark.symbol(nil)), "\(kind) \(hand)")
                }
            }
        }
        for kind in TrainingCalendar.Item.Kind.allCases {
            for state in [TrainingCalendar.Item.State.done, .planned, .fromSchedule] {
                XCTAssertTrue(exists(WeekStrip.symbol(.init(kind: kind, state: state, title: "x"), sport: "soccer")), "\(kind) \(state)")
            }
        }
    }

    /// No two kinds share a mark, in any sport.
    func testKindsHaveTheirOwnMark() {
        for sport in allSports {
            let shapes = [LivingMark.Kind.practice, .game, .workout, .off].map { LivingMark(kind: $0, hand: .said).symbol(sport.slug) }
            XCTAssertEqual(Set(shapes).count, 4, sport.slug)
        }
    }
}
