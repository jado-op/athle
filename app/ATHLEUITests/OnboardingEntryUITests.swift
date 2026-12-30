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

    /// The page after "Build my plan" shows what today really is. It was skipped once: the root view took the saved sport for a
    /// finished setup.
    @MainActor
    func testBuildingThePlanShowsTheFirstWorkoutBeforeHome() {
        let app = launch()
        app.buttons["Get started"].tap()
        let month = app.textFields["Month"]
        XCTAssertTrue(month.waitForExistence(timeout: 5))
        for (field, digits) in [("Month", "04"), ("Day", "12"), ("Year", "2006")] {
            app.textFields[field].tap()
            app.textFields[field].typeText(digits)
        }
        app.buttons["Continue"].tap()
        let sport = app.buttons["sport.soccer"].firstMatch
        XCTAssertTrue(sport.waitForExistence(timeout: 10))
        sport.tap()
        app.buttons["Continue"].tap()
        let unsure = app.buttons["Not sure"]
        XCTAssertTrue(unsure.waitForExistence(timeout: 5))
        unsure.tap()
        app.buttons["Continue"].tap()
        let place = app.buttons["place.none"]
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        place.tap()
        app.buttons["Continue"].tap()
        let noDays = app.buttons["No fixed days"]
        XCTAssertTrue(noDays.waitForExistence(timeout: 5))
        noDays.tap()
        let noGame = app.buttons["No"]
        XCTAssertTrue(noGame.waitForExistence(timeout: 5))
        noGame.tap()
        app.buttons["Build my plan"].tap()
        // By the clock of the machine: a workout in the day, "You're all set" late in the evening. Both lead to Home.
        let look = app.buttons["Look around first"], home = app.buttons["Go to Home"]
        let either = NSPredicate { _, _ in look.exists || home.exists }
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: either, object: nil)], timeout: 25), .completed)
        XCTAssertFalse(app.buttons["Campus"].exists, "Home stays closed until the athlete goes there")
        (look.exists ? look : home).tap()
        XCTAssertTrue(app.buttons["Campus"].waitForExistence(timeout: 20), "then Home")
    }

    @MainActor
    func testReturningAthleteGoesStraightToSignIn() {
        let app = launch()
        app.buttons["I already have an account"].tap()
        XCTAssertTrue(app.staticTexts["Welcome back"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue without an account"].exists)
    }
}
