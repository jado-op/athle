import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The questions about the athlete: three first, a tapped answer alone, and nothing is lost or asked for nothing (F109, B142).
final class IntakeRoundsTests: XCTestCase {
    private let questions = AcademyContent.intake
    private func ids(_ answers: [String: String], nights: Int = 0, only: String? = nil) -> [String] {
        IntakeRounds.round(questions, answers: answers, nights: nights, only: only).map(\.id)
    }

    func testTheFirstThreeComeFirst() {
        XCTAssertEqual(ids([:]), ["pressure", "mistake", "confidence"])
        XCTAssertEqual(ids(["pressure": "tense"]), ["pressure", "mistake", "confidence"], "back to a round begun before")
    }

    func testATappedAnswerOpensAloneAlsoFromADraft() {
        XCTAssertEqual(ids(["pressure": "tense"], only: "pressure"), ["pressure"])
        XCTAssertEqual(ids(["drive": "team"], only: "goal"), ["goal"])
    }

    func testThenTheOthersThatAreOpen() {
        let start = ["pressure": "tense", "mistake": "reset", "confidence": "form"]
        let rest = ids(start)
        XCTAssertFalse(rest.contains("pressure"))
        XCTAssertTrue(rest.contains("drive") && rest.contains("sleep"))
        XCTAssertFalse(ids(start, nights: 14).contains("sleep"), "the usual sleep is known: nobody is asked")
        let all = Dictionary(uniqueKeysWithValues: questions.map { ($0.id, "x") })
        XCTAssertEqual(ids(all).count, questions.count, "all answered: everything can be changed")
    }

    func testDraftAnswersCount() {
        var state = AcademyState()
        state = AcademyStore.savingDraft(["mistake": "replay"], at: "confidence", in: state, date: .now)
        XCTAssertEqual(IntakeRounds.answers(state), ["mistake": "replay"])
        XCTAssertEqual(IntakeRounds.open(questions, answers: IntakeRounds.answers(state), nights: 0).map(\.id), ["pressure", "confidence"])
        let done = AcademyStore.answering(["pressure": "tense"], in: state, at: .now)
        XCTAssertEqual(done.intake, ["mistake": "replay", "pressure": "tense"], "answers of the open draft aren't lost")
    }

    /// Skipping everything is "Not now": the button stays.
    func testNothingAnsweredIsNotDone() {
        let state = AcademyStore.answering(["pressure": "", "mistake": ""], in: AcademyState(), at: .now)
        XCTAssertNil(state.intakeDoneAt)
        XCTAssertNotNil(AcademyStore.answering(["pressure": "tense"], in: state, at: .now).intakeDoneAt)
    }
}
