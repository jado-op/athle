import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class ReadinessEngineTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)
    private let referenceNow = Date(timeIntervalSince1970: 1_760_000_000) // fixed, so tests never depend on "today"

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: referenceNow)!
    }

    func testFewerThanSevenDaysOfHistoryProducesNoBandAtAll() {
        // §11: "before that, the app shows the raw answers... rather than
        // inventing a score from nothing." 6 days is one short of the
        // 7-day minimum, even though every one of them is a rough day.
        let history = (1...6).map {
            CheckInAnswers(date: day(-$0), sleepQuality: 1, soreness: 5, energy: 1, stress: 5)
        }
        let today = CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 5, energy: 1, stress: 5)
        let result = ReadinessEngine.score(today: today, history: history, now: referenceNow, calendar: calendar)
        XCTAssertNil(result)
    }

    func testHistoryOlderThanTwentyEightDaysDoesNotCountTowardsTheMinimum() {
        let staleHistory = (30...40).map {
            CheckInAnswers(date: day(-$0), sleepQuality: 4, soreness: 2, energy: 4, stress: 2)
        }
        let today = CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 5, energy: 1, stress: 5)
        let result = ReadinessEngine.score(today: today, history: staleHistory, now: referenceNow, calendar: calendar)
        XCTAssertNil(result, "11 days of history all sit outside the trailing 28-day window, so none of it should count")
    }

    /// §21's acceptance test, named directly in the build plan: "The
    /// athlete who always sleeps six hours must not read red every day —
    /// this is the test that proves baselines are personal." A history
    /// with zero variance on every metric means there is nothing to
    /// detect a deviation FROM, so a day that matches it exactly must
    /// never read red — a population norm would flag this athlete's
    /// habitual low score every single morning; a personal baseline must not.
    func testAnAthleteAtTheirOwnConsistentNormalIsNeverFlaggedRed() {
        let history = (1...10).map { i in
            CheckInAnswers(date: day(-i), sleepQuality: 2, soreness: 3, energy: 3, stress: 3)
        }
        let today = CheckInAnswers(date: day(0), sleepQuality: 2, soreness: 3, energy: 3, stress: 3)
        let result = ReadinessEngine.score(today: today, history: history, now: referenceNow, calendar: calendar)
        XCTAssertEqual(result?.band, .green)
        XCTAssertEqual(result?.z, 0)
    }

    func testASharpDropAcrossEveryMetricReadsRed() {
        // mean 3.5/std 0.5 for sleep+energy, mean 2.5/std 0.5 for
        // soreness+stress — today is 5 standard deviations worse on all
        // four, a clear, unambiguous bad day.
        let history = (0..<10).map { i -> CheckInAnswers in
            let high = i.isMultiple(of: 2)
            return CheckInAnswers(
                date: day(-(i + 1)), sleepQuality: high ? 4 : 3, soreness: high ? 3 : 2,
                energy: high ? 4 : 3, stress: high ? 3 : 2
            )
        }
        let today = CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 5, energy: 1, stress: 5)
        let result = ReadinessEngine.score(today: today, history: history, now: referenceNow, calendar: calendar)
        XCTAssertEqual(result?.band, .red)
        XCTAssertEqual(result?.z ?? 0, -5, accuracy: 0.001)
    }

    func testAMildDipOnSomeMetricsReadsAmberNotRed() {
        // Sleep and energy have real spread (mean 3, std 1); soreness and
        // stress are perfectly consistent (std 0: an assumed one-point swing,
        // and today sits right at it, so their z is 0). Today matches baseline on soreness/stress
        // but comes in one full standard deviation low on sleep/energy —
        // a real but partial dip, not the across-the-board crash above.
        let history = (0..<10).map { i -> CheckInAnswers in
            let low = i.isMultiple(of: 2)
            return CheckInAnswers(
                date: day(-(i + 1)), sleepQuality: low ? 2 : 4, soreness: 3,
                energy: low ? 2 : 4, stress: 3
            )
        }
        let today = CheckInAnswers(date: day(0), sleepQuality: 2, soreness: 3, energy: 2, stress: 3)
        let result = ReadinessEngine.score(today: today, history: history, now: referenceNow, calendar: calendar)
        XCTAssertEqual(result?.band, .amber)
        XCTAssertEqual(result?.z ?? 0, -0.5, accuracy: 0.001)
    }

    func testAGoodDayReadsGreen() {
        let history = (1...10).map { i in
            CheckInAnswers(date: day(-i), sleepQuality: 3, soreness: 3, energy: 3, stress: 3)
        }
        let today = CheckInAnswers(date: day(0), sleepQuality: 4, soreness: 2, energy: 4, stress: 2)
        let result = ReadinessEngine.score(today: today, history: history, now: referenceNow, calendar: calendar)
        // Zero variance in this history: each item gets the assumed
        // one-point swing, so a better day reads better — never worse than green.
        XCTAssertEqual(result?.band, .green)
    }

    /// A week of the same answers, then sleep two points worse: that's a dip,
    /// not "nothing changed" (the assumed one-point swing for a history that
    /// never moved). One point off stays green; one item alone never makes red.
    func testADipAfterIdenticalAnswersStillShows() {
        let history = (1...7).map { i in
            CheckInAnswers(date: day(-i), sleepQuality: 3, soreness: 2, energy: 3, stress: 1)
        }
        func score(_ answers: CheckInAnswers) -> (band: ReadinessBand, z: Double)? {
            ReadinessEngine.score(today: answers, history: history, now: referenceNow, calendar: calendar)
        }
        let dip = score(CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 2, energy: 3, stress: 1))
        XCTAssertEqual(dip?.band, .amber)
        XCTAssertEqual(dip?.z ?? 0, -0.5, accuracy: 0.001)
        XCTAssertEqual(score(CheckInAnswers(date: day(0), sleepQuality: 2, soreness: 2, energy: 3, stress: 1))?.band, .green)
        XCTAssertEqual(score(CheckInAnswers(date: day(0), sleepQuality: 3, soreness: 2, energy: 3, stress: 5))?.band, .amber,
                       "stress 1 → 5 alone: amber, not red")
    }

    /// Four steady weeks with one earlier one-point wobble: the spread is tiny
    /// (about 0.2), and dividing by it made a one-point dip read red. It's read
    /// like a history that never moved: one point off stays green, and one item
    /// alone never makes red.
    func testOneEarlierWobbleDoesntMakeADipRed() {
        let history = (1...27).map { i in
            CheckInAnswers(date: day(-i), sleepQuality: i == 12 ? 3 : 4, soreness: 2, energy: 4, stress: 2)
        }
        func score(_ answers: CheckInAnswers) -> (band: ReadinessBand, z: Double)? {
            ReadinessEngine.score(today: answers, history: history, now: referenceNow, calendar: calendar)
        }
        XCTAssertEqual(score(CheckInAnswers(date: day(0), sleepQuality: 3, soreness: 2, energy: 4, stress: 2))?.band, .green)
        let crash = score(CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 2, energy: 4, stress: 2))
        XCTAssertEqual(crash?.band, .amber, "one item alone: amber at most")
        XCTAssertEqual(crash?.z ?? 0, -0.5, accuracy: 0.001)
    }

    // MARK: K14, one-tap mornings

    private func usualHistory(_ days: ClosedRange<Int>) -> [CheckInAnswers] {
        days.map { CheckInAnswers(date: day(-$0), sleepQuality: $0 % 2 == 0 ? 4 : 3, soreness: 2, energy: $0 % 3 == 0 ? 3 : 4, stress: 2) }
    }

    func testOneTapMorningsCountTowardsTheSeven() {
        let today = CheckInAnswers(date: day(0), sleepQuality: 3, soreness: 2, energy: 4, stress: 2)
        func scored(_ full: Int, _ oneTap: Int) -> Bool {
            ReadinessEngine.score(today: today, history: full == 0 ? [] : usualHistory(1...full), oneTapMornings: oneTap, now: referenceNow, calendar: calendar) != nil
        }
        XCTAssertFalse(scored(3, 3))
        XCTAssertTrue(scored(3, 4))
        XCTAssertTrue(scored(7, 0))
        XCTAssertFalse(scored(2, 20), "at least three answered in full")
        XCTAssertFalse(scored(6, 0))
    }

    func testOneTapMorningsNeverMoveTheSpread() {
        let today = CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 5, energy: 1, stress: 5)
        let without = ReadinessEngine.score(today: today, history: usualHistory(1...8), now: referenceNow, calendar: calendar)
        let with = ReadinessEngine.score(today: today, history: usualHistory(1...8), oneTapMornings: 19, now: referenceNow, calendar: calendar)
        XCTAssertEqual(without?.z, with?.z)
    }

    /// The simulation the decision asks for: made-up athletes with their own usual, mornings drawn around it. A usual read
    /// from three to six full mornings plus one taps must not call an ordinary morning low much more often than one read
    /// from seven full mornings, and it must still see a clearly bad one.
    func testSimulatedMorningsStayHonest() {
        var seed: UInt64 = 42
        func random() -> Double {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(seed >> 11) / Double(1 << 53)
        }
        func near(_ usual: Int, _ scale: [Int]) -> Int {
            let at = scale.firstIndex(of: usual) ?? 0, roll = random()
            return scale[min(scale.count - 1, max(0, roll < 0.2 ? at - 1 : roll > 0.8 ? at + 1 : at))]
        }
        let felt = [1, 3, 4, 5], sore = [1, 2, 3, 5], stress = [1, 2, 4, 5]
        func run(full: Int, oneTap: Int) -> (amber: Double, red: Double, missed: Double) {
            var amber = 0, red = 0, missed = 0
            for _ in 0..<4000 {
                let usual = (felt[1 + Int(random() * 2)], sore[Int(random() * 2)], felt[1 + Int(random() * 2)], stress[Int(random() * 2)])
                func morning(_ back: Int) -> CheckInAnswers {
                    CheckInAnswers(date: day(-back), sleepQuality: near(usual.0, felt), soreness: near(usual.1, sore), energy: near(usual.2, felt), stress: near(usual.3, stress))
                }
                let history = (1...full).map { morning($0) }
                let band = ReadinessEngine.score(today: morning(0), history: history, oneTapMornings: oneTap, now: referenceNow, calendar: calendar)?.band
                if band == .amber { amber += 1 } else if band == .red { red += 1 }
                let bad = CheckInAnswers(date: day(0), sleepQuality: 1, soreness: 5, energy: 1, stress: 5)
                if ReadinessEngine.score(today: bad, history: history, oneTapMornings: oneTap, now: referenceNow, calendar: calendar)?.band == .green { missed += 1 }
            }
            return (Double(amber) / 4000, Double(red) / 4000, Double(missed) / 4000)
        }
        let seven = run(full: 7, oneTap: 0)
        for full in 3...6 {
            let mixed = run(full: full, oneTap: 7 - full)
            print("K14 full \(full) one tap \(7 - full): amber \(mixed.amber) red \(mixed.red) missed \(mixed.missed) | seven full: amber \(seven.amber) red \(seven.red) missed \(seven.missed)")
            XCTAssertLessThan(mixed.red, seven.red + 0.05)
            XCTAssertLessThan(mixed.amber, seven.amber + 0.08)
            XCTAssertEqual(mixed.missed, 0, accuracy: 0.01)
        }
    }
}
