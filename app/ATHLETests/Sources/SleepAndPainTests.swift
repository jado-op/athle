import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Two behaviours found in Project Zero (N24, N25), kept as they are TODAY so they can only change on purpose.
/// Neither is a target: `docs/project-one/sleep-and-pain/README.md` says what is open and who decides.
final class SleepAndPainTests: XCTestCase {
    private let fine = MorningAnswers(sleepQuality: 4, sleepHours: 8.5, energy: 4, soreness: 2, stress: 2)

    private func level(_ answers: MorningAnswers?, night: Double?, average: Double?) -> ReadinessLevel {
        ReadinessLevel(ReadinessRule.readiness(answers: answers, personalBand: nil, pain: nil, yesterday: nil,
                                               measuredSleep: MeasuredSleep(lastNight: night, average: average))?.level)
    }

    private func planned(_ change: (inout TrainingDay) -> Void) -> SessionDecision {
        var day = TrainingDay(date: Date(timeIntervalSince1970: 1_790_000_000), phase: .inSeason, age: 16, experience: .intermediate,
                              demands: SportDemandsTable.demands(sport: nil, position: nil),
                              daysToNextGame: 4, daysSinceLastGame: 3, plannedGymDay: false)
        change(&day)
        return SessionPlanner.decide(day)
    }

    // MARK: N24

    func testAShortNightTheWatchSawOnlyCountsWithACheckIn() {
        XCTAssertEqual(level(fine, night: 5.5, average: 7.5), .belowNormal)
        XCTAssertEqual(level(nil, night: 5.5, average: 7.5), .normal, "open (N24): the same night, nobody answered")
        XCTAssertEqual(level(fine, night: 7, average: 6.2), .belowNormal)
        XCTAssertEqual(level(nil, night: 7, average: 6.2), .normal, "open (N24): the same short nights, nobody answered")
    }

    /// These hold whatever is decided.
    func testAVeryShortNightCountsWithoutACheckInAndAGoodOneChangesNothing() {
        XCTAssertEqual(level(nil, night: 4.5, average: 7.2), .belowNormal)
        XCTAssertEqual(level(nil, night: 8, average: 8), .normal)
        XCTAssertEqual(level(nil, night: nil, average: nil), .normal, "no watch: nothing is known, nothing is made up")
    }

    /// Everything that asked for the level is kept, so the plan can name it.
    func testTheRuleSaysWhatAskedForTheLevel() {
        let knee = PainReport(day: "", areas: [.knee], level: .little)
        func causes(_ answers: MorningAnswers?, pain: PainReport? = nil, night: Double? = nil) -> Set<ReadinessCause>? {
            ReadinessRule.decided(answers: answers, personalBand: nil, pain: pain, yesterday: nil,
                                  measuredSleep: night.map { MeasuredSleep(lastNight: $0, average: nil) })?.causes
        }
        XCTAssertEqual(causes(nil, pain: knee), [.pain])
        XCTAssertEqual(causes(fine, pain: knee), [.pain], "a good check-in didn't make the day lighter")
        XCTAssertEqual(causes(nil, night: 4.5), [.shortNight])
        XCTAssertEqual(causes(MorningAnswers(sleepQuality: 4, sleepHours: 8, energy: 2, soreness: 2, stress: 2), pain: knee), [.pain, .checkIn])
        XCTAssertEqual(causes(fine), [.checkIn])
        XCTAssertNil(causes(nil))
    }

    // MARK: N25

    func testARecoveryLevelPutsASessionOnADayWithoutOne() {
        XCTAssertEqual(planned { $0.practice = .normal }.sessionType, .rest, "practice only: nothing is added")
        XCTAssertEqual(planned { $0.practice = .normal; $0.readiness = .low }.sessionType, .mobility, "open (N25)")
        XCTAssertEqual(planned { $0.readiness = .low }.sessionType, .recovery, "open (N25)")
    }

    func testOnlyTheMiddlePainAnswerDoesIt() {
        func level(_ pain: PainLevel) -> ReadinessLevel {
            ReadinessLevel(ReadinessRule.readiness(answers: fine, personalBand: nil, pain: PainReport(day: "", areas: [.knee], level: pain), yesterday: nil)?.level)
        }
        func allowed(_ pain: PainLevel) -> Bool {
            var facts = PlanningContext()
            facts.painToday = PainReport(day: "", areas: [.knee], level: pain)
            facts.checkedInToday = true
            return PlanningRules.evaluate(facts).decision.allowsAddedTraining
        }
        XCTAssertEqual(level(.little), .belowNormal)
        XCTAssertEqual(level(.some), .low)
        XCTAssertTrue(allowed(.some))
        XCTAssertFalse(allowed(.lot), "a lot of pain: no training at all")
    }
}
