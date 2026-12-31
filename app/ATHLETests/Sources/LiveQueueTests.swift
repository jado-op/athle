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

    // MARK: Short on time

    private func long() -> LiveQueue {
        LiveQueue(items: [
            item("w1", sets: 1, .prep), item("w2", sets: 1, .prep), item("w3", sets: 1, .prep), item("w4", sets: 1, .prep),
            item("jump", sets: 3, .power), item("squat", sets: 4), item("row", sets: 3, .secondaryStrength),
            item("curl", sets: 3, .accessory), item("raise", sets: 3, .accessory), item("face", sets: 3, .accessory),
            item("c1", sets: 1, .cooldown), item("c2", sets: 1, .cooldown),
        ])
    }

    private func short(_ q: LiveQueue, _ minutes: Int, _ plan: LiveQueue.Plan = .init(nil)) -> LiveQueue.Shorter {
        q.shortened(to: minutes, plan) { _ in false }
    }
    private func slugs(_ entries: [LiveQueue.Entry]) -> [String] { entries.map(\.item.itemSlug) }

    /// The main lift, the last two warm-up moves and one calm end stay, also when no time would be enough.
    func testTheShortestKeepsTheMainLiftAndItsWarmUp() {
        let least = short(long(), 0)
        XCTAssertFalse(least.fits)
        XCTAssertEqual(slugs(least.stays), ["w1", "w2", "squat", "c1"])
        XCTAssertEqual(least.queue.entry(5)?.sets, 2)
        XCTAssertEqual(least.fewerSets, [5])
        XCTAssertEqual(least.goes.count, 8)
    }

    /// Every chosen minute is used: more time never means less of the workout, and it ends in time.
    func testMoreTimeKeepsMoreAndItEndsInTime() {
        let q = long()
        let full = q.secondsLeft(.init(nil)) { _ in false }
        var before = 0
        for minutes in 1...(full / 60 + 1) {
            let way = short(q, minutes)
            if way.fits { XCTAssertLessThanOrEqual(way.seconds, minutes * 60) }
            XCTAssertGreaterThanOrEqual(way.seconds + 60, before, "\(minutes)")
            before = way.seconds
        }
        XCTAssertEqual(short(q, full / 60 + 1).queue, q, "enough time changes nothing")
    }

    /// Only ever less: no rest, weight, set or exercise is added, and nothing saved is touched.
    func testShorterOnlyTakesAwayAndKeepsWhatIsSaved() {
        var q = long()
        for id in 0..<5 { q.log(id) }
        for _ in 0..<4 { q.log(5) }
        q.log(6)
        for minutes in 0..<40 {
            for (old, new) in zip(q.entries, short(q, minutes).queue.entries) {
                XCTAssertEqual(old.id, new.id)
                XCTAssertEqual(old.logged, new.logged)
                XCTAssertEqual(old.item.restSec, new.item.restSec)
                XCTAssertLessThanOrEqual(new.sets, old.sets)
                XCTAssertGreaterThanOrEqual(new.sets, new.logged)
                if old.setsDone { XCTAssertFalse(new.skipped) }
            }
        }
    }

    func testWhatWentCanBeOpenedAgain() {
        var q = short(long(), 0).queue
        XCTAssertEqual(q.skippedByChoice.count, 8)
        XCTAssertTrue(q.select(7))
        XCTAssertEqual(q.current?.item.itemSlug, "curl")
    }

    /// Something that hurts, or was skipped by hand, stays out whatever time there is.
    func testShorterNeverOpensWhatHurtsOrWasSkipped() {
        var q = long()
        q.stop(5, hurt: .knee)
        q.skip(7)
        for minutes in 0..<40 {
            let way = short(q, minutes)
            XCTAssertEqual(way.queue.entry(5)?.hurt, .knee)
            XCTAssertEqual(way.queue.entry(7)?.skipped, true)
            XCTAssertTrue(Set(way.stays.map(\.id) + way.goes.map(\.id)).isDisjoint(with: [5, 7]))
            XCTAssertTrue(way.stays.contains { $0.part == .workout })
        }
    }

    func testNoMinutesToChooseWhereNoneIsHonest() {
        func minutes(_ q: LiveQueue) -> [Int] { q.shorterMinutes(.init(nil)) { _ in false } }
        XCTAssertFalse(minutes(long()).isEmpty)
        // An own list or a coach's workout: ATHLE doesn't know what matters in it.
        XCTAssertEqual(minutes(LiveQueue(items: [item("a", sets: 5, nil), item("b", sets: 5, nil)])), [])
        // Short already.
        XCTAssertEqual(minutes(LiveQueue(items: [item("w", sets: 1, .prep), item("a", sets: 2)])), [])
    }

    /// Practice at a known time is only said when the workout runs into it, with the most that ends before it.
    func testPracticeIsOnlySaidWhenTheWorkoutRunsIntoIt() throws {
        let q = long(), now = Date(timeIntervalSince1970: 1_800_000_000), full = Double(q.secondsLeft(.init(nil)) { _ in false })
        func next(_ starts: [(isGame: Bool, start: Date)], rest: Int = 0) -> LiveQueue.NextUp? {
            q.nextUp(starts, now: now, restSeconds: rest, .init(nil)) { _ in false }
        }
        let soon = now.addingTimeInterval(20 * 60), late = now.addingTimeInterval(full + 3 * 3600)
        XCTAssertNil(next([]))
        XCTAssertNil(next([(false, late)]))
        XCTAssertNil(next([(false, now.addingTimeInterval(-60))]), "practice has begun or is over")
        XCTAssertNil(next([(false, now.addingTimeInterval(full + 600))]))
        XCTAssertNotNil(next([(false, now.addingTimeInterval(full + 540))]))
        let found = try XCTUnwrap(next([(true, late), (false, soon)]))
        XCTAssertFalse(found.isGame)
        XCTAssertEqual(found.end, now.addingTimeInterval(full))
        let fits = try XCTUnwrap(found.fits)
        XCTAssertLessThanOrEqual(now.addingTimeInterval(Double(short(q, fits).seconds)), soon)
        // Two minutes: even the shortest doesn't end before it, and nothing is claimed.
        XCTAssertNil(try XCTUnwrap(next([(false, now.addingTimeInterval(120))])).fits)
    }

    /// The warning speaks up under ten minutes, so the version it has ready leaves those ten minutes itself whenever one can:
    /// "practice at 10:14, done around 10:14" is not in time (seen in the pictures of 31 December 2026).
    func testTheReadyVersionLeavesTheTenMinutesItWarnsAbout() throws {
        let q = long(), now = Date(timeIntervalSince1970: 1_800_000_000)
        let options = q.shorterMinutes(.init(nil)) { _ in false }.map { (minutes: $0, result: short(q, $0)) }.filter { $0.result.fits }
        XCTAssertGreaterThan(options.count, 1)
        var left10 = 0, closer = 0
        for minutes in 1...(q.secondsLeft(.init(nil)) { _ in false } / 60 + 9) {
            let start = minutes * 60
            guard let next = q.nextUp([(false, now.addingTimeInterval(Double(start)))], now: now, .init(nil), loaded: { _ in false }) else { continue }
            let calm = options.filter { $0.result.seconds + 600 <= start }, close = options.filter { $0.result.seconds <= start }
            XCTAssertEqual(next.fits, calm.last?.minutes ?? close.first?.minutes, "practice in \(minutes) min")
            if !calm.isEmpty { left10 += 1 } else if !close.isEmpty { closer += 1 }
        }
        XCTAssertGreaterThan(left10, 0)
        XCTAssertGreaterThan(closer, 0, "too late for ten minutes: the version that leaves the most is ready")
    }

    /// A long run is the workout itself on a running day, and the finisher on a strength day.
    func testEnduranceStaysWhereItIsTheWorkout() {
        var run = item("run", sets: 1, .conditioning)
        run.dose = Dose(kind: "time", sets: 1, seconds: 1200)
        let q = LiveQueue(items: [item("w1", sets: 1, .prep), item("a", sets: 4), item("b", sets: 4), run])
        var plan = LiveQueue.Plan(nil)
        XCTAssertEqual(slugs(short(q, 0, plan).stays), ["w1", "a"])
        XCTAssertEqual(slugs(short(q, 16, plan).goes), ["run"])
        plan.keepsConditioning = true
        XCTAssertTrue(slugs(short(q, 0, plan).stays).contains("run"))
    }
}
