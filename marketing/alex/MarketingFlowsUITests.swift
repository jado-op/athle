import XCTest

/// ATHLE-Films marketing flows (marketing/capture.sh copies this into a throwaway build only).
/// Each flow opens the Alex demo athlete in one place and moves through it at a calm pace while the
/// script records the simulator screen. Start/end go to /tmp/athle-marketing/<flow>.json so the
/// script can cut the launch off. Skips itself unless MKT_FLOWS is set.
final class MarketingFlowsUITests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MKT_FLOWS"] != nil, "marketing flows only run from marketing/capture.sh")
        continueAfterFailure = true
    }

    /// Screenshot 6: Home with "Why this plan?" open. Signals the script, then holds still.
    func testShotWhy() {
        let app = open(["-tab", "today"])
        openWhy(app)
        signal("ShotWhy.ready")
        pause(8)
    }

    /// REC-WHY: Home → Why this plan → the explanation (6–8 s).
    func testFlowWhy() {
        let app = open(["-tab", "today"])
        record("Why") {
            pause(1.0)
            let why = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Why this plan' OR label BEGINSWITH 'Why this'")).firstMatch
            if why.waitForExistence(timeout: 4) {
                if !why.isHittable { scrollTo(why, in: app) }
                why.tap()
            }
            pause(1.2)
            // One calm move up so the explanation sits in view (doors at the top).
            let doors = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Twin'")).firstMatch
            if doors.exists { drag(app, up: doors.frame.minY - 64) }
            pause(3.0)
        }
    }

    /// REC-TWIN: Home → the Twin door → the twin's stage builds (heat fades onto the body, the lines draw, the
    /// readings rise). The build plays once per new reading (`ui.twinStageRevealed`); an empty value in the launch
    /// arguments lets this launch play it.
    func testFlowTwin() {
        let app = open(["-tab", "today", "-ui.twinStageRevealed", ""])
        // Home settles first (its message fades in on launch), so the tap goes out at once and the clip starts on a
        // still Home: 0.6 s, the door, the stage building.
        let door = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Twin'")).firstMatch
        _ = door.waitForExistence(timeout: 6)
        pause(4.0)
        record("Twin") {
            pause(0.6)
            if door.exists { door.tap() }
            pause(5.0)
        }
    }

    /// REC-HOWTO: "How to do it" for the countermovement jump (a basketball player's vertical):
    /// its four real stills — Start, Middle (load), Middle (flight), End of the rep — cycle by
    /// themselves every 1.5 s; two full cycles, no taps.
    func testFlowHowTo() {
        let slug = ProcessInfo.processInfo.environment["MKT_HOWTO"] ?? "countermovement-jump"
        let app = open(["-howto", slug])
        record("HowTo") { _ = app; pause(12.4) }
    }

    /// REC-CAMPUS: the Campus overview → the recommended lesson → what the research says → its sources.
    func testFlowCampus() {
        let app = open(["-tab", "campus"])
        record("Campus") {
            pause(2.0)
            let start = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@ OR label BEGINSWITH %@",
                                                         "Read recommended", "Continue", "Start here")).firstMatch
            if tapFirst(start) {
                pause(2.4)
                // Down the lesson to what the research says, then to its sources.
                scrollUntil(app.staticTexts["What research says"], in: app, steps: 8)
                pause(2.6)
                scrollUntil(app.staticTexts["Sources"], in: app, steps: 5)
                pause(2.6)
            }
        }
    }

    // MARK: Helpers

    private func openWhy(_ app: XCUIApplication) {
        // First bring the doors to the top (one slow drag, then a small correction), so only the message card's empty
        // lower edge passes under the status bar; then open the explanation below them.
        let doors = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Twin'")).firstMatch
        if doors.waitForExistence(timeout: 4) {
            for _ in 0..<3 {
                let off = doors.frame.minY - 64
                if abs(off) < 10 { break }
                drag(app, up: off)
            }
        }
        let why = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Why this plan' OR label BEGINSWITH 'Why this'")).firstMatch
        if why.waitForExistence(timeout: 4) {
            if !why.isHittable { scrollTo(why, in: app) }
            why.tap()
            pause(1.0)
        }
    }

    private func open(_ args: [String], settle: TimeInterval = 4.0) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoData", "-demoAthlete", "alex", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + args
        if let tz = ProcessInfo.processInfo.environment["MKT_TZ"] { app.launchEnvironment["TZ"] = tz }
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 25)
        pause(settle)
        return app
    }

    private var dir: URL { URL(fileURLWithPath: "/tmp/athle-marketing", isDirectory: true) }

    private func signal(_ file: String) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? Data().write(to: dir.appendingPathComponent(file))
    }

    private func record(_ name: String, _ steps: () -> Void) {
        let start = Date().timeIntervalSince1970
        steps()
        let end = Date().timeIntervalSince1970
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? "{\"start\":\(start),\"end\":\(end)}".data(using: .utf8)?.write(to: dir.appendingPathComponent("\(name).json"))
    }

    private func tapFirst(_ el: XCUIElement) -> Bool {
        guard el.waitForExistence(timeout: 3), el.isHittable else { return false }
        el.tap()
        return true
    }

    private func scrollUntil(_ el: XCUIElement, in app: XCUIApplication, steps: Int) {
        for _ in 0..<steps where !(el.exists && el.isHittable && el.frame.midY < app.windows.firstMatch.frame.height * 0.6) {
            scroll(app, by: 0.3)
        }
    }

    /// Drags the content by about `points` (positive = up, negative = down; no fling), in one slow move.
    private func drag(_ app: XCUIApplication, up points: CGFloat) {
        guard abs(points) > 8 else { return }
        let window = app.windows.firstMatch
        let height = window.frame.height
        let move = max(-height * 0.6, min(points, height * 0.7)) / height
        let start: CGFloat = move > 0 ? 0.85 : 0.2
        let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start))
        let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start - move))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        pause(0.8)
    }

    private func scrollTo(_ el: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 where !el.isHittable { scroll(app, by: 0.3) }
    }

    private func scroll(_ app: XCUIApplication, by fraction: CGFloat) {
        let window = app.windows.firstMatch
        let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7 - fraction))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
        pause(0.6)
    }

    private func pause(_ seconds: TimeInterval) {
        let e = expectation(description: "pause")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { e.fulfill() }
        wait(for: [e], timeout: seconds + 5)
    }
}
