import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The week while it is being filled in: what a tap, a stroke and a sentence do to it, and what is never made up.
final class LivingWeekTests: XCTestCase {
    private var calendar: Calendar { BirthdayEntry.gregorian(TimeZone(identifier: "Europe/Berlin")!) }
    /// Wednesday, 30 December 2026: the week goes over the end of the year.
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 15))! }
    private var dates: [Date] { LivingWeek.dates(from: now, calendar: calendar) }
    private func key(_ index: Int) -> String { DayKey.of(dates[index], calendar: calendar) }

    func testTheWeekStartsTodayAndHasEveryWeekdayOnce() {
        XCTAssertEqual(dates.count, 7)
        XCTAssertEqual(key(0), "2026-12-30")
        XCTAssertEqual(key(6), "2027-01-05")
        XCTAssertEqual(Set(dates.map { calendar.component(.weekday, from: $0) }).count, 7)
    }

    /// The page starts with today, a Wednesday here. "Every week: Wed, Mon" is still not how a week is said.
    func testWeeklyDaysAreListedFromMonday() {
        XCTAssertEqual(LivingWeek.inWeekOrder(dates, calendar: calendar).map { calendar.component(.weekday, from: $0) }, [2, 3, 4, 5, 6, 7, 1])
        XCTAssertEqual(LivingWeek.inWeekOrder([dates[0], dates[5]], calendar: calendar), [dates[5], dates[0]])
    }

    func testAnEmptyWeekIsNoAnswer() {
        let week = LivingWeek()
        XCTAssertFalse(week.isAnswered)
        XCTAssertFalse(week.knowsPractice)
        XCTAssertTrue(LivingDay.week(week, now: now, calendar: calendar).allSatisfy(\.isEmpty))
    }

    func testATapPutsPracticeInEveryWeekAndAGameOnlyOnce() {
        var week = LivingWeek()
        week.toggle(.practice, on: dates[1], calendar: calendar)
        week.toggle(.game, on: dates[3], calendar: calendar)
        XCTAssertEqual(week.weekly, [5], "Thursday")
        XCTAssertEqual(week.games, ["2027-01-02"])
        XCTAssertTrue(week.knowsPractice)
        week.toggle(.practice, on: dates[1], calendar: calendar)
        week.toggle(.game, on: dates[3], calendar: calendar)
        XCTAssertTrue(week.isEmpty)
        XCTAssertFalse(week.isAnswered)
    }

    func testPracticeAndAGameFitOnOneDay() {
        var week = LivingWeek()
        week.toggle(.practice, on: dates[2], calendar: calendar)
        week.toggle(.game, on: dates[2], calendar: calendar)
        let day = LivingDay.week(week, now: now, calendar: calendar)[2]
        XCTAssertEqual(day.practice, .yes)
        XCTAssertTrue(day.game)
    }

    // MARK: One day that is different

    func testOnlyThisWeekIsNoWeeklyPractice() {
        var week = LivingWeek()
        week.setPractice(.weekly, on: dates[1], calendar: calendar)
        week.setPractice(.once, on: dates[1], calendar: calendar)
        XCTAssertTrue(week.weekly.isEmpty)
        XCTAssertEqual(week.days, [key(1): .once])
        XCTAssertTrue(week.has(.practice, on: dates[1], calendar: calendar))
        XCTAssertTrue(week.knowsPractice)
    }

    func testOffThisWeekKeepsTheWeeklyDay() {
        var week = LivingWeek()
        week.setPractice(.off, on: dates[1], calendar: calendar)
        XCTAssertEqual(week.weekly, [5])
        XCTAssertFalse(week.has(.practice, on: dates[1], calendar: calendar))
        XCTAssertNil(LivingDay.week(week, now: now, calendar: calendar)[1].practice)
        // Tapped again: it is on, every week.
        week.toggle(.practice, on: dates[1], calendar: calendar)
        XCTAssertEqual(week.practice(on: dates[1], calendar: calendar), .weekly)
    }

    func testNotSureIsNeverAPractice() {
        var week = LivingWeek()
        week.setPractice(.unsure, on: dates[1], calendar: calendar)
        XCTAssertFalse(week.has(.practice, on: dates[1], calendar: calendar))
        XCTAssertFalse(week.knowsPractice, "a maybe says nothing about the week")
        XCTAssertTrue(week.isAnswered)
        XCTAssertEqual(LivingDay.week(week, now: now, calendar: calendar)[1].practice, .maybe)
    }

    func testNoFixedDaysAndNotSureKeepTheGame() {
        var week = LivingWeek()
        week.toggle(.practice, on: dates[1], calendar: calendar)
        week.toggle(.game, on: dates[3], calendar: calendar)
        week.answerNoFixedDays()
        XCTAssertTrue(week.weekly.isEmpty)
        XCTAssertTrue(week.knowsPractice)
        XCTAssertEqual(week.games.count, 1)
        week.answerNotSure()
        XCTAssertFalse(week.knowsPractice)
        XCTAssertTrue(week.isAnswered)
        XCTAssertFalse(week.noFixedDays)
        // Naming a day takes the answer back.
        week.toggle(.practice, on: dates[0], calendar: calendar)
        XCTAssertFalse(week.notSure)
    }

    /// A game says nothing about practice: the practice days stay a question.
    func testAGameAloneLeavesPracticeOpen() {
        var week = LivingWeek()
        week.toggle(.game, on: dates[3], calendar: calendar)
        XCTAssertTrue(week.isAnswered)
        XCTAssertFalse(week.knowsPractice)
    }

    /// "Not sure yet" is about practice, so a game tapped afterwards doesn't take it back.
    func testAGameKeepsNotSure() {
        var week = LivingWeek()
        XCTAssertFalse(week.practiceAnswered)
        week.toggle(.game, on: dates[3], calendar: calendar)
        XCTAssertFalse(week.practiceAnswered)
        week.answerNotSure()
        week.toggle(.game, on: dates[4], calendar: calendar)
        XCTAssertTrue(week.notSure)
        XCTAssertTrue(week.practiceAnswered)
    }

    // MARK: Saving

    func testSavingKeepsWhatIsOneDayApartFromTheWeek() {
        var week = LivingWeek()
        week.setPractice(.weekly, on: dates[0], calendar: calendar)
        week.setPractice(.off, on: dates[1], calendar: calendar)
        week.setPractice(.once, on: dates[2], calendar: calendar)
        week.setPractice(.unsure, on: dates[4], calendar: calendar)
        let save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertEqual(save.weekly, week.weekly)
        XCTAssertEqual(save.overrides, [key(1): false, key(2): true])
        XCTAssertEqual(save.unsure, [key(4)])
    }

    func testNotSureWritesNoSchedule() {
        var week = LivingWeek()
        week.answerNotSure()
        XCTAssertNil(LivingSave(week, now: now, calendar: calendar).weekly)
        week.answerNoFixedDays()
        XCTAssertEqual(LivingSave(week, now: now, calendar: calendar).weekly, [])
    }

    func testSavingTwiceNeverLeavesASecondGame() {
        var week = LivingWeek()
        week.toggle(.game, on: dates[3], calendar: calendar)
        week.toggle(.game, on: dates[5], calendar: calendar)
        var save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertEqual(save.gameChanges(written: [:], there: [key(5)]).add, [key(3)], "a day that has one already gets no second")
        week.toggle(.game, on: dates[3], calendar: calendar)
        save = LivingSave(week, now: now, calendar: calendar)
        let again = save.gameChanges(written: [key(3): "a", key(5): "b"], there: [])
        XCTAssertEqual(again.add, [])
        XCTAssertEqual(again.remove, ["a"])
    }

    // MARK: Nothing said is lost, and nothing nobody said is written

    func testPainWithoutAPlaceIsAskedAndNotLeftOut() {
        let hurts = read("practice Monday, it hurts")
        XCTAssertEqual(hurts.practice, [key(5)])
        XCTAssertTrue(hurts.asks.contains { if case .painPlace = $0 { true } else { false } } || !hurts.mustNotBeLost.isEmpty)
        let head = read("I have a headache")
        XCTAssertEqual(head.asks, [.headHit])
        XCTAssertTrue(head.isOpen, "a sentence without days still waits for its answer")
    }

    func testAnAnsweredHeadKnockSaysWhatToDoNow() {
        var reading = read("I have a headache")
        reading.answered(headKnock: true)
        XCTAssertTrue(reading.asks.isEmpty)
        XCTAssertEqual(reading.safety, TellSafety.head)
        var no = read("I have a headache")
        no.answered()
        XCTAssertFalse(no.isOpen)
    }

    func testFaintingTakesTodaysTrainingOutAndStaysOnThePage() {
        var reading = read("I fainted today")
        XCTAssertEqual(reading.safety, TellSafety.emergency)
        XCTAssertEqual(reading.mustNotBeLost, [.busy(from: dates[0], days: 1)])
        reading.settle()
        XCTAssertEqual(reading.safety, TellSafety.emergency)
        XCTAssertTrue(reading.isOpen)
    }

    func testBeingIllIsKept() {
        let reading = read("I'm sick today")
        XCTAssertTrue(reading.mustNotBeLost.contains { if case .dayStatus("sick", _, _) = $0 { true } else { false } })
    }

    func testWordsAboutSelfHarmAlwaysOfferHelp() {
        XCTAssertTrue(read("I want to hurt myself").support)
    }

    func testNoPracticeOnADayNeverMakesItAPracticeDay() {
        let reading = read("no practice on Friday")
        XCTAssertEqual(reading.off, [key(2)])
        XCTAssertEqual(reading.added(to: LivingWeek(), everyWeek: false, calendar: calendar), LivingWeek())
        var week = LivingWeek()
        week.setPractice(.weekly, on: dates[2], calendar: calendar)
        let off = reading.added(to: week, everyWeek: false, calendar: calendar)
        XCTAssertEqual(off.weekly, [6])
        XCTAssertEqual(off.practice(on: dates[2], calendar: calendar), .off)
    }

    func testOnlyThisWeekKeepsThePracticeThatIsThereEveryWeek() {
        var week = LivingWeek()
        week.setPractice(.weekly, on: dates[5], calendar: calendar)
        let out = read("practice on Monday and Friday").added(to: week, everyWeek: false, calendar: calendar)
        XCTAssertEqual(out.weekly, [2])
        XCTAssertEqual(out.practice(on: dates[5], calendar: calendar), .weekly)
        XCTAssertEqual(out.practice(on: dates[2], calendar: calendar), .once)
    }

    func testYesterdayIsNeverDeletedAfterMidnight() {
        let save = LivingSave(LivingWeek(), now: now, calendar: calendar)
        let changes = save.gameChanges(written: ["2026-12-29": "yesterday", key(1): "tomorrow"], there: [])
        XCTAssertEqual(changes.remove, ["tomorrow"])
        XCTAssertEqual(save.cleared(written: ["2026-12-29", key(1)]), [key(1)])
    }

    func testWhatWasTriedAndKeptIsNotWrittenBack() {
        var week = LivingWeek()
        week.setPractice(.weekly, on: dates[1], calendar: calendar)
        week.setPractice(.once, on: dates[2], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        // Tomorrow's practice is off, there is one on Sunday, and the competition moved to Monday.
        week.learn(practice: { [key(1): false, key(2): true, key(4): true][$0] }, competitions: [key(5)], now: now, calendar: calendar)
        XCTAssertEqual(week.practice(on: dates[1], calendar: calendar), .off)
        XCTAssertEqual(week.practice(on: dates[2], calendar: calendar), .once)
        XCTAssertEqual(week.practice(on: dates[4], calendar: calendar), .once)
        XCTAssertEqual(week.weekly, [5])
        XCTAssertEqual(week.games, [key(5)])
    }

    func testOneDayTriedLeavesNotSureAsItIs() {
        var week = LivingWeek()
        week.answerNotSure()
        week.learn(practice: { [key(1): true][$0] }, competitions: [], now: now, calendar: calendar)
        XCTAssertTrue(week.notSure)
        let save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertNil(save.weekly, "the other days are still a question")
        XCTAssertEqual(save.overrides, [key(1): true])
    }

    func testNoLaterWorkoutIsSettledWhileThePracticeDaysAreUnknown() {
        func planned(_ index: Int) -> PlannedDay {
            PlannedDay(date: dates[index], items: [.init(kind: .workout, state: .planned, title: "Legs")], minutes: 40)
        }
        let days = LivingDay.week([planned(0), planned(2)], notSure: true, now: now, calendar: calendar)
        XCTAssertNil(days[0].open, "today can be decided")
        XCTAssertEqual(days[2].open, .practice)
        XCTAssertNil(LivingDay.week([planned(2)], now: now, calendar: calendar)[2].open)
    }

    func testAWeekThatIsOverIsAskedAgain() {
        XCTAssertEqual(SetupPage.first.resumed(weekAnswered: false), .week)
        XCTAssertEqual(SetupPage.experience.resumed(weekAnswered: false), .week)
        XCTAssertEqual(SetupPage.first.resumed(weekAnswered: true), .first)
        XCTAssertEqual(SetupPage.sport.resumed(weekAnswered: false), .sport)
    }

    // MARK: Drawing

    func testDrawingFillsEveryDayOnTheWay() throws {
        let stroke = try XCTUnwrap(LivingWeek.Stroke(.practice, from: 1, in: LivingWeek(), dates: dates, calendar: calendar))
        XCTAssertEqual(stroke.week(to: 3, calendar: calendar).weekly, [5, 6, 7])
        // Skipped columns are filled too, and coming back takes the last ones out again.
        XCTAssertEqual(stroke.week(to: 6, calendar: calendar).weekly.count, 6)
        XCTAssertEqual(stroke.week(to: 1, calendar: calendar).weekly, [5])
        // To the other side of the first day.
        XCTAssertEqual(stroke.week(to: 0, calendar: calendar).weekly, [4, 5])
        XCTAssertEqual(stroke.week(to: 40, calendar: calendar).weekly.count, 6)
    }

    func testDrawingFromAFilledDayClears() throws {
        var week = LivingWeek()
        for index in 0...4 { week.set(.practice, true, on: dates[index], calendar: calendar) }
        let stroke = try XCTUnwrap(LivingWeek.Stroke(.practice, from: 3, in: week, dates: dates, calendar: calendar))
        XCTAssertFalse(stroke.fills)
        XCTAssertEqual(stroke.week(to: 4, calendar: calendar).weekly, [4, 5, 6])
    }

    func testDrawingOverADayKeepsWhatWasSaidAboutIt() throws {
        var week = LivingWeek()
        week.setPractice(.once, on: dates[2], calendar: calendar)
        let stroke = try XCTUnwrap(LivingWeek.Stroke(.practice, from: 1, in: week, dates: dates, calendar: calendar))
        XCTAssertEqual(stroke.week(to: 3, calendar: calendar).practice(on: dates[2], calendar: calendar), .once)
    }

    func testAStrokeOutsideTheWeekIsNone() {
        XCTAssertNil(LivingWeek.Stroke(.practice, from: 7, in: LivingWeek(), dates: dates, calendar: calendar))
        XCTAssertNil(LivingWeek.Stroke(.practice, from: -1, in: LivingWeek(), dates: dates, calendar: calendar))
    }

    // MARK: Kept and opened again

    func testADayThatIsOverGoesAndTheWeeklyOnesStay() throws {
        var week = LivingWeek()
        week.setPractice(.weekly, on: dates[1], calendar: calendar)
        week.setPractice(.once, on: dates[0], calendar: calendar)
        week.setGame(true, on: dates[0], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        var opened = try JSONDecoder().decode(LivingWeek.self, from: JSONEncoder().encode(week))
        XCTAssertEqual(opened, week)
        opened.forgetPast(now: dates[1], calendar: calendar)
        XCTAssertEqual(opened.weekly, [5])
        XCTAssertTrue(opened.days.isEmpty)
        XCTAssertEqual(opened.games, [key(3)])
    }

    func testRepeatedGamesAreRealDates() {
        let four = LivingWeek.repeats(of: dates[3], weeks: 4, calendar: calendar)
        XCTAssertEqual(four.map { DayKey.of($0, calendar: calendar) }, ["2027-01-02", "2027-01-09", "2027-01-16", "2027-01-23"])
        var week = LivingWeek()
        for date in four { week.setGame(true, on: date, calendar: calendar) }
        XCTAssertEqual(week.laterGames(after: now, calendar: calendar).count, 3)
    }

    /// The clocks change on 28 March 2027: the same weekday, still at the start of the day.
    func testRepeatsSurviveTheClockChange() {
        let saturday = calendar.date(from: DateComponents(year: 2027, month: 3, day: 27))!
        let two = LivingWeek.repeats(of: saturday, weeks: 2, calendar: calendar)
        XCTAssertEqual(calendar.component(.hour, from: two[1]), 0)
        XCTAssertEqual(DayKey.of(two[1], calendar: calendar), "2027-04-03")
    }

    // MARK: Own words

    private func read(_ text: String) -> LivingReading {
        LivingReading.read(text, now: now, calendar: calendar, locale: Locale(identifier: "en_US"))
    }

    func testWeeklyWordsAreReadAsWeekly() {
        let reading = read("I have practice every Tuesday and Thursday")
        XCTAssertEqual(reading.practice, [key(1), key(6)])
        XCTAssertTrue(reading.saidWeekly)
        XCTAssertFalse(reading.asksHowOften)
        XCTAssertEqual(reading.added(to: LivingWeek(), everyWeek: false, calendar: calendar).weekly, [3, 5])
    }

    /// A week or a weekend is no day: setup adds no game nobody named, and says that something is left.
    func testAGameWithoutADayIsNotPlaced() {
        for text in ["I have a game next week", "we have a match this weekend", "Nächste Woche haben wir ein Spiel"] {
            XCTAssertEqual(read(text).games, [], text)
            XCTAssertTrue(read(text).leftSomething, text)
        }
    }

    func testNotKnowingIsAnAnswer() {
        for text in ["it depends on my coach", "not sure yet", "I don't know yet", "it changes every week", "every week is different", "idk",
                     "kommt drauf an", "hängt vom Trainer ab", "weiß ich noch nicht", "jede Woche anders", "depende del entrenador", "todavía no lo sé",
                     "ça dépend", "je sais pas encore", "ainda não sei", "dipende dall'allenatore", "まだわからない"] {
            let reading = read(text)
            XCTAssertTrue(reading.notSure, text)
            XCTAssertFalse(reading.leftSomething, text)
            let week = reading.added(to: LivingWeek(), everyWeek: false, calendar: calendar)
            XCTAssertTrue(week.notSure, text)
            XCTAssertFalse(week.knowsPractice, text)
        }
        // A known week is never taken away, and days, pain and other words keep their own reading.
        var known = LivingWeek()
        known.setPractice(.weekly, on: dates[2], calendar: calendar)
        XCTAssertTrue(read("not sure yet").beside(known, calendar: calendar).isEmpty)
        for text in ["I'm not sure if my knee is ok, it hurts", "practice on Monday, not sure about the rest", "I like pizza", "I don't know about Friday", "3 times a week, it varies"] {
            XCTAssertFalse(read(text).notSure, text)
        }
    }

    func testAMaybeOnOneDayIsAMaybe() {
        for text in ["maybe practice on Friday", "vielleicht Training am Freitag"] {
            let reading = read(text)
            XCTAssertEqual(reading.maybe, [key(2)], text)
            XCTAssertFalse(reading.leftSomething, text)
            let week = reading.added(to: LivingWeek(), everyWeek: false, calendar: calendar)
            XCTAssertEqual(week.practice(on: dates[2], calendar: calendar), .unsure, text)
            var known = LivingWeek()
            known.setPractice(.weekly, on: dates[2], calendar: calendar)
            XCTAssertTrue(reading.beside(known, calendar: calendar).isEmpty, text)
        }
    }

    /// Answered "No days found" before, although a day was named and the page has an answer for it.
    func testNotKnowingAboutADayIsAMaybe() {
        for text in ["I don't know about Friday", "not sure about Friday", "I'm not sure if I have practice on Friday", "Friday depends", "Friday depends on my coach", "No idea about Friday yet",
                     "Freitag weiß ich noch nicht", "bei Freitag bin ich mir nicht sicher", "am Freitag kommt es drauf an", "no sé el viernes", "je sais pas pour vendredi", "não sei na sexta", "não sei na sexta-feira", "non so venerdì"] {
            let reading = read(text)
            XCTAssertEqual(reading.maybe, [key(2)], text)
            XCTAssertEqual(reading.practice, [], text)
            XCTAssertFalse(reading.notSure, text)
            XCTAssertFalse(reading.leftSomething, text)
            XCTAssertEqual(reading.added(to: LivingWeek(), everyWeek: false, calendar: calendar).practice(on: dates[2], calendar: calendar), .unsure, text)
        }
        XCTAssertEqual(read("I don't know about Friday or Saturday").maybe, [key(2), key(3)])
        XCTAssertEqual(read("not sure about tomorrow").maybe, [key(1)])
        XCTAssertEqual(read("I don't know about the weekend").maybe, [key(3), key(4)])
        // Beside something known: both are read.
        for text in ["practice on Monday, not sure about Friday", "practice on Monday but I don't know about Friday", "practice on Monday and I'm not sure about Friday", "Training am Montag, Freitag weiß ich noch nicht"] {
            let reading = read(text)
            XCTAssertEqual(reading.practice, [key(5)], text)
            XCTAssertEqual(reading.maybe, [key(2)], text)
        }
        // Anything more in it is read for what it says.
        let knee = read("not sure about Friday, my knee hurts")
        XCTAssertFalse(knee.mustNotBeLost.isEmpty && knee.asks.isEmpty)
        XCTAssertEqual(knee.maybe, [key(2)])
        for text in ["I don't know if I can walk on Friday", "I don't know who plays on Friday", "practice on Friday"] { XCTAssertEqual(read(text).maybe, [], text) }
    }

    func testNamedDaysAreAskedHowOften() {
        let reading = read("practice on Monday and Friday, game on Saturday")
        XCTAssertEqual(reading.practice, [key(2), key(5)])
        XCTAssertEqual(reading.games, [key(3)])
        XCTAssertTrue(reading.asksHowOften)
        let once = reading.added(to: LivingWeek(), everyWeek: false, calendar: calendar)
        XCTAssertTrue(once.weekly.isEmpty)
        XCTAssertEqual(once.days.count, 2)
        XCTAssertEqual(reading.added(to: LivingWeek(), everyWeek: true, calendar: calendar).weekly, [2, 6])
    }

    /// Every weekday in every language: the Portuguese Friday was missing from the word list, so "treino na sexta" found nothing.
    func testEveryWeekdayIsKnownInEveryLanguage() {
        let days = ["es": "domingo lunes martes miércoles jueves viernes sábado", "fr": "dimanche lundi mardi mercredi jeudi vendredi samedi", "pt": "domingo segunda terça quarta quinta sexta sábado",
                    "pt-feira": "domingo segunda-feira terça-feira quarta-feira quinta-feira sexta-feira sábado", "it": "domenica lunedì martedì mercoledì giovedì venerdì sabato",
                    "ja": "日曜 月曜 火曜 水曜 木曜 金曜 土曜"]
        let word = ["es": "entrenamiento", "fr": "entraînement", "pt": "treino", "pt-feira": "treino", "it": "allenamento", "ja": "練習"]
        for (language, list) in days {
            for (index, day) in list.split(separator: " ").enumerated() {
                let text = language == "ja" ? day + "日に" + word[language]! : word[language]! + " " + day
                XCTAssertEqual(read(text).practice.compactMap { LivingWeek.date($0, calendar: calendar) }.map { calendar.component(.weekday, from: $0) }, [index + 1], text)
            }
        }
    }

    /// The shortest way to say it.
    func testAListOfDaysIsRead() {
        for text in ["Mon Wed Fri practice", "practice mon wed fri", "practice Mon, Wed and Fri", "Training Mo Mi Fr", "Training Montag, Mittwoch und Freitag"] {
            XCTAssertEqual(read(text).practice, [key(0), key(2), key(5)], text)
        }
    }

    /// The example in the empty field, as each language shows it: an example the page can't read would be a promise it breaks.
    func testTheExampleIsReadInEveryLanguage() {
        let examples = ["en": "Practice Mon and Wed", "de": "Training Mo und Mi", "es": "Entrenamiento lunes y miércoles", "fr": "Entraînement lundi et mercredi",
                        "pt-BR": "Treino segunda e quarta", "it": "Allenamento lunedì e mercoledì", "ja": "月曜と水曜に練習"]
        for (code, text) in examples {
            let reading = LivingReading.read(text, now: now, calendar: calendar, locale: Locale(identifier: code))
            XCTAssertEqual(reading.practice, [key(0), key(5)], "\(code): \(text)")
            XCTAssertTrue(reading.asksHowOften || reading.saidWeekly, code)
            XCTAssertFalse(reading.leftSomething, code)
        }
    }

    /// The same example in the other sport words, each through the sentence the page really shows.
    func testTheExampleFollowsTheSportsWord() {
        XCTAssertEqual(LivingExample.text(for: SportLanguage.of("soccer")), "Practice Mon and Wed")
        XCTAssertEqual(LivingExample.text(for: SportLanguage.of("skiing")), "Training Mon and Wed")
        XCTAssertEqual(LivingExample.text(for: SportLanguage.of("skateboarding")), "Mon and Wed")
        let examples = ["en": ["Training Mon and Wed", "Mon and Wed"], "de": ["Training Mo und Mi", "Mo und Mi"],
                        "es": ["Entrenamiento lunes y miércoles", "Lunes y miércoles"], "fr": ["Entraînement lundi et mercredi", "Lundi et mercredi"],
                        "pt-BR": ["Treino segunda e quarta", "Segunda e quarta"], "it": ["Allenamento lunedì e mercoledì", "Lunedì e mercoledì"],
                        "ja": ["月曜と水曜に練習", "月曜と水曜"]]
        for (code, texts) in examples {
            for text in texts {
                let reading = LivingReading.read(text, now: now, calendar: calendar, locale: Locale(identifier: code))
                XCTAssertEqual(reading.practice, [key(0), key(5)], "\(code): \(text)")
                XCTAssertFalse(reading.leftSomething, "\(code): \(text)")
            }
        }
    }

    func testSpansAndPainAreReadInOtherLanguages() {
        let spans = ["es": "entrenamiento de lunes a jueves", "fr": "entraînement du lundi au jeudi", "it": "allenamento da lunedì a giovedì",
                     "pt-BR": "treino de segunda a quinta", "ja": "月曜日から木曜日まで練習"]
        for (code, text) in spans {
            let reading = LivingReading.read(text, now: now, calendar: calendar, locale: Locale(identifier: code))
            XCTAssertEqual(reading.practice, [key(5), key(6), key(0), key(1)], "\(code): \(text)")
        }
        let hurt = LivingReading.read("entrenamiento lunes y miércoles, me duele la rodilla", now: now, calendar: calendar, locale: Locale(identifier: "es"))
        XCTAssertEqual(hurt.practice, [key(0), key(5)])
        XCTAssertFalse(hurt.mustNotBeLost.isEmpty)
        XCTAssertNotNil(hurt.safety)
    }

    /// The page asks for practice days: days alone are the answer.
    func testDaysAloneMeanPractice() {
        for text in ["Mon Wed Fri", "mon, wed, fri", "Mo/Mi/Fr", "Monday, Wednesday, and Friday"] {
            XCTAssertEqual(read(text).practice, [key(0), key(2), key(5)], text)
        }
        XCTAssertEqual(read("Friday").practice, [key(2)])
    }

    func testASpanOfDaysIsRead() {
        for text in ["practice Monday through Thursday", "Mon-Thu practice", "practice mon to thu", "Training Montag bis Donnerstag", "Training Mo-Do"] {
            XCTAssertEqual(read(text).practice, [key(5), key(6), key(0), key(1)], text)
        }
    }

    /// Words that only look like days, and lists that aren't about practice.
    func testOtherWordsStayAsTheyAre() {
        for text in ["I do push-ups so often", "game on Saturday", "no practice on Friday", "Do I need a gym?"] {
            XCTAssertEqual(WeekdayList.written(text), text)
        }
        let games = read("games Saturday and Sunday")
        XCTAssertTrue(games.practice.isEmpty)
        XCTAssertEqual(games.games, [key(3), key(4)])
        XCTAssertEqual(read("no practice Thursday and Friday").off, [key(1), key(2)])
        XCTAssertTrue(read("no practice Thursday and Friday").practice.isEmpty)
        let both = read("Mon Wed practice, game Sat")
        XCTAssertEqual(both.practice, [key(0), key(5)])
        XCTAssertEqual(both.games, [key(3)])
    }

    func testAReadingIsHollowUntilItIsConfirmed() {
        let reading = read("game on Saturday")
        let day = LivingDay.week(LivingWeek(), reading: reading, now: now, calendar: calendar)[3]
        XCTAssertTrue(day.readsGame)
        XCTAssertFalse(day.game)
    }

    func testPainIsNeverDropped() {
        let reading = read("my knee hurts and practice on Friday")
        XCTAssertFalse(reading.mustNotBeLost.isEmpty)
        XCTAssertNotNil(reading.safety)
        XCTAssertNotNil(read("I hit my head yesterday").safety)
        XCTAssertEqual(read("I fainted at practice today").safety, TellSafety.emergency)
    }

    func testNonsenseReadsNothing() {
        let reading = read("asdf qwer")
        XCTAssertTrue(reading.isEmpty)
        XCTAssertTrue(reading.leftSomething)
    }

    // MARK: The plan

    private func planned(_ index: Int, _ items: [TrainingCalendar.Item], minutes: Int? = nil) -> PlannedDay {
        PlannedDay(date: dates[index], items: items, minutes: minutes)
    }

    func testThePlansDaysAreDrawnAsTheyAre() {
        let workout = TrainingCalendar.Item(kind: .workout, state: .planned, title: "Full body")
        let days = LivingDay.week([
            planned(0, [workout], minutes: 30),
            planned(1, [.init(kind: .practice, state: .planned, title: "Practice")]),
            planned(2, [.init(kind: .off, state: .planned, title: "Can't train"), .init(kind: .practice, state: .planned, title: "Practice")]),
            planned(3, [.init(kind: .game, state: .planned, title: "Match")]),
            planned(4, [workout], minutes: 25),
        ], unsure: [key(4), key(1)], now: now, calendar: calendar)
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days[0].workout, .init(title: "Full body", minutes: 30))
        XCTAssertNil(days[0].open)
        XCTAssertEqual(days[1].practice, .yes, "said by now: no longer a question")
        XCTAssertEqual(days[2].off, "Can't train")
        XCTAssertNil(days[2].practice)
        XCTAssertTrue(days[3].game)
        XCTAssertEqual(days[4].practice, .maybe)
        XCTAssertEqual(days[4].open, .practice, "the workout may still move")
        XCTAssertTrue(days[5].isEmpty)
    }

    /// Later days are planned as if the pain were gone (docs: N24): they are shown as open, never as a promise.
    func testWhileSomethingHurtsLaterWorkoutsStayOpen() {
        let workout = TrainingCalendar.Item(kind: .workout, state: .planned, title: "Legs")
        let days = LivingDay.week([planned(0, [workout], minutes: 20), planned(2, [workout], minutes: 30)], hurts: true, now: now, calendar: calendar)
        XCTAssertNil(days[0].open, "today is already built around it")
        XCTAssertEqual(days[2].open, .pain)
    }

    func testAMaybeLeavesWhenItIsOverOrAnswered() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "UnsurePracticeTests"))
        suite.removePersistentDomain(forName: "UnsurePracticeTests")
        UnsurePractice.save(["2026-12-29", "2026-12-31", "2027-01-01"], suite)
        XCTAssertEqual(UnsurePractice.days(today: "2026-12-30", suite) { $0 == "2027-01-01" }, ["2026-12-31"])
        UnsurePractice.save([], suite)
        XCTAssertNil(suite.object(forKey: UnsurePractice.key))
    }

    // MARK: The setup from before stays the one everybody gets

    func testTheLivingWeekIsOffUnlessABuildOrATestAsksForIt() throws {
        let suite = try XCTUnwrap(UserDefaults(suiteName: "LivingWeekFeatureTests"))
        suite.removePersistentDomain(forName: "LivingWeekFeatureTests")
        XCTAssertFalse(LivingWeekFeature.isEnabled(suite, info: nil))
        XCTAssertFalse(LivingWeekFeature.isEnabled(suite, info: "NO"))
        XCTAssertFalse(LivingWeekFeature.isEnabled(suite, info: "$(LIVING_WEEK_ENABLED)"))
        XCTAssertTrue(LivingWeekFeature.isEnabled(suite, info: "YES"))
        suite.set(true, forKey: LivingWeekFeature.key)
        XCTAssertTrue(LivingWeekFeature.isEnabled(suite, info: "NO"))
        suite.set(false, forKey: LivingWeekFeature.key)
        XCTAssertFalse(LivingWeekFeature.isEnabled(suite, info: "YES"))
    }

    /// A rest day's easy movement is an offer, not a workout: the week must be able to draw it differently.
    func testEasyMovementIsNotDrawnAsAWorkout() {
        for title in ["Easy movement", "Stretching", "Evening stretch"] { XCTAssertTrue(LivingDay.Workout(title: title, minutes: 5).isEasy, title) }
        for title in ["Full body", "Legs", "Endurance", "After practice"] { XCTAssertFalse(LivingDay.Workout(title: title, minutes: 25).isEasy, title) }
    }

    /// "I can't train Friday": a day off, not a word about practice, and not dropped.
    func testADayTheAthleteCantTrain() {
        let reading = read("practice Mon and Wed, I can't train Friday")
        XCTAssertEqual(reading.practice, [key(0), key(5)])
        XCTAssertEqual(reading.busy, [key(2)])
        XCTAssertTrue(reading.off.isEmpty)
        XCTAssertFalse(reading.leftSomething)
        let week = reading.added(to: LivingWeek(), everyWeek: true, calendar: calendar)
        XCTAssertEqual(week.busy, [key(2)])
        XCTAssertEqual(LivingDay.week(week, now: now, calendar: calendar)[2].off, PlanRecord.dayOff)
        XCTAssertEqual(LivingSave(week, now: now, calendar: calendar).busy, [key(2)])

        let alone = read("I can't train Friday")
        XCTAssertFalse(alone.isEmpty, "never answered with: no days found")
        XCTAssertFalse(alone.added(to: LivingWeek(), everyWeek: false, calendar: calendar).practiceAnswered, "a day off says nothing about practice")
    }

    /// Going back takes out only the days off this setup put in. One from an emergency, or from trying a change, stays.
    func testOnlyItsOwnDaysOffAreTakenBack() {
        var week = LivingWeek()
        week.busy = [key(2)]
        var save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertEqual(save.busyChanges(written: []) { $0 == self.key(0) }.add, [key(2)])
        XCTAssertEqual(save.busyChanges(written: []) { _ in true }.add, [])
        week.busy = []
        save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertEqual(save.busyChanges(written: [key(2)]) { [self.key(0), self.key(2)].contains($0) }.remove, [key(2)])

        week.busy = [key(2)]
        week.learn(practice: { _ in nil }, competitions: [], busy: { $0 == self.key(0) }, now: now, calendar: calendar)
        XCTAssertTrue(week.busy.isEmpty, "taken back while trying a change; today's isn't taken over")
        week.busy = [key(2)]
        week.forgetPast(now: dates[3], calendar: calendar)
        XCTAssertTrue(week.busy.isEmpty)
    }

    /// Today belongs to the emergency. The days said with it are still asked about, not dropped.
    func testAnEmergencyKeepsTheOtherDaysOff() {
        var reading = read("I fainted, I can't train today and tomorrow")
        XCTAssertEqual(reading.safety, TellSafety.emergency)
        XCTAssertEqual(reading.mustNotBeLost, [.busy(from: dates[0], days: 1)])
        XCTAssertEqual(reading.busy, [key(1)])
        reading = read("I fainted, I can't train this week")
        XCTAssertFalse(reading.busy.contains(key(0)))
        XCTAssertTrue(reading.busy.contains(key(1)))
        reading.settle()
        XCTAssertTrue(reading.isOpen)
    }

    /// Taken back while trying a change and said again there: the setup doesn't own that day off any more.
    func testADayOffSaidAgainWhileTryingIsNotTakenOut() {
        var week = LivingWeek()
        week.busy = [key(1)]
        var written = [key(1)]
        week.learn(practice: { _ in nil }, competitions: [], busy: { _ in false }, now: now, calendar: calendar)
        written = written.filter(week.busy.contains)
        let save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertEqual(save.busyChanges(written: written) { $0 == self.key(1) }.remove, [])
    }

    /// A setup left half finished by an older build has no days off in it. It still opens.
    func testAnOlderDraftStillOpens() throws {
        let old = Data(#"{"weekly":[2,4],"days":{},"games":["2027-01-09"],"noFixedDays":false,"notSure":false}"#.utf8)
        let week = try JSONDecoder().decode(LivingWeek.self, from: old)
        XCTAssertEqual(week.weekly, [2, 4])
        XCTAssertEqual(week.games, ["2027-01-09"])
        XCTAssertTrue(week.busy.isEmpty)
        var new = week
        new.busy = [key(2)]
        XCTAssertEqual(try JSONDecoder().decode(LivingWeek.self, from: JSONEncoder().encode(new)), new)
    }

    // MARK: The calendar the athlete already has

    /// Practice Thursday, Monday and Tuesday in this calendar, a race on Saturday and one two weeks later.
    private func team(_ name: String = "Ski team", id: String = "a", practice: Set<Int> = [1, 5, 6], games: [Int] = [3, 17]) -> LivingCalendar {
        LivingCalendar(feedID: id, name: name, games: games.compactMap { calendar.date(byAdding: .day, value: $0, to: dates[0])?.addingTimeInterval(9 * 3600) },
                       now: now, calendar: calendar) { date in
            practice.isEmpty ? nil : practice.contains(self.dates.firstIndex(of: date) ?? -1)
        }
    }

    func testACalendarFillsTheWeekAndInventsNoWeeklyDays() {
        var week = LivingWeek()
        week.answerNotSure()
        week.link(team())
        XCTAssertEqual(LivingDay.week(week, now: now, calendar: calendar).map { $0.practice == .yes }, [false, true, false, false, false, true, true])
        XCTAssertEqual(LivingDay.week(week, now: now, calendar: calendar).map(\.game), [false, false, false, true, false, false, false])
        XCTAssertTrue(week.weekly.isEmpty)
        XCTAssertTrue(week.knowsPractice)
        XCTAssertFalse(week.notSure, "the calendar answered it")
        XCTAssertEqual(week.laterGames(after: now, calendar: calendar).count, 1)
        let save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertNil(save.weekly, "no weekday was named: the calendar says it, week by week")
        XCTAssertTrue(save.overrides.isEmpty)
        XCTAssertTrue(save.games.isEmpty, "the calendar brings its own, so none is there twice")
    }

    func testACalendarWithOnlyCompetitionsLeavesPracticeAQuestion() {
        var week = LivingWeek()
        week.link(team(practice: []))
        XCTAssertFalse(week.knowsPractice)
        XCTAssertFalse(week.practiceAnswered)
        week.toggle(.practice, on: dates[1], calendar: calendar)
        XCTAssertEqual(week.weekly, [5], "a tap means every week, as without a calendar")
        XCTAssertEqual(LivingSave(week, now: now, calendar: calendar).weekly, [5])
    }

    func testTheAthletesWordAboutOneDayCountsMoreThanTheCalendar() {
        var week = LivingWeek()
        week.link(team())
        week.toggle(.practice, on: dates[1], calendar: calendar)
        XCTAssertNil(week.practice(on: dates[1], calendar: calendar).flatMap { $0 == .off ? nil : $0 })
        week.toggle(.practice, on: dates[2], calendar: calendar)
        XCTAssertEqual(week.practice(on: dates[2], calendar: calendar), .once)
        XCTAssertTrue(week.weekly.isEmpty, "a tap beside the calendar never means every week")
        let save = LivingSave(week, now: now, calendar: calendar)
        XCTAssertEqual(save.overrides, [key(1): false, key(2): true])
        week.toggle(.practice, on: dates[1], calendar: calendar)
        week.toggle(.practice, on: dates[2], calendar: calendar)
        XCTAssertTrue(week.days.isEmpty, "put back as the calendar has it: nothing left to write down")
    }

    func testACompetitionTakenOutOfTheCalendarStaysOutAndComesBack() {
        var week = LivingWeek()
        week.setGame(true, on: dates[3], calendar: calendar)
        week.link(team())
        XCTAssertTrue(week.games.isEmpty, "drawn before and in the calendar: one competition")
        week.toggle(.game, on: dates[3], calendar: calendar)
        XCTAssertFalse(week.hasGame(on: dates[3], calendar: calendar))
        XCTAssertEqual(week.linked?.skipped, [key(3)])
        week.link(team())
        XCTAssertEqual(week.linked?.skipped, [key(3)], "read again: still out")
        week.toggle(.game, on: dates[3], calendar: calendar)
        XCTAssertTrue(week.hasGame(on: dates[3], calendar: calendar))
        XCTAssertTrue(week.games.isEmpty)
        week.toggle(.game, on: dates[4], calendar: calendar)
        XCTAssertEqual(LivingSave(week, now: now, calendar: calendar).games, [key(4)])
    }

    func testWithoutTheCalendarOnlyTheAthletesOwnWordsStay() {
        var week = LivingWeek()
        week.toggle(.practice, on: dates[2], calendar: calendar)
        week.link(team())
        XCTAssertNil(week.practice(on: dates[2], calendar: calendar), "the calendar has no practice on it")
        week.toggle(.practice, on: dates[1], calendar: calendar)
        week.toggle(.practice, on: dates[4], calendar: calendar)
        week.unlink(calendar: calendar)
        XCTAssertNil(week.linked)
        XCTAssertEqual(week.weekly, [6])
        XCTAssertEqual(week.days, [key(4): .once])
        XCTAssertTrue(week.allGames.isEmpty)
    }

    func testASentenceBesideACalendar() {
        var week = LivingWeek()
        week.link(team())
        var said = LivingReading()
        said.practice = [key(0)]
        said.off = [key(5)]
        said.games = [key(3)]
        week = said.added(to: week, everyWeek: false, calendar: calendar)
        XCTAssertEqual(week.days, [key(0): .once, key(5): .off])
        XCTAssertTrue(week.games.isEmpty, "that race is in the calendar already")
        week = said.added(to: week, everyWeek: true, calendar: calendar)
        XCTAssertEqual(week.weekly, [4])
        XCTAssertEqual(week.practice(on: dates[0], calendar: calendar), .once, "said by the athlete, so it counts this week too")
    }

    func testAKeptTryTakesNothingOverFromTheCalendar() {
        var week = LivingWeek()
        week.link(team())
        week.learn(practice: { $0 == self.key(1) ? false : nil }, competitions: [key(4)], now: now, calendar: calendar)
        XCTAssertEqual(week.days, [key(1): .off])
        XCTAssertEqual(week.games, [key(4)], "added while trying")
        XCTAssertFalse(week.hasGame(on: dates[3], calendar: calendar), "taken out while trying")
        week.learn(practice: { _ in nil }, competitions: [key(3), key(4)], now: now, calendar: calendar)
        XCTAssertTrue(week.days.isEmpty)
        XCTAssertTrue(week.hasGame(on: dates[3], calendar: calendar))
    }

    func testTheCalendarSurvivesClosingTheAppAndDaysThatAreOver() throws {
        var week = LivingWeek()
        week.link(team())
        week.toggle(.game, on: dates[3], calendar: calendar)
        week = try JSONDecoder().decode(LivingWeek.self, from: JSONEncoder().encode(week))
        XCTAssertEqual(week.linked?.name, "Ski team")
        week.forgetPast(now: dates[4], calendar: calendar)
        XCTAssertEqual(week.linked?.practice.keys.sorted(), [key(4), key(5), key(6)])
        XCTAssertEqual(week.linked?.skipped, [])
        XCTAssertEqual(week.linked?.games.count, 1)
    }

    func testMaybeTakesNoPracticeOutOfTheCalendar() {
        var week = LivingWeek()
        week.setPractice(.unsure, on: dates[2], calendar: calendar)
        week.link(team())
        XCTAssertTrue(week.days.isEmpty, "the calendar answered it")
        week.setPractice(.unsure, on: dates[1], calendar: calendar)
        XCTAssertEqual(week.practice(on: dates[1], calendar: calendar), .once)
        week.setPractice(.unsure, on: dates[2], calendar: calendar)
        week.link(team())
        XCTAssertEqual(week.practice(on: dates[2], calendar: calendar), .unsure, "asked beside the calendar: still open after reading it again")
    }

    /// The calendar and the athlete said the same: one of the two is shown, and neither is lost when the calendar goes.
    func testTakingTheCalendarOutGivesBackWhatWasSaidBefore() throws {
        var week = LivingWeek()
        week.setPractice(.once, on: dates[1], calendar: calendar)
        week.setPractice(.unsure, on: dates[2], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        let own = week
        week.link(team(), calendar: calendar)
        XCTAssertTrue(week.days.isEmpty)
        XCTAssertTrue(LivingSave(week, now: now, calendar: calendar).games.isEmpty)
        week.link(team(), calendar: calendar)
        week = try JSONDecoder().decode(LivingWeek.self, from: JSONEncoder().encode(week))
        week.unlink(calendar: calendar)
        XCTAssertEqual(week, own, "also after reading it again and closing the app")

        week.link(team(), calendar: calendar)
        week.link(team("Club", id: "b", practice: [4], games: []), calendar: calendar)
        XCTAssertEqual(week.games, [key(3)], "the other calendar doesn't have it: the athlete's own is back")
        XCTAssertEqual(week.linked?.name, "Club")
        week.unlink(calendar: calendar)
        XCTAssertEqual(week, own)
    }

    func testWhatWasTakenBackBesideTheCalendarStaysBack() {
        var week = LivingWeek()
        week.setPractice(.once, on: dates[1], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        week.link(team(), calendar: calendar)
        week.toggle(.practice, on: dates[1], calendar: calendar)
        week.toggle(.game, on: dates[3], calendar: calendar)
        week.unlink(calendar: calendar)
        XCTAssertTrue(week.days.isEmpty)
        XCTAssertTrue(week.games.isEmpty)
    }

    func testACompetitionCancelledInTheCalendarIsNotBroughtBackByIt() {
        var week = LivingWeek()
        week.setPractice(.once, on: dates[1], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        week.link(team(), calendar: calendar)
        week.link(team(practice: [5], games: []), calendar: calendar)
        XCTAssertNil(week.practice(on: dates[1], calendar: calendar))
        XCTAssertFalse(week.hasGame(on: dates[3], calendar: calendar))
        week.link(team(practice: [], games: []), calendar: calendar)
        XCTAssertEqual(week.practice(on: dates[1], calendar: calendar), .once, "it says nothing about this week any more")
    }

    func testNoFixedDaysIsAnAnswerAgainWithoutTheCalendar() {
        for answer in [true, false] {
            var week = LivingWeek()
            if answer { week.answerNoFixedDays() } else { week.answerNotSure() }
            week.link(team(), calendar: calendar)
            week.unlink(calendar: calendar)
            XCTAssertEqual(week.noFixedDays, answer)
            XCTAssertEqual(week.notSure, !answer)
            XCTAssertTrue(week.practiceAnswered)
        }
        var week = LivingWeek()
        week.link(team(), calendar: calendar)
        week.unlink(calendar: calendar)
        XCTAssertFalse(week.practiceAnswered, "nothing was said: asked again")
    }

    /// The app stayed open over night: the day that is new at the end of the week is the calendar's too.
    func testTheNewDayAfterMidnightIsReadFromTheCalendar() {
        var week = LivingWeek()
        week.link(team(), calendar: calendar)
        let tomorrow = dates[1], last = calendar.date(byAdding: .day, value: 7, to: dates[0])!
        week.forgetPast(now: tomorrow, calendar: calendar)
        XCTAssertFalse(week.isCovered(last, calendar: calendar))
        week.link(LivingCalendar(feedID: "a", name: "Ski team", games: [], now: tomorrow, calendar: calendar) { $0 == last }, calendar: calendar)
        XCTAssertEqual(week.practice(on: last, calendar: calendar), .once)
        XCTAssertEqual(LivingDay.week(week, now: tomorrow, calendar: calendar).last?.practice, .yes)
    }

    func testANoToACalendarsPracticeSaysNothingWithoutIt() {
        for rest in [[], [6]] as [Set<Int>] {
            var week = LivingWeek()
            week.link(team(), calendar: calendar)
            week.toggle(.practice, on: dates[1], calendar: calendar)
            XCTAssertEqual(week.days, [key(1): .off])
            week.link(team(practice: rest), calendar: calendar)
            week.unlink(calendar: calendar)
            XCTAssertFalse(week.practiceAnswered, "\(rest): nobody said there are no practice days")
        }
    }

    func testOffAndOnAgainForgetsNothingTheAthleteSaid() {
        var week = LivingWeek()
        week.setPractice(.once, on: dates[1], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        let own = week
        week.link(team(), calendar: calendar)
        for _ in 0..<2 {
            week.toggle(.practice, on: dates[1], calendar: calendar)
            week.toggle(.game, on: dates[3], calendar: calendar)
        }
        week.unlink(calendar: calendar)
        XCTAssertEqual(week, own)
    }

    func testWhatWasTakenOutAfterTheCalendarCancelledItStaysOut() {
        var week = LivingWeek()
        week.setPractice(.once, on: dates[1], calendar: calendar)
        week.setGame(true, on: dates[3], calendar: calendar)
        week.link(team(), calendar: calendar)
        var skippedFirst = week
        week.link(team(practice: [5], games: []), calendar: calendar)
        for _ in 0..<2 {
            week.toggle(.practice, on: dates[1], calendar: calendar)
            week.toggle(.game, on: dates[3], calendar: calendar)
        }
        week.unlink(calendar: calendar)
        XCTAssertTrue(week.days.isEmpty)
        XCTAssertTrue(week.games.isEmpty)
        skippedFirst.toggle(.game, on: dates[3], calendar: calendar)
        skippedFirst.link(team(games: []), calendar: calendar)
        skippedFirst.unlink(calendar: calendar)
        XCTAssertTrue(skippedFirst.games.isEmpty)
    }
}
