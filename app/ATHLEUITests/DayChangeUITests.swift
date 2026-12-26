import XCTest

/// Project 1, tapped like an athlete would: say what's different, see the plan move, take an answer back, close without
/// keeping, then keep it, restart, take it back. Demo data only. The numbers themselves are tested in `DayChangesTests`.
final class DayChangeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "workout"]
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
        var app = launch()
        let row = app.buttons["day-change-open"].firstMatch
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the Workout tab has no way in")
        row.tap()

        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 15), "the page did not open; on screen: \(onScreen(app))")
        XCTAssertFalse(keep.isEnabled, "nothing is said yet, so there is nothing to accept")
        tap(app, "No gym", "the answers are listed")
        waitUntilEnabled(keep, "the plan for one answer")
        tap(app, "No gym", "an answer can be taken back where it was given")
        XCTAssertFalse(keep.isEnabled, "everything was taken back, so there is nothing to accept")
        tap(app, "No gym", "and given again")
        tap(app, "25 minutes", "the times are listed")
        waitUntilEnabled(keep, "the plan for both")
        screenshot(app, "live")

        // Closing keeps the old plan.
        tap(app, "Close", "the way out")
        XCTAssertTrue(keep.waitForNonExistence(timeout: 10))
        let undo = app.buttons["day-change-undo"].firstMatch
        XCTAssertFalse(undo.exists, "nothing was kept, so there is nothing to take back")

        row.tap()
        tap(app, "No gym", "the page opens again")
        tap(app, "25 minutes", "the times are listed")
        waitUntilEnabled(keep, "the plan for both, again")
        keep.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 30), "a kept change is named over the workout and can be taken back")
        for _ in 0..<10 where !undo.isHittable { Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertTrue(undo.isHittable, "the page goes to what changed, without scrolling and not behind the tab bar")
        XCTAssertTrue(app.staticTexts["No gym · 25 minutes"].exists, "what was kept is said in the athlete's words")
        XCTAssertFalse(keep.exists, "the page closes by itself")
        screenshot(app, "kept")

        app = launch()
        let again = app.buttons["day-change-undo"].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 30), "after a restart the change can no longer be taken back")
        screenshot(app, "after-restart")
        for _ in 0..<6 where !again.isHittable { app.swipeUp() }
        again.tap()
        XCTAssertTrue(app.staticTexts["Taken back. Your plan is as it was."].waitForExistence(timeout: 20))
        XCTAssertFalse(again.exists)
    }

    private func waitUntilEnabled(_ button: XCUIElement, _ why: String, line: UInt = #line) {
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: button)
        XCTAssertEqual(XCTWaiter().wait(for: [ready], timeout: 40), .completed, "\(why) never came", line: line)
    }
}
