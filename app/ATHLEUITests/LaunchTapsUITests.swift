import XCTest

/// Measures, never gates: twice a tap made right after launch opened nothing (Project 1B §1). This repeats the two journeys
/// many times and writes one "TAP" line each: when the button was there, when it was tapped, whether it moved under the
/// finger, how long the page took, and — when nothing came — whether it was only late or the tap was lost.
/// Runs in `launch-taps.yml` only (AOS_TAPS = how many rounds). Demo data.
final class LaunchTapsUITests: XCTestCase {
    private struct Journey { let name, tab, button, page: String }
    private let journeys = [
        Journey(name: "campus-training", tab: "campus", button: "Training", page: "Training science"),
        Journey(name: "workout-different", tab: "workout", button: "day-change-open", page: "day-change-keep"),
    ]

    func testTapsRightAfterLaunch() throws {
        guard let rounds = ProcessInfo.processInfo.environment["AOS_TAPS"].flatMap(Int.init) else { throw XCTSkip("only in launch-taps.yml") }
        continueAfterFailure = true
        for round in 0..<rounds { for journey in journeys { for warm in [false, true] { run(journey, round: round, warm: warm) } } }
    }

    /// Where the two buttons stand at launch, then a row put behind the tab bar on purpose: does XCTest still call it
    /// hittable, and where does the tap go?
    func testATapBehindTheTabBar() throws {
        guard ProcessInfo.processInfo.environment["AOS_TAPS"] != nil else { throw XCTSkip("only in launch-taps.yml") }
        func open(_ tab: String) -> XCUIApplication {
            let app = XCUIApplication()
            app.terminate()
            app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", tab]
            app.launch()
            return app
        }
        for j in journeys {
            let app = open(j.tab)
            let button = app.buttons[j.button].firstMatch
            guard button.waitForExistence(timeout: 30), let top = tabBarTop(app) else { note("stands \(j.name) result=no-button", app); continue }
            note("stands \(j.name) y=\(Int(button.frame.minY)) middle=\(Int(button.frame.midY)) end=\(Int(button.frame.maxY)) bar=\(Int(top))", app)
        }
        let app = open("workout")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Training calendar")).firstMatch
        guard row.waitForExistence(timeout: 30), let top = tabBarTop(app) else { return note("behind result=no-row", app) }
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        for _ in 0..<40 where abs(row.frame.midY - (top + 32)) > 12 {
            let by = max(-200, min(200, top + 32 - row.frame.midY))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: by)))
        }
        let middle = Int(row.frame.midY), hittable = row.isHittable
        picture(app, "behind-before")
        row.tap()
        Thread.sleep(forTimeInterval: 3)
        let tab = ["home", "twin", "campus", "workout"].first { app.buttons["tab-\($0)"].firstMatch.isSelected } ?? "covered"
        note("behind middle=\(middle) bar=\(Int(top)) hittable=\(hittable) tab-after=\(tab)", app)
    }

    /// A new phone whose exercises haven't arrived (the "empty" load only): Home and Workout offer nothing to start and never
    /// say "0 min" (seen 2026-12-27: "Last heavy session before game day · 0 min · Start").
    func testWithoutTheExercises() throws {
        guard ProcessInfo.processInfo.environment["AOS_TAPS"] != nil else { throw XCTSkip("only in launch-taps.yml") }
        for (language, missing) in [("en", "aren't on this phone yet"), ("de", "noch nicht auf diesem Handy")] {
            for tab in ["home", "workout"] {
                let app = XCUIApplication()
                app.terminate()
                app.launchArguments = ["-demoData", "-AppleLanguages", "(\(language))", "-ui.language", language, "-tab", tab]
                app.launch()
                guard app.buttons["tab-\(tab)"].firstMatch.waitForExistence(timeout: 30) else { note("empty \(language) \(tab) result=not-there", app); continue }
                Thread.sleep(forTimeInterval: 4)
                let all = app.descendants(matching: .any)
                let zero = all.matching(NSPredicate(format: "label == '0' OR label MATCHES %@", "(.*[^0-9])?0 [Mm]in.*")).count
                let said = all.matching(NSPredicate(format: "label CONTAINS %@", missing)).count
                let start = app.buttons.matching(NSPredicate(format: "label IN %@", ["Start", "Start training", "Starten", "Training starten"])).count
                note("empty \(language) \(tab) result=\(zero == 0 && start == 0 ? "ok" : "BROKEN") zero=\(zero) start=\(start) said=\(said)", app)
                app.swipeUp()
                picture(app, "empty \(language) \(tab) below")
            }
        }
    }

    private func run(_ j: Journey, round: Int, warm: Bool) {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-ui.language", "en", "-tab", j.tab]
        app.launch()
        if warm {
            _ = app.buttons[j.button].firstMatch.waitForExistence(timeout: 30)
            XCUIDevice.shared.press(.home)
            Thread.sleep(forTimeInterval: 2)
        }
        let start = Date()
        if warm { app.activate() }
        func at() -> String { String(format: "%.2f", Date().timeIntervalSince(start)) }

        let button = app.buttons[j.button].firstMatch
        guard button.waitForExistence(timeout: 30) else { return note("\(j.name) round=\(round) warm=\(warm) result=no-button", app) }
        let seen = at()
        bringAboveTabBar(button, app)
        let before = button.frame
        let tapAt = Date()
        button.tap()
        let returned = String(format: "%.2f", Date().timeIntervalSince(tapAt))
        let page = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR identifier == %@", j.page, j.page)).firstMatch
        var result = page.waitForExistence(timeout: 5) ? "ok" : ""
        let took = String(format: "%.2f", Date().timeIntervalSince(tapAt))
        let after = button.exists ? button.frame : .null
        if result.isEmpty {
            picture(app, "\(j.name)-\(round)-\(warm)-nothing-after-5s")
            if page.waitForExistence(timeout: 20) { result = "late" } else {
                // The same tap again, now that everything is quiet: opens = the first tap was lost, not the page broken.
                button.tap()
                result = page.waitForExistence(timeout: 10) ? "LOST-then-ok" : "BROKEN"
            }
            picture(app, "\(j.name)-\(round)-\(warm)-end")
        }
        let moved = after.isNull || result == "ok" ? "-" : String(format: "%.0f", after.minY - before.minY)
        note("\(j.name) round=\(round) warm=\(warm) result=\(result) seen=\(seen) tapCall=\(returned) page=\(took) y=\(Int(before.minY)) moved=\(moved)", nil)
    }

    private func note(_ line: String, _ app: XCUIApplication?) {
        print("TAP \(line)")
        if let app { picture(app, line) }
    }

    private func picture(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
