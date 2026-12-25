import XCTest

/// Two questions Home asks rarely (Project Zero 3B): the reason after reps were missing twice, and the next season. The rules
/// are tested in `LiftStandingTests` and `NextSeasonTests`; this is the way there. Demo data, the cards put up by a launch argument.
final class HomeOffersUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-tab", "today"] + arguments
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func show(_ element: XCUIElement, in app: XCUIApplication, _ what: String) {
        _ = element.waitForExistence(timeout: 30)
        for _ in 0..<12 where !(element.exists && element.isHittable) { app.swipeUp() }
        XCTAssertTrue(element.exists && element.isHittable, what)
    }

    func testTheReasonIsOptionalAndTheWeightIsTheAthletesOwn() {
        let app = launch("-liftQuestion")
        let heavy = app.buttons["Too heavy"].firstMatch
        show(heavy, in: app, "the question is on Home")
        show(app.buttons["Skip"].firstMatch, in: app, "it can be skipped")
        screenshot(app, "lift-question")
        heavy.tap()
        let use = app.buttons["Use this weight"].firstMatch
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        show(use, in: app, "the weight can be confirmed")
        screenshot(app, "lift-question-weight")
        use.tap()
        XCTAssertTrue(use.waitForNonExistence(timeout: 10), "answered, still asking")
    }

    /// Seen in pictures (25 December): with large text the answers ran off the right edge.
    func testLargeTextKeepsTheAnswersOnTheScreen() {
        let app = launch("-liftQuestion", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        show(app.buttons["Too heavy"].firstMatch, in: app, "the question is on Home")
        let edge = app.windows.firstMatch.frame.maxX
        for title in ["Too heavy", "I was unusually tired", "Something hurt", "I recorded it incorrectly"] {
            let answer = app.buttons[title].firstMatch
            show(answer, in: app, title)
            XCTAssertLessThanOrEqual(answer.frame.maxX, edge, "\(title) runs off the screen")
        }
        screenshot(app, "lift-question-large")
    }

    func testTheNextSeasonIsOnlyOffered() {
        let app = launch("-nextSeason")
        let edit = app.buttons["Change the dates"].firstMatch
        show(edit, in: app, "the next season is offered on Home")
        let later = app.buttons["Not sure yet"].firstMatch
        show(later, in: app, "it can wait")
        screenshot(app, "next-season")
        edit.tap()
        XCTAssertTrue(app.staticTexts["Season dates"].waitForExistence(timeout: 15))
        screenshot(app, "next-season-dates")
        app.buttons["Close"].firstMatch.tap()
        show(later, in: app, "closed without saving: the offer is still there")
        later.tap()
        XCTAssertTrue(later.waitForNonExistence(timeout: 10), "\"Not sure yet\", still asking")
    }
}
