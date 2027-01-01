import XCTest

/// The setup from before and the Living Week, photographed with the same invented athlete: a ski racer, 17, on-snow training on
/// Monday, Tuesday and Thursday, a race on Saturday, some strength training, a gym. Kept outside `app/`; the picture workflow
/// copies it into the UI tests. It gates nothing: what went wrong is in the pictures.
final class LivingWeekPicturesUITests: XCTestCase {
    private var app = XCUIApplication()
    private let env = ProcessInfo.processInfo.environment
    private enum Words: String { case en, de, ja }

    override func setUpWithError() throws {
        try XCTSkipUnless(env["AOS_REVIEW"] != nil, "pictures only run from the picture workflow")
        continueAfterFailure = true
    }

    // MARK: The ski racer, old and new

    func testOldSkiRacer() {
        launch(living: false)
        shot("old-01-opening")
        birthday()
        pickSport("skiing", search: "ski"); shot("old-02-sport"); next()
        shot("old-03-experience"); tap("experience.intermediate"); next()
        tap("place.gym"); shot("old-04-place"); next()
        shot("old-05-week-empty")
        for day in [2, 3, 5] { tap("day.\(day)") }
        wait(0.6)
        // The setup from before asks only about today and tomorrow, so a race on Saturday can't be told on most days.
        tapLabel("No"); shot("old-06-week"); next(); plan("old-07-plan")
        home("old-08-home")
    }

    func testNewSkiRacer() {
        launch(living: true)
        shot("new-01-opening")
        birthday()
        pickSport("skiing", search: "ski"); shot("new-02-sport"); next()
        shot("new-03-week-empty")
        skiWeek()
        shot("new-04-week")
        // One day differently.
        tap("living.edit.practice"); shot("new-05-days"); tap("living.often.\(key(weekday: 5))"); shot("new-05-days-menu")
        tapLabel("Only this week"); wait(0.5); shot("new-05-days-once"); closeSheet()
        shot("new-06-week-corrected")
        // The rest in words.
        say("training Friday"); shot("new-07-question"); tapLabel("Not right"); wait(0.6); shot("new-07-not-right")
        clearText()
        next(); shot("new-08-strength"); tap("experience.intermediate"); wait(0.5); tap("place.gym"); shot("new-09-place")
        next(); plan("new-10-plan")
        for (name, day) in [("practice", 5), ("race", 7), ("sunday", 1)] { app.swipeDown(velocity: .fast); wait(0.5); tap("living.\(key(weekday: day))"); wait(0.6); shot("new-11-day-\(name)") }
        tryAChange("new-12-try")
        // An earlier answer, changed from the last page.
        reach("living.answer.0"); tap("living.answer.0"); wait(0.8); shot("new-13-back-to-week")
        tap("living.\(key(weekday: 4))"); wait(0.5); shot("new-13-wednesday-added")
        next(); shot("new-14-nothing-asked-twice"); next(); plan("new-15-plan-changed")
        home("new-16-home")
    }

    // MARK: What isn't known, and what hurts

    func testNotSure() {
        week("soccer", search: "socc")
        tapLabel("Not sure yet"); shot("unsure-1-week")
        finish(place: "place.none"); plan("unsure-2-plan"); home("unsure-3-home")
    }

    func testNoFixedDays() {
        week("track-and-field", search: "track")
        tapLabel("No fixed days"); shot("nofixed-1-week")
        say("I can't train Friday"); shot("nofixed-1-cant"); tapLabel("Yes"); wait(0.6); shot("nofixed-1-kept")
        finish(place: "place.home"); plan("nofixed-2-plan")
    }

    func testWhatHurtsIsNeverLost() {
        week("soccer", search: "socc")
        say("practice Monday, my knee hurts"); shot("hurts-1-asked"); tapLabel("Save it"); wait(0.6); shot("hurts-2-days")
        if !tapLabel("Yes, every week") { tapLabel("Yes") }
        wait(0.6); shot("hurts-3-week")
        finish(place: "place.gym"); plan("hurts-4-plan")
    }

    /// "It hurts" without a place, and a headache: asked before anything about the days.
    func testAskedBeforeTheDays() {
        week("soccer", search: "socc")
        say("practice Monday, it hurts"); shot("asked-1-where")
        tapLabel("Knee"); wait(0.5); app.swipeUp(velocity: .slow); wait(0.5); shot("asked-2-how-much")
        tapLabel("A little"); wait(0.4); tapLabel("Next"); wait(0.8); shot("asked-3-days")
        week("soccer", search: "socc")
        say("I have a headache"); shot("asked-4-head"); reach("Yes, or I'm not sure"); tapLabel("Yes, or I'm not sure"); wait(0.8); shot("asked-5-now")
        tapLabel("OK"); wait(0.4); app.swipeDown(velocity: .fast); wait(0.5); tap("living.\(key(weekday: 3))"); wait(0.4)
        finish(place: "place.gym"); plan("asked-6-paused")
    }

