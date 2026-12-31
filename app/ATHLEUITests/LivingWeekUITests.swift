import XCTest

/// The setup built around the athlete's week (Project 2C), switched on by a launch argument: every build shows the setup from
/// before. Empty in-memory store; only an invented athlete.
final class LivingWeekUITests: XCTestCase {
    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-onboardingTestStore", "-onboarding.livingWeek", "YES", "-ui.language", "en", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["welcome.start"].waitForExistence(timeout: 20), "Expected first launch")
        return app
    }

    /// "2026-12-30", as the days of the week are named inside the app.
    private func key(_ offset: Int) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let date = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: .now)) ?? .now
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    @MainActor
    private func day(_ app: XCUIApplication, _ offset: Int) -> XCUIElement { app.buttons["living.\(key(offset))"] }

    @MainActor
    private func value(_ element: XCUIElement) -> String { element.value as? String ?? "" }

    @MainActor
    private func openWeek(_ app: XCUIApplication, sport slug: String) {
        app.buttons["welcome.start"].tap()
        XCTAssertTrue(app.textFields["Month"].waitForExistence(timeout: 5))
        for (field, digits) in [("Month", "04"), ("Day", "12"), ("Year", "2006")] {
            app.textFields[field].tap()
            app.textFields[field].typeText(digits)
        }
        app.buttons["Continue"].tap()
        let sport = app.buttons["sport.\(slug)"].firstMatch
        XCTAssertTrue(sport.waitForExistence(timeout: 10))
        sport.tap()
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["What does your week look like?"].waitForExistence(timeout: 5))
    }

    /// Tap, undo, tap a competition, and one stroke over three days.
    @MainActor
    func testTheWeekIsDrawnAndUndone() {
        let app = launch()
        openWeek(app, sport: "soccer")
        XCTAssertFalse(app.buttons["Your practice days first"].isEnabled, "nothing said yet")
        day(app, 1).tap()
        XCTAssertEqual(value(day(app, 1)), "Practice")
        XCTAssertTrue(app.buttons["Continue"].isEnabled)
        app.buttons["living.undo"].tap()
        XCTAssertEqual(value(day(app, 1)), "Nothing yet")

        day(app, 2).press(forDuration: 0.05, thenDragTo: day(app, 4))
        for offset in 2...4 { XCTAssertEqual(value(day(app, offset)), "Practice", "day \(offset)") }
        XCTAssertEqual(value(day(app, 5)), "Nothing yet")
        app.buttons["living.undo"].tap()
        for offset in 2...4 { XCTAssertEqual(value(day(app, offset)), "Nothing yet", "one stroke is one step back") }

        app.buttons["living.brush.game"].tap()
        day(app, 3).tap()
        XCTAssertEqual(value(day(app, 3)), "Game")
        XCTAssertFalse(app.buttons["Your practice days first"].isEnabled, "a game says nothing about practice")
    }

    /// One sentence: shown first, in the week only after the athlete said it is right.
    @MainActor
    func testASentenceIsAskedBackBeforeItCounts() {
        let app = launch()
        openWeek(app, sport: "soccer")
        let field = app.textFields["living.say"].exists ? app.textFields["living.say"] : app.textViews["living.say"]
        field.tap()
        field.typeText("practice Monday and Thursday")
        app.buttons["living.read"].tap()
        XCTAssertTrue(app.staticTexts["Is this right?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue"].exists, "the question has its own answers")
        app.buttons["Yes, every week"].tap()
        XCTAssertTrue(app.buttons["living.edit.practice"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Continue"].isEnabled)
    }

    /// A headache is asked about before the days, a possible knock pauses training, and the plan never promises a workout then.
    @MainActor
    func testAHeadacheIsAskedAndPausesThePlan() {
        let app = launch()
        openWeek(app, sport: "soccer")
        let field = app.textFields["living.say"].exists ? app.textFields["living.say"] : app.textViews["living.say"]
        field.tap()
        field.typeText("I have a headache")
        app.buttons["living.read"].tap()
        let yes = app.buttons["Yes, or I'm not sure"]
        XCTAssertTrue(yes.waitForExistence(timeout: 5), "never answered with: no days found")
        for _ in 0..<3 where !yes.isHittable { app.swipeUp() }
        yes.tap()
        XCTAssertTrue(app.buttons["OK"].waitForExistence(timeout: 5), "what to do now stays until it was read")
        app.buttons["OK"].tap()
        for _ in 0..<3 where !day(app, 2).isHittable { app.swipeDown() }
        day(app, 2).tap()
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["Not sure"].waitForExistence(timeout: 5))
        app.buttons["Not sure"].tap()
        XCTAssertTrue(app.buttons["place.none"].waitForExistence(timeout: 5))
        app.buttons["place.none"].tap()
        app.buttons["Build my plan"].tap()
        XCTAssertTrue(app.staticTexts["Training is paused"].waitForExistence(timeout: 25))
    }

    /// Setup, plan, a corrected answer, and the same week on Home.
    @MainActor
    func testTheWeekGoesFromTheSetupIntoHome() {
        let app = launch()
        openWeek(app, sport: "soccer")
        day(app, 2).tap()
        app.buttons["Continue"].tap()
        let level = app.buttons["Not sure"]
        XCTAssertTrue(level.waitForExistence(timeout: 5))
        level.tap()
        let place = app.buttons["place.none"]
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        place.tap()
        app.buttons["Build my plan"].tap()
        let look = app.buttons["Look around first"], home = app.buttons["Go to Home"]
        func waitForPlan() {
            let either = NSPredicate { _, _ in look.exists || home.exists }
            XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: either, object: nil)], timeout: 25), .completed)
        }
        waitForPlan()
        XCTAssertTrue(value(day(app, 2)).contains("Practice"))

        // Back to the week, one more day, and forward again: nothing else is asked twice.
        for _ in 0..<4 where !app.buttons["living.answer.0"].isHittable { app.swipeUp() }
        app.buttons["living.answer.0"].tap()
        XCTAssertTrue(app.staticTexts["What does your week look like?"].waitForExistence(timeout: 5))
        XCTAssertEqual(value(day(app, 2)), "Practice")
        day(app, 4).tap()
        app.buttons["Continue"].tap()
        app.buttons["Build my plan"].tap()
        waitForPlan()
        XCTAssertTrue(value(day(app, 4)).contains("Practice"))

        (look.exists ? look : home).tap()
        XCTAssertTrue(app.buttons["Campus"].waitForExistence(timeout: 20))
        for _ in 0..<4 where !day(app, 4).exists { app.swipeUp() }
        XCTAssertTrue(value(day(app, 4)).contains("Practice"), "the same week on Home")
    }

    /// The week an athlete never types: the calendar with training in it is the first one offered, its days are in the week, one
    /// can be taken out, and all of it goes back with one tap. (An invented phone's calendars: `SampleCalendars`.)
    @MainActor
    func testTheWeekComesFromTheCalendar() {
        let app = launch(["-sampleCalendars"])
        openWeek(app, sport: "soccer")
        for _ in 0..<3 where !app.buttons["living.calendar"].isHittable { app.swipeUp() }
        app.buttons["living.calendar"].tap()
        let team = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Ski Team 2027")).firstMatch
        XCTAssertTrue(team.waitForExistence(timeout: 10))
        let family = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Family")).firstMatch
        XCTAssertLessThan(team.frame.minY, family.frame.minY, "the one with training in it comes first")
        team.tap()
        XCTAssertTrue(app.buttons["Use this calendar"].waitForExistence(timeout: 10))
        app.buttons["Use this calendar"].tap()
        let linked = app.descendants(matching: .any)["living.calendar.linked"].firstMatch
        XCTAssertTrue(linked.waitForExistence(timeout: 5))
        for _ in 0..<3 where !day(app, 1).isHittable { app.swipeDown() }
        XCTAssertEqual(value(day(app, 1)), "Practice")
        XCTAssertEqual(value(day(app, 3)), "Game")
        XCTAssertEqual(value(day(app, 2)), "Nothing yet")
        XCTAssertTrue(app.buttons["Continue"].isEnabled)

        day(app, 1).tap()
        XCTAssertNotEqual(value(day(app, 1)), "Practice", "not this week")
        app.buttons["living.undo"].tap()
        XCTAssertEqual(value(day(app, 1)), "Practice")
    }
}
