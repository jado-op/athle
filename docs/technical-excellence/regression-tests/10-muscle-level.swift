// Bug 10, issue #44. FAILS at 376c191c: the muscle words use the bare answer, the plan the corrected level.
// Once fixed: move to app/ATHLETests/Sources/MuscleLevelTests.swift and add MuscleLevelTests to the test list in tools/engine-harness.sh. The marked function copies the view's line: call the fixed code there instead.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class MuscleLevelTests: XCTestCase {
    /// COPY of BodyScoresViews.swift:128, `experience: .current`: the saved answer, whenever it was given.
    private func shownStage(age: Int, answer: TrainingExperience, planLevel: TrainingExperience) -> TrainingStage { .of(age: age, experience: answer) }

    /// Answered "I train regularly" at 13, now 14 and not asked again: the plan stays at the starting level until then.
    func testAWeekThatIsFullForThePlanIsFullOnTheMusclePage() {
        func date(_ year: Int, _ month: Int) -> Date { Calendar.current.date(from: DateComponents(year: year, month: month, day: 1))! }
        let planLevel = TrainingExperience.level(answer: .experienced, answeredOn: date(2026, 6), birthDate: date(2012, 9), today: date(2027, 1), hasTrained: true)
        let plan = TrainingStage.of(age: 14, experience: planLevel)
        let shown = shownStage(age: 14, answer: .experienced, planLevel: planLevel)
        let week: [MuscleGroup: Double] = [.quads: 9]
        XCTAssertEqual(WeekBalance.fullRegions(week, stage: plan, phase: .offSeason), [.lower], "the plan rests the legs")
        XCTAssertEqual(WeekBalance.fullRegions(week, stage: shown, phase: .offSeason), [.lower], "the muscle page must not call them ready")
    }
}
