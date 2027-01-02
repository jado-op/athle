import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class TellParserTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()
    /// Wednesday 18 November 2026, 18:00.
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 18))! }

    private func day(_ d: Int, _ month: Int = 11, hour: Int = 0, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: d, hour: hour, minute: minute))!
    }

    private func parse(_ text: String) -> TellParser.Result { TellParser.parse(text, now: now, calendar: calendar) }

    func testTheExampleSentence() {
        let result = parse("Tournament on Saturday at 9am, my knee hurts a bit. Exams next week. I want to get faster and stronger.")
        XCTAssertTrue(result.proposals.contains(.competition(date: day(21, hour: 9), kind: .tournament, note: nil, hasTime: true)))
        XCTAssertTrue(result.proposals.contains(.pain(areas: ["knee"], level: "little")))
        XCTAssertTrue(result.proposals.contains(.examWeek(day(23))))
        XCTAssertTrue(result.proposals.contains(.goals(["acceleration", "strength"])))
        XCTAssertNil(result.safety)
    }

    /// The owner's own sentence (TestFlight, 2026-11-18): it used to become "Holiday from today for 7 days".
    func testSeasonFromDrylandAndHolidays() {
        let result = parse("Hi the ski season will really start with dryland exercise The first week of December. After the holidays.")
        XCTAssertEqual(result.proposals, [.season("pre", from: day(1, 12)), .season("in", from: calendar.date(from: DateComponents(year: 2027, month: 1, day: 7))!)])
        XCTAssertTrue(result.unread.isEmpty)
    }

    /// "Ich spiele Tennis" is the sport, not "Spiele": training days never become competitions (Project 2B, finding 7).
    func testIchSpieleIsNotAGame() {
        func games(_ text: String) -> [TellParser.Proposal] {
            parse(text).proposals.filter { if case .competition = $0 { true } else { false } }
        }
        for text in ["Ich spiele Tennis, Training Dienstag und Freitag.", "Ich spiele Tennis, Training Dienstag und Freitag. In zwei Wochen habe ich ein Turnier und ich will stärker werden.",
                     "Ich spiele Fußball und habe Dienstag und Donnerstag Training.", "Dienstags und freitags Training, sonst spiele ich Tennis."] {
            XCTAssertTrue(games(text).allSatisfy { if case .competition(_, let kind, _, _) = $0 { kind == .tournament } else { true } }, "\(text): \(games(text))")
        }
        // Still games: the noun, and "ich spiele" with a day and no training beside it.
        XCTAssertEqual(games("Spiele Freitag und Samstag").count, 2)
        XCTAssertEqual(games("Ich spiele am Samstag gegen Kassel").count, 1)
        XCTAssertEqual(games("Am Samstag spiele ich um 15 Uhr").count, 1)
        XCTAssertEqual(games("Zwei Spiele am Samstag, Training am Freitag").count, 1)
    }

    func testSeasonWords() {
        XCTAssertEqual(parse("Season starts mid January").proposals, [.season("in", from: calendar.date(from: DateComponents(year: 2027, month: 1, day: 15))!)])
        XCTAssertEqual(parse("Die Saison endet Ende März").proposals, [.season("end", from: calendar.date(from: DateComponents(year: 2027, month: 3, day: 22))!)])
        XCTAssertEqual(parse("Saisonvorbereitung ab Dezember").proposals, [.season("pre", from: day(1, 12))])
    }

    func testHolidaysAsATimeAreNotAHoliday() {
        XCTAssertFalse(parse("We start again after the holidays").proposals.contains { if case .dayStatus = $0 { true } else { false } })
        XCTAssertTrue(parse("I'm on holiday for a week").proposals.contains(.dayStatus("holiday", from: day(18), days: 7)))
    }

    func testWhatItCannotReadIsShown() {
        let result = parse("Hi. My coach said I should work on my weak foot.")
        XCTAssertEqual(result.unread, ["my coach said i should work on my weak foot"])
    }

    /// The language model's output is checked before it becomes a proposal.
    func testModelOutputIsChecked() {
        func item(_ kind: String, _ day: String = "", areas: [String] = [], words: String = "") -> TellModelReader.Item {
            TellModelReader.Item(kind: kind, day: day, time: "", days: 0, areas: areas, level: "", goals: [], opponent: "", words: words)
        }
        let rules = parse("I hit my head")
        let result = TellModelReader.proposals(from: [
            item("preSeasonStart", "2026-12-01"),
            item("seasonStart", "2031-01-07", words: "in 2031"),      // too far ahead: not used
            item("pain", areas: ["elbowish"], words: "my elbowish"), // unknown area: not used
            item("notUnderstood", words: "coach wants left foot work"),
        ], rules: rules, now: now, calendar: calendar)
        XCTAssertEqual(result.proposals, [.season("pre", from: day(1, 12)), .headKnock])
        XCTAssertEqual(result.unread, ["in 2031", "my elbowish", "coach wants left foot work"])
        XCTAssertNotNil(result.safety)
    }

    func testGerman() {
        let result = parse("Spiel gegen Bayern am Samstag um 15 Uhr. Mein Knöchel tut weh. Nächste Woche Klausuren. Ich will schneller werden.")
        XCTAssertTrue(result.proposals.contains(.competition(date: day(21, hour: 15), kind: .game, note: "vs. Bayern", hasTime: true)))
        XCTAssertTrue(result.proposals.contains(.pain(areas: ["ankle"], level: "some")))
        XCTAssertTrue(result.proposals.contains(.examWeek(day(23))))
        XCTAssertTrue(result.proposals.contains(.goals(["acceleration"])))
    }

    func testDates() {
        XCTAssertEqual(firstCompetitionDay(parse("game tomorrow")), day(19, hour: 0))
        XCTAssertEqual(firstCompetitionDay(parse("match today at 4")), day(18, hour: 16))
        XCTAssertEqual(firstCompetitionDay(parse("race on 24.11.")), day(24, hour: 0))
        XCTAssertEqual(firstCompetitionDay(parse("meet on nov 29")), day(29, hour: 0))
        XCTAssertEqual(firstCompetitionDay(parse("final next friday")), day(27, hour: 0))
        XCTAssertEqual(firstCompetitionDay(parse("match in 5 days")), day(23, hour: 0))
        XCTAssertEqual(firstCompetitionDay(parse("Turnier übermorgen")), day(20, hour: 0))
        // A date earlier this year means next year.
        XCTAssertEqual(firstCompetitionDay(parse("game on 3.2.")), calendar.date(from: DateComponents(year: 2027, month: 2, day: 3, hour: 0)))
        // No day, no competition.
        XCTAssertNil(firstCompetitionDay(parse("I love my games")))
        // Not competitions.
        XCTAssertNil(firstCompetitionDay(parse("I meet with my coach tomorrow")))
        XCTAssertNil(firstCompetitionDay(parse("finals at school on friday")))
        // "that 3" is not a time.
        XCTAssertEqual(firstCompetitionDay(parse("game tomorrow, that 3 hour bus ride")), day(19))
    }

    /// US dates are month first; a number over 12 can only be the day.
    func testMonthFirstDates() {
        let us = Locale(identifier: "en_US"), de = Locale(identifier: "de_DE")
        XCTAssertEqual(firstCompetitionDay(TellParser.parse("game 11/24", now: now, calendar: calendar, locale: us)), day(24))
        XCTAssertEqual(firstCompetitionDay(TellParser.parse("game 12/5", now: now, calendar: calendar, locale: us)), day(5, 12))
        XCTAssertEqual(firstCompetitionDay(TellParser.parse("game 5/12", now: now, calendar: calendar, locale: de)), day(5, 12))
        // Unambiguous either way.
        XCTAssertEqual(firstCompetitionDay(TellParser.parse("game 11/24", now: now, calendar: calendar, locale: de)), day(24))
        XCTAssertEqual(firstCompetitionDay(TellParser.parse("game 24/11", now: now, calendar: calendar, locale: us)), day(24))
        // Dots are day first everywhere.
        XCTAssertEqual(firstCompetitionDay(TellParser.parse("race on 5.12.", now: now, calendar: calendar, locale: us)), day(5, 12))
    }

    /// "sat" and "sun" are words too: a weekday only after on/this/next/until or with a dot.
    func testSatAndSunAreNotAlwaysWeekdays() {
        XCTAssertNil(firstCompetitionDay(parse("Lost the game, sat on the bench")))
        let sat = parse("I sat out practice, knee hurts")
        XCTAssertTrue(sat.proposals.contains(.pain(areas: ["knee"], level: "some")))
        XCTAssertFalse(sat.proposals.contains { if case .competition = $0 { true } else { false } })
        XCTAssertEqual(firstCompetitionDay(parse("game on sat")), day(21))
        XCTAssertEqual(firstCompetitionDay(parse("game next sun")), day(29))
        XCTAssertEqual(firstCompetitionDay(parse("tournament this sun at 10am")), day(22, hour: 10))
    }

    /// "Guten Morgen" and "good morning" are greetings, not "tomorrow".
    func testGreetingsAreNotDates() {
        XCTAssertEqual(parse("Guten Morgen, ich bin krank").proposals, [.dayStatus("sick", from: day(18), days: 2)])
        XCTAssertEqual(parse("Good morning, I'm sick").proposals, [.dayStatus("sick", from: day(18), days: 2)])
        XCTAssertTrue(parse("Guten Morgen!").unread.isEmpty)
        XCTAssertTrue(parse("Good morning").proposals.isEmpty)
        // "morgen" alone is still tomorrow.
        XCTAssertEqual(parse("Ich bin morgen krank").proposals, [.dayStatus("sick", from: day(19), days: 2)])
    }

    private func firstCompetitionDay(_ result: TellParser.Result) -> Date? {
        for proposal in result.proposals {
            if case .competition(let date, _, _, _) = proposal { return date }
        }
        return nil
    }

    func testSafety() {
        let head = parse("I hit my head at practice")
        XCTAssertTrue(head.proposals.contains(.headKnock))
        XCTAssertNotNil(head.safety)
        let sharp = parse("my shoulder really hurts")
        XCTAssertTrue(sharp.proposals.contains(.pain(areas: ["shoulder"], level: "lot")))
        XCTAssertTrue(sharp.safety?.contains("get it checked") == true)
        // "Since I got back" isn't back pain.
        XCTAssertTrue(parse("my knee hurts since I got back").proposals.contains(.pain(areas: ["knee"], level: "some")))
        // Being sore isn't pain: it's tired legs the next check-in follows up (AthleteContext).
        let sore = parse("legs are sore after the game").proposals
        XCTAssertFalse(sore.contains { if case .pain = $0 { true } else { false } })
        XCTAssertFalse(sore.contains { if case .competition = $0 { true } else { false } })
        XCTAssertTrue(sore.contains { if case .fatigue(_, ["legs"], 2) = $0 { true } else { false } })
    }

    func testStatusesAndGoals() {
        XCTAssertTrue(parse("I'm sick for 3 days").proposals.contains(.dayStatus("sick", from: day(18), days: 3)))
        XCTAssertTrue(parse("Flight to Spain tomorrow").proposals.contains(.dayStatus("travel", from: day(19), days: 1)))
        XCTAssertTrue(parse("ich bin krank").proposals.contains(.dayStatus("sick", from: day(18), days: 2)))
        XCTAssertEqual(parse("I want more confidence and focus, and to jump higher").proposals,
                       [.goals(["verticalJump", "confidence", "focus"])])
        // Goal words without wanting anything aren't goals.
        XCTAssertTrue(parse("the jump test was fine").proposals.isEmpty)
    }

    // MARK: Spans, no gym, practice

    func testTheOwnersHolidaySentence() {
        // Friday 20 to Monday 23 November: holiday (bodyweight workouts), four days.
        XCTAssertEqual(parse("Friday until Monday I don't have a real gym, I'm on holiday").proposals,
                       [.dayStatus("holiday", from: day(20), days: 4)])
        XCTAssertEqual(parse("From Fri to Mon I'm on holiday").proposals, [.dayStatus("holiday", from: day(20), days: 4)])
        XCTAssertEqual(parse("Ich bin Fr bis Mo im Urlaub").proposals, [.dayStatus("holiday", from: day(20), days: 4)])
        XCTAssertEqual(parse("Von Freitag bis Sonntag bin ich verreist").proposals, [.dayStatus("travel", from: day(20), days: 3)])
    }

    func testSpans() {
        // "until" alone starts today.
        XCTAssertEqual(parse("I'm on holiday until Sunday").proposals, [.dayStatus("holiday", from: day(18), days: 5)])
        XCTAssertEqual(parse("Ich bin bis Sonntag krank").proposals, [.dayStatus("sick", from: day(18), days: 5)])
        XCTAssertEqual(parse("No gym this weekend").proposals, [.noGym(from: day(21), days: 2)])
        XCTAssertEqual(parse("Travelling next week").proposals, [.dayStatus("travel", from: day(23), days: 7)])
        XCTAssertEqual(parse("Holiday 20.11 to 24.11").proposals, [.dayStatus("holiday", from: day(20), days: 5)])
        // "to" between words that aren't days is no span.
        XCTAssertEqual(parse("Flight to Spain tomorrow").proposals, [.dayStatus("travel", from: day(19), days: 1)])
        XCTAssertTrue(parse("I want to get stronger").proposals.allSatisfy { if case .goals = $0 { true } else { false } })
        // A two-day tournament: one competition each day, the time on the first.
        let tournament = parse("Tournament Saturday to Sunday at 9am").proposals
        XCTAssertEqual(tournament, [.competition(date: day(21, hour: 9), kind: .tournament, note: nil, hasTime: true),
                                    .competition(date: day(22), kind: .tournament, note: nil, hasTime: false)])
    }

    func testNoGymAndPractice() {
        XCTAssertEqual(parse("The gym is closed tomorrow").proposals, [.noGym(from: day(19), days: 1)])
        XCTAssertEqual(parse("Nur Eigengewicht bis Sonntag").proposals, [.noGym(from: day(18), days: 5)])
        XCTAssertEqual(parse("No practice on Friday").proposals, [.practice(from: day(20), days: 1, happening: false)])
        XCTAssertEqual(parse("Training fällt morgen aus").proposals, [.practice(from: day(19), days: 1, happening: false)])
        XCTAssertEqual(parse("Morgen fällt das Training aus").proposals, [.practice(from: day(19), days: 1, happening: false)])
        XCTAssertEqual(parse("Extra practice on Saturday").proposals, [.practice(from: day(21), days: 1, happening: true)])
        // Practice words without a day change nothing.
        XCTAssertFalse(parse("I want to practice my free throws").proposals.contains { if case .practice = $0 { true } else { false } })
        // An away game is a game, not travel.
        XCTAssertFalse(parse("Away game on Saturday").proposals.contains { if case .dayStatus = $0 { true } else { false } })
    }

    func testModelSpansAndRulesSafetyNet() {
        let items = [TellModelReader.Item(kind: "practiceOff", day: "2026-11-20", time: "", days: 2, areas: [], level: "", goals: [],
                                          opponent: "", words: "no practice fri and sat")]
        let rules = parse("The gym is closed tomorrow")
        let result = TellModelReader.proposals(from: items, rules: rules, now: now, calendar: calendar)
        XCTAssertEqual(result.proposals, [.practice(from: day(20), days: 2, happening: false), .noGym(from: day(19), days: 1)])
    }

    // MARK: The competition coach

    func testFocusComesFromTheLastResultThenTheTwin() {
        let last = CompetitionResult(id: "g1", outcome: .loss, score: "1–2", rating: 2, toImprove: ["Focus", "Speed"])
        let points = CompetitionCoach.focus(last: last, insights: [.sleepBeforeGames, .gameDayFuel], daysToNext: 6, team: true)
        XCTAssertEqual(points.map(\.id), ["reset", "speed", "sleep"])
        XCTAssertEqual(points.first?.briefingID, "reset-after-mistakes")
        // Two days out: sharpen first, no speed building.
        let close = CompetitionCoach.focus(last: last, insights: [], daysToNext: 2, team: true)
        XCTAssertEqual(close.first?.id, "sharpen")
        XCTAssertFalse(close.contains { $0.id == "speed" })
        XCTAssertEqual(CompetitionCoach.focus(last: nil, insights: [], daysToNext: nil, team: false).map(\.id), ["routine"])
        // No eating advice and no held briefing from the coach (Phase 3.1 §7).
        let tired = CompetitionResult(id: "g2", outcome: .loss, score: "0–1", rating: 2, toImprove: ["Effort"])
        let all = CompetitionCoach.focus(last: tired, insights: [.gameDayFuel, .recoveryAfterGames], daysToNext: 9, team: true)
        XCTAssertFalse(all.contains { $0.briefingID == "fuel-on-game-day" })
        XCTAssertFalse(all.contains { $0.detail.localizedCaseInsensitiveContains("meal") || $0.detail.localizedCaseInsensitiveContains("food") })
    }

    func testResultsAndOutlooksAreKept() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TellParserTests"))
        defaults.removePersistentDomain(forName: "TellParserTests")
        let result = CompetitionResult(id: "g1", outcome: .placed, placement: 3, score: "11.84 s", rating: 4)
        CompetitionStore.save(result, defaults)
        CompetitionStore.save(CompetitionOutlook(id: "g2", chance: 60), defaults)
        XCTAssertEqual(CompetitionStore.results(defaults)["g1"], result)
        XCTAssertEqual(CompetitionStore.outlooks(defaults)["g2"]?.chance, 60)
        XCTAssertEqual(result.summary, "Placed 3rd · 11.84 s")
        XCTAssertEqual(CompetitionResult(id: "x", outcome: .win, score: "2–1", rating: 5).summary, "Won 2–1")
        XCTAssertEqual(CompetitionCoach.chanceWord(60), "Good chance")
        XCTAssertEqual(CompetitionCoach.ordinal(22), "22nd")
        XCTAssertEqual(CompetitionCoach.ordinal(12), "12th")
    }

    // MARK: Game results (owner, 2026-11-24: "build bridges")

    private func results(_ text: String) -> [(String, String?, Int?, Int?)] {
        parse(text).proposals.compactMap {
            if case .result(_, let outcome, let score, let placement, let rating) = $0 { (outcome, score, placement, rating) } else { nil }
        }
    }

    func testAToldResultIsRead() {
        let r = results("We won 3-1 today, I scored twice")
        XCTAssertEqual(r.count, 1)
        XCTAssertEqual(r.first?.0, "win")
        XCTAssertEqual(r.first?.1, "3–1")
        XCTAssertEqual(r.first?.3, 4)
        XCTAssertEqual(results("Lost the game 2:0 yesterday, played bad").first?.0, "loss")
        XCTAssertEqual(results("Lost the game 2:0 yesterday, played bad").first?.3, 2)
        XCTAssertEqual(results("They beat us 4-2").first?.0, "loss")
        XCTAssertEqual(results("It was a draw, 1-1").first?.0, "draw")
        XCTAssertEqual(results("Came 2nd in the 100m race today").first?.0, "placed")
        XCTAssertEqual(results("Came 2nd in the 100m race today").first?.2, 2)
        XCTAssertEqual(results("Wir haben 3:1 gewonnen").first?.0, "win")
    }

    func testAResultIsNotANewCompetitionAndNotEveryWin() {
        let told = parse("We won the game today 2-0")
        XCTAssertFalse(told.proposals.contains { if case .competition = $0 { true } else { false } })
        XCTAssertTrue(results("I lost weight this month").isEmpty)
        XCTAssertTrue(results("I won a bet with my brother").isEmpty)
        XCTAssertTrue(results("We want to win the game on Saturday").isEmpty)
        XCTAssertTrue(parse("We want to win the game on Saturday").proposals.contains { if case .competition = $0 { true } else { false } })
    }

    /// The evening's "How did you play?" is the game's rating until a result
    /// exists, then the result takes it — one rating per game.
    func testTheEveningRatesTheGame() {
        let defaults = UserDefaults(suiteName: "game-evening-\(UUID().uuidString)")!
        XCTAssertNil(CompetitionStore.rating(for: "g1", defaults))
        CompetitionStore.save(GameEvening(id: "g1", rating: 4, played: .part, rpe: 7), defaults)
        XCTAssertEqual(CompetitionStore.rating(for: "g1", defaults), 4)
        XCTAssertEqual(CompetitionStore.evenings(defaults)["g1"]?.minutes, 30)
        CompetitionStore.save(CompetitionResult(id: "g2", outcome: .win, rating: 0), defaults)
        CompetitionStore.save(GameEvening(id: "g2", rating: 5), defaults)
        XCTAssertEqual(CompetitionStore.results(defaults)["g2"]?.rating, 5, "a result already there takes the evening's rating")
        XCTAssertEqual(GameEvening(id: "x", rating: nil, played: .benched).minutes, 0)
        XCTAssertEqual(GameEvening(id: "x", rating: nil, played: .most).minutes, 60)
        XCTAssertEqual(GameEvening(id: "x", rating: nil, played: nil).minutes, 60, "an individual sport: the usual length")
        // Didn't play: no read of their game.
        CompetitionStore.save(GameEvening(id: "g3", rating: 3, played: .benched), defaults)
        XCTAssertNil(CompetitionStore.rating(for: "g3", defaults))
        CompetitionStore.forget("g1", defaults)
        XCTAssertNil(CompetitionStore.evenings(defaults)["g1"])
    }

    // MARK: Misspellings and more words (owner, 2026-12-08)

    func testTyposAndChatSpelling() {
        // tmrw, torunament, sholder, hurst, a bit
        let a = parse("torunament tmrw at 9am, my sholder hurst abit")
        XCTAssertTrue(a.proposals.contains(.competition(date: day(19, hour: 9), kind: .tournament, note: nil, hasTime: true)), "\(a.proposals)")
        XCTAssertTrue(a.proposals.contains(.pain(areas: ["shoulder"], level: "little")), "\(a.proposals)")
        // Weekday typos.
        XCTAssertTrue(parse("match on satuday").proposals.contains(.competition(date: day(21), kind: .game, note: nil, hasTime: false)))
        XCTAssertTrue(parse("game on thrusday").proposals.contains(.competition(date: day(19), kind: .game, note: nil, hasTime: false)))
        XCTAssertTrue(parse("exmas next week").proposals.contains(.examWeek(day(23))))
        XCTAssertTrue(parse("im sik").proposals.contains(.dayStatus("sick", from: day(18), days: 2)))
        // German without umlauts, and a typo.
        XCTAssertTrue(parse("pruefungen naechste woche").proposals.contains(.examWeek(day(23))))
        XCTAssertTrue(parse("mein knie tut weh, trainig faellt morgen aus").proposals.contains(.practice(from: day(19), days: 1, happening: false)))
        // Stretched letters.
        let tired = parse("my legs are soooo deaddd")
        XCTAssertTrue(tired.proposals.contains(.fatigue(day: day(18), regions: ["legs"], level: 3)), "\(tired.proposals)")
    }

    func testRealWordsAreNeverCorrected() {
        XCTAssertEqual(TellSpelling.fix("tried"), "tried")
        XCTAssertEqual(TellSpelling.fix("gave"), "gave")
        XCTAssertEqual(TellSpelling.fix("heat"), "heat")
        XCTAssertEqual(TellSpelling.fix("there"), "there")
        XCTAssertEqual(TellSpelling.fix("black"), "black")
        XCTAssertEqual(TellSpelling.fix("tomorow"), "tomorrow")
        XCTAssertEqual(TellSpelling.fix("hamstrig"), "hamstring")
        XCTAssertEqual(TellSpelling.fix("kneeee"), "knee")
        XCTAssertEqual(TellSpelling.fix("kene"), "kene", "knee or keine: too close to call, left alone")
        XCTAssertEqual(TellSpelling.fix("muede"), "müde")
        // "I tried a new drill" is not tiredness; opponents keep their names.
        XCTAssertTrue(parse("I tried a new drill").proposals.isEmpty)
        XCTAssertEqual(TellSpelling.correct("game vs westfeild saturday"), "game vs westfeild saturday")
    }

    func testNumberWords() {
        XCTAssertEqual(TellSpelling.correct("sick for two days"), "sick for 2 days")
        XCTAssertTrue(parse("I'm sick for three days").proposals.contains(.dayStatus("sick", from: day(18), days: 3)))
        XCTAssertTrue(parse("only twenty minutes tomorrow").proposals.contains(.time(day: day(19), minutes: 20)))
        XCTAssertTrue(parse("game in two weeks").proposals.contains(.competition(date: day(2, 12), kind: .game, note: nil, hasTime: false)))
    }

    func testNewVocabulary() {
        XCTAssertTrue(parse("I rolled my ankle at practice").proposals.contains(.pain(areas: ["ankle"], level: "some")))
        XCTAssertTrue(parse("tweaked my hamstring, it's killing me").proposals.contains(.pain(areas: ["leg"], level: "lot")))
        XCTAssertTrue(parse("regionals on saturday").proposals.contains(.competition(date: day(21), kind: .tournament, note: nil, hasTime: false)))
        XCTAssertTrue(parse("Testspiel am Samstag").proposals.contains(.competition(date: day(21), kind: .game, note: nil, hasTime: false)))
        XCTAssertTrue(parse("I have a stomach bug").proposals.contains(.dayStatus("sick", from: day(18), days: 2)))
        XCTAssertTrue(parse("chem test on friday").proposals.contains(.examWeek(day(20))))
        XCTAssertTrue(parse("spring break next week").proposals.contains(.dayStatus("holiday", from: day(23), days: 7)))
        XCTAssertTrue(parse("No pain today, legs feel fresh").proposals.isEmpty)
    }

    func testNewKinds() {
        XCTAssertEqual(parse("I can't train on Thursday").proposals, [.busy(from: day(19), days: 1)])
        XCTAssertEqual(parse("rest day tomorrow").proposals, [.busy(from: day(19), days: 1)])
        XCTAssertEqual(parse("keine Zeit am Freitag").proposals, [.busy(from: day(20), days: 1)])
        XCTAssertTrue(parse("Yesterday was a rest day").proposals.isEmpty)
        XCTAssertEqual(parse("did 50 pushups today").proposals, [.pushUps(day: day(18), count: 50)])
        XCTAssertEqual(parse("3x20 push-ups yesterday").proposals, [.pushUps(day: day(17), count: 60)])
        XCTAssertEqual(parse("hundert Liegestütze gemacht").proposals, [.pushUps(day: day(18), count: 100)])
        XCTAssertTrue(parse("I want to do 100 push-ups a day").proposals.allSatisfy { if case .pushUps = $0 { false } else { true } })
        XCTAssertEqual(parse("The game on Saturday got cancelled").proposals, [.competitionOff(date: day(21))])
        XCTAssertEqual(parse("Spiel am Samstag fällt aus").proposals, [.competitionOff(date: day(21))])
        XCTAssertEqual(parse("I'm feeling better, not sick anymore").proposals, [.wellAgain])
        XCTAssertEqual(parse("wieder gesund").proposals, [.wellAgain])
    }

    func testServerWordsAddWithoutAnAppUpdate() {
        defer { TellLexiconStore.shared.use(TellLexicon.bundled) }
        // Built in from the first launch, before any download.
        XCTAssertGreaterThanOrEqual(TellLexicon.bundled.version, 2)
        XCTAssertEqual(parse("prom on saturday").proposals, [.busy(from: day(21), days: 1)])
        XCTAssertFalse(parse("senior night on saturday").proposals.contains { if case .busy = $0 { true } else { false } })
        var lexicon = TellLexicon.bundled
        lexicon.version += 1
        lexicon.words["busy", default: []] += ["Senior night"]
        lexicon.words["unknownList"] = ["x"]
        lexicon.areas["ankle", default: []] += ["turf toe"]
        lexicon.workout["-/conditioning", default: []] += ["gassers"]
        lexicon.workout["bad"] = ["y"]
        lexicon.aliases["2moro"] = "tomorrow"
        lexicon.aliases["two words"] = "no"
        TellLexiconStore.shared.use(lexicon)
        XCTAssertNil(TellLexiconStore.shared.lexicon.words["unknownList"], "keys this app doesn't know are dropped")
        XCTAssertEqual(parse("senior night on saturday").proposals, [.busy(from: day(21), days: 1)])
        XCTAssertTrue(parse("turf toe hurts").proposals.contains(.pain(areas: ["ankle"], level: "some")))
        XCTAssertTrue(parse("workout today: gasers for 30 min").proposals.contains { if case .workout(_, _, let q, _, _, _) = $0 { q.contains("conditioning") } else { false } })
        XCTAssertEqual(TellSpelling.fix("2moro"), "tomorrow")
    }

    func testALanguageFromTheServer() {
        defer { TellLexiconStore.shared.use(TellLexicon.bundled) }
        // Spanish ships in the built-in list.
        XCTAssertTrue(parse("partido el sábado a las 6").proposals.contains(.competition(date: day(21, hour: 18), kind: .game, note: nil, hasTime: true)),
                      "\(parse("partido el sábado a las 6").proposals)")
        XCTAssertTrue(parse("me duele la rodilla un poco").proposals.contains(.pain(areas: ["knee"], level: "little")))
        XCTAssertTrue(parse("estoy enfermo").proposals.contains(.dayStatus("sick", from: day(18), days: 2)))
        XCTAssertTrue(parse("manana no hay entrenamiento").proposals.contains(.practice(from: day(19), days: 1, happening: false)))
        XCTAssertEqual(parse("hice cincuenta flexiones hoy").proposals, [.pushUps(day: day(18), count: 50)])
        // A language added later: its words become the English the parser reads.
        var lexicon = TellLexicon.bundled
        lexicon.languages["fr"] = TellLanguage(name: "Français", phrases: ["match": "game", "samedi": "saturday", "j'ai mal au genou": "knee hurts"])
        TellLexiconStore.shared.use(lexicon)
        XCTAssertTrue(parse("match samedi").proposals.contains(.competition(date: day(21), kind: .game, note: nil, hasTime: false)))
        XCTAssertTrue(parse("j'ai mal au genou").proposals.contains(.pain(areas: ["knee"], level: "some")))
        // Without it, English still reads as before.
        TellLexiconStore.shared.use(TellLexicon())
        XCTAssertTrue(parse("game on saturday").proposals.contains(.competition(date: day(21), kind: .game, note: nil, hasTime: false)))
    }

    /// Project 1's own scenario, in the athlete's words: exactly the three facts, all for today.
    func testPracticeOffLittleTimeAndNoGymInOneMessage() {
        let start = Calendar.current.startOfDay(for: .now)
        for text in ["Practice is cancelled today, I only have 25 minutes and no gym", "Heute kein Training, ich habe nur 25 Minuten und kein Gym"] {
            let found = TellParser.parse(text, now: .now).proposals
            XCTAssertEqual(found.count, 3, "\(text): \(found)")
            XCTAssertTrue(found.contains { if case .practice(let from, 1, false) = $0 { Calendar.current.isDate(from, inSameDayAs: start) } else { false } }, "\(text): \(found)")
            XCTAssertTrue(found.contains { if case .time(let day, 25) = $0 { Calendar.current.isDate(day, inSameDayAs: start) } else { false } }, "\(text): \(found)")
            XCTAssertTrue(found.contains { if case .noGym(let from, 1) = $0 { Calendar.current.isDate(from, inSameDayAs: start) } else { false } }, "\(text): \(found)")
        }
    }

    // MARK: Several changes, corrections, and what was not understood (Project 1B)

    /// "Now" in these tests is a fixed day; the day after it, and today.
    private var here: Date { calendar.startOfDay(for: now) }
    private var next: Date { calendar.date(byAdding: .day, value: 1, to: here)! }

    func testOneSentenceWithTwoChangesIsReadWhole() {
        for text in ["My practice was cancelled and I only have 25 minutes.", "Training fällt aus und ich habe nur 25 Minuten"] {
            XCTAssertEqual(parse(text).proposals, [.practice(from: here, days: 1, happening: false), .time(day: here, minutes: 25)], text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
        XCTAssertEqual(parse("Practice tomorrow is cancelled and I only have 25 minutes").proposals,
                       [.practice(from: next, days: 1, happening: false), .time(day: next, minutes: 25)])
        XCTAssertEqual(parse("I have 20 minutes and no equipment.").proposals, [.time(day: here, minutes: 20), .noGym(from: here, days: 1)])
    }

    /// "Keine Geräte" used to be read as having machines, and "tomorrow" in "today and tomorrow" vanished without a word.
    func testNothingIsReversedAndNoDayIsDropped() {
        XCTAssertEqual(parse("Ich habe 20 Minuten und keine Geräte").proposals, [.time(day: here, minutes: 20), .noGym(from: here, days: 1)])
        XCTAssertEqual(parse("I have dumbbells but no bench").proposals, [.equipment(from: here, days: 1, tags: ["dumbbell"])])
        XCTAssertEqual(parse("I have no bench, barbell or rack").proposals, [])
        XCTAssertEqual(parse("No gym, just dumbbells").proposals, [.equipment(from: here, days: 1, tags: ["dumbbell"])])
        XCTAssertEqual(parse("no gym today and tomorrow").proposals, [.noGym(from: here, days: 1), .noGym(from: next, days: 1)])
        XCTAssertEqual(parse("Kein Training heute und morgen").proposals.count, 2)
    }

    func testACorrectionCountsAndAContradictionIsAsked() {
        for text in ["I have 20 minutes, no 40 minutes", "I have 20 minutes. No, 40 minutes.", "Ich habe 20 Minuten. Nein, 40 Minuten."] {
            XCTAssertEqual(parse(text).proposals, [.time(day: here, minutes: 40)], text)
        }
        XCTAssertEqual(parse("Practice is cancelled. Actually practice is on.").proposals, [.practice(from: here, days: 1, happening: true)])
        let both = parse("Practice is cancelled but practice is on")
        XCTAssertEqual(both.proposals, [])
        XCTAssertEqual(both.conflicts.count, 2)
        XCTAssertEqual(both.unread, both.conflicts)
        for text in ["The gym is closed. The gym is open. I have 30 minutes.", "Das Gym ist zu. Das Gym hat offen. Ich habe 30 Minuten."] {
            let gym = parse(text)
            XCTAssertEqual(gym.proposals, [.time(day: here, minutes: 30)], text)
            XCTAssertEqual(gym.conflicts.count, 2, text)
            XCTAssertEqual(gym.unread, gym.conflicts, text)
        }
        let corrected = parse("The gym is closed. Actually the gym is open. I have 30 minutes.")
        XCTAssertEqual(corrected.proposals, [.time(day: here, minutes: 30)])
        XCTAssertEqual(corrected.unread, [])
        XCTAssertEqual(parse("The gym is closed today. The gym is open tomorrow.").proposals, [.noGym(from: here, days: 1)])
        XCTAssertEqual(parse("The gym is open").proposals, [])
        for text in ["Das Gym ist zu", "Das Gym ist heute geschlossen", "Das Studio ist zu und ich habe 30 Minuten", "The gym isn't open"] {
            XCTAssertTrue(parse(text).proposals.contains(.noGym(from: here, days: 1)), text)
        }
        XCTAssertEqual(parse("Das Gym ist zu voll").proposals, [], "too full is not closed")
        XCTAssertEqual(parse("The gym is open").conflicts, [])
    }

    func testMeantAnotherDay() {
        XCTAssertEqual(parse("I only have 25 minutes. I meant tomorrow, not today.").proposals, [.time(day: next, minutes: 25)])
        for text in ["I meant tomorrow, not today.", "Not today, tomorrow", "Nicht heute, sondern morgen"] {
            XCTAssertEqual(parse(text).redirect, .init(from: here, to: next), text)
            XCTAssertEqual(parse(text).proposals, [], text)
        }
        XCTAssertEqual(parse("Ich meinte morgen").redirect, .init(from: nil, to: next))
    }

    /// "Forget that" never takes pain back.
    func testForgetTheLastChange() {
        for text in ["Forget the last change.", "Undo that", "Never mind", "Mach das rückgängig", "Vergiss die letzte Änderung"] {
            XCTAssertTrue(parse(text).undo, text)
            XCTAssertEqual(parse(text).proposals, [], text)
        }
        let pain = parse("Practice is off today and my knee hurts. Forget that.")
        XCTAssertEqual(pain.proposals, [.pain(areas: ["knee"], level: "some")])
        XCTAssertFalse(pain.undo, "it meant this message, not something kept before")
        XCTAssertFalse(parse("Forget practice today").undo)
    }

    func testWhatIsMissingIsAskedFor() {
        let early = parse("Practice finished early and tomorrow's game was moved.")
        XCTAssertEqual(early.proposals, [])
        XCTAssertEqual(early.needs.map(\.kind), [.minutesNow, .newGameDay])
        XCTAssertEqual(early.needs.last?.day, next)
        XCTAssertEqual(parse("I already trained today.").needs.map(\.kind), [.whatWasTrained])
        XCTAssertEqual(parse("Ich habe heute schon trainiert").needs.map(\.kind), [.whatWasTrained])
        XCTAssertEqual(parse("The game Saturday was moved").proposals, [], "a moved game was added on its old day")
    }

    func testAShortAnswerAndANoOnePlansOn() {
        XCTAssertEqual(parse("15 min").proposals, [.time(day: here, minutes: 15)])
        XCTAssertEqual(parse("half an hour today").proposals, [.time(day: here, minutes: 30)])
        // Yesterday's practice, and never a coming one.
        XCTAssertEqual(parse("Practice was cancelled yesterday").proposals, [.practice(from: calendar.date(byAdding: .day, value: -1, to: here)!, days: 1, happening: false)])
        XCTAssertEqual(parse("If practice is cancelled I will lift").proposals, [])
        XCTAssertFalse(parse("Practice was brutal. 90 minutes.").proposals.contains { if case .time = $0 { true } else { false } })
    }

    private func minutes(_ text: String) -> [Int] { parse(text).proposals.compactMap { if case .time(_, let m) = $0 { m } else { nil } } }

    /// A time said beside something else is never lost (review, 2026-12-28).
    func testTheTimeIsKeptBesideAnotherChange() {
        for (text, m) in [("Practice is off, 25 min, no gym", 25), ("practice is off, half an hour, no gym", 30), ("practice off 25 min no gym", 25)] {
            XCTAssertEqual(Set(parse(text).proposals.map { "\($0)" }),
                           Set([.practice(from: here, days: 1, happening: false), .time(day: here, minutes: m), .noGym(from: here, days: 1)]
                               .map { (p: TellParser.Proposal) in "\(p)" }), text)
        }
        for (text, m) in [("practice is off and I have 25 min", 25), ("practice cancelled, only an hour", 60), ("Training fällt aus, nur 25 min", 25),
                          ("Training fällt aus und ich habe eine halbe Stunde", 30), ("Practice is off so I have 1 hour and 15 min", 75)] {
            XCTAssertEqual(parse(text).proposals, [.practice(from: here, days: 1, happening: false), .time(day: here, minutes: m)], text)
        }
        XCTAssertEqual(minutes("No gym and 20 min today"), [20])
        // Practice's own length or start is not the athlete's free time.
        for text in ["Practice will be only an hour", "Practice in 2 hours", "Practice is cancelled in 30 minutes", "Practice today, 90 minutes",
                     "Practice ended 20 min early"] {
            XCTAssertEqual(minutes(text), [], text)
        }
    }

    func testHoursAndMinutesAddUp() {
        for (text, m) in [("I have an hour and 15 minutes", 75), ("I have 1 hour and 15 min", 75), ("an hour and 15 minutes", 75), ("1h 10min", 70),
                          ("Ich habe eine Stunde und 15 Minuten", 75), ("I have an hour and a half", 90), ("I have 2 hours", 120), ("only 45 minutes", 45)] {
            XCTAssertEqual(minutes(text), [m], text)
        }
    }

    func testATimeOverSeveralDays() {
        let days = [here, next, day(20)]
        XCTAssertEqual(parse("only 25 minutes until Friday").proposals, days.map { .time(day: $0, minutes: 25) })
        XCTAssertEqual(parse("Bis Freitag nur 25 Minuten").proposals, days.map { .time(day: $0, minutes: 25) })
        XCTAssertEqual(parse("I only have 25 minutes this weekend").proposals, [.time(day: day(21), minutes: 25), .time(day: day(22), minutes: 25)])
        XCTAssertGreaterThan(minutes("25 minutes every day this week").count, 2)
        XCTAssertEqual(minutes("I have 25 minutes every day").count, 7)
        XCTAssertEqual(minutes("I have 30 minutes until practice"), [30])
        XCTAssertEqual(parse("no gym today and tomorrow, 25 minutes").proposals.filter { if case .time = $0 { true } else { false } },
                       [.time(day: here, minutes: 25), .time(day: next, minutes: 25)])
    }

    func testAGameThatIsNowOnAnotherDay() {
        for text in ["The game Saturday is now on Sunday", "The game is on Sunday instead of Saturday", "The game is now Sunday instead of Saturday",
                     "Das Spiel am Samstag ist jetzt am Sonntag", "Das Spiel ist am Sonntag statt Samstag"] {
            let r = parse(text)
            XCTAssertEqual(r.moves.map(\.from), [day(21)], text)
            XCTAssertEqual(r.moves.map(\.to), [day(22)], text)
            XCTAssertEqual(r.proposals, [], text)
        }
        XCTAssertEqual(parse("The game Saturday is now cancelled").proposals, [.competitionOff(date: day(21))])
    }

    /// What is there wins over "no gym", in any order.
    func testNoGymAndWhatIsThere() {
        for text in ["The gym is closed today. I only have dumbbells.", "I only have dumbbells today. The gym is closed.",
                     "The gym is closed, but I have dumbbells at home."] {
            XCTAssertEqual(parse(text).proposals, [.equipment(from: here, days: 1, tags: ["dumbbell"])], text)
        }
        XCTAssertEqual(parse("No gym today but I have a pull-up bar").proposals, [.equipment(from: here, days: 1, tags: ["pull-up-bar"])])
        XCTAssertEqual(parse("Today I have dumbbells. No gym until Friday.").proposals,
                       [.noGym(from: here, days: 3), .equipment(from: here, days: 1, tags: ["dumbbell"])])
    }

    /// Two days in one breath, and what was done is never taken for the time that is left.
    func testEachDayKeepsItsOwnTime() {
        for text in ["Today 30 min, tomorrow an hour", "Heute nur 30 min, morgen eine Stunde"] {
            XCTAssertEqual(parse(text).proposals, [.time(day: here, minutes: 30), .time(day: next, minutes: 60)], text)
        }
        XCTAssertEqual(parse("Keine Zeit heute, morgen eine Stunde").proposals, [.busy(from: here, days: 1), .time(day: next, minutes: 60)])
        for text in ["I can't train today, tomorrow or Friday", "No time today, tomorrow or Friday"] {
            XCTAssertEqual(parse(text).proposals, [here, next, day(20)].map { .busy(from: $0, days: 1) }, text)
        }
        XCTAssertEqual(minutes("No practice Monday and Tuesday, 30 minutes each day"), [30, 30])
        XCTAssertEqual(minutes("My legs are tired and I have 20 minutes"), [20])
        XCTAssertEqual(minutes("Dry land was brutal and I have 20 min left"), [20])
        for text in ["I ran for an hour yesterday", "Ich habe Kniebeugen gemacht und ich habe 20 Minuten trainiert"] { XCTAssertEqual(minutes(text), [], text) }
    }

    /// Said without the usual verbs: moved by "not … it's …", a day range up to an event, a full gym, German for "off".
    func testSaidTheWayPeopleSayIt() {
        for text in ["The game isn't on Saturday, it's on Sunday", "Das Spiel ist nicht am Samstag sondern am Sonntag"] {
            let r = parse(text)
            XCTAssertEqual(r.moves.map(\.from), [day(21)], text)
            XCTAssertEqual(r.moves.map(\.to), [day(22)], text)
            XCTAssertEqual(r.proposals, [], text)
        }
        XCTAssertEqual(parse("Practice isn't on Thursday, it's on Friday").proposals,
                       [.practice(from: next, days: 1, happening: false), .practice(from: day(20), days: 1, happening: true)])
        XCTAssertEqual(parse("The game isn't on Saturday").proposals, [.competitionOff(date: day(21))])
        // Up to the day just named, never on it; without such a day it is shown as not used.
        XCTAssertEqual(parse("We have a double header Saturday and no gym until then").proposals,
                       [.competition(date: day(21), kind: .game, note: nil, hasTime: false), .noGym(from: here, days: 3)])
        XCTAssertEqual(parse("Turnier am Samstag und bis dahin kein Gym").proposals.last, .noGym(from: here, days: 3))
        XCTAssertEqual(parse("No practice until then").proposals, [])
        XCTAssertEqual(parse("No practice until then").unread.count, 1)
        // How the gym is, not a workout done there.
        XCTAssertEqual(parse("Gym's packed, only dumbbells free, 35 min").proposals,
                       [.equipment(from: here, days: 1, tags: ["dumbbell"]), .time(day: here, minutes: 35)])
        XCTAssertEqual(minutes("Gym is full today, 40 minutes"), [40])
        for text in ["Training ist ausgefallen", "Training entfällt heute"] {
            XCTAssertEqual(parse(text).proposals, [.practice(from: here, days: 1, happening: false)], text)
        }
        XCTAssertEqual(parse("Training morgen gestrichen").proposals, [.practice(from: next, days: 1, happening: false)])
        for text in ["Morgen kein Training, dafür 1 Stunde Gym", "No practice tomorrow, 1 hour gym instead"] {
            XCTAssertEqual(parse(text).proposals, [.practice(from: next, days: 1, happening: false), .time(day: next, minutes: 60)], text)
        }
        // A "no" that answers what was said before.
        XCTAssertEqual(parse("Actually no, practice is on").proposals, [.practice(from: here, days: 1, happening: true)])
        XCTAssertEqual(parse("No, no practice today").proposals, [.practice(from: here, days: 1, happening: false)])
        XCTAssertEqual(parse("Wir haben früher aufgehört und das Spiel morgen wurde verschoben").needs.map(\.kind), [.minutesNow, .newGameDay])
    }

    /// Read as the opposite, or as something nobody said: each of these went wrong once.
    func testNeverTheOppositeOfWhatWasSaid() {
        // The typo correction turned "verlegt" (moved) into "verletzt" (injured).
        for text in ["Spiel von Samstag auf Sonntag verlegt", "Game moved from Saturday to Sunday", "We play Sunday instead of Saturday"] {
            XCTAssertEqual(parse(text).moves.map(\.from), [day(21)], text)
            XCTAssertEqual(parse(text).moves.map(\.to), [day(22)], text)
            XCTAssertEqual(parse(text).proposals, [], text)
        }
        XCTAssertEqual(parse("The match on Friday is off, we play Sunday instead").moves.map(\.from), [day(20)])
        XCTAssertEqual(parse("Practice moved from Thursday to Friday").proposals,
                       [.practice(from: next, days: 1, happening: false), .practice(from: day(20), days: 1, happening: true)])
        // Not "no … game".
        let runOn = parse("20 min no weights game tomorrow").proposals
        XCTAssertEqual(runOn, [.time(day: here, minutes: 20), .noGym(from: here, days: 1), .competition(date: next, kind: .game, note: nil, hasTime: false)])
        // Not a workout that was done.
        XCTAssertEqual(parse("Can't do gym today, got no ride").proposals, [.noGym(from: here, days: 1)])
        XCTAssertEqual(parse("Got the day off from practice, can lift for an hour").proposals,
                       [.practice(from: here, days: 1, happening: false), .time(day: here, minutes: 60)])
        XCTAssertEqual(minutes("I can do 30 minutes before school"), [30])
        // "Nicht viel Zeit" was once 90 minutes.
        XCTAssertEqual(parse("Ich hab nicht viel Zeit").needs.map(\.kind), [.minutesNow])
        XCTAssertEqual(minutes("Ich hab nicht viel Zeit"), [])
        for text in ["We play Friday at 7 and Saturday at 2", "Spiel am Freitag um 19 Uhr und Samstag um 14 Uhr"] {
            XCTAssertEqual(parse(text).proposals, [.competition(date: day(20, hour: 19), kind: .game, note: nil, hasTime: true),
                                                   .competition(date: day(21, hour: 14), kind: .game, note: nil, hasTime: true)], text)
        }
        XCTAssertNotNil(parse("I got injured").safety)
        for text in ["Practice got cut short", "Less time today", "Make it shorter", "Heute weniger Zeit"] {
            XCTAssertEqual(parse(text).needs.map(\.kind), [.minutesNow], text)
        }
        XCTAssertEqual(parse("Morgen doch Training").proposals, [.practice(from: next, days: 1, happening: true)])
        XCTAssertEqual(parse("I'm sick and practice is cancelled").proposals.last, .practice(from: here, days: 1, happening: false))
    }

    /// "The game got cancelled" without a day is about the next one in the athlete's own list, and nothing when there is none.
    func testACancelledGameWithoutADay() {
        for text in ["The game got cancelled", "Spiel wurde abgesagt"] {
            let r = parse(text)
            XCTAssertEqual(r.proposals, [], text)
            XCTAssertEqual(r.unread, [], text)
            XCTAssertEqual(r.off.map(\.kind), [.game], text)
            let list: [(date: Date, kind: TellParser.CompetitionWord)] = [(day(28), .game), (day(20), .tournament), (day(24, hour: 19), .game), (day(10), .game)]
            XCTAssertEqual(TellParser.calledOff(r.off[0], known: list, now: now, calendar: calendar), .competitionOff(date: day(24)), text)
            XCTAssertNil(TellParser.calledOff(r.off[0], known: [(day(10), .game)], now: now, calendar: calendar), text)
        }
        for text in ["The game yesterday got cancelled", "If the game is cancelled", "The game got moved to Sunday", "The game was brutal"] {
            XCTAssertEqual(parse(text).off, [], text)
        }
    }

    func testCanTrainAfterAll() {
        for text in ["I can train today after all", "I can train today", "Ich kann heute doch trainieren"] {
            XCTAssertEqual(parse(text).needs.map(\.kind), [.minutesNow], text)
            XCTAssertEqual(parse(text).proposals, [], text)
        }
        XCTAssertEqual(parse("I can train tomorrow after all").needs.first?.day, next)
        XCTAssertEqual(parse("I can't train today").proposals, [.busy(from: here, days: 1)])
        XCTAssertEqual(parse("I can't train long today, only 20 minutes").proposals, [.time(day: here, minutes: 20)])
        XCTAssertEqual(parse("I can't train today. Actually I have 30 minutes.").proposals, [.time(day: here, minutes: 30)])
        let both = parse("I can't train today. I have 30 minutes today.")
        XCTAssertEqual(both.proposals, [])
        XCTAssertEqual(both.conflicts.count, 2)
    }

    /// Practice's own length is never the athlete's free time, and what isn't used is said.
    func testHowLongPracticeIsIsNotFreeTime() {
        for (said, left) in [("Practice is only 45 minutes today", "only 45 minutes"), ("Practice is 45 minutes today", "practice is 45 minutes today"),
                             ("Practice is at 5 today and only 45 minutes", "only 45 minutes"),
                             ("Training dauert heute nur 45 Minuten", "training dauert heute nur 45 minuten")] {
            let result = TellParser.parse(said, now: now, calendar: calendar)
            XCTAssertFalse(result.proposals.contains { if case .time = $0 { true } else { false } }, said)
            XCTAssertTrue(result.unread.contains(left), "\(said): \(result.unread)")
        }
        for said in ["Practice is done, only 45 minutes today", "Practice was hard, only 45 minutes today", "Practice is 1 hour, I have 45 minutes"] {
            XCTAssertTrue(TellParser.parse(said, now: now, calendar: calendar).proposals.contains { if case .time(_, 45) = $0 { true } else { false } }, said)
        }
    }

    func testWhatTheyCanDoInsteadIsNotDropped() {
        let run = TellParser.parse("No gym tomorrow but I can run", now: now, calendar: calendar)
        XCTAssertEqual(run.proposals.count, 1)
        XCTAssertEqual(run.unread, ["i can run"])
        XCTAssertEqual(TellParser.parse("Kein Gym morgen, aber ich kann laufen", now: now, calendar: calendar).unread, ["ich kann laufen"])
        XCTAssertEqual(TellParser.parse("No gym today but I have dumbbells", now: now, calendar: calendar).unread, [], "the dumbbells are used")
    }

    func testTheSecondDayThatIsOffIsTheOneNamed() {
        func off(_ text: String) -> [Date] {
            TellParser.parse(text, now: now, calendar: calendar).proposals.compactMap { if case .practice(let day, _, false) = $0 { calendar.startOfDay(for: day) } else { nil } }
        }
        let today = calendar.startOfDay(for: now), tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        XCTAssertEqual(off("Practice today is 2 hours and tomorrow is off"), [tomorrow])
        XCTAssertEqual(off("Practice is on today but tomorrow it's cancelled"), [tomorrow])
        XCTAssertEqual(off("Practice today and tomorrow is off"), [today, tomorrow])
    }

    // MARK: A workout told with its lengths

    private func toldWorkout(_ text: String) -> (day: Date, names: [String], minutes: Int?)? {
        parse(text).proposals.lazy.compactMap { if case .workout(let day, _, _, let names, _, let minutes) = $0 { (day, names, minutes) } else { nil } }.first
    }

    /// "30 min bike and 30 min weights" was saved as 30 minutes of bike; the weights were gone without a word.
    func testTheLengthsOfAWorkoutsPartsAddUpAndNothingIsDropped() {
        for (text, names, minutes) in [
            ("I did 30 min bike and 30 min weights", ["bike", "weights"], 60),
            ("I trained for an hour, 30 min bike and 30 min weights", ["bike", "weights"], 60),
            ("I trained for an hour, 30 min bike and then weights", ["bike", "weights"], 60),
            ("I trained for an hour, 40 min weights and 20 min bike", ["bike", "weights"], 60),
            ("I did 30 min bike. Then 20 min weights", ["bike", "weights"], 50),
            ("Ich habe eine Stunde trainiert, 30 min Rad und 30 min Krafttraining", ["rad", "krafttraining"], 60),
            ("Did 30 min bike, actually 40 min", ["bike"], 40),
            ("I biked an hour and 15 minutes", ["biked"], 75),
            ("I did 45 min legs and ran 20 min", ["legs", "run"], 65),
        ] {
            let told = toldWorkout(text)
            XCTAssertEqual(told?.names, names, text)
            XCTAssertEqual(told?.minutes, minutes, text)
            XCTAssertEqual(parse(text).unread, [], text)
        }
    }

    func testAWorkoutWithItsLengthIsUnderstoodInPlainWords() throws {
        let today = Calendar.current.startOfDay(for: try XCTUnwrap(toldWorkout("I trained for an hour")).day)
        let yesterday = try XCTUnwrap(toldWorkout("I trained for an hour yesterday"))
        XCTAssertEqual(yesterday.minutes, 60)
        XCTAssertLessThan(yesterday.day, today)
        XCTAssertEqual(toldWorkout("Yesterday I ran 20 min")?.names, ["run"])
        XCTAssertEqual(toldWorkout("Ich habe gestern 45 min Beine gemacht")?.minutes, 45)
        // Time that is left is not the workout's length, and none of these is a workout.
        XCTAssertNil(try XCTUnwrap(toldWorkout("Trained my legs, now I have 20 minutes")).minutes)
        for text in ["I haven't trained for 3 hours", "We ran out of time", "Practice ran 20 min long", "My coach trained us for an hour",
                     "If I train for an hour I miss dinner", "Can I do 45 min legs", "I did my homework for an hour"] {
            XCTAssertNil(toldWorkout(text), text)
        }
        // Pain in the same breath keeps its own path.
        XCTAssertTrue(parse("I trained for 20 min and my knee hurts").proposals.contains { if case .pain = $0 { true } else { false } })
    }

    /// A quote is what the athlete wrote, capitals included.
    func testQuotesKeepTheAthletesOwnSpelling() {
        for (text, quote) in [("I already trained today.", "I already trained today"),
                              ("Practice finished early and tomorrow\u{2019}s game was moved.", "Practice finished early"),
                              ("Das Gym ist zu. Ich habe Mathe.", "Ich habe Mathe")] {
            XCTAssertEqual(TellParser.asWritten(quote.lowercased(), in: text), quote)
        }
        XCTAssertEqual(TellParser.asWritten("tomorrow's game was moved", in: "Tomorrow\u{2019}s game was moved"), "Tomorrow's game was moved")
        XCTAssertEqual(TellParser.asWritten("the coach was weird", in: "something else"), "the coach was weird")
    }
}
