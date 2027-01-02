import XCTest

/// "I had a game yesterday": never a new game ahead, and how it went is one button away. Demo data only. Its name comes last in
/// the alphabet on purpose: the game it adds would change the days of the tests after it.
final class YesterdaysGameUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waits(for element: XCUIElement, _ timeout: TimeInterval, _ app: XCUIApplication, _ message: String) {
        let found = element.waitForExistence(timeout: timeout)
        if !found { print("ON SCREEN: \(app.debugDescription)") }
        XCTAssertTrue(found, message)
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "academy", "-sheet", "tell",
                               "-demo.tellText", "I had a game yesterday"] + more
        app.launch()
        return app
    }

    func testAGameThatIsOverIsRatedFromTell() {
        var app = launch(["-demoGameYesterday"])
        let result = app.buttons["tell-result"].firstMatch
        waits(for: result, 40, app, "Tell doesn't offer the result of yesterday's game")
        XCTAssertTrue(app.staticTexts["That game is over. You can still save how it went."].firstMatch.exists, "it doesn't say that the game is over")
        XCTAssertFalse(app.buttons["tell-save"].exists, "it wants to save a game ahead")
        screenshot(app, "game-is-over")
        for _ in 0..<4 where !result.isHittable { app.swipeUp() }
        result.tap()
        let won = app.buttons["Won"].firstMatch
        waits(for: won, 15, app, "the result page doesn't open")
        won.tap()
        screenshot(app, "result-page")
        let save = app.buttons["Save"].firstMatch
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        save.tap()
        // Saved: Tell has nothing left to do and closes.
        XCTAssertTrue(won.waitForNonExistence(timeout: 15), "the result page stays open")
        XCTAssertTrue(result.waitForNonExistence(timeout: 15), "Tell stays open after the result is saved")

        // Said again: it is saved already, so no new game, and the same button opens what was saved.
        app = launch()
        waits(for: app.staticTexts["You already saved how that game went. You can change it here."].firstMatch, 40, app, "it forgot that the result is saved")
        let again = app.buttons["tell-result"].firstMatch
        XCTAssertTrue(again.exists, "the saved result can't be opened")
        for _ in 0..<4 where !again.isHittable { app.swipeUp() }
        again.tap()
        let kept = app.buttons["Won"].firstMatch
        waits(for: kept, 15, app, "the saved result doesn't open")
        XCTAssertTrue(kept.isSelected, "the saved result is empty")
        screenshot(app, "result-again")
    }
}
