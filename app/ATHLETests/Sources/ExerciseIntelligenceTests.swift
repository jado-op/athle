import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 2.4: what actually happened reaches the plan (reported practice, declined sessions, recent exposure),
/// exercise selection follows the session's purpose, and safety stays authoritative.
final class ExerciseIntelligenceTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()

    private let fullGym: Set<String> = ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "cones",
                                        "kettlebell", "weight-plate", "trap-bar", "low-bar", "step", "mini-band", "slider", "cable-machine",
                                        "lat-pulldown", "foam-roller", "jump-rope", "bumper-plates", "landmine", "hurdle", "ball", "stick", "partner"]
    private let date = Date(timeIntervalSince1970: 1_790_000_000)

    private func day(_ sport: String, phase: SeasonPhase = .offSeason, age: Int = 16, experience: TrainingExperience = .intermediate,
                     practice: PracticeIntensity? = nil, recent: RecentLoad = RecentLoad(), context: ContextSignals = ContextSignals(),
                     gymDay: Bool = true) -> TrainingDay {
        var d = TrainingDay(date: date, phase: phase, age: age, experience: experience,
                            demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: nil),
                            practice: practice, recent: recent, plannedGymDay: gymDay)
        d.context = context
        return d
    }

    private func build(_ day: TrainingDay, sport: String) -> (SessionDecision, GeneratedSession) {
        let decision = SessionPlanner.decide(day)
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil, equipment: fullGym, seed: "test")
        return (decision, SessionBuilder.build(decision, day: day, kit: kit))
    }

    private func yesterday(_ practice: PracticeIntensity, reported: Bool?) -> RecentLoad {
        RecentLoad(days: [DayLoad(daysAgo: 1, practice: practice, practiceReported: reported)])
    }

    // MARK: 1. Yesterday's practice reaches today

    func testReportedPracticeEffortMapsWithoutGuessing() {
        XCTAssertEqual(PracticeReport.intensity(rpe: 8, hard: nil), .hard)
        XCTAssertEqual(PracticeReport.intensity(rpe: 3, hard: nil), .light)
        XCTAssertEqual(PracticeReport.intensity(rpe: 5, hard: 5), .normal, "the 0–10 effort wins over the 1–5")
        XCTAssertEqual(PracticeReport.intensity(rpe: nil, hard: 4), .hard)
        XCTAssertNil(PracticeReport.intensity(rpe: nil, hard: nil), "nothing said = nothing made up")
        XCTAssertNil(PracticeReport.harderThanUsual(rpe: 9, earlier: [5, 5, 6]), "no usual before six rated practices")
        XCTAssertEqual(PracticeReport.harderThanUsual(rpe: 8, earlier: [5, 6, 6, 5, 6, 6]), true)
        XCTAssertEqual(PracticeReport.harderThanUsual(rpe: 7, earlier: [5, 6, 6, 5, 6, 6]), false)
    }

    func testReportedHardPracticeYesterdayTrimsLegVolumeAndJumps() {
        let decision = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: true)))
        XCTAssertTrue(decision.reasons.contains(.hardPracticeYesterday))
        XCTAssertTrue(decision.avoidToday.contains(.highVolumeLowerBody))
        XCTAssertTrue(decision.avoidToday.contains(.highImpact))
        XCTAssertFalse(decision.avoidToday.contains(.heavyLowerBody), "no blanket rest: heavy strength at low volume stays allowed")
        XCTAssertEqual(decision.sessionType, SessionPlanner.decide(day("soccer")).sessionType,
                       "the input is connected without forcing a different kind of workout")
    }

    func testReportedHardPracticeMeansFewerLegSetsNotNoLegs() {
        func lowerSets(_ s: GeneratedSession) -> Int {
            s.items.filter { [.secondaryStrength, .accessory].contains($0.block) && (Self.catalogue.item($0.itemSlug)?.planProfile.isLower ?? false) }
                .reduce(0) { $0 + $1.dose.sets }
        }
        let (_, normal) = build(day("soccer"), sport: "soccer")
        let (_, after) = build(day("soccer", recent: yesterday(.hard, reported: true)), sport: "soccer")
        XCTAssertLessThan(lowerSets(after), lowerSets(normal), "less leg volume after a reported hard practice")
        XCTAssertTrue(after.items.contains { $0.block == .primaryStrength }, "the main lift stays")
    }

    func testExpectedHardPracticeFromTheScheduleAloneChangesNothing() {
        let reported = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: nil)))
        XCTAssertFalse(reported.reasons.contains(.hardPracticeYesterday), "a calendar title is an expectation, not a report")
    }

    func testLegsFreshAnswerLiftsTheCaution() {
        var fresh = ContextSignals()
        fresh.legsFresh = true
        let decision = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: true), context: fresh))
        XCTAssertFalse(decision.reasons.contains(.hardPracticeYesterday), "the athlete's own answer moves the plan")
    }

    func testLegsFreshNeverRelaxesASafetyFloor() {
        var fresh = ContextSignals()
        fresh.legsFresh = true
        fresh.fatigue = [.lower: 3]
        let decision = SessionPlanner.decide(day("soccer", recent: yesterday(.hard, reported: true), context: fresh))
        XCTAssertTrue(decision.avoidToday.contains(.highVolumeLowerBody), "very tired legs stay very tired")
    }

    func testLowLegLoadSportIgnoresHardPracticeForLegs() {
        let decision = SessionPlanner.decide(day("golf", recent: yesterday(.hard, reported: true)))
        XCTAssertFalse(decision.reasons.contains(.hardPracticeYesterday), "a hard range session isn't a leg load")
    }

    func testLightPracticeIsNotCountedAsConditioning() {
        let light = RecentLoad(days: (1...4).map { DayLoad(daysAgo: $0, practice: .light, practiceReported: true) })
        XCTAssertEqual(light.conditioningPracticeDays, 0)
        XCTAssertEqual(light.practiceDays, 4)
    }

    func testCheckInAsksOnceAfterAReportedHardPractice() {
        let now = date
        let questions = AthleteContext.questions([], now: now, hardPractice: .init(harderThanUsual: true))
        XCTAssertEqual(questions.count, 1)
        XCTAssertEqual(questions.first?.question, "How are your legs feeling?")
        XCTAssertEqual(questions.first?.context, "Yesterday's practice was harder than usual.")
        let answered = AthleteContext.legsAnswer(.backToNormal, relatedTo: questions[0].id, now: now)
        XCTAssertTrue(AthleteContext.questions([answered], now: now, hardPractice: .init(harderThanUsual: true)).isEmpty, "asked once")
        XCTAssertTrue(AthleteContext.signals([answered], on: now).legsFresh)
        let tired = AthleteContext.legsAnswer(.veryTired, relatedTo: questions[0].id, now: now)
        XCTAssertEqual(AthleteContext.signals([tired], on: now).lowerFatigue, 3)
        XCTAssertFalse(AthleteContext.signals([tired], on: now).legsFresh)
    }

    func testNoQuestionWithoutAReport() {
        XCTAssertTrue(AthleteContext.questions([], now: date).isEmpty)
    }
}
