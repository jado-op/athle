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

    /// Fails with what is on the screen in the log: a picture of a failed run isn't kept.
    private func waits(for element: XCUIElement, _ timeout: TimeInterval, _ app: XCUIApplication, _ message: String) {
        let found = element.waitForExistence(timeout: timeout)
        if !found { print("ON SCREEN: \(app.debugDescription)") }
        XCTAssertTrue(found, message)
    }

    func testACheckInClosedHalfwayGoesOnWhereItStopped() {
        let app = XCUIApplication()
        app.terminate()
        // No sore spot open and a fresh day: the check-in starts with the same question, whichever test ran before.
        app.launchArguments = ["-demoData", "-demoWell", "-demoFreshDay", "-demoWorkoutToday", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today"]
        app.launchEnvironment["TZ"] = morning
        app.launch()

        // With a usual day known, Home offers the one tap, and the questions behind "Something's different".
        let checkIn = app.buttons.matching(NSPredicate(format: "identifier == 'now.checkIn' OR label == %@", "Something's different")).firstMatch
        waits(for: checkIn, 40, app, "Home doesn't offer the check-in")
        checkIn.tap()
        let no = app.buttons["No"].firstMatch
        waits(for: no, 15, app, "the pain question isn't first")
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

        app.buttons["Go back"].firstMatch.tap()
        XCTAssertTrue(no.waitForExistence(timeout: 10), "Back doesn't lead to the pain question")
        XCTAssertTrue(no.isSelected, "the answer given before is gone")
    }

    func testAnEveningClosedHalfwayGoesOnWhereItStopped() {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-demoFreshDay", "-demoPracticeToday", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today"]
        app.launchEnvironment["TZ"] = lateEvening
        app.launch()

        let evening = app.buttons["now.evening"].firstMatch
        waits(for: evening, 40, app, "Home doesn't offer the evening questions")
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

        app.buttons["Go back"].firstMatch.tap()
        XCTAssertTrue(good.waitForExistence(timeout: 10), "Back doesn't lead to the first question")
        XCTAssertTrue(good.isSelected, "the answer given before is gone")
    }

    /// Changes to a workout aren't thrown away by the ✕: it asks first.
    func testAChangedWorkoutAsksBeforeItCloses() {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-demoFreshDay", "-demoWorkoutToday", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today", "-sheet", "preview"]
        app.launchEnvironment["TZ"] = morning
        app.launch()

        let edit = app.buttons["Edit exercises"].firstMatch
        waits(for: edit, 40, app, "the workout's page doesn't open")
        // The row can lie behind the fixed button at the foot and still count as hittable: scroll until it stands clear of it.
        let start = app.buttons["preview.start"].firstMatch
        for _ in 0..<6 where !edit.isHittable || (start.exists && edit.frame.maxY > start.frame.minY) { app.swipeUp() }
        edit.tap()
        let name = app.textFields.firstMatch
        waits(for: name, 15, app, "the editor doesn't open")
        name.tap()
        name.typeText(" A")

        closeTop(app)
        let leave = app.buttons["Don't save"].firstMatch
        XCTAssertTrue(leave.waitForExistence(timeout: 10), "the change is thrown away without asking")
        screenshot(app, "editor-asks")
        leave.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10), "the editor stays open")
    }

    /// The pages that change something already logged, or look back, ask the same way.
    func testLoggedThingsAskBeforeTheyClose() {
        // A past workout, five minutes longer.
        var app = open("history")
        let pencil = app.buttons["Edit this workout"].firstMatch
        waits(for: pencil, 40, app, "no past workout can be edited")
        pencil.tap()
        let more = app.buttons["Increase minutes"].firstMatch
        waits(for: more, 15, app, "the workout's form doesn't open")
        // Unchanged, it just closes.
        closeTop(app)
        XCTAssertTrue(more.waitForNonExistence(timeout: 10), "an unchanged workout asks or stays open")
        tapWhenFree(pencil)
        waits(for: more, 15, app, "the workout's form doesn't open again")
        more.tap()
        closeTop(app)
        waits(for: app.buttons["Don't save"].firstMatch, 10, app, "the changed workout is thrown away without asking")
        screenshot(app, "past-workout-asks")
        app.buttons["Don't save"].firstMatch.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 10), "the workout's form stays open")

        // A practice without "How hard?" can't be saved yet: only closing is offered.
        app = open("practice")
        let longer = app.buttons["Increase minutes"].firstMatch
        waits(for: longer, 40, app, "the practice log doesn't open")
        longer.tap()
        closeTop(app)
        waits(for: app.buttons["Don't save"].firstMatch, 10, app, "the practice log is thrown away without asking")
        screenshot(app, "practice-log-asks")
        app.buttons["Don't save"].firstMatch.tap()
        XCTAssertTrue(longer.waitForNonExistence(timeout: 10), "the practice log stays open")

        // The season looked back on.
        app = open("seasonReview")
        let team = app.buttons["My team"].firstMatch
        waits(for: team, 40, app, "the season review doesn't ask")
        for _ in 0..<6 where !team.isHittable { app.swipeUp() }
        team.tap()
        closeTop(app)
        waits(for: app.buttons["Don't save"].firstMatch, 10, app, "the season review is thrown away without asking")
        screenshot(app, "season-review-asks")
        app.buttons["Don't save"].firstMatch.tap()
        XCTAssertTrue(team.waitForNonExistence(timeout: 10), "the season review stays open")
    }

    private func open(_ sheet: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-demoWell", "-demoFreshDay", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", "today", "-sheet", sheet]
        app.launch()
        return app
    }

    /// The ✕ of the page on top: one below it may have its own.
    private func closeTop(_ app: XCUIApplication) {
        let close = app.buttons.matching(identifier: "Close").allElementsBoundByIndex.last { $0.isHittable }
        XCTAssertNotNil(close, "the page has no ✕")
        close?.tap()
    }
}
