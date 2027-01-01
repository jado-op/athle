import XCTest

/// The check-in closed halfway (the phone rings, a swipe too far) goes on where it stopped. Demo data only; nothing is saved.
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

        // A swipe down closes the sheet.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(checkIn.waitForExistence(timeout: 10), "an unfinished check-in counts as done")
        XCTAssertTrue(illness.waitForNonExistence(timeout: 10), "the swipe doesn't close the check-in")
        // The sheet is still on its way down.
        for _ in 0..<10 where !checkIn.isHittable { _ = app.wait(for: .unknown, timeout: 0.5) }
        checkIn.tap()
        XCTAssertTrue(illness.waitForExistence(timeout: 15), "the check-in starts over")
        screenshot(app, "checkin-goes-on")

        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(no.waitForExistence(timeout: 10), "Back doesn't lead to the pain question")
        XCTAssertTrue(no.isSelected, "the answer given before is gone")
    }
}