    /// The ski racer types nothing: the team's calendar (an invented phone's, `SampleCalendars`) has the week.
    func testFromTheCalendar() {
        week("skiing", search: "ski", extra: ["-sampleCalendars"])
        reach("living.calendar"); shot("calendar-1-offer"); tap("living.calendar"); wait(1.5); shot("calendar-2-which")
        tapPart("Ski Team 2027"); wait(1.2); shot("calendar-3-found"); tapLabel("Use this calendar"); wait(1.2); shot("calendar-4-line")
        app.swipeDown(velocity: .fast); wait(0.6); shot("calendar-5-week")
        reach("living.edit.practice"); tap("living.edit.practice"); wait(1.2); shot("calendar-6-days"); closeSheet()
        finish(place: "place.gym"); plan("calendar-7-plan"); home("calendar-8-home")
    }

    func testNotUnderstood() {
        week("soccer", search: "socc")
        say("my cousin likes pizza"); shot("unread-1")
        tapLabel("OK"); wait(0.4); shot("unread-2")
    }

    /// Not knowing the days yet, in the athlete's own words, and a maybe on one day.
    func testOwnWordsNotSure() {
        week("soccer", search: "socc")
        say("it depends on my coach"); shot("notsure-1")
        tapLabel("Yes"); wait(0.4); shot("notsure-2")
    }

    // MARK: Dark, large, other languages

    func testDark() {
        week("skiing", search: "ski", extra: ["-ui.darkMode", "YES"]); skiWeek(); shot("dark-1-week")
        finish(place: "place.gym"); plan("dark-2-plan")
    }

