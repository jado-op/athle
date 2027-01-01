import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The seven-page setup (#40, change 2): what is asked, in which order, and what the last page says about today.
final class SetupPlanTests: XCTestCase {
    private var calendar: Calendar { BirthdayEntry.gregorian(TimeZone(identifier: "Europe/Berlin")!) }
    private func day(_ y: Int, _ m: Int, _ d: Int, hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }

    // MARK: Never again

    func testSomebodyWithASportIsNeverSetUpAgain() {
        XCTAssertFalse(SetupGate.needsSetup(sports: 1, restorePending: false))
        XCTAssertFalse(SetupGate.needsSetup(sports: 3, restorePending: true))
        XCTAssertFalse(SetupGate.needsSetup(sports: 0, restorePending: true), "a backup on its way waits, it isn't overwritten")
        XCTAssertTrue(SetupGate.needsSetup(sports: 0, restorePending: false))
    }

    /// Everybody who used ATHLE before this version: a sport, and none of the setup's own keys.
    func testAnExistingAthleteNeverSeesAnyPageOfIt() {
        for open in [nil, "", "2026-12-22"] {
            XCTAssertFalse(SetupGate.shows(sports: 1, restorePending: false, open: open, today: "2026-12-23"))
            XCTAssertFalse(SetupGate.shows(sports: 0, restorePending: true, open: open, today: "2026-12-23"))
        }
        XCTAssertFalse(SetupGate.shows(sports: 1, restorePending: true, open: "2026-12-23", today: "2026-12-23"))
    }

    func testTheLastPageStaysOpenForItsDay() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "SetupGateTests"))
        suite.removePersistentDomain(forName: "SetupGateTests")
        func shows(_ sports: Int, _ day: String) -> Bool {
            SetupGate.shows(sports: sports, restorePending: false, open: suite.string(forKey: SetupGate.openKey), today: day)
        }
        XCTAssertTrue(shows(0, "2026-12-23"), "a new athlete")
        SetupGate.open(on: "2026-12-23", suite)
        XCTAssertTrue(shows(1, "2026-12-23"), "closed on the first workout")
        XCTAssertFalse(shows(1, "2026-12-24"), "the next day opens Home")
        SetupGate.close(suite)
        XCTAssertFalse(shows(1, "2026-12-23"))
    }

    func testFiveQuestionsAndUnknownPagesOpenTheFirst() {
        XCTAssertEqual(SetupPage.allCases.compactMap(\.question), [2, 3, 4, 5], "the birthday is question 1")
        XCTAssertEqual(SetupPage.resume("week"), .week)
        XCTAssertEqual(SetupPage.resume("first"), .first, "a closed app reopens the first workout")
        XCTAssertEqual(SetupPage.resume("season"), .sport, "a page of an older setup")
        XCTAssertEqual(SetupPage.resume(nil), .sport)
    }

    func testTheWeekDraftBelongsToOneAthlete() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "SetupPlanTests"))
        suite.removePersistentDomain(forName: "SetupPlanTests")
        var draft = SetupWeekDraft(athleteID: "me")
        draft.place = SetupPlace.home.rawValue
        draft.noFixedDays = true
        draft.game = SetupGame.tomorrow.rawValue
        SetupWeekDraft.save(draft, suite)
        XCTAssertEqual(SetupWeekDraft.load(athleteID: "me", suite), draft)
        XCTAssertNil(SetupWeekDraft.load(athleteID: "other", suite))
        SetupWeekDraft.clear(suite)
        XCTAssertNil(SetupWeekDraft.load(athleteID: "me", suite))
    }

    // MARK: Birthday

    func testFieldsFollowTheRegion() {
        XCTAssertEqual(BirthdayEntry.order(locale: Locale(identifier: "en_US")), [.month, .day, .year])
        XCTAssertEqual(BirthdayEntry.order(locale: Locale(identifier: "de_DE")), [.day, .month, .year])
        XCTAssertEqual(BirthdayEntry.order(locale: Locale(identifier: "ja_JP")), [.year, .month, .day])
    }

    func testTypingADate() {
        var entry = BirthdayEntry()
        XCTAssertEqual(entry.check(now: day(2026, 12, 23), calendar: calendar), .incomplete)
        entry[.month] = "3"
        XCTAssertTrue(entry.isFull(.month))
        entry[.month] = "1"
        XCTAssertFalse(entry.isFull(.month), "could be December")
        entry[.month] = "03"
        entry[.day] = "4x"
        XCTAssertEqual(entry.day, "4")
        entry[.year] = "20101"
        XCTAssertEqual(entry.year, "2010")
        XCTAssertEqual(entry.check(now: day(2026, 12, 23), calendar: calendar), .date(day(2010, 3, 4)))
        XCTAssertEqual(BirthdayEntry(date: day(2010, 3, 4), calendar: calendar).check(now: day(2026, 12, 23), calendar: calendar), .date(day(2010, 3, 4)))
    }

    func testDatesThatDontExist() {
        func check(_ d: String, _ m: String, _ y: String) -> BirthdayEntry.Check {
            var entry = BirthdayEntry()
            entry.day = d
            entry.month = m
            entry.year = y
            return entry.check(now: day(2026, 12, 23), calendar: calendar)
        }
        XCTAssertEqual(check("31", "2", "2010"), .impossible)
        XCTAssertEqual(check("29", "2", "2011"), .impossible)
        XCTAssertEqual(check("29", "2", "2012"), .date(day(2012, 2, 29)))
        XCTAssertEqual(check("1", "13", "2010"), .impossible)
        XCTAssertEqual(check("24", "12", "2026"), .impossible, "tomorrow")
        XCTAssertEqual(check("1", "1", "10"), .incomplete, "a year has four digits")
    }

    // MARK: Sport, place, week

    func testEightTilesThatAllExist() {
        for region in ["US", "DE", "BR", nil] {
            let tiles = SetupSports.tiles(region: region)
            XCTAssertEqual(tiles.count, 8)
            XCTAssertEqual(Set(tiles).count, 8)
            XCTAssertTrue(tiles.allSatisfy { allSportsBySlug[$0] != nil }, "\(tiles)")
        }
    }

    func testRunningAndGoingBack() {
        XCTAssertTrue(SetupSports.meansRunning(" Running "))
        XCTAssertFalse(SetupSports.meansRunning("rowing"))
        XCTAssertTrue(SetupSports.keepsRole(configured: "soccer", picked: "soccer"), "B047")
        XCTAssertFalse(SetupSports.keepsRole(configured: "soccer", picked: "tennis"))
        XCTAssertFalse(SetupSports.keepsRole(configured: nil, picked: "tennis"))
    }

    func testPlacesOnlyNameKnownEquipmentAndNeverRoom() {
        let all = SetupPlace.gym.kit.union(SetupPlace.extras)
        XCTAssertTrue(all.allSatisfy { equipmentLevelByTag[$0] != nil }, "\(all.filter { equipmentLevelByTag[$0] == nil })")
        XCTAssertTrue(all.isDisjoint(with: Set(TrainingSpace.allCases.map(\.tag))), "sprints, jumps and throws are asked later")
        XCTAssertTrue(SetupPlace.home.kit.isEmpty)
        XCTAssertTrue(SetupPlace.none.kit.isEmpty)
    }

    func testTheWeekStartsAsTheRegionDoes() {
        var c = calendar
        c.firstWeekday = 2
        XCTAssertEqual(SetupWeek.weekdays(calendar: c), [2, 3, 4, 5, 6, 7, 1])
        c.firstWeekday = 1
        XCTAssertEqual(SetupWeek.weekdays(calendar: c), [1, 2, 3, 4, 5, 6, 7])
    }

    func testEverySportGetsAWholeQuestion() {
        for sport in allSports {
            let words = SportLanguage.of(sport.slug)
            XCTAssertNotEqual(SetupWeek.gameQuestion(words), "Anything on today or tomorrow?", "\(sport.slug): \(words.event)")
        }
        XCTAssertEqual(SetupWeek.question(sportSlug: "soccer", language: .of("soccer")), "When do you practice?")
        XCTAssertEqual(SetupWeek.question(sportSlug: "cross-country", language: .of("cross-country")), "Which days do you run or train?")
        XCTAssertEqual(SetupWeek.question(sportSlug: "tennis", language: .of("tennis")), "Which days do you train for your sport?")
    }

    func testAGameHasNoMadeUpTime() {
        let now = day(2026, 12, 23, hour: 15)
        XCTAssertNil(SetupGame.no.date(from: now, calendar: calendar))
        XCTAssertEqual(SetupGame.today.date(from: now, calendar: calendar), day(2026, 12, 23))
        XCTAssertEqual(SetupGame.tomorrow.date(from: now, calendar: calendar), day(2026, 12, 24))
    }

    // MARK: The last page tells the truth about today

    /// "I can't train today" and fainting: nothing is offered, whatever else is on that day.
    func testADayOffOffersNothing() {
        for change in [{ $0.practiceToday = true }, { $0.gameToday = true }, { $0.gameTomorrow = true }, { _ in }] as [(inout FirstWorkoutPage.Facts) -> Void] {
            var f = facts()
            f.easyMinutes = 8
            f.workout = nil
            f.cantTrain = true
            change(&f)
            let page = FirstWorkoutPage.decide(f)
            XCTAssertEqual(page.title, "No workout today")
            XCTAssertEqual(page.action, .home)
            XCTAssertNil(page.link)
            XCTAssertNil(page.otherRow)
        }
    }

    private func facts(_ experience: TrainingExperience = .beginner, place: SetupPlace = .gym, hour: Int = 16) -> FirstWorkoutPage.Facts {
        var f = FirstWorkoutPage.Facts(hour: hour, experience: experience, place: place)
        f.workout = .init(title: "Full body", minutes: 15, rightHere: experience != .experienced)
        f.otherMinutes = 30
        f.easyMinutes = 12
        f.next = ("Thursday", "Full body")
        return f
    }

    func testAFreeDay() {
        let page = FirstWorkoutPage.decide(facts())
        XCTAssertEqual(page.title, "Your first workout")
        XCTAssertEqual(page.card, "Full body · 15 min")
        XCTAssertEqual(page.line, "Right here, no equipment. It starts light.")
        XCTAssertEqual(page.otherRow, "At the gym right now? 30 min")
        XCTAssertEqual(page.button, "Start")
        XCTAssertEqual(page.link, "Look around first")
        XCTAssertEqual(FirstWorkoutPage.decide(facts(.intermediate, place: .home)).line, "Right here, no equipment. A bit of everything.")
        XCTAssertEqual(FirstWorkoutPage.decide(facts(.intermediate, place: .home)).otherRow, "Got your equipment there? 30 min")
        XCTAssertEqual(FirstWorkoutPage.decide(facts(place: .none)).otherRow, "More time? 30 min")
        // "More time? 16 min" beside 15 minutes is no choice; with a gym the other version is about the equipment.
        var close = facts(place: .none)
        close.otherMinutes = 16
        XCTAssertNil(FirstWorkoutPage.decide(close).otherRow)
        close.place = .gym
        XCTAssertEqual(FirstWorkoutPage.decide(close).otherRow, "At the gym right now? 16 min")
        var regular = facts(.experienced)
        regular.workout?.minutes = 30
        regular.otherMinutes = 15
        XCTAssertEqual(FirstWorkoutPage.decide(regular).line, "Built for your sport, with your equipment.")
        XCTAssertEqual(FirstWorkoutPage.decide(regular).otherRow, "Not there right now? 15 min, no equipment")
    }

    func testPracticeAndGameDays() {
        var f = facts()
        f.practiceToday = true
        var page = FirstWorkoutPage.decide(f)
        XCTAssertEqual(page.title, "Practice today")
        XCTAssertEqual(page.line, "Practice is your training today. First workout: Thursday.")
        XCTAssertEqual(page.button, "Easy movement · 12 min")
        XCTAssertEqual(page.action, .easy)
        XCTAssertEqual(page.link, "Go to Home")
        f.experience = .intermediate
        f.workout = .init(title: "Upper body", minutes: 16, rightHere: false)
        page = FirstWorkoutPage.decide(f)
        XCTAssertEqual(page.title, "Upper body")
        XCTAssertEqual(page.line, "16 min. Do it after practice.")
        // Practice is still ahead: the workout waits behind the quiet link.
        XCTAssertEqual(page.action, .home)
        XCTAssertEqual(page.linkAction, .start)
        f.gameTomorrow = true
        XCTAssertEqual(FirstWorkoutPage.decide(f).line, "Just a little today. First workout: Thursday.")
        // The same one Home shows next, with the same minutes; with pain the page stays with easy movement.
        f.workout = .init(title: "Quick warm-up for tomorrow", minutes: 17, rightHere: false)
        XCTAssertEqual(FirstWorkoutPage.decide(f).card, "Quick warm-up for tomorrow · 17 min")
        XCTAssertEqual(FirstWorkoutPage.decide(f).action, .start)
        f.hurts = true
        XCTAssertNotEqual(FirstWorkoutPage.decide(f).action, .start)
        f.hurts = false
        f.workout = nil
        XCTAssertNotEqual(FirstWorkoutPage.decide(f).action, .start)
        f.gameToday = true
        page = FirstWorkoutPage.decide(f)
        XCTAssertEqual(page.title, "Game day")
        XCTAssertEqual(page.action, .easy)
    }

    func testTheSportsOwnWordForPractice() {
        var f = facts()
        f.practiceToday = true
        f.saysTraining = true
        XCTAssertEqual(FirstWorkoutPage.decide(f).title, "Training today")
        XCTAssertEqual(FirstWorkoutPage.decide(f).line, "That's enough for today. First workout: Thursday.")
        f.experience = .intermediate
        XCTAssertEqual(FirstWorkoutPage.decide(f).line, "15 min. Do it after training.")
        XCTAssertEqual(FirstWorkoutPage.decide(f).link, "Training is over? Start now")
    }

    /// Pain told in the setup is on the page, and no weekday is promised while it's open.
    func testPainIsNamedAndPromisesNoDay() {
        var f = facts()
        f.hurts = true
        XCTAssertEqual(FirstWorkoutPage.decide(f).line, "It leaves out what hurts.")
        XCTAssertEqual(FirstWorkoutPage.decide(f).action, .start)
        f.practiceToday = true
        XCTAssertEqual(FirstWorkoutPage.decide(f).title, "Practice today")
        XCTAssertEqual(FirstWorkoutPage.decide(f).line, "Tell your coach what hurts before you start.")
        f.experience = .intermediate
        XCTAssertEqual(FirstWorkoutPage.decide(f).line, "15 min. Do it after practice. It leaves out what hurts.")
        f.workout = nil
        f.practiceToday = false
        XCTAssertEqual(FirstWorkoutPage.decide(f).title, "No workout today")
        for (practice, today, tomorrow, hour) in [(false, false, false, 16), (true, false, false, 16), (false, true, false, 16), (false, false, true, 16), (false, false, false, 22)] {
            f.practiceToday = practice
            f.gameToday = today
            f.gameTomorrow = tomorrow
            f.hour = hour
            XCTAssertFalse(FirstWorkoutPage.decide(f).line.contains("Thursday"))
        }
    }

    func testAfterNineAndBeforeFive() {
        for hour in [21, 23, 0, 4] {
            var f = facts(hour: hour)
            f.gameToday = true
            let page = FirstWorkoutPage.decide(f)
            XCTAssertEqual(page.title, "You're all set")
            XCTAssertEqual(page.line, "First workout: Thursday, full body.")
            XCTAssertEqual(page.action, .home)
            XCTAssertNil(page.link)
        }
        XCTAssertEqual(FirstWorkoutPage.decide(facts(hour: 5)).action, .start)
        XCTAssertEqual(FirstWorkoutPage.decide(facts(hour: 20)).action, .start)
    }

    func testOfflineAndNeverAnEmptyPage() {
        var f = facts()
        f.offline = true
        let page = FirstWorkoutPage.decide(f)
        XCTAssertEqual(page.line, "You're offline. This one works anyway.")
        XCTAssertNil(page.otherRow)
        for practice in [false, true] {
            for game in 0..<3 {
                for hour in 0..<24 {
                    var bare = FirstWorkoutPage.Facts(hour: hour, experience: .beginner, place: .none)
                    bare.practiceToday = practice
                    bare.gameToday = game == 1
                    bare.gameTomorrow = game == 2
                    let page = FirstWorkoutPage.decide(bare)
                    XCTAssertFalse(page.title.isEmpty || page.line.isEmpty || page.button.isEmpty)
                    XCTAssertEqual(page.action, .home, "nothing was built, so nothing can be started")
                }
            }
        }
    }

    // MARK: Season, asked on day 2

    func testSeasonFromOneMonth() {
        let now = day(2026, 10, 14)
        XCTAssertEqual(SeasonAsk.months(now: now, calendar: calendar).first, day(2026, 10, 1))
        XCTAssertEqual(SeasonAsk.months(now: now, calendar: calendar).count, 12)
        let usual = (start: day(2026, 8, 1), end: day(2026, 11, 30))
        var dates = SeasonAsk.on(untilMonth: day(2026, 11, 1), usual: usual, now: now, calendar: calendar)
        XCTAssertEqual(dates.start, day(2026, 8, 1))
        XCTAssertEqual(dates.end, day(2026, 11, 30))
        dates = SeasonAsk.on(untilMonth: day(2026, 10, 1), usual: (day(2027, 3, 1), day(2027, 5, 31)), now: now, calendar: calendar)
        XCTAssertEqual(dates.start, day(2026, 10, 1), "the usual season is another one")
        XCTAssertEqual(dates.end, day(2026, 10, 31))
        dates = SeasonAsk.later(fromMonth: day(2027, 3, 1), usual: usual, now: now, calendar: calendar)
        XCTAssertEqual(dates.start, day(2027, 3, 1))
        XCTAssertGreaterThan(dates.end, dates.start, "a season never ends before it starts (B046)")
        XCTAssertTrue(SeasonAsk.prefills(region: "US"))
        XCTAssertFalse(SeasonAsk.prefills(region: "DE"))
    }

    // MARK: Asked later

    func testLaterAsksWaitForTheirMoment() {
        func season(_ unknown: Bool, _ days: Int, _ checkedIn: Bool, _ closed: Bool = false) -> Bool {
            LaterAsk.seasonIsDue(seasonUnknown: unknown, daysSinceJoining: days, checkedInToday: checkedIn, closed: closed)
        }
        XCTAssertFalse(season(true, 0, true), "never on the first day")
        XCTAssertFalse(season(true, 1, false), "after the check-in")
        XCTAssertTrue(season(true, 1, true))
        XCTAssertFalse(season(true, 9, true, true))
        XCTAssertFalse(season(false, 9, true), "everybody from before this version has answered")
        func save(_ guest: Bool, _ days: Int, _ workouts: Int, _ checkIns: Int, _ closed: Bool = false) -> Bool {
            LaterAsk.saveIsDue(isGuest: guest, daysSinceJoining: days, workouts: workouts, checkIns: checkIns, closed: closed)
        }
        XCTAssertFalse(save(true, 3, 5, 5))
        XCTAssertFalse(save(true, 4, 1, 2))
        XCTAssertTrue(save(true, 4, 2, 0))
        XCTAssertTrue(save(true, 4, 0, 3))
        XCTAssertFalse(save(false, 9, 9, 9))
        XCTAssertFalse(save(true, 9, 9, 9, true))
    }
}
