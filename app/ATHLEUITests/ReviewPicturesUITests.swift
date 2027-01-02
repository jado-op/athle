import XCTest

/// Pictures of the real app for a person to look at: made-up demo athlete, one PNG and one text list per screen.
/// Only runs from the review-pictures workflow (`TEST_RUNNER_AOS_REVIEW=1`); the normal check skips it.
/// Uses launch arguments and the accessibility tree only, so the same file also runs on another branch's app.
final class ReviewPicturesUITests: XCTestCase {
    private var app = XCUIApplication()
    private let env = ProcessInfo.processInfo.environment

    /// How the app is shown: language, dark, large text.
    private struct Look {
        let name: String
        let arguments: [String]
    }

    private static let english = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ui.language", "en"]
    private static let german = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-ui.language", "de"]
    private static let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]

    override func setUpWithError() throws {
        try XCTSkipUnless(env["AOS_REVIEW"] != nil, "pictures only run from the review-pictures workflow")
        continueAfterFailure = true
    }

    func testPictures() {
        let looks: [Look]
        if env["AOS_REVIEW"] == "small" {
            looks = [Look(name: "small-large-dark", arguments: Self.english + Self.largest + ["-ui.darkMode", "YES"]),
                     Look(name: "small-de-large", arguments: Self.german + Self.largest)]
        } else {
            looks = [Look(name: "en", arguments: Self.english), Look(name: "de", arguments: Self.german),
                     Look(name: "en-dark", arguments: Self.english + ["-ui.darkMode", "YES"])]
        }
        for look in looks {
            for tab in ["today", "workout", "twin", "campus", "me"] {
                launch(look, ["-tab", tab])
                pages("\(look.name)-\(tab)", 4)
            }
            for (flag, name) in [("-liftQuestion", "lift-question"), ("-nextSeason", "next-season")] {
                launch(look, ["-tab", "today", flag])
                pages("\(look.name)-\(name)", 5)
            }
        }
    }

    /// Project 1: what's different, what would change, kept, taken back.
    func testDayChange() {
        // The week plan starts on the region's first weekday (Monday in the UK, Sunday in the US), so both are walked.
        var looks = [Look(name: "en-dark", arguments: Self.english + ["-ui.darkMode", "YES"]), Look(name: "en", arguments: ["-AppleLanguages", "(en-GB)", "-AppleLocale", "en_GB", "-ui.language", "en"]), Look(name: "de", arguments: Self.german),
                     Look(name: "en-large", arguments: Self.english + Self.largest)]
        if env["AOS_REVIEW"] == "small" { looks.append(Look(name: "ja", arguments: ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP", "-ui.language", "ja"])) }
        // The first look keeps the demo week as it is (Sunday: no practice); from then on there is practice today.
        looks = looks.map { $0.name == "en-dark" ? $0 : Look(name: $0.name, arguments: $0.arguments + ["-demoPracticeToday"]) }
        for look in looks {
            launch(look, ["-tab", "workout"])
            pages("\(look.name)-workout", 2)
            launch(look, ["-tab", "workout", "-sheet", "dayChange"])
            pages("\(look.name)-1-question", 2)
            launch(look, ["-tab", "workout", "-sheet", "dayPreview"])
            // The planner works on the main thread right after the start: on a cold, slow simulator the first question to the
            // screen can time out, and that can't be retried.
            Thread.sleep(forTimeInterval: 10)
            let keep = app.buttons["day-change-keep"].firstMatch
            XCTAssertTrue(keep.waitForExistence(timeout: 40), "\(look.name): no comparison")
            pages("\(look.name)-2-live", 4)
            // Still at the end of the page, where the closer look is.
            let why = app.buttons[look.name == "de" ? "Warum dieser Plan?" : look.name == "ja" ? "なぜこのプラン？" : "Why this plan?"].firstMatch
            if why.exists, why.isHittable {
                why.tap()
                Thread.sleep(forTimeInterval: 1)
                pages("\(look.name)-2-why", 4)
            }
            keep.tap()
            Thread.sleep(forTimeInterval: 4)
            pages("\(look.name)-3-kept", 2)
            launch(look, ["-tab", "today"])
            pages("\(look.name)-4-home-after", 2)
            launch(look, ["-tab", "workout"])
            let undo = app.buttons["day-change-undo"].firstMatch
            XCTAssertTrue(undo.waitForExistence(timeout: 20), "\(look.name): nothing to take back")
            pages("\(look.name)-4-workout-after", 2)
            for _ in 0..<4 where !undo.isHittable { app.swipeDown() }
            undo.tap()
            Thread.sleep(forTimeInterval: 3)
            pages("\(look.name)-5-undone", 1)
            for (name, words) in told(look.name) {
                launch(look, ["-tab", "academy", "-sheet", "tell", "-demo.tellText", words] + (name == "missedPractice" ? ["-demoPracticeToday"] : []))
                pages("\(look.name)-6-tell-\(name)", 2)
                // The page it leads to, with what was said already picked.
                guard ["gym", "days"].contains(name) else { continue }
                let page = app.buttons["tell-lasting"].firstMatch
                XCTAssertTrue(page.exists, "“\(words)” leads nowhere")
                for _ in 0..<3 where page.exists && !page.isHittable { app.swipeDown(velocity: .slow) }
                if page.exists { page.tap() }
                Thread.sleep(forTimeInterval: 2)
                pages("\(look.name)-6-tell-\(name)-page", 1)
            }
        }
        // iOS draws a switch's knob and a calendar's picked day in white: both must show in the dark too.
        launch(Look(name: "en-dark", arguments: Self.english + ["-ui.darkMode", "YES"]), ["-tab", "today", "-sheet", "addGame"])
        let other = app.buttons["Other day"].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 40), "no way to pick another day")
        if other.exists { other.tap() }
        Thread.sleep(forTimeInterval: 2)
        pages("en-dark-7-day", 1)
        // Nothing is marked before a tap, and today can be tapped like any other day.
        // (The app runs in another time zone than this test, so the day is found by iOS's own "Today, …".)
        let cell = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Today, '")).firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 5), "today isn't in the calendar")
        // Taking a picture scrolls the page on: back up until the day is clear of the header.
        for _ in 0..<4 where cell.exists && cell.frame.minY < 130 { app.swipeDown(velocity: .slow) }
        if cell.exists { cell.tap() }
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(app.buttons["Pick a day"].exists, "a tap on today picks nothing")
        pages("en-dark-7-today", 1)
        let knows = app.switches["I know the start time"].firstMatch
        for _ in 0..<4 where !knows.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(knows.isHittable, "no switch for the time")
        if knows.isHittable { knows.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
        Thread.sleep(forTimeInterval: 1)
        pages("en-dark-7-switch", 1)
        less(looks)
        practiceOff(looks)
    }

    /// The calendar took today's practice out: Home says so until it is closed.
    private func practiceOff(_ looks: [Look]) {
        for look in looks {
            let look = Look(name: look.name, arguments: look.arguments.filter { $0 != "-demoPracticeToday" } + ["-demoWell", "-demoPracticeOff"])
            launch(look, ["-tab", "today"])
            pages("\(look.name)-12-practice-off", 2)
            let close = app.buttons["day-change-calendar-close"].firstMatch
            XCTAssertTrue(close.waitForExistence(timeout: 10), "Home doesn't say that practice is off")
            guard look.name == "en", close.exists else { continue }
            for _ in 0..<4 where !close.isHittable { app.swipeDown() }
            close.tap()
            Thread.sleep(forTimeInterval: 1)
            XCTAssertFalse(close.exists, "closed, and still there")
            launch(look, ["-tab", "workout"])
            pages("en-12-practice-off-workout", 1)
        }
    }

    /// "I don't feel like training" on a day with a normal workout: three answers, one tap each. Last, because it changes the
    /// demo athlete's practice days and takes the sore knee away.
    private func less(_ looks: [Look]) {
        let free = ["-demoWell", "-demoWorkoutToday"]
        // Once without a picture: the plan of the day is made again for the changed demo athlete before Tell reads it.
        if let first = looks.first {
            launch(first, ["-tab", "workout"] + free)
            Thread.sleep(forTimeInterval: 8)
        }
        for look in looks {
            let look = Look(name: look.name, arguments: look.arguments.filter { $0 != "-demoPracticeToday" } + free)
            let tell = ["-tab", "academy", "-sheet", "tell", "-demo.tellText", look.name == "de" ? "Kein Bock heute" : "I don’t feel like training"]
            if look.name == "en" {
                launch(look, ["-tab", "workout"])
                pages("en-8-less-before", 1)
            }
            launch(look, tell)
            pages("\(look.name)-8-less", 2)
            // "No legs today": another workout, seen before it is saved, and the other parts one tap away.
            if ["en", "de", "en-dark"].contains(look.name) {
                launch(look, ["-tab", "academy", "-sheet", "tell", "-demo.tellText", look.name == "de" ? "Heute keine Beine" : "No legs today"])
                XCTAssertTrue(app.buttons["day-change-keep"].firstMatch.waitForExistence(timeout: 20), "nothing leads to the new workout")
                Thread.sleep(forTimeInterval: 10)
                pages("\(look.name)-9-legs-day", 3)
            }
            // The demo plan already has upper body that day, so "No legs" changes nothing: "legs" shows a workout that really changes.
            if ["en", "en-dark"].contains(look.name) {
                launch(look, ["-tab", "academy", "-sheet", "tell", "-demo.tellText", "I want to train legs today"])
                XCTAssertTrue(app.buttons["day-change-keep"].firstMatch.waitForExistence(timeout: 20), "nothing leads to the leg workout")
                Thread.sleep(forTimeInterval: 10)
                pages("\(look.name)-9-swap-day", 2)
            }
            // Words it can't read: what do they change? One tap leads on.
            launch(look, ["-tab", "academy", "-sheet", "tell", "-demo.tellText", look.name == "de" ? "Der Bus steckt im Schnee" : "The bus is stuck in the snow"])
            pages("\(look.name)-11-unread", 2)
            // "I slept 4 hours": straight to the check-in, the hours already there.
            if ["en", "de", "en-dark"].contains(look.name) {
                launch(look, ["-tab", "academy", "-sheet", "tell", "-demo.tellText", look.name == "de" ? "Hab nur 4 Stunden geschlafen" : "I only slept 4 hours"])
                pages("\(look.name)-10-slept", 1)
                let checkIn = app.buttons["tell-checkin"].firstMatch
                XCTAssertTrue(checkIn.waitForExistence(timeout: 20), "nothing leads to the check-in")
                if checkIn.exists { checkIn.tap() }
                Thread.sleep(forTimeInterval: 4)
                pages("\(look.name)-10-slept-checkin", 1)
                // On to the page with the hours: what was said stands there picked, and nothing else is.
                for step in 2...4 where look.name == "en" {
                    let no = app.buttons["No"].firstMatch, next = app.buttons["Next"].firstMatch
                    if no.exists { no.tap() }
                    guard next.exists, next.isEnabled else { break }
                    next.tap()
                    Thread.sleep(forTimeInterval: 1)
                    pages("en-10-slept-checkin-step\(step)", 1)
                }
            }
            guard look.name == "en" else { continue }
            launch(look, tell)
            let short = app.buttons["Only 15 min"].firstMatch
            XCTAssertTrue(short.waitForExistence(timeout: 20), "no short version offered")
            guard short.exists else { continue }
            short.tap()
            Thread.sleep(forTimeInterval: 12)
            pages("en-8-less-short", 2)
            launch(look, tell)
            let off = app.buttons["Day off"].firstMatch
            XCTAssertTrue(off.waitForExistence(timeout: 20), "no day off offered")
            if off.exists { off.tap() }
            Thread.sleep(forTimeInterval: 12)
            pages("en-8-less-off", 2)
            launch(look, tell)
            let stays = app.buttons["Keep my plan"].firstMatch
            XCTAssertTrue(stays.waitForExistence(timeout: 20), "no way to leave the plan alone")
            if stays.exists { stays.tap() }
            Thread.sleep(forTimeInterval: 2)
            pages("en-8-less-kept", 1)
            // Only practice today: the same question without a length, and the day off is seen before it is saved.
            launch(Look(name: "en", arguments: look.arguments.filter { !free.contains($0) } + ["-demoPracticeToday"]), tell)
            let skip = app.buttons["Day off"].firstMatch
            XCTAssertTrue(skip.waitForExistence(timeout: 20), "practice today and no answer to not feeling like it")
            XCTAssertFalse(app.buttons["Only 15 min"].firstMatch.exists, "the coach decides how long practice is")
            pages("en-8-less-practice", 1)
            if skip.exists { skip.tap() }
            XCTAssertTrue(app.buttons["day-change-keep"].firstMatch.waitForExistence(timeout: 20), "the day without practice isn't shown")
            Thread.sleep(forTimeInterval: 8)
            XCTAssertFalse(texts().contains { $0.contains("It already fits") }, "practice became a day off and the page says nothing changes")
            pages("en-8-less-practice-off", 1)
        }
    }

    /// Apple's own check (contrast, touch size, names, text that is cut off or doesn't grow), written down for a person to
    /// judge. It is not VoiceOver used by a person, and says nothing about the reading order.
    /// One test per screen. On Home, Apple's own test service crashes while it writes down a finding (seen on 27 and 28 December
    /// 2026, the same place in Apple's code on both phones), so Home is asked one question at a time and only that one is lost.
    func testAuditDayChange() { audit("day-change", ["-tab", "workout", "-sheet", "dayPreview"]) }
    func testAuditWorkout() { audit("workout", ["-tab", "workout"]) }
    func testAuditTell() { audit("tell", ["-tab", "academy", "-sheet", "tell", "-demo.tellText", "I have 20 minutes and no equipment."]) }
    func testAuditHome() throws {
        let questions: [String: XCUIAccessibilityAuditType] = [
            "contrast": .contrast, "dynamicType": .dynamicType, "textClipped": .textClipped, "hitRegion": .hitRegion,
            "elementDetection": .elementDetection, "description": .sufficientElementDescription, "trait": .trait,
        ]
        let asked = try XCTUnwrap(ProcessInfo.processInfo.environment["AOS_AUDIT"].flatMap { questions[$0] }, "say which question: AOS_AUDIT")
        audit("home", ["-tab", "today"], asked)
    }

    private func audit(_ name: String, _ arguments: [String], _ questions: XCUIAccessibilityAuditType = .all) {
        for look in [Look(name: "en", arguments: Self.english), Look(name: "en-dark", arguments: Self.english + ["-ui.darkMode", "YES"]),
                     Look(name: "en-large", arguments: Self.english + Self.largest)] {
            launch(look, arguments)
            Thread.sleep(forTimeInterval: 10)
            var found: [String] = []
            // Apple's check can give up on a screen by itself; that is written down as "not checked", never as "nothing found".
            do {
                try app.performAccessibilityAudit(for: questions) { issue in
                    let element = issue.element.map { "\($0.elementType.rawValue) “\($0.label)” \($0.frame)" } ?? "no element"
                    found.append("\(issue.compactDescription) | \(element)")
                    return true
                }
            } catch {
                found.append("NOT CHECKED: \(error)")
            }
            // A symbol inside a sentence is read aloud by its file name ("waveform.path.ecg") unless the words alone are given.
            let heard = spoken()
            XCTAssertFalse(heard.isEmpty, "\(name), \(look.name): nothing on the screen could be read, so nothing was checked")
            for label in heard where label.range(of: #"\b[a-z]{3,}\.[a-z]{3,}"#, options: .regularExpression) != nil {
                found.append("Symbol name read aloud | “\(label)”")
                XCTFail("\(name), \(look.name): a symbol's file name would be read aloud: \(label)")
            }
            let list = XCTAttachment(string: found.isEmpty ? "nothing found" : found.joined(separator: "\n"))
            list.name = "audit-\(look.name)-\(name)-text"
            list.lifetime = .keepAlways
            add(list)
        }
    }

    /// What VoiceOver stops at: a button is one stop with its own words, so the picture inside a named button is not read by
    /// itself. (The Workout tab's rows showed "books.vertical" inside a button that only says "Exercise library".)
    private func spoken() -> [String] {
        guard let root = try? app.snapshot() else { return [] }
        var out: [String] = []
        func walk(_ element: XCUIElementSnapshot) {
            if !element.label.isEmpty { out.append(element.label) }
            if element.elementType == .button, !element.label.isEmpty { return }
            for child in element.children { walk(child) }
        }
        walk(root)
        return out
    }

    /// Filmed by the workflow: every answer tapped, one taken back, two in quick succession. Only what a film can show.
    func testDayChangeFilm() {
        // The tests before it may have finished today's workout: then there is nothing left to shorten.
        launch(Look(name: "film", arguments: Self.english + ["-demoWell", "-demoFreshDay", "-demoPracticeToday"]), ["-tab", "workout", "-sheet", "dayChange"])
        XCTAssertTrue(app.buttons["25 minutes"].firstMatch.waitForExistence(timeout: 60), "the answers never came")
        Thread.sleep(forTimeInterval: 8)
        for (name, pause) in [("Practice is off", 3.0), ("25 minutes", 3), ("No gym", 3), ("15 minutes", 3), ("Practice is off", 3), ("45 minutes", 0), ("No gym", 4)] {
            let answer = app.buttons[name].firstMatch
            XCTAssertTrue(answer.exists, "no answer called \(name)")
            guard answer.exists else { return }
            answer.tap()
            Thread.sleep(forTimeInterval: pause)
        }
    }

    /// What an athlete says at once, half understood, contradicting or about an earlier change.
    private func told(_ look: String) -> [(String, String)] {
        switch look {
        case "de": [("two", "Das Training fällt aus und ich habe nur 25 Minuten."), ("moved", "Das Spiel morgen wurde verschoben."), ("maybe", "Das Training fällt heute vielleicht aus."), ("less", "Kein Bock heute")]
        case "ja": [("two", "I have 20 minutes and no equipment."), ("moved", "Tomorrow’s game was moved."), ("less", "I don’t feel like training")]
        default: [("two", "My practice was cancelled and I only have 25 minutes."), ("part", "I have 20 minutes and no equipment. The coach was weird."),
                  ("moved", "Practice finished early and tomorrow’s game was moved."), ("against", "The gym is closed. The gym is open. I have 30 minutes."),
                  ("trained", "I already trained today."), ("maybe", "Practice might be cancelled today."), ("forget", "Forget the last change."),
                  ("talk", "I have no motivation to live"), ("less", "I don’t feel like training"),
                  ("nerves", "I’m so nervous"), ("nervesGame", "I’m nervous about tomorrow’s game"), ("hard", "I got benched today"),
                  ("gameWeek", "I have a game next week"), ("finals", "I have finals on Friday"), ("gym", "I joined a gym"), ("days", "I want to train 3 days a week"), ("burpees", "I hate burpees"),
                  // Days that are over. The demo athlete rated the game four days ago; `-demoPracticeToday` makes today a practice day, so there was one a week ago.
                  ("missedGame", "I missed the game last \(weekday(4))"), ("missedPractice", "I missed practice last \(weekday(7))"),
                  ("teamLifts", "We have team lifting on Tuesday and Thursday"), ("hardPractice", "Hard practice tomorrow"),
                 ("planToday", "What's my workout today?"), ("planWeek", "What does my week look like?"), ("nextGame", "When is my next game?")]
        }
    }

    private func weekday(_ daysAgo: Int) -> String {
        Date(timeIntervalSinceNow: -Double(daysAgo) * 86_400).formatted(Date.FormatStyle(locale: Locale(identifier: "en_US")).weekday(.wide))
    }

    private func launch(_ look: Look, _ extra: [String]) {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-demoData"] + look.arguments + extra
        if let zone = env["AOS_TZ"] { app.launchEnvironment["TZ"] = zone }
        app.launch()
        Thread.sleep(forTimeInterval: 5)
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for label in ["Don’t Allow", "Don't Allow", "Nicht erlauben"] {
            let button = system.buttons[label]
            if button.exists { button.tap() }
        }
    }

    /// The screen, then what follows below it, until nothing new comes.
    private func pages(_ name: String, _ most: Int) {
        var last = ""
        for page in 1...most {
            let words = texts()
            let seen = words.joined(separator: "\n")
            if seen == last { return }
            last = seen
            let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            picture.name = "\(name)-\(page)"
            picture.lifetime = .keepAlways
            add(picture)
            let list = XCTAttachment(string: seen)
            list.name = "\(name)-\(page)-text"
            list.lifetime = .keepAlways
            add(list)
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 1)
        }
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
            default: kind = ""
            }
            if !kind.isEmpty {
                let f = element.frame
                out.append("[\(kind)] \(element.label.isEmpty ? "UNLABELED" : element.label) @\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))")
            }
            for child in element.children { walk(child) }
        }
        walk(root)
        return out
    }
}