    func testLargeText() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        launch(living: true, extra: large); shot("large-0-opening")
        birthday(); pickSport("soccer", search: "socc"); next()
        shot("large-1-week"); reach("living.\(key(weekday: 3))"); tap("living.\(key(weekday: 3))"); wait(0.4); shot("large-2-week"); app.swipeUp(velocity: .slow); wait(0.6); shot("large-3-week")
        finish(place: "place.none"); plan("large-4-plan")
    }

    func testGerman() { language(.de, "Training Mo und Mi", "de") }
    func testJapanese() { language(.ja, "月曜と水曜に練習", "ja") }

    private func language(_ words: Words, _ sentence: String, _ name: String) {
        launch(living: true, words: words); shot("\(name)-0-opening")
        birthday(); pickSport("soccer", search: "socc", scrolls: true); next()
        tap("living.\(key(weekday: 6))"); wait(0.4); shot("\(name)-1-week")
        say(sentence); shot("\(name)-2-question")
        // The first answer under the question: yes, every week.
        if let yes = buttons().filter({ $0.identifier.isEmpty && $0.frame.minY > app.frame.height * 0.45 }).min(by: { $0.frame.minY < $1.frame.minY }) { tap(yes); wait(0.6) }
        shot("\(name)-3-answered")
        finish(place: "place.gym"); plan("\(name)-4-plan")
    }

    // MARK: Short on time in the middle of a workout

    func testShortOnTime() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        // Names here take only those pictures; empty = all of them.
        let only: Set<String> = ["soon-large", "soon-en"]
        for (name, words, extra) in [("short-en", Words.en, [String]()), ("short-dark", .en, ["-ui.darkMode", "YES"]), ("short-large", .en, large),
                                     ("short-de", .de, []), ("short-ja", .ja, []), ("one-en", .en, ["-sheet", "live"]), ("soon-en", .en, ["-demoPracticeSoon"]), ("soon-de", .de, ["-demoPracticeSoon", "-ui.darkMode", "YES"]),
                                     ("soon-large", .en, large + ["-demoPracticeSoon"])] where only.isEmpty || only.contains(name) {
            app.terminate()
            app = XCUIApplication()
            let locale = ["en": "en_US", "de": "de_DE", "ja": "ja_JP"][words.rawValue] ?? "en_US"
            app.launchArguments = ["-demoData", "-tab", "workout", "-ui.language", words.rawValue,
                                   "-AppleLanguages", "(\(words.rawValue))", "-AppleLocale", locale] + extra + (extra.contains("-sheet") ? [] : ["-sheet", "liveGym"])
            if let zone = env["AOS_TZ"] { app.launchEnvironment["TZ"] = zone }
            app.launch(); wait(9)
            if extra.contains("-demoPracticeSoon") { shot("\(name)-0-said"); tap("live.nextUp"); wait(1.6); shot("\(name)-1-ready"); tap("short.accept"); wait(1); shot("\(name)-2-taken")
                // On to the first rest: does its clock stand clear of the buttons?
                for _ in 0..<4 where !app.buttons["Skip rest"].exists { tap("live.action"); wait(2) }
                shot("\(name)-3-rest"); continue
            }
            // One set first, as somebody in the middle of a workout.
            tap("live.action"); wait(2); shot("\(name)-0-workout")
            tapLabel(["en": "Swap or skip", "de": "Geht nicht?", "ja": "替える・とばす"][words.rawValue] ?? ""); wait(1.2)
            reach("live.shortOnTime"); shot("\(name)-1-door"); tap("live.shortOnTime"); wait(1.6); shot("\(name)-2-question")
            let choices = buttons().map(\.identifier).filter { $0.hasPrefix("short.") && $0 != "short.accept" }
            for choice in choices where choice == choices.first || choice == "short.20" || choice == choices.last {
                tap(choice); wait(0.8); shot("\(name)-3-\(choice.dropFirst(6))")
            }
            if choices.contains("short.20") { tap("short.20"); wait(0.6) }
            if words == .en { pages("\(name)-4-page", 3) }
            tap("short.accept"); wait(1); shot("\(name)-5-taken")
        }
    }

    // MARK: Filmed by the workflow

    func testFilmNew() {
        launch(living: true, settle: 0.2); wait(2.5)
        birthday(); pickSport("skiing", search: "ski"); next(); wait(1.2)
        skiWeek(slow: true); wait(1.5)
        next(); wait(1); tap("experience.intermediate"); wait(1); tap("place.gym"); wait(1); next()
        waitForPlan(); wait(3); tap("living.\(key(weekday: 1))"); wait(2)
        tryAChange(nil)
        reach("living.answer.0"); wait(1); tap("living.answer.0"); wait(1.5)
        let wednesday = "living.\(key(weekday: 4))"
        tap(wednesday); wait(1.2)
        // Tapped before the page stood still: once more, but never twice on a day that is already added.
        if app.buttons[wednesday].exists, (app.buttons[wednesday].value as? String) == "Nothing yet" { tap(wednesday); wait(1.2) }
        next(); wait(1); next(); waitForPlan(); wait(3)
        home(nil); wait(3)
    }

    func testFilmOld() {
        launch(living: false, settle: 0.2); wait(2.5)
        birthday(); pickSport("skiing", search: "ski"); next(); wait(1)
        tap("experience.intermediate"); wait(0.8); next(); wait(1); tap("place.gym"); wait(0.8); next(); wait(1)
        for day in [2, 3, 5] { tap("day.\(day)"); wait(0.6) }
        tapLabel("No"); wait(1); next(); waitForPlan(); wait(3)
        home(nil); wait(3)
    }

    // MARK: Steps

    /// The check-in must reach its first question soon, whatever Apple Health does; and the calendar's week starts like the others.
    func testCheckInAndCalendar() {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-tab", "today", "-sheet", "checkIn"]
        app.launch(); wait(7); shot("checkin-first")
        app.terminate()
        app.launchArguments = ["-demoData", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-tab", "progress"]
        app.launch(); wait(6); shot("calendar")
    }

    private func launch(living: Bool, words: Words = .en, extra: [String] = [], settle: TimeInterval = 3) {
        app.terminate()
        app = XCUIApplication()
        let locale = ["en": "en_US", "de": "de_DE", "ja": "ja_JP"][words.rawValue] ?? "en_US"
        app.launchArguments = ["-onboardingTestStore", "-onboarding.livingWeek", living ? "YES" : "NO", "-ui.language", words.rawValue,
                               "-AppleLanguages", "(\(words.rawValue))", "-AppleLocale", locale] + extra
        if let zone = env["AOS_TZ"] { app.launchEnvironment["TZ"] = zone }
        app.launch(); wait(settle)
    }

    private func week(_ sport: String, search: String, extra: [String] = []) {
        launch(living: true, extra: extra)
        birthday(); pickSport(sport, search: search); next(); wait(0.6)
    }

    private func birthday() {
        if !tap("welcome.start") { tapLabel("Get started") }
        wait(1)
        let fields = app.textFields
        guard fields.firstMatch.waitForExistence(timeout: 6) else { return }
        // Every region writes the day in its own order; the year is the widest answer and always four digits.
        let german = app.launchArguments.contains("de_DE"), japanese = app.launchArguments.contains("ja_JP")
        let parts: [String] = german ? ["12", "04", "2009"] : japanese ? ["2009", "04", "12"] : ["04", "12", "2009"]
        for (index, digits) in parts.enumerated() {
            let field = fields.element(boundBy: index)
            guard field.exists else { continue }
            field.tap(); field.typeText(digits)
        }
        wait(0.5); next(); wait(1.2)
    }

    private func pickSport(_ slug: String, search: String, scrolls: Bool = false) {
        let id = "sport.\(slug)"
        if !scrolls, app.textFields["sport.search"].exists {
            app.textFields["sport.search"].tap(); app.textFields["sport.search"].typeText(search); wait(0.8)
            // The keyboard covers the button at the bottom until a sport is picked.
            if tap(id) || buttons().first(where: { $0.identifier.hasPrefix("sport.") && $0.frame.minY > 200 }).map({ tap($0); return true }) == true { wait(0.8); return }
        }
        reach(id); tap(id); wait(0.8)
    }

    /// Monday and Tuesday in one stroke when they stand side by side, Thursday by a tap, the race on Saturday.
    private func skiWeek(slow: Bool = false) {
        let monday = app.buttons["living.\(key(weekday: 2))"], tuesday = app.buttons["living.\(key(weekday: 3))"]
        if monday.exists, tuesday.exists, monday.frame.minX < tuesday.frame.minX {
            monday.press(forDuration: 0.05, thenDragTo: tuesday)
        } else { tap("living.\(key(weekday: 2))"); tap("living.\(key(weekday: 3))") }
        wait(slow ? 1 : 0.4)
        tap("living.\(key(weekday: 5))"); wait(slow ? 1 : 0.3)
        tap("living.brush.game"); wait(slow ? 0.8 : 0.3); tap("living.\(key(weekday: 7))"); wait(0.5)
        tap("living.brush.practice"); wait(0.3)
    }

    private func say(_ text: String) {
        reach("living.say")
        let field = app.textViews["living.say"].exists ? app.textViews["living.say"] : app.textFields["living.say"]
        guard field.waitForExistence(timeout: 4) else { shot("no-field"); return }
        field.tap(); field.typeText(text); wait(0.5); shot("typing-\(name.filter(\.isLetter))")
        tap("living.read"); wait(1)
    }

    private func clearText() {
        let field = app.textViews["living.say"].exists ? app.textViews["living.say"] : app.textFields["living.say"]
        guard field.exists, let text = field.value as? String else { return }
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: text.count)); wait(0.3)
        app.swipeDown(velocity: .fast); wait(0.6)
    }

    private func finish(place: String) {
        next(); wait(0.8); reach("experience.intermediate"); tap("experience.intermediate"); wait(0.6); reach(place); tap(place); wait(0.6); next()
    }

    private func tryAChange(_ shots: String?) {
        reach("living.try")
        guard tap("living.try") else { return }
        wait(2.5); if let shots { shot("\(shots)-1-open") }
        // What happens most often: the coach calls practice for today, or calls it off when today has it (the week starts on the real day). Then another amount of time on top.
        if ["There is training", "There is practice", "Training is off", "Practice is off"].contains(where: { tapLabel($0) }) { wait(3); if let shots { shot("\(shots)-2-changed") } else { wait(1.5) } }
        if let shots, tapLabel("25 minutes") { wait(3); shot("\(shots)-2-minutes") }
        closeSheet(); if let shots { shot("\(shots)-3-week-untouched") }
    }

    private func closeSheet() {
        if !tapLabel("Close"), !tapLabel("Done") { app.swipeDown(velocity: .fast) }
        wait(1)
    }

    private func plan(_ name: String) {
        shot("\(name)-building"); waitForPlan(); wait(1); pages(name, 4); app.swipeDown(velocity: .fast); wait(0.6); app.swipeDown(velocity: .fast); wait(0.6)
    }

    private func waitForPlan() {
        for _ in 0..<40 where !buttons().contains(where: { $0.identifier == "living.answer.0" || $0.label == "Look around first" || $0.label == "Go to Home" }) { wait(0.5) }
    }

    private func home(_ name: String?) {
        if !tapLabel("Look around first") { tapLabel("Go to Home") }
        wait(4)
        // The morning question of the system, if it comes.
        for label in ["Don’t Allow", "Don't Allow", "Not Now"] {
            let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[label]
            if button.exists { button.tap(); wait(0.8) }
        }
        if let name { shot("\(name)-0"); pages(name, 3) }
    }

    /// The one button at the bottom of every page of the setup.
    private func next() {
        let low = buttons().filter { $0.frame.width > app.frame.width * 0.6 && $0.frame.minY > app.frame.height * 0.45 && $0.identifier.isEmpty }
        if let main = low.max(by: { $0.frame.maxY < $1.frame.maxY }) { tap(main) }
        wait(1)
    }

    // MARK: Helpers

    /// The next day with this weekday (1 = Sunday), as the days are named inside the app; on the app's own clock.
    private func key(weekday: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        if let zone = env["AOS_TZ"].flatMap(TimeZone.init(identifier:)) { calendar.timeZone = zone }
        let today = calendar.startOfDay(for: .now)
        let date = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }.first { calendar.component(.weekday, from: $0) == weekday } ?? today
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private func wait(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }

    private func reach(_ id: String) {
        for _ in 0..<12 {
            if let hit = buttons(all: true).first(where: { $0.identifier == id }), hit.frame.midY > 120, hit.frame.midY < app.frame.height - 130 { return }
            app.swipeUp(velocity: .slow); wait(0.4)
        }
    }

    private func pages(_ name: String, _ most: Int) {
        var last = ""
        for page in 1...most {
            let words = texts().joined(separator: "\n")
            if words == last { return }
            last = words
            shot("\(name)-\(page)")
            app.swipeUp(velocity: .slow); wait(0.9)
        }
    }

    /// How long the snapshots take beside the app's own steps: a slow walk is either a busy app or a busy Mac.
    private func timed<T>(_ step: String, _ work: () -> T) -> T {
        let start = Date.now
        let result = work()
        let took = Date.now.timeIntervalSince(start)
        if took > 1.5 { print("SLOW-STEP \(name) \(step) \(String(format: "%.1f", took)) s") }
        return result
    }

    private func shot(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name; picture.lifetime = .keepAlways; add(picture)
        let list = XCTAttachment(string: texts().joined(separator: "\n"))
        list.name = "\(name)-text"; list.lifetime = .keepAlways; add(list)
    }

    private func tapPart(_ part: String) {
        if let hit = buttons().first(where: { $0.label.contains(part) }) { tap(hit) }
    }

    private struct Tappable { let label: String; let identifier: String; let frame: CGRect }

    /// By its place, so a view that redraws can't fail the walk.
    private func tap(_ target: Tappable) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: target.frame.midX, dy: target.frame.midY)).tap()
        print("STEP \(name) tap \(target.identifier.isEmpty ? target.label : target.identifier) at \(Date.now.formatted(date: .omitted, time: .standard))")
    }

    @discardableResult private func tap(_ id: String) -> Bool {
        guard let hit = buttons().last(where: { $0.identifier == id }) else { return false }
        tap(hit); return true
    }

    @discardableResult private func tapLabel(_ label: String) -> Bool {
        guard let hit = buttons().last(where: { $0.label == label }) else { return false }
        tap(hit); return true
    }

    private func buttons(all: Bool = false) -> [Tappable] {
        guard let root = timed("snapshot", { try? app.snapshot() }) else { return [] }
        let screen = root.frame
        var out: [Tappable] = []
        func walk(_ element: XCUIElementSnapshot) {
            let kinds: [XCUIElement.ElementType] = all ? [.button, .popUpButton, .menuItem, .textField, .textView] : [.button, .popUpButton, .menuItem]
            if kinds.contains(element.elementType), all || element.isEnabled, element.frame.width > 1,
               screen.contains(CGPoint(x: element.frame.midX, y: element.frame.midY)) {
                out.append(Tappable(label: element.label, identifier: element.identifier, frame: element.frame))
            }
            for child in element.children { walk(child) }
        }
        walk(root)
        return out
    }

    /// Every word and button with its place and size: small targets, missing names and cut text can be found without looking.
    private func texts() -> [String] {
        guard let root = timed("snapshot", { try? app.snapshot() }) else { return [] }
        var out: [String] = []
        func walk(_ element: XCUIElementSnapshot) {
            let kind: String? = switch element.elementType {
            case .button, .popUpButton: "B"
            case .staticText: "T"
            case .textField, .textView, .searchField: "F"
            default: nil
            }
            if let kind {
                let f = element.frame
                let value = (element.value as? String).map { $0.isEmpty ? "" : " = \($0)" } ?? ""
                out.append("[\(kind)]\(element.isEnabled ? "" : "(off)") \(element.label.isEmpty ? "UNLABELED" : element.label)\(value) #\(element.identifier) @\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))")
            }
            for child in element.children { walk(child) }
        }
        walk(root)
        return out
    }
}
