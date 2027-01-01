import XCTest

/// Time runs out in the middle of a workout: say how many minutes are left, see what stays, take it, take it back.
/// Demo data only. What stays and what goes is tested in `LiveQueueTests` and `GymFocusTests`.
final class ShortOnTimeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// `-demoWell`: the safety walks before these leave the athlete ill for the day, and an ill athlete gets no workout.
    private func launch(_ sheet: String = "liveGym", _ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "workout", "-sheet", sheet] + more
        app.launch()
        return app
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The page after "I'm short on time" stayed away once on CI, and the log didn't say what was there instead.
    private func onScreen(_ app: XCUIApplication, _ short: XCUIElement, at frame: CGRect) -> String {
        let buttons = app.buttons.allElementsBoundByIndex.prefix(40).map { $0.identifier.isEmpty ? $0.label : $0.identifier }
        return "tapped at \(frame), window \(app.windows.firstMatch.frame), first page still open: \(short.exists), buttons: \(buttons)"
    }

    private func openFromSwap(_ app: XCUIApplication, line: UInt = #line) {
        let swap = app.buttons["Swap or skip"].firstMatch
        XCTAssertTrue(swap.waitForExistence(timeout: 40), "no workout is open", line: line)
        swap.tap()
        let short = app.buttons["live.shortOnTime"].firstMatch
        XCTAssertTrue(short.waitForExistence(timeout: 10), "the page for \"this doesn't work\" doesn't offer less time", line: line)
        let frame = short.frame
        short.tap()
        XCTAssertTrue(app.buttons["short.accept"].firstMatch.waitForExistence(timeout: 10),
                      "the question about the minutes doesn't open: \(onScreen(app, short, at: frame))", line: line)
    }

    func testTheRestOfTheWorkoutFitsTheTimeAndCanBeTakenBack() {
        let app = launch()
        openFromSwap(app)
        let accept = app.buttons["short.accept"].firstMatch
        // The demo week has practice at four: run shortly before it, what ends in time is picked already.
        if !app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Practice at")).firstMatch.exists {
            XCTAssertFalse(accept.isEnabled, "something is picked before the athlete picked it")
        }
        let choices = app.buttons.matching(NSPredicate(format: "identifier MATCHES %@", "short\\.[0-9]+"))
        XCTAssertGreaterThan(choices.count, 1, "a gym session and no minutes to choose from")
        choices.element(boundBy: 1).tap()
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

    /// Practice in twenty minutes: ATHLE says it by itself and has what fits ready; one tap takes it, and it isn't said again.
    func testPracticeSoonIsSaidWithWhatFits() throws {
        try XCTSkipIf(Calendar.current.component(.hour, from: .now) >= 22, "practice and its end have to be today")
        let app = launch("liveGym", ["-demoPracticeSoon"])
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

    /// Said at the largest text sizes too, and what the set asks still stands clear of the buttons.
    func testPracticeSoonLeavesTheRepsInViewWithVeryLargeText() throws {
        try XCTSkipIf(Calendar.current.component(.hour, from: .now) >= 22, "practice and its end have to be today")
        let app = launch("liveGym", ["-demoPracticeSoon", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        let line = app.buttons["live.nextUp"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 40), "the workout runs into practice and nobody says so")
        XCTAssertTrue(line.label.contains("won't end until"), "VoiceOver doesn't get the whole sentence: \(line.label)")
        let values = app.buttons["live.values"].firstMatch
        XCTAssertTrue(values.waitForExistence(timeout: 10), "the card doesn't say what to do")
        XCTAssertLessThanOrEqual(values.frame.maxY, app.buttons["Swap or skip"].firstMatch.frame.minY, "the reps lie under the buttons")
        screenshot(app, "practice-soon-large-text")
    }

    /// At the largest text sizes the card can start under the buttons: Undo stands with them and can be tapped at once.
    func testUndoIsInReachWithVeryLargeText() {
        let app = launch("liveGym", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        let action = app.buttons["live.action"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 40), "no workout is open")
        openFromSwap(app)
        app.buttons.matching(NSPredicate(format: "identifier MATCHES %@", "short\\.[0-9]+")).firstMatch.tap()
        app.buttons["short.accept"].firstMatch.tap()
        let undo = app.buttons["live.undo"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 5), "a shorter workout can't be taken back")
        XCTAssertTrue(undo.isHittable, "Undo is there and can't be tapped")
        XCTAssertLessThanOrEqual(undo.frame.maxY, action.frame.minY, "Undo lies on the button")
        screenshot(app, "undo-large-text")
    }

    /// A ten-minute workout has one shorter version at most: it is shown, not asked for with a single button.
    func testAShortWorkoutIsNeverAskedWithOneChoice() throws {
        let app = launch("live")
        let swap = app.buttons["Swap or skip"].firstMatch
        XCTAssertTrue(swap.waitForExistence(timeout: 40), "no workout is open")
        swap.tap()
        XCTAssertTrue(app.buttons["Skip it today"].firstMatch.waitForExistence(timeout: 10))
        let short = app.buttons["live.shortOnTime"].firstMatch
        try XCTSkipUnless(short.exists, "the demo workout is too short to be shortened today")
        let frame = short.frame
        short.tap()
        let accept = app.buttons["short.accept"].firstMatch
        XCTAssertTrue(accept.waitForExistence(timeout: 10), "the page doesn't open: \(onScreen(app, short, at: frame))")
        let choices = app.buttons.matching(NSPredicate(format: "identifier MATCHES %@", "short\\.[0-9]+")).count
        XCTAssertNotEqual(choices, 1, "asked, with one answer to give")
        if choices == 0 { XCTAssertTrue(accept.isEnabled, "the shorter version isn't ready") }
        screenshot(app, "one-version")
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
