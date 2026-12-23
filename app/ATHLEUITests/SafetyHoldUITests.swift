import XCTest

/// Project Zero stage 3B: a safety answer in the real app, tapped like an athlete would. The rules themselves are tested in
/// `TrainingGateTests` and `SafetyGateTests`; this is the way there: the taps, the search, and a restart in between.
/// Demo data only. Not covered here: a paired Watch, airplane mode, a real phone.
final class SafetyHoldUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// The simulator keeps the app's answers: a pause from a failed run never reaches the next test.
    override func tearDown() {
        let app = launch(tab: "today", sheet: "safety")
        let clear = app.buttons["A doctor has cleared me"]
        if clear.waitForExistence(timeout: 10) { clear.tap() }
        app.terminate()
    }

    /// Always a fresh start of the app: what was said before must still be there.
    private func launch(tab: String, sheet: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-tab", tab] + (sheet.map { ["-sheet", $0] } ?? [])
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func hold(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "training.hold").firstMatch
    }

    /// The gym setup keeps its Start button, switched off, when there is no workout.
    private func canStart(_ app: XCUIApplication) -> Bool {
        let start = app.buttons["Start"].firstMatch
        return start.exists && start.isEnabled
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    func testAnIllAthleteGetsNoGymWorkoutAfterARestart() {
        var app = launch(tab: "today", sheet: "dayStatus")
        let sick = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Sick / rest")).firstMatch
        XCTAssertTrue(sick.waitForExistence(timeout: 30), "the kinds of day are listed")
        sick.tap()
        let save = app.buttons["Save"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        XCTAssertTrue(app.staticTexts["What kind of day is it?"].waitForNonExistence(timeout: 10), "the answer was saved")

        // Another workout than the day's own: the gym setup, after a restart.
        app = launch(tab: "workout", sheet: "gym")
        let held = hold(app).waitForExistence(timeout: 30)
        screenshot(app, "ill-gym")
        XCTAssertTrue(held, "\"Sick / rest\" today, but the gym setup doesn't say \"Not today\"")
        XCTAssertFalse(canStart(app), "ill, but a workout can be started")
    }

    func testOnlyTheSafetyCenterEndsAHeadInjuryPause() {
        var app = launch(tab: "today", sheet: "safety")
        let topic = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "Head injury")).firstMatch
        XCTAssertTrue(topic.waitForExistence(timeout: 30))
        topic.tap()
        let pause = app.buttons["Pause training"].firstMatch
        XCTAssertTrue(app.staticTexts["The rules"].waitForExistence(timeout: 15))
        scrollTo(pause, in: app)
        pause.tap()
        XCTAssertTrue(app.buttons["A doctor has cleared me"].waitForExistence(timeout: 10), "the pause began")

        // Restarted: the search's way to "Kind of day" leads to the Safety Center, not to "Normal day".
        app = launch(tab: "today")
        let search = app.buttons["Search"]
        XCTAssertTrue(search.waitForExistence(timeout: 30))
        search.tap()
        let field = app.textFields["Search ATHLE"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("holiday")
        let result = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Kind of day")).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        result.tap()
        let safety = app.staticTexts["When something doesn't feel right."].waitForExistence(timeout: 30)
        screenshot(app, "paused-kind-of-day")
        XCTAssertTrue(safety, "paused after a head injury, but the search offers another kind of day")
        XCTAssertFalse(app.staticTexts["What kind of day is it?"].exists)
        XCTAssertTrue(app.staticTexts["Training is paused."].exists, "the pause was forgotten by the restart")

        app = launch(tab: "workout", sheet: "gym")
        XCTAssertTrue(hold(app).waitForExistence(timeout: 30), "paused after a head injury, but the gym setup is open")
        XCTAssertFalse(canStart(app))

        app = launch(tab: "today", sheet: "safety")
        let clear = app.buttons["A doctor has cleared me"]
        XCTAssertTrue(clear.waitForExistence(timeout: 30))
        clear.tap()
        XCTAssertTrue(app.staticTexts["Training is paused."].waitForNonExistence(timeout: 10), "cleared by a doctor, still paused")
    }
}
