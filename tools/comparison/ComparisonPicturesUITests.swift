import XCTest

/// One walk through the app for every version we compare: same made-up athlete, same places, same taps. Kept outside `app/`; the
/// comparison workflow copies it into each version's UI tests. It only reads the screen and uses launch arguments every version has.
final class ComparisonPicturesUITests: XCTestCase {
    private var app = XCUIApplication()
    private let env = ProcessInfo.processInfo.environment
    private let english = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ui.language", "en"]
    private let german = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-ui.language", "de"]
    private let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    private let nameless = "UNLABELED"

    override func setUpWithError() throws {
        try XCTSkipUnless(env["AOS_REVIEW"] != nil, "pictures only run from the comparison workflow")
        continueAfterFailure = true
    }

    // MARK: The places

    func test1Onboarding() { onboard() }

    func test2Home() {
        open(["-tab", "today"]); pages("home", 4)
        open(["-tab", "today", "-ui.darkMode", "YES"]); pages("home-dark", 1)
        open(["-tab", "today"] + large); pages("home-large", 3)
        open(["-tab", "today"], german); pages("home-de", 2)
    }

    func test3CheckInAndEvening() {
        open(["-tab", "today", "-sheet", "checkIn"]); answer("checkin", 14)
        open(["-tab", "today", "-sheet", "reflection"]); answer("evening", 12)
    }

    func test4Workout() {
        open(["-tab", "workout"]); pages("workout", 5)
        open(["-tab", "workout", "-sheet", "gym"]); pages("gym", 2)
        open(["-tab", "workout", "-sheet", "week"]); pages("editweek", 2)
        open(["-tab", "today", "-sheet", "history"]); pages("history", 2)
    }

    func test5Live() {
        open(["-tab", "workout", "-sheet", "live"])
        for i in 0..<14 {
            shot("live-\(i)")
            guard let next = button(["Start workout", "Start", "Done", "Set done", "Log set", "Save set", "Save", "Skip rest", "Next", "Next exercise", "Skip", "Ready"]) else { return }
            tap(next); wait(1.5)
        }
    }

    func test6Twin() {
        open(["-tab", "twin"]); pages("twin", 6)
        open(["-tab", "academy", "-sheet", "trends"]); pages("trends", 3)
        open(["-tab", "progress"]); pages("progress", 4)
    }

    func test7Campus() {
        open(["-tab", "campus"]); pages("campus", 6)
    }

    func test8Competition() {
        open(["-tab", "today", "-sheet", "addGame"]); pages("addgame", 2)
        if let back = button(["Cancel", "Close", "Back", "Done"]) { tap(back); wait(1.5); pages("games", 3) }
    }

    func test9Tell() {
        open(["-tab", "twin"])
        for _ in 0..<8 {
            if let door = buttons().first(where: { ["talk to athle", "tell athle"].contains(where: $0.label.lowercased().hasPrefix) }) {
                tap(door); wait(2); break
            }
            app.swipeUp(velocity: .slow); wait(0.8)
        }
        shot("tell-empty")
        let field = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        guard field.waitForExistence(timeout: 5) else { return }
        field.tap()
        field.typeText("My practice was cancelled and I only have 25 minutes.")
        wait(1); shot("tell-typed")
        if let send = button(["See what changes", "Read it", "Send", "Continue", "Next", "Done", "Update my plan", "Understand"]) { tap(send); wait(3) }
        pages("tell-answer", 3)
    }

    func test91Settings() {
        open(["-tab", "me"]); pages("me", 6)
        open(["-tab", "me", "-sheet", "settings"]); pages("settings", 3)
        open(["-tab", "today", "-sheet", "safety"]); pages("safety", 2)
    }

    /// Filmed by the workflow: about forty seconds, the same path in every version.
    func testFilm() {
        open(["-tab", "today"]); wait(4)
        app.swipeUp(velocity: .slow); wait(2); app.swipeDown(velocity: .slow); wait(1.5)
        for name in ["Workout", "Twin", "Campus", "Home"] {
            if let place = button([name]) { tap(place); wait(2.5); app.swipeUp(velocity: .slow); wait(1.5); app.swipeDown(velocity: .fast); wait(1.2) }
        }
        open(["-tab", "workout", "-sheet", "live"]); wait(3)
        for _ in 0..<5 { if let next = button(["Start workout", "Start", "Done", "Set done", "Log set", "Skip rest", "Next"]) { tap(next); wait(2.2) } }
    }

    // MARK: Setting up

