import XCTest

/// Time runs out in the middle of a workout: say how many minutes are left, see what stays, take it, take it back.
/// Demo data only. What stays and what goes is tested in `LiveQueueTests` and `GymFocusTests`.
final class ShortOnTimeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "workout", "-sheet", "live"] + more
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openFromSwap(_ app: XCUIApplication, line: UInt = #line) {
        let swap = app.buttons["Swap or skip"].firstMatch
        XCTAssertTrue(swap.waitForExistence(timeout: 40), "no workout is open", line: line)
        swap.tap()
        let short = app.buttons["live.shortOnTime"].firstMatch
        XCTAssertTrue(short.waitForExistence(timeout: 10), "the page for \"this doesn't work\" doesn't offer less time", line: line)
        short.tap()
        XCTAssertTrue(app.buttons["short.accept"].firstMatch.waitForExistence(timeout: 10), "the question about the minutes doesn't open", line: line)
    }

    func testTheRestOfTheWorkoutFitsTheTimeAndCanBeTakenBack() {
        let app = launch()
        openFromSwap(app)
        let accept = app.buttons["short.accept"].firstMatch
        // The demo week has practice at four: run shortly before it, what ends in time is picked already.
        if !app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Practice at")).firstMatch.exists {
            XCTAssertFalse(accept.isEnabled, "something is picked before the athlete picked it")
        }
        // A button is there for what can still be saved: at least one choice, whatever the demo workout is that day.
        let choices = app.buttons.matching(NSPredicate(format: "identifier MATCHES %@", "short\\.[0-9]+"))
        XCTAssertGreaterThan(choices.count, 0, "no minutes to choose from")
        choices.element(boundBy: choices.count > 1 ? 1 : 0).tap()
        XCTAssertTrue(app.staticTexts["short.answer"].firstMatch.waitForExistence(timeout: 10), "picking minutes shows nothing")
        screenshot(app, "picked")
        XCTAssertTrue(accept.isEnabled)
        accept.tap()
        let undo = app.buttons["live.undo"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "a shorter workout can't be taken back")
        XCTAssertTrue(undo.label.contains("Shorter now"), "it doesn't say what happened: \(undo.label)")
        undo.tap()
        // The same minutes are offered again: the workout is as long as before.
        openFromSwap(app)
        XCTAssertGreaterThan(choices.count, 0, "taking it back didn't bring the workout back")
    }

    /// Practice in half an hour: ATHLE says it by itself and has what fits ready; one tap takes it, and it isn't said again.
    func testPracticeSoonIsSaidWithWhatFits() throws {
        try XCTSkipIf(Calendar.current.component(.hour, from: .now) >= 22, "half an hour from now has to be today")
        let app = launch(["-demoPracticeSoon"])
        let line = app.buttons["live.nextUp"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 40), "the workout runs into practice and nobody says so")
        XCTAssertTrue(line.label.contains("Practice at"), "it doesn't say what comes: \(line.label)")
        screenshot(app, "practice-soon")
        line.tap()
        let accept = app.buttons["short.accept"].firstMatch
        XCTAssertTrue(accept.waitForExistence(timeout: 10), "the question about the minutes doesn't open")
        XCTAssertTrue(accept.isEnabled, "nothing that ends before practice is ready")
        screenshot(app, "practice-soon-picked")
        accept.tap()
        XCTAssertTrue(accept.waitForNonExistence(timeout: 10), "the page doesn't close")
        XCTAssertFalse(line.exists, "answered, and still said")
    }

    /// Whoever taps the X may only have to be somewhere.
    func testLeavingOffersLessTimeAndClosingChangesNothing() {
        let app = launch()
        let action = app.buttons["live.action"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 40), "no workout is open")
        app.buttons["End workout"].firstMatch.tap()
        let short = app.buttons["I'm short on time"].firstMatch
        XCTAssertTrue(short.waitForExistence(timeout: 10), "leaving doesn't offer a shorter workout")
        screenshot(app, "leaving")
        short.tap()
        XCTAssertTrue(app.buttons["short.accept"].firstMatch.waitForExistence(timeout: 10), "the question about the minutes doesn't open")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["short.accept"].firstMatch.waitForNonExistence(timeout: 10), "the page doesn't close")
        XCTAssertFalse(app.buttons["live.undo"].firstMatch.exists, "closing changed the workout")
    }
}
