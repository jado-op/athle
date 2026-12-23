import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The four readings on the twin's body: against the athlete's own usual, lit only by the engine's own rule,
/// training and legs never lit, and a check-in word when there is no watch.
final class TwinReadingsTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let now = Date(timeIntervalSince1970: 1_800_014_400) // 2027-01-15 12:00 UTC, a Friday

    private func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))! }
    private func reading(_ kind: TwinReading.Kind, _ input: ReadingsInput) -> TwinReading {
        TwinReadings.build(input, calendar: calendar).first { $0.kind == kind }!
    }

    func testShortNightForTheAthleteLightsSleep() {
        var input = ReadingsInput(now: now)
        input.sleep = Dictionary(uniqueKeysWithValues: (1...20).map { (day(-$0), 7.83) })
        input.sleep[day(0)] = 6.42
        let sleep = reading(.sleep, input)
        XCTAssertTrue(sleep.lit)
        XCTAssertEqual(sleep.latest, 6.42)
        XCTAssertNil(sleep.learning)

        input.sleep[day(0)] = 7.5
        XCTAssertFalse(reading(.sleep, input).lit, "a little under is not short for her")
    }

    /// B110: before this morning's night is known, the night before last isn't shown as last night.
    func testTheNightBeforeLastIsNeverLastNight() {
        var input = ReadingsInput(now: now)
        input.sleep = Dictionary(uniqueKeysWithValues: (2...20).map { (day(-$0), 7.83) })
        input.sleep[day(-1)] = 6
        let sleep = reading(.sleep, input)
        XCTAssertNil(sleep.latest)
        XCTAssertFalse(sleep.lit)
        XCTAssertEqual(sleep.series.last?.value, 6, "it stays in the chart, with its date")
    }

    func testSleepBeforeItsUsualSaysWhatItNeeds() {
        var input = ReadingsInput(now: now)
        input.sleep = Dictionary(uniqueKeysWithValues: (0..<9).map { (day(-$0), 7.0) })
        let sleep = reading(.sleep, input)
        XCTAssertNil(sleep.band)
        XCTAssertEqual(sleep.learning, "9 of 14 nights")
        XCTAssertFalse(sleep.lit)
    }

    func testABigTrainingWeekIsNeverLit() {
        var input = ReadingsInput(now: now)
        input.weeklyMinutes = [300, 320, 360, 340, 900].enumerated().map { TwinPoint(date: day(-(4 - $0.offset) * 7), value: $0.element) }
        let week = reading(.week, input)
        XCTAssertFalse(week.lit)
        XCTAssertEqual(week.latest, 900)
        XCTAssertNil(week.band?.limit)
    }

    func testRaisedHeartMarksOnlyTheTwoMorningsThatMadeIt() {
        var input = ReadingsInput(now: now)
        input.restingHeart = (0..<30).map { TwinPoint(date: day(-$0), value: $0 == 10 ? 70 : ($0 < 2 ? 58 : 52)) }.reversed()
        input.morning = HeartMorning(usual: 52, lastTwo: [58, 58], raised: true, variabilityLow: false)
        let recovery = reading(.recovery, input)
        XCTAssertEqual(recovery.series.filter(\.marked).count, 2, "the single 70 night ten days ago isn't the rule")
        XCTAssertNil(recovery.band?.limit)
        XCTAssertFalse(recovery.lit, "one sign alone stays quiet")
    }

    func testRecoveryLightsOnlyWithTwoSigns() {
        var input = ReadingsInput(now: now)
        XCTAssertFalse(reading(.recovery, input).lit)
        input.morning = HeartMorning(usual: 52, lastTwo: [56, 57], raised: true, variabilityLow: false)
        XCTAssertFalse(reading(.recovery, input).lit, "one sign alone stays quiet")
        input.morning?.variabilityLow = true
        XCTAssertTrue(reading(.recovery, input).lit)
    }

    /// B126: a month of nights, three weeks without the watch, three nights again: the rule reads only what lies in its
    /// 28 days, so the page never says "14 of 14 nights" while it still learns.
    func testLearningCountsOnlyTheNightsTheRuleReads() {
        var input = ReadingsInput(now: now)
        input.restingHeart = ((25...55).map { TwinPoint(date: day(-$0), value: 52) } + (1...3).map { TwinPoint(date: day(-$0), value: 52) })
        input.morning = HeartMorning(usual: nil, lastTwo: [52, 52], raised: false, variabilityLow: false)
        XCTAssertEqual(reading(.recovery, input).learning, "7 of 14 nights")
        input.restingHeart = []
        input.variabilityDays = 9
        XCTAssertEqual(reading(.recovery, input).learning, "9 of 14 nights", "a watch that only gives HRV learns too")
    }

    func testLegsAreNeverLit() {
        var input = ReadingsInput(now: now)
        input.legEpisodes = (1...4).map { TwinPoint(date: day(-$0 * 10), value: 4) }
        let legs = reading(.legs, input)
        XCTAssertFalse(legs.lit)
        XCTAssertEqual(legs.band?.usual, 4)
    }
}
