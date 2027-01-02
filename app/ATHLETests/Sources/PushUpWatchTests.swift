import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The Watch's "+10" taps reach the phone as a running total per day (owner, 2026-12-11: the new Watch app):
/// the phone counts only the difference, so a repeated or late message never counts push-ups twice.
final class PushUpWatchTests: XCTestCase {
    private func defaults() -> UserDefaults {
        let name = "PushUpWatchTests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    func testCountsOnlyTheDifference() {
        let d = defaults()
        PushUpStore.applyWatch(total: 20, on: "2026-12-11", d)
        XCTAssertEqual(PushUpStore.load(d).count(on: "2026-12-11"), 20)
        // The same total again (a repeated message): nothing new.
        PushUpStore.applyWatch(total: 20, on: "2026-12-11", d)
        XCTAssertEqual(PushUpStore.load(d).count(on: "2026-12-11"), 20)
        PushUpStore.applyWatch(total: 40, on: "2026-12-11", d)
        XCTAssertEqual(PushUpStore.load(d).count(on: "2026-12-11"), 40)
        XCTAssertEqual(PushUpStore.watchTaps(on: "2026-12-11", d), 40)
    }

    func testTakeBackOnTheWatchTakesBackOnThePhone() {
        let d = defaults()
        var log = PushUpLog()
        log.add(30, on: "2026-12-11")  // taps on the phone itself
        PushUpStore.save(log, d)
        PushUpStore.applyWatch(total: 20, on: "2026-12-11", d)
        PushUpStore.applyWatch(total: 10, on: "2026-12-11", d)
        XCTAssertEqual(PushUpStore.load(d).count(on: "2026-12-11"), 40)
    }

    func testTakeBackOnTheWatchReachesWhatThePhoneCounted() {
        let d = defaults()
        let day = "2026-12-11"
        var log = PushUpLog()
        log.add(20, on: day)  // tapped on the phone
        PushUpStore.save(log, d)
        func watch(_ total: Int) -> Int {
            PushUpStore.watchShows(phone: PushUpStore.load(d).count(on: day), total: total, countedByPhone: PushUpStore.watchTaps(on: day, d))
        }
        // -10 on the Watch: its running total goes below zero, and both show 10.
        XCTAssertEqual(watch(-10), 10)
        PushUpStore.applyWatch(total: -10, on: day, d)
        XCTAssertEqual(PushUpStore.load(d).count(on: day), 10)
        XCTAssertEqual(PushUpStore.watchTaps(on: day, d), -10)
        XCTAssertEqual(watch(-10), 10)
        // The same message again changes nothing; the next +10 counts.
        PushUpStore.applyWatch(total: -10, on: day, d)
        XCTAssertEqual(PushUpStore.load(d).count(on: day), 10)
        PushUpStore.applyWatch(total: 0, on: day, d)
        XCTAssertEqual(PushUpStore.load(d).count(on: day), 20)
        XCTAssertEqual(watch(0), 20)
    }

    func testAWatchThatStartsOverGoesOnFromThePhonesCount() {
        let d = defaults()
        let day = "2026-12-11"
        PushUpStore.applyWatch(total: 20, on: day, d)
        // The Watch app was installed again: nothing of its own, the phone already has 20 from it.
        let total = PushUpStore.watchTotal(own: nil, countedByPhone: PushUpStore.watchTaps(on: day, d))
        XCTAssertEqual(PushUpStore.watchShows(phone: 20, total: total, countedByPhone: 20), 20)
        PushUpStore.applyWatch(total: total + 10, on: day, d)
        XCTAssertEqual(PushUpStore.load(d).count(on: day), 30)
        XCTAssertEqual(PushUpStore.watchTotal(own: 0, countedByPhone: 20), 0, "its own count wins")
    }

    func testDaysAreKeptApart() {
        let d = defaults()
        PushUpStore.applyWatch(total: 10, on: "2026-12-10", d)
        PushUpStore.applyWatch(total: 10, on: "2026-12-11", d)
        XCTAssertEqual(PushUpStore.load(d).count(on: "2026-12-10"), 10)
        XCTAssertEqual(PushUpStore.load(d).count(on: "2026-12-11"), 10)
    }
}
