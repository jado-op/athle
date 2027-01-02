// Bug 1, issue #44. `WatchStartTodayTests` FAILS at 1e25c4db: on an evening without a check-in the Watch opens the workout without the two questions.
// `WatchStartStepTests` PASSES: it tests the proposed `WatchStartStep` (see SAFETY-PREPARATION.md), which is connected nowhere yet.
// Once fixed: move `WatchStartStep` to app/Shared/Sources/TrainingGate.swift, the tests to app/ATHLETests/Sources/WatchStartStepTests.swift and add WatchStartStepTests to the test list in tools/engine-harness.sh.
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Proposal: the one answer to "the athlete tapped Start on the Watch".
enum WatchStartStep: Equatable {
    /// Nothing starts, in the gate's own words.
    case blocked(String)
    /// The two questions first.
    case ask
    /// Something was told here that today's plan doesn't include yet: nothing opens until a newer plan arrives.
    case waitForPlan
    case open

    /// `blocked`: `WatchPain.start(plan).blocked`. `changedAt`: when an answer here asked for another workout (pain, "not sure").
    /// `planMadeAt`: `WatchTodayPayload.day`.
    static func of(blocked: String?, questionsDue: Bool, changedAt: Date?, planMadeAt: Date) -> WatchStartStep {
        if let blocked { return .blocked(blocked) }
        if questionsDue { return .ask }
        if let changedAt, planMadeAt <= changedAt { return .waitForPlan }
        return .open
    }
}

final class WatchStartTodayTests: XCTestCase {
    private func store() -> UserDefaults {
        let name = "watch-start-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    /// COPY of AthleWatchApp.swift `askCheckIn:` and WatchHomePages.swift `if !askCheckIn`: Start stands there and opens the workout at once.
    private func startOpensAtOnce(checkedIn: Bool, hour: Int) -> Bool {
        let isEvening = hour >= 18
        let askCheckIn = !checkedIn && !isEvening
        return !askCheckIn
    }

    func testStartNeverOpensWhileTheQuestionsAreDue() {
        for hour in [7, 17, 18, 21, 23] {
            for checkedIn in [true, false] {
                let due = StartQuestions.isDue(checkedInToday: checkedIn, resuming: false, held: false, store())
                XCTAssertFalse(due && startOpensAtOnce(checkedIn: checkedIn, hour: hour), "\(hour):00, checked in: \(checkedIn)")
            }
        }
    }

    /// When this fails the views have changed: the copy above is out of date.
    func testTheCopyIsStillTheViewsRule() throws {
        let app = try source("app/ATHLEWatch/Sources/AthleWatchApp.swift"), pages = try source("app/ATHLEWatch/Sources/WatchHomePages.swift")
        XCTAssertTrue(app.contains("askCheckIn: !checkedInToday && !isEvening"))
        XCTAssertTrue(app.contains("component(.hour, from: .now) >= 18"))
        XCTAssertTrue(app.contains("onStart: { if WatchPain.start(payload).blocked == nil { showingSession = true } }"))
        XCTAssertTrue(pages.contains("if !askCheckIn {\n                        Button(action: onStart)"))
    }
}

final class WatchStartStepTests: XCTestCase {
    private let made = Date(timeIntervalSince1970: 1_798_000_000)

    func testAHoldComesBeforeEverything() {
        XCTAssertEqual(WatchStartStep.of(blocked: "Training is paused until a doctor clears you.", questionsDue: true, changedAt: made, planMadeAt: made),
                       .blocked("Training is paused until a doctor clears you."))
    }

    func testTheQuestionsComeBeforeTheWorkoutAtAnyHour() {
        XCTAssertEqual(WatchStartStep.of(blocked: nil, questionsDue: true, changedAt: nil, planMadeAt: made), .ask)
        XCTAssertEqual(WatchStartStep.of(blocked: nil, questionsDue: false, changedAt: nil, planMadeAt: made), .open)
    }

    /// "Not sure" makes the day light on the iPhone. Without the iPhone the old workout must not open on the second tap.
    func testAnAnswerThatChangesTheWorkoutWaitsForTheNewPlan() {
        let answered = made.addingTimeInterval(60)
        XCTAssertEqual(WatchStartStep.of(blocked: nil, questionsDue: false, changedAt: answered, planMadeAt: made), .waitForPlan)
        XCTAssertEqual(WatchStartStep.of(blocked: nil, questionsDue: false, changedAt: answered, planMadeAt: answered.addingTimeInterval(1)), .open)
    }

    /// Kept as it is: "sick" and a head or the chest said here block on the wrist alone, without the iPhone.
    func testWhatTheGateAlreadyHolds() {
        for area in [PainArea.head, .chest] {
            XCTAssertNotNil(WatchGate.start(loads: [["knee"]], hold: nil, reported: [area], reportedAt: 2, acknowledged: 1).blocked)
        }
        var facts = PlanningContext()
        facts.illness = .yes
        XCTAssertNotNil(TrainingGate.hold(PlanningRules.evaluate(facts), sickToday: false))
    }
}

/// A file of the app, found from this one; skipped where the repository isn't there.
private func source(_ path: String) throws -> String {
    var root = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
    for _ in 0..<4 { root.deleteLastPathComponent() }
    guard let text = try? String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) else { throw XCTSkip("\(path) isn't here") }
    return text
}
