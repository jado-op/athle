import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The check-in's last page (#40, F055, B067): the first true line, and only what was said or measured.
final class CheckInPagesTests: XCTestCase {
    private typealias Said = CheckInResult.Said

    private func facts(_ change: (inout DayFacts) -> Void = { _ in }) -> DayFacts {
        var f = DayFacts(minute: 8 * 60)
        f.checkedIn = true
        f.workout = DayFacts.Workout(title: "Upper body", minutes: 20)
        change(&f)
        return f
    }

    private func make(_ f: DayFacts, _ said: Said = Said(hours: 8, quality: 4, energy: 4, soreness: 1, stress: 1),
                      _ level: TodayReadiness = .normal, _ reason: String = "", below: Bool = false, before: Int? = 20) -> CheckInResult {
        CheckInResult.make(f, said: said, readiness: (level, reason), belowUsual: below, minutesBefore: before)
    }

    func testTheWordsKeepTheStoredValues() {
        XCTAssertEqual(CheckInWords.sleepQuality.map(\.scale), [1, 3, 4, 5])
        XCTAssertEqual(CheckInWords.energy.map(\.scale), [1, 3, 4, 5])
        XCTAssertEqual(CheckInWords.soreness.map(\.scale), [1, 2, 3, 5])
        XCTAssertEqual(CheckInWords.stress.map(\.scale), [1, 2, 4, 5])
        XCTAssertEqual(CheckInWords.sleepHours.map(\.value), [5.5, 6.5, 7.5, 8.5, 9.5, 0])
    }

    func testSickAndPausedNeverReadLikeAGoodDay() {
        let sick = make(facts { $0.illness = .yes })
        XCTAssertEqual(sick.title, "Rest up")
        XCTAssertNil(sick.workout)
        XCTAssertEqual(make(facts { $0.status = .paused }).title, "Training is paused")
        let chest = make(facts { $0.pain = DayFacts.Pain(today: [.chest], level: .lot) })
        XCTAssertEqual(chest.title, "No training today")
        XCTAssertNil(chest.workout)
        // Sick wins over pain and over a bad night.
        XCTAssertEqual(make(facts { $0.illness = .yes; $0.pain = DayFacts.Pain(today: [.knee], level: .some) }, Said(energy: 1), .recovery).title, "Rest up")
    }

    func testPainThenNotSure() {
        let pain = make(facts { $0.pain = DayFacts.Pain(today: [.knee], level: .some); $0.illness = .unsure })
        XCTAssertEqual(pain.kind, .pain)
        XCTAssertEqual(pain.title, "Your workout leaves out what hurts")
        XCTAssertEqual(pain.workout?.minutes, 20)
        XCTAssertEqual(make(facts { $0.illness = .unsure }).title, "Light today")
        // Nothing left to train: it doesn't talk about a workout.
        XCTAssertEqual(make(facts { $0.pain = DayFacts.Pain(today: [.knee], level: .some); $0.workout = nil }).kind, .day)
    }

    func testLowerSaysOnlyWhatWasSaid() {
        let first = make(facts(), Said(hours: 8, quality: 4, energy: 1), .reduced, "Your energy is low, so today is a bit lighter.", before: 30)
        XCTAssertEqual(first.title, "Go lighter today")
        XCTAssertEqual(first.line, "You said you feel low.")
        XCTAssertEqual(first.workout?.was, 30)
        XCTAssertEqual(make(facts(), Said(energy: 1, hasUsual: true), .reduced, below: true).line, "You feel lower than your usual.")
        XCTAssertEqual(make(facts(), Said(soreness: 5), .reduced).line, "You said you're very sore.")
        // An assumed usual is never put into the athlete's mouth.
        XCTAssertEqual(make(facts(), Said(hasUsual: true), .reduced, "Yesterday was very hard, so today is a bit lighter.").line,
                       "Yesterday was very hard, so today is a bit lighter.")
        let very = make(facts(), Said(hours: 5.5, quality: 1, energy: 1), .recovery)
        XCTAssertEqual(very.title, "Take it easy today")
        XCTAssertEqual(very.line, "Short sleep · Low energy")
    }

    func testAnOrdinaryMorning() {
        let plain = make(facts())
        XCTAssertEqual(plain.title, "Train as planned")
        XCTAssertNil(plain.workout?.was, "the same length isn't a change")
        XCTAssertEqual(make(facts { $0.workout = nil }).title, "Rest day")
        let practice = make(facts { $0.practice = DayFacts.Practice(start: 16 * 60, end: 18 * 60) })
        XCTAssertEqual(practice.kind, .day)
        XCTAssertTrue(practice.title.hasPrefix("Practice at"))
        XCTAssertEqual(make(facts { $0.games = [DayFacts.Game(id: "g", start: 15 * 60)]; $0.workout = nil }).kind, .day)
    }

    func testABodySignKeepsEnergyOpen() {
        XCTAssertEqual(CheckInDifferent.open([], heartSign: true), [.energy])
        XCTAssertEqual(CheckInDifferent.open([.sleep], heartSign: false), [.sleep])
        XCTAssertFalse(CheckInDifferent.shown(legsAsked: true).contains(.soreness))
        XCTAssertEqual(CheckInDifferent.allCases.map(\.answerName), ["sleepQuality", "energy", "soreness", "mood"])
    }

    func testTheShortCheckInShips() {
        XCTAssertTrue(NowCard.shortCheckInShips)
        XCTAssertEqual(NowCard.checkInLine, "A few quick questions. Then your training fits you.")
    }
}
