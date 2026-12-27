import XCTest

/// Each launch uses an empty in-memory store without erasing any existing athlete.
final class OnboardingEntryUITests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-onboardingTestStore", "-ui.language", "en", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["Get started"].waitForExistence(timeout: 20), "Expected first launch")
        return app
    }

    /// Welcome, birthday, sport: no question about gender, no account and no terms before the age is known.
    @MainActor
    func testGetStartedAsksOnlyForTheBirthday() {
        let app = launch()
        app.buttons["Get started"].tap()
        XCTAssertTrue(app.staticTexts["When's your birthday?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["What is your gender?"].exists)
        XCTAssertFalse(app.buttons["Continue"].isEnabled, "nothing typed yet")
    }

    @MainActor
    func testABirthdayLeadsStraightToTheSport() {
        let app = launch()
        app.buttons["Get started"].tap()
        let month = app.textFields["Month"]
        XCTAssertTrue(month.waitForExistence(timeout: 5))
        month.tap()
        month.typeText("04")
        app.textFields["Day"].tap()
        app.textFields["Day"].typeText("12")
        app.textFields["Year"].tap()
        app.textFields["Year"].typeText("2006")
        let next = app.buttons["Continue"]
        XCTAssertTrue(next.isEnabled)
        next.tap()
        XCTAssertTrue(app.staticTexts["What's your sport?"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Pick your sport"].isEnabled)
    }

    @MainActor
    func testReturningAthleteGoesStraightToSignIn() {
        let app = launch()
        app.buttons["I already have an account"].tap()
        XCTAssertTrue(app.staticTexts["Welcome back"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue without an account"].exists)
    }
}
