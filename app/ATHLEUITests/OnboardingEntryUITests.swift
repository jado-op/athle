import XCTest

/// Each launch uses an empty in-memory store without erasing any existing athlete.
final class OnboardingEntryUITests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-onboardingTestStore", "-ui.language", "en", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["Get started"].waitForExistence(timeout: 20), "Expected first launch")
        return app
    }

    @MainActor
    func testSkipGenderStillRequiresBirthday() {
        let app = launch()
        app.buttons["Get started"].tap()
        XCTAssertTrue(app.staticTexts["What is your gender?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
        app.buttons["Skip"].tap()
        XCTAssertTrue(app.staticTexts["When's your birthday?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
    }

    @MainActor
    func testAnswerStillRequiresBirthday() {
        let app = launch()
        app.buttons["Get started"].tap()
        let choice = app.buttons["Nonbinary"]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        choice.tap()
        let next = app.buttons["Continue"]
        XCTAssertTrue(next.isEnabled)
        next.tap()
        XCTAssertTrue(app.staticTexts["When's your birthday?"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testReturningAthleteGoesStraightToSignIn() {
        let app = launch()
        app.buttons["I already have an account"].tap()
        XCTAssertTrue(app.staticTexts["Welcome back"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue without an account"].exists)
    }
}
