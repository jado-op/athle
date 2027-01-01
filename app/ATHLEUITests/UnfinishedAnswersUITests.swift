import XCTest

/// Questions closed halfway (the phone rings, a swipe too far) go on where they stopped. Demo data only; nothing is saved.
final class UnfinishedAnswersUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// A swipe down closes the sheet: on later pages the only way out.
    private func swipeAway(_ app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
    }

    /// The sheet may still be on its way down.
    private func tapWhenFree(_ element: XCUIElement) {
        for _ in 0..<10 where !element.isHittable { RunLoop.current.run(until: Date().addingTimeInterval(0.5)) }
        element.tap()
    }

    /// A time zone where it is between 21:00 and 22:00 now: practice is over and no workout is offered any more.
    private var lateEvening: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        var ahead = 21 - calendar.component(.hour, from: Date())
        if ahead > 14 { ahead -= 24 }
        // The Etc names count the other way round.
        return ahead == 0 ? "Etc/GMT" : "Etc/GMT\(ahead > 0 ? "-" : "+")\(abs(ahead))"
    }

    /// A time zone where it is morning now, on the same date as UTC: Home offers the check-in whenever the test runs.
    private var morning: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let behind = min(12, calendar.component(.hour, from: Date()) - 9)
        return behind == 0 ? "Etc/GMT" : "Etc/GMT\(behind > 0 ? "+" : "-")\(abs(behind))"
    }

    func testACheckInClosedHalfwayGoesOnWhereItStopped() {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today"]
        app.launchEnvironment["TZ"] = morning
        app.launch()

        let checkIn = app.buttons["now.checkIn"].firstMatch
        XCTAssertTrue(checkIn.waitForExistence(timeout: 40), "Home doesn't offer the check-in")
        checkIn.tap()
        let no = app.buttons["No"].firstMatch
        XCTAssertTrue(no.waitForExistence(timeout: 15), "the pain question isn't first")
        no.tap()
        app.buttons["Next"].firstMatch.tap()
        let illness = app.staticTexts["Are you ill, or told to hold back?"].firstMatch
        XCTAssertTrue(illness.waitForExistence(timeout: 10), "the second question doesn't come")

        swipeAway(app)
        XCTAssertTrue(checkIn.waitForExistence(timeout: 10), "an unfinished check-in counts as done")
        XCTAssertTrue(illness.waitForNonExistence(timeout: 10), "the swipe doesn't close the check-in")
        tapWhenFree(checkIn)
        XCTAssertTrue(illness.waitForExistence(timeout: 15), "the check-in starts over")
        screenshot(app, "checkin-goes-on")

        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(no.waitForExistence(timeout: 10), "Back doesn't lead to the pain question")
        XCTAssertTrue(no.isSelected, "the answer given before is gone")
    }

    func testAnEveningClosedHalfwayGoesOnWhereItStopped() {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-demoPracticeToday", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today"]
        app.launchEnvironment["TZ"] = lateEvening
        app.launch()

        let evening = app.buttons["now.evening"].firstMatch
        XCTAssertTrue(evening.waitForExistence(timeout: 40), "Home doesn't offer the evening questions")
        tapWhenFree(evening)

        let good = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Good'")).firstMatch
        XCTAssertTrue(good.waitForExistence(timeout: 15), "the evening doesn't ask how practice went")
        good.tap()
        app.buttons["Next"].firstMatch.tap()
        let effort = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'How hard was'")).firstMatch
        XCTAssertTrue(effort.waitForExistence(timeout: 10), "the second question doesn't come")

        swipeAway(app)
        XCTAssertTrue(effort.waitForNonExistence(timeout: 10), "the swipe doesn't close the evening")
        XCTAssertTrue(evening.waitForExistence(timeout: 10), "an unfinished evening counts as done")
        tapWhenFree(evening)
        XCTAssertTrue(effort.waitForExistence(timeout: 15), "the evening starts over")
        screenshot(app, "evening-goes-on")

        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(good.waitForExistence(timeout: 10), "Back doesn't lead to the first question")
        XCTAssertTrue(good.isSelected, "the answer given before is gone")
    }

    /// Changes to a workout aren't thrown away by the ✕: it asks first.
    func testAChangedWorkoutAsksBeforeItCloses() {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-demoWorkoutToday", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today", "-sheet", "preview"]
        app.launchEnvironment["TZ"] = morning
        app.launch()

        let edit = app.buttons["Edit exercises"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 40), "the workout's page doesn't open")
        for _ in 0..<6 where !edit.isHittable { app.swipeUp() }
        edit.tap()
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 15), "the editor doesn't open")
        name.tap()
        name.typeText(" A")

        // The page below has its own ✕: the editor's is the one that can be tapped.
        let close = app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last { $0.isHittable }
        XCTAssertNotNil(close, "the editor has no ✕")
        close?.tap()
        let leave = app.buttons["Don't save"].firstMatch
        XCTAssertTrue(leave.waitForExistence(timeout: 10), "the change is thrown away without asking")
        screenshot(app, "editor-asks")
        leave.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10), "the editor stays open")
    }
}
