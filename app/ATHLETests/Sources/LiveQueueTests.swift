import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Saved sets never move to another exercise (#40, CH18): tests before the screen.
final class LiveQueueTests: XCTestCase {
    private func item(_ slug: String, sets: Int = 2, _ block: SessionBlock? = .primaryStrength) -> GeneratedPlannedItem {
        var item = GeneratedPlannedItem(itemSlug: slug, order: 0, dose: Dose(kind: "reps", sets: sets, reps: 8), restSec: 60, rationale: "", quality: "")
        item.block = block
        return item
    }

    private func queue() -> LiveQueue {
        LiveQueue(items: [item("warm", sets: 1, .prep), item("a"), item("b"), item("c"), item("calm", sets: 1, .cooldown)])
    }

    func testSkippedCanBeDoneAfterAll() {
        var q = queue()
        q.skip(1)
        XCTAssertTrue(q.entry(1)?.isClosed == true)
        XCTAssertTrue(q.select(1))
        XCTAssertEqual(q.current?.item.itemSlug, "a")
        XCTAssertFalse(q.current?.isClosed ?? true)
    }

    func testUndoAfterSkipOpensItAgain() {
        var q = queue()
        q.log(1)
        q.skip(1)
        q.unlog(1)
        XCTAssertEqual(q.entry(1)?.logged, 0)
        XCTAssertEqual(q.entry(1)?.skipped, false)
    }

    func testLeftOutForSafetyStaysClosed() {
        var q = queue()
        q.leaveOut([2], .pain)
        XCTAssertFalse(q.select(2))
        XCTAssertEqual(q.next(after: 1)?.id, 3)
        XCTAssertEqual(q.skippedPositions, [2])
        // The reason is gone (an answer corrected): open again.
        XCTAssertEqual(q.apply(items: q.items, leftOut: [:]), [])
        XCTAssertTrue(q.select(2))
    }

    func testDoLaterStaysInItsPartAndKeepsSets() {
        var q = queue()
        q.select(1)
        q.log(1)
        XCTAssertTrue(q.moveLater(1))
        XCTAssertEqual(q.items.map(\.itemSlug), ["warm", "b", "a", "c", "calm"])
        XCTAssertEqual(q.entry(1)?.logged, 1)
        XCTAssertEqual(q.current?.item.itemSlug, "b")
        // The last of its part has nowhere to go.
        XCTAssertFalse(q.moveLater(3))
        XCTAssertFalse(q.moveLater(0))
    }

    func testSwapAfterTheFirstSetKeepsItWithTheOldExercise() {
        var q = LiveQueue(items: [item("a", sets: 3), item("b")])
        q.log(0)
        let new = q.swap(0, with: item("x", sets: 3))
        XCTAssertEqual(q.items.map(\.itemSlug), ["a", "x", "b"])
        XCTAssertEqual(q.entry(0)?.logged, 1)
        XCTAssertTrue(q.entry(0)?.setsDone == true)
        XCTAssertEqual(new.flatMap { q.entry($0)?.sets }, 2)
        XCTAssertEqual(q.current?.item.itemSlug, "x")
    }

    func testSwapBeforeASetReplacesAndADoneOneStays() {
        var q = LiveQueue(items: [item("a", sets: 1), item("b")])
        q.log(0)
        XCTAssertNil(q.swap(0, with: item("x")))
        XCTAssertNotNil(q.swap(1, with: item("x")))
        XCTAssertEqual(q.items.map(\.itemSlug), ["a", "x"])
    }

    func testResumingFillsTheFirstPlaceFirst() {
        let q = LiveQueue(items: [item("a"), item("b"), item("a")], skipped: [1], logged: ["a": 3])
        XCTAssertEqual(q.entries.map(\.logged), [2, 0, 1])
        XCTAssertEqual(q.current?.id, 2)
        XCTAssertEqual(q.skippedPositions, [1])
    }

    func testCountsPerPart() {
        var q = queue()
        XCTAssertEqual(q.place(of: 2)?.number, 2)
        XCTAssertEqual(q.place(of: 2)?.count, 3)
        XCTAssertEqual(q.place(of: 0)?.part, .warmUp)
        q.log(0)
        XCTAssertTrue(q.exercisesDone.warmUpOnly)
        q.log(1)
        XCTAssertEqual(q.exercisesDone.done, 1)
        XCTAssertEqual(q.exercisesDone.count, 3)
    }

    func testSkippingEverythingIsClosedWithoutASet() {
        var q = queue()
        q.entries.map(\.id).forEach { q.skip($0) }
        XCTAssertTrue(q.allClosed)
        XCTAssertEqual(q.totalLogged, 0)
    }

    func testWhatHurtStaysOutEvenWhenTheCheckWouldAllowIt() {
        var q = queue()
        q.stop(1, hurt: .knee)
        XCTAssertEqual(q.apply(items: q.items, leftOut: [:]), [])
        XCTAssertFalse(q.select(1))
        XCTAssertTrue(q.skippedByChoice.isEmpty)
        XCTAssertEqual(q.skippedPositions, [1])
        XCTAssertEqual(q.next(after: 1)?.id, 2)
    }

    func testOneMoreSetAlwaysAddsOne() {
        var q = LiveQueue(items: [item("a", sets: 3), item("bike", sets: 10), item("long", sets: 12)])
        q.addSets(0, 2)
        q.addSets(1, 1)
        q.addSets(2, 1)
        XCTAssertEqual(q.entries.map(\.sets), [5, 11, 13])
        q.addSets(0, 9)
        XCTAssertEqual(q.entry(0)?.sets, 10)
    }

    /// Two reasons on one exercise count once; what was skipped by choice doesn't count.
    func testKeptOutIsNotSkipped() {
        var q = queue()
        q.skip(3)
        q.stop(1, hurt: .knee)
        q.leaveOut([1, 2], .pain)
        XCTAssertEqual(q.keptOutCount, 2)
        XCTAssertEqual(q.skippedByChoice.map(\.id), [3])
    }
}
