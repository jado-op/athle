import XCTest

/// Finish, the phone into the bag, and iOS closes the app before the effort question is answered: the workout is done all
/// the same. Demo data only. The length it gets is tested in `AthleteJourneyTests`.
final class WorkoutEndUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ more: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-AppleLanguages", "(en)", "-ui.language", "en"] + more
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func saveWhatIsDone(_ app: XCUIApplication, line: UInt = #line) {
        app.buttons["End workout"].firstMatch.tap()
        let save = app.buttons["Save what I did"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 10), "a set is logged and can't be saved", line: line)
        save.tap()
        XCTAssertTrue(app.buttons["effort.save"].firstMatch.waitForExistence(timeout: 10), "the effort question doesn't open", line: line)
    }

    func testFinishedIsFinishedWithoutAnAnswer() {
        var app = launch(["-tab", "workout", "-sheet", "liveGym"])
        let action = app.buttons["live.action"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 40), "no workout is open")
        // The big button until a set is saved: a timed exercise needs Start, the countdown and Done. It ignores a tap too
        // soon after it changed.
        let undo = app.buttons["live.undo"].firstMatch
        for _ in 0..<8 where !undo.exists {
            action.tap()
            _ = undo.waitForExistence(timeout: 3)
        }
        XCTAssertTrue(undo.exists, "no set was saved")

        saveWhatIsDone(app)
        // Tapped by mistake: the workout goes on.
        app.buttons["Go back"].firstMatch.tap()
        XCTAssertTrue(action.waitForExistence(timeout: 10), "going back doesn't lead to the workout")

        saveWhatIsDone(app)
        screenshot(app, "effort-question")
        XCUIDevice.shared.press(.home)

        app = launch(["-tab", "today"])
        let card = app.descendants(matching: .any).matching(identifier: "now.card").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 40), "Home isn't there")
        screenshot(app, "home-after-finish")
        XCTAssertFalse(app.buttons["now.continueWorkout"].firstMatch.exists, "a finished workout is offered as unfinished")
    }
}
