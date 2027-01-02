import XCTest

/// Project 1, tapped like an athlete would: say what's different, see the plan move, take an answer back, close without
/// keeping, then keep it, restart, take it back. Demo data only. The numbers themselves are tested in `DayChangesTests`.
final class DayChangeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ screen: [String] = ["-tab", "workout"]) -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-ui.language", "en"] + screen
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

    /// The one door: Change today, then its row (docs/project-one/ONE-DOOR.md).
    private func openThroughChangeToday(_ app: XCUIApplication, line: UInt = #line) {
        tapAboveTabBar(app.buttons["day.change"].firstMatch, app, line: line)
        let row = app.buttons["change.noGym"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Change today has no way to the live page", line: line)
        row.tap()
    }

    /// What a failure should say: the alerts, then the buttons, as they are at that moment.
    private func onScreen(_ app: XCUIApplication) -> String {
        let alerts = app.alerts.allElementsBoundByIndex.map(\.label)
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.allElementsBoundByIndex.map(\.label)
        let buttons = app.buttons.allElementsBoundByIndex.prefix(30).map(\.label)
        let fields = (app.textViews.allElementsBoundByIndex + app.textFields.allElementsBoundByIndex).map { $0.value as? String ?? "" }
        return "alerts \(alerts), system \(system), fields \(fields), buttons \(buttons)"
    }

    func testTryItKeepTheOldPlanThenTheNewOneAndTakeItBack() {
        var app = launch()
        let door = app.buttons["day.change"].firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: 30), "the Workout tab has no way in")
        // What an earlier test kept would stand over the workout: this one starts from the plan as it was.
        let leftover = app.buttons["day-change-undo"].firstMatch
        if leftover.exists {
            tapAboveTabBar(leftover, app)
            XCTAssertTrue(leftover.waitForNonExistence(timeout: 20))
        }
        openThroughChangeToday(app)

        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 15), "the page did not open; on screen: \(onScreen(app))")
        waitUntilEnabled(keep, "the plan for \"No gym today\", which the tap already said")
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

        // Closing the page leads back to Change today, the one door.
        app.buttons["change.noGym"].firstMatch.tap()
        tap(app, "25 minutes", "the times are listed")
        waitUntilEnabled(keep, "the plan for both, again")
        keep.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 30), "a kept change is named over the workout and can be taken back")
        for _ in 0..<10 where !(undo.isHittable && isClearOfTabBar(undo, app)) { Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertTrue(undo.isHittable && isClearOfTabBar(undo, app), "the page goes to what changed, without scrolling and not behind the tab bar")
        let words = app.buttons["day-change-edit"].firstMatch
        XCTAssertTrue(words.exists && words.label.contains("No gym · 25 minutes"), "what was kept is said in the athlete's words; it says \(words.label)")
        XCTAssertFalse(keep.exists, "the page closes by itself")
        screenshot(app, "kept")

        app = launch()
        let again = app.buttons["day-change-undo"].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 30), "after a restart the change can no longer be taken back")
        screenshot(app, "after-restart")
        tapAboveTabBar(again, app)
        XCTAssertTrue(app.staticTexts["Taken back. Your plan is as it was."].waitForExistence(timeout: 20),
                      "Undo said nothing; it is \(again.exists ? "still there at \(again.frame)" : "gone"); on screen: \(onScreen(app))")
        XCTAssertFalse(again.exists)
    }

    /// What stands on the Workout page the moment a change is kept is what stands there after a restart. The page once said
    /// "Rest day" over the stretching that had just been accepted: closing the sheet read the week from before the change.
    func testTheCardIsRightTheMomentAChangeIsKept() {
        var app = launch(["-demoWell", "-tab", "workout", "-sheet", "dayPreview"])
        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 40), "no comparison; on screen: \(onScreen(app))")
        waitUntilEnabled(keep, "the plan without practice, with 25 minutes and no gym")
        keep.tap()
        XCTAssertTrue(keep.waitForNonExistence(timeout: 30))
        XCTAssertTrue(app.buttons["day-change-undo"].firstMatch.waitForExistence(timeout: 20), "nothing was kept")
        // The sheet is gone and the card has faded over.
        Thread.sleep(forTimeInterval: 2)
        let kept = card(app)
        screenshot(app, "card-kept")

        app = launch(["-demoWell", "-tab", "workout"])
        let undo = app.buttons["day-change-undo"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 30), "after a restart the change is gone")
        let restarted = card(app)
        screenshot(app, "card-after-restart")
        XCTAssertFalse(restarted.isEmpty, "there is no card; on screen: \(onScreen(app))")
        XCTAssertEqual(kept, restarted, "the card changed its mind after a restart")

        // The next test starts from the plan as it was.
        tapAboveTabBar(undo, app)
        XCTAssertTrue(undo.waitForNonExistence(timeout: 20))
    }

    /// Words nobody taught ATHLE: one tap says what they change, and "Nothing" is an answer too.
    func testWordsItCantReadAskWhatTheyChange() {
        let tell = ["-demoWell", "-tab", "academy", "-sheet", "tell", "-demo.tellText", "The bus is stuck in the snow"]
        var app = launch(tell)
        let nothing = app.buttons["tell.meaning.nothing"].firstMatch
        XCTAssertTrue(nothing.waitForExistence(timeout: 40), "it doesn't ask what the words change; on screen: \(onScreen(app))")
        XCTAssertTrue(app.buttons["tell.meaning.pain"].firstMatch.exists, "pain can't be said here")
        screenshot(app, "what-does-it-change")
        nothing.tap()
        XCTAssertTrue(app.staticTexts["Got it. Nothing in your plan changes."].firstMatch.waitForExistence(timeout: 10), "no answer to Nothing; on screen: \(onScreen(app))")

        app = launch(tell)
        let noGym = app.buttons["tell.meaning.noGym"].firstMatch
        XCTAssertTrue(noGym.waitForExistence(timeout: 40), "no way to say there is no gym; on screen: \(onScreen(app))")
        noGym.tap()
        XCTAssertTrue(app.staticTexts["Which days have no gym?"].firstMatch.waitForExistence(timeout: 10), "the tap leads nowhere; on screen: \(onScreen(app))")
        let said = app.buttons["tell-said"].firstMatch
        XCTAssertTrue(said.exists && said.label.contains("The bus is stuck in the snow"), "the question doesn't say what it is about; on screen: \(onScreen(app))")
        said.tap()
        XCTAssertTrue(app.staticTexts["What's up?"].firstMatch.waitForExistence(timeout: 10), "a tap on the words doesn't lead back to them; on screen: \(onScreen(app))")
        let field = app.descendants(matching: .any).matching(NSPredicate(format: "value CONTAINS 'The bus is stuck in the snow'")).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "the words are gone; on screen: \(onScreen(app))")

        // Understood, but how long isn't said: the way past the question keeps the plan and says so.
        app = launch(["-demoWell", "-tab", "academy", "-sheet", "tell", "-demo.tellText", "Practice finished early"])
        XCTAssertTrue(app.staticTexts["How long can you train?"].firstMatch.waitForExistence(timeout: 40), "how long isn't asked; on screen: \(onScreen(app))")
        app.buttons["Keep my plan"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Got it. Nothing in your plan changes."].firstMatch.waitForExistence(timeout: 10), "no answer to Keep my plan; on screen: \(onScreen(app))")
    }

    /// "What's my workout today?" is answered from the plan, and the one button leads to that workout. A day the demo athlete rests has no button.
    func testAQuestionAboutThePlanIsAnsweredFromThePlan() {
        var app = launch(["-demoWell", "-demoFreshDay", "-tab", "academy", "-sheet", "tell", "-demo.tellText", "What's my workout today?"])
        let answer = app.descendants(matching: .any)["tell-plan-answer"].firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 40), "the plan doesn't answer; on screen: \(onScreen(app))")
        XCTAssertTrue(app.staticTexts["Today"].firstMatch.exists, "it doesn't say which day; on screen: \(onScreen(app))")
        XCTAssertFalse(app.buttons["tell-save"].exists, "a question wants to save something")
        screenshot(app, "plan-answer")
        let open = app.buttons["tell-open-workout"].firstMatch
        if open.exists {
            for _ in 0..<4 where !open.isHittable { app.swipeUp() }
            open.tap()
            XCTAssertTrue(answer.waitForNonExistence(timeout: 15), "Tell stays open; on screen: \(onScreen(app))")
            XCTAssertTrue(app.descendants(matching: .any)["now.card"].firstMatch.waitForExistence(timeout: 20) || app.buttons["preview.start"].firstMatch.exists, "the button leads nowhere; on screen: \(onScreen(app))")
            screenshot(app, "plan-answer-opened")
        } else {
            print("NO WORKOUT TODAY: \(onScreen(app))")
        }

        app = launch(["-demoWell", "-tab", "academy", "-sheet", "tell", "-demo.tellText", "What does my week look like?"])
        XCTAssertTrue(answer.waitForExistence(timeout: 40) || app.staticTexts["Your next seven days"].firstMatch.exists, "the week isn't shown; on screen: \(onScreen(app))")
        screenshot(app, "plan-answer-week")
    }

    /// The words on today's card, in order.
    private func card(_ app: XCUIApplication) -> [String] {
        let card = app.descendants(matching: .any)["now.card"].firstMatch
        guard card.waitForExistence(timeout: 20) else { return [] }
        return card.staticTexts.allElementsBoundByIndex.map(\.label)
    }

    /// Told in one sentence, kept, then one of the two answers taken back while the other stays.
    func testTellTwoThingsKeepThemThenTakeOneBack() {
        var app = launch(["-tab", "academy", "-sheet", "tell", "-demo.tellText", "The gym is closed and I only have 25 minutes."])
        let look = app.buttons["tell-look"].firstMatch
        XCTAssertTrue(look.waitForExistence(timeout: 30), "both were not understood; on screen: \(onScreen(app))")
        for _ in 0..<6 where !look.isHittable { app.swipeUp() }
        look.tap()
        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 15), "the preview did not open; on screen: \(onScreen(app))")
        waitUntilEnabled(keep, "the plan for what was told")
        screenshot(app, "told")
        keep.tap()
        XCTAssertTrue(keep.waitForNonExistence(timeout: 30))

        app = launch()
        let words = app.buttons["day-change-edit"].firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: 30), "what was told doesn't stand over the workout")
        XCTAssertTrue(words.label.contains("No gym") && words.label.contains("25 minutes"), "it says \(words.label)")
        tapAboveTabBar(words, app)
        let again = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 15), "the change did not open again")
        tap(app, "No gym", "one answer can be taken back")
        waitUntilEnabled(again, "the plan without that answer")
        screenshot(app, "one-taken-back")
        again.tap()
        XCTAssertTrue(again.waitForNonExistence(timeout: 30))
        let left = NSPredicate(format: "label CONTAINS '25 minutes' AND NOT label CONTAINS 'No gym'")
        let only = XCTNSPredicateExpectation(predicate: left, object: app.buttons["day-change-edit"].firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [only], timeout: 20), .completed, "the other answer should stay alone")
    }

    /// One plain thing isn't asked twice: the day opens at once, nothing is saved by looking, and closing it leads back to the words.
    func testOneThingOpensTheDayAtOnceAndSavesNothing() {
        var app = launch(["-tab", "academy", "-sheet", "tell", "-demo.tellText", "I only have 25 minutes today."])
        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 30), "the day did not open; on screen: \(onScreen(app))")
        waitUntilEnabled(keep, "the day as it would be")
        screenshot(app, "straight-to-the-day")
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).allElementsBoundByIndex.last { $0.isHittable }
        XCTAssertNotNil(close, "no way back; on screen: \(onScreen(app))")
        close?.tap()
        XCTAssertTrue(keep.waitForNonExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Send"].firstMatch.waitForExistence(timeout: 15), "the words are gone; on screen: \(onScreen(app))")
        XCTAssertFalse(app.buttons["tell-look"].firstMatch.exists, "asked a second time")
        app = launch()
        XCTAssertTrue(app.descendants(matching: .any)["now.card"].firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["day-change-edit"].firstMatch.exists, "looking saved something")
    }

    /// "Practice might be cancelled": the other day can be looked at, and closing it leaves everything as it was.
    func testAMaybeCanBeLookedAtAndSavesNothing() {
        var app = launch(["-tab", "academy", "-sheet", "tell", "-demo.tellText", "Practice might be cancelled tomorrow."])
        let look = app.buttons["tell-look"].firstMatch
        XCTAssertTrue(look.waitForExistence(timeout: 30), "the maybe got no answer; on screen: \(onScreen(app))")
        screenshot(app, "maybe")
        for _ in 0..<6 where !look.isHittable { app.swipeUp() }
        look.tap()
        let keep = app.buttons["day-change-keep"].firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 15), "the preview did not open; on screen: \(onScreen(app))")
        waitUntilEnabled(keep, "the day as it would be")
        screenshot(app, "maybe-day")
        app = launch()
        XCTAssertTrue(app.descendants(matching: .any)["now.card"].firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["day-change-edit"].firstMatch.exists, "looking saved something")
    }

    private func waitUntilEnabled(_ button: XCUIElement, _ why: String, line: UInt = #line) {
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: button)
        XCTAssertEqual(XCTWaiter().wait(for: [ready], timeout: 40), .completed, "\(why) never came", line: line)
    }
}
