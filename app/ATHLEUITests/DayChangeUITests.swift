import XCTest

/// Project 1, tapped like an athlete would: say what's different, see what changes, keep the old plan, then keep the new one,
/// restart, take it back. Demo data only. The numbers themselves are tested in `DayChangesTests`.
final class DayChangeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(sheet: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "workout"] + (sheet ? ["-sheet", "dayChange"] : [])
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func tap(_ app: XCUIApplication, _ label: String, _ why: String, line: UInt = #line) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30), why, line: line)
        for _ in 0..<6 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    /// What a failure should say: the alerts, then the buttons, as they are at that moment.
    private func onScreen(_ app: XCUIApplication) -> String {
        let alerts = app.alerts.allElementsBoundByIndex.map(\.label)
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.allElementsBoundByIndex.map(\.label)
        let buttons = app.buttons.allElementsBoundByIndex.prefix(30).map(\.label)
        return "alerts \(alerts), system \(system), buttons \(buttons)"
    }

    func testTryItKeepTheOldPlanThenTheNewOneAndTakeItBack() {
        var app = launch(sheet: false)
        let row = app.buttons["day-change-open"].firstMatch
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the Workout tab has no way in")
        row.tap()

        let look = app.buttons["day-change-look"].firstMatch
        XCTAssertTrue(look.waitForExistence(timeout: 15), "the page did not open; on screen: \(onScreen(app))")
        XCTAssertFalse(look.isEnabled, "nothing is said yet, so there is nothing to look at")
        tap(app, "No gym", "the answers are listed")
        tap(app, "25 minutes", "the times are listed")
        look.tap()
        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 30), "the comparison opens")
        screenshot(app, "compare")
        tap(app, "Keep my plan", "the way back")
        XCTAssertTrue(look.waitForExistence(timeout: 10), "back to the question")
        XCTAssertFalse(app.buttons["Undo"].exists, "nothing was kept, so there is nothing to take back")

        look.tap()
        XCTAssertTrue(keep.waitForExistence(timeout: 30))
        keep.tap()
        XCTAssertTrue(app.buttons["Undo"].firstMatch.waitForExistence(timeout: 30), "a kept change can be taken back at once")
        screenshot(app, "kept")

        app = launch(sheet: true)
        XCTAssertTrue(app.buttons["Undo"].firstMatch.waitForExistence(timeout: 30), "after a restart the change can no longer be taken back")
        screenshot(app, "after-restart")
        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Taken back. Your plan is as it was."].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Undo"].exists)
    }
}