    private func onboard() {
        app = XCUIApplication()
        app.launchArguments = ["-onboardingTestStore"] + english
        if let zone = env["AOS_TZ"] { app.launchEnvironment["TZ"] = zone }
        app.launch(); wait(4); alerts()
        var stuck = 0
        for step in 0..<50 {
            alerts()
            let words = shot("setup-\(step)").joined(separator: "\n")
            if button(["Campus"]) != nil, button(["Twin"]) != nil || button(["Home"]) != nil, button(["Next", "Continue", "Get started"]) == nil { pages("firsthome", 3); return }
            let wheels = app.pickerWheels
            if wheels.count >= 3 {
                for w in 0..<wheels.count where Int((wheels.element(boundBy: w).value as? String)?.filter(\.isNumber) ?? "") ?? 0 > 1900 {
                    wheels.element(boundBy: w).adjust(toPickerWheelValue: "2009")
                }
                wait(1)
            }
            if app.textFields["Month"].exists {
                for (field, digits) in [("Month", "04"), ("Day", "12"), ("Year", "2009")] {
                    app.textFields[field].tap(); app.textFields[field].typeText(digits)
                }
                wait(0.6); shot("setup-\(step)-filled")
            }
            if words.contains("What's your sport?") || words.contains("What’s your sport?") {
                for _ in 0..<14 {
                    if let sport = buttons().first(where: { $0.label.hasPrefix("Soccer") && $0.frame.midY < app.frame.height - 95 }) { tap(sport); wait(0.8); break }
                    app.swipeUp(velocity: .slow); wait(0.4)
                }
                if let position = button(["Midfielder"]) { tap(position); wait(0.4) }
                shot("setup-\(step)-filled")
            }
            // The same athlete in every version: position, goal, experience, place, Monday and Thursday, no game.
            let here = Set(buttons().filter { !$0.selected }.map(\.label))
            for label in ["Midfielder", "Improve speed", "Improve endurance", "Feel more confident", "In a gym", "Monday", "Thursday", "Mon", "Thu", "No", "No, not right now"] where here.contains(label) || label == "No" {
                if let pick = button([label]), !pick.selected { tap(pick); wait(0.5) }
            }
            if let years = buttons().first(where: { $0.identifier.hasPrefix("experience.") }) { tap(years); wait(0.4) }
            let go = button(["Get started", "Continue on this phone", "Continue without an account", "Continue offline", "Build my plan", "Not now", "Open my plan",
                             "Continue", "Next", "Skip", "Got it", "Look around first", "Go to Home"])
            if let go { tap(go); stuck = 0; wait(1.4); continue }
            stuck += 1
            // A page that waits for an answer this walk doesn't know: the first choice in the middle of the screen.
            if let choice = buttons().first(where: { $0.frame.minY > 160 && $0.frame.maxY < app.frame.height - 110 && !$0.selected }) { tap(choice) }
            wait(2)
            if stuck > 5 { return }
        }
    }

    /// Answer in the middle, then on. What the athlete sees on every page of the way.
    private func answer(_ name: String, _ most: Int) {
        var last = "", same = 0
        for i in 0..<most {
            let words = shot("\(name)-\(i)").joined(separator: "\n")
            same = words == last ? same + 1 : 0
            last = words
            if same > 2 { return }
            if let go = button(["Next", "Continue", "Save", "Done", "Finish"]), i % 2 == 1 || same > 0 { tap(go); wait(1.3); continue }
            let bars = ["Back", "Close", "Next", "Save", "Continue", "Done", "Finish", "Not now", "Skip", "Not tonight"]
            let choices = buttons().filter { !bars.contains($0.label) && $0.label != nameless && $0.frame.minY > 130 && $0.frame.maxY < app.frame.height - 60 }
            if let choice = choices.dropFirst(choices.count / 2).first { tap(choice); wait(0.9) } else if let go = button(["Next", "Continue", "Save", "Done", "Finish"]) { tap(go); wait(1.3) }
        }
    }

    // MARK: Helpers

    private func wait(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }

    private func open(_ extra: [String], _ language: [String]? = nil) {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-demoData"] + (language ?? english) + extra
        if let zone = env["AOS_TZ"] { app.launchEnvironment["TZ"] = zone }
        app.launch(); wait(6); alerts()
    }

    private func alerts() {
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for label in ["Don’t Allow", "Don't Allow", "Nicht erlauben", "Not Now"] {
            let button = system.buttons[label]
            if button.exists { button.tap(); wait(0.8) }
        }
    }

    private func pages(_ name: String, _ most: Int) {
        var last = ""
        for page in 1...most {
            let words = texts().joined(separator: "\n")
            if words == last { return }
            last = words
            shot("\(name)-\(page)")
            app.swipeUp(velocity: .slow); wait(1)
        }
    }

    @discardableResult private func shot(_ name: String) -> [String] {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name; picture.lifetime = .keepAlways; add(picture)
        let words = texts()
        let list = XCTAttachment(string: words.joined(separator: "\n"))
        list.name = "\(name)-text"; list.lifetime = .keepAlways; add(list)
        return words
    }

    private struct Tappable { let label: String; let identifier: String; let frame: CGRect; let selected: Bool }

    /// By its place, so a view that redraws can't fail the walk.
    private func tap(_ target: Tappable) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: target.frame.midX, dy: target.frame.midY)).tap()
    }

    private func buttons() -> [Tappable] {
        guard let root = try? app.snapshot() else { return [] }
        let screen = root.frame
        var out: [Tappable] = []
        func walk(_ element: XCUIElementSnapshot) {
            if element.elementType == .button, element.isEnabled, element.frame.width > 1,
               screen.contains(CGPoint(x: element.frame.midX, y: element.frame.midY)) {
                out.append(Tappable(label: element.label.isEmpty ? nameless : element.label, identifier: element.identifier, frame: element.frame, selected: element.isSelected))
            }
            for child in element.children { walk(child) }
        }
        walk(root)
        return out
    }

    private func button(_ labels: [String]) -> Tappable? {
        let all = buttons()
        for label in labels { if let hit = all.last(where: { $0.label.lowercased() == label.lowercased() }) { return hit } }
        return nil
    }

    private func texts() -> [String] {
        guard let root = try? app.snapshot() else { return [] }
        var out: [String] = []
        func walk(_ element: XCUIElementSnapshot) {
            let kind: String
            switch element.elementType {
            case .button: kind = "B"
            case .staticText: kind = "T"
            case .switch: kind = "S"
            case .textField, .textView, .searchField: kind = "F"
            default: kind = ""
            }
            if !kind.isEmpty {
                let f = element.frame
                out.append("[\(kind)]\(element.isEnabled ? "" : "(off)") \(element.label.isEmpty ? nameless : element.label) @\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))")
            }
            for child in element.children { walk(child) }
        }
        walk(root)
        return out
    }
}
