import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Project Zero stage 1B: one test per confirmed defect, in the words of what an athlete would notice.
/// (The findings: docs/project-zero/finding-register.md.) Foundation only: runs in the engine harness and on iOS.
final class CorrectnessTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()

    private func calendar(_ zone: String = "Europe/Berlin") -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        c.firstWeekday = 2
        return c
    }
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ c: Calendar) -> Date {
        c.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    // MARK: A1 · Season dates

    /// Every sport, every month, three time zones, a leap year: an athlete whose usual season is running is in season,
    /// everyone else gets the next one, never one that is over.
    func testEverySportGetsTheSeasonThatIsRunningOrComesNext() {
        XCTAssertEqual(allSports.count, 60)
        for zone in ["Europe/Berlin", "America/Los_Angeles", "Pacific/Auckland"] {
            let c = calendar(zone)
            for year in [2027, 2028] {
                for month in 1...12 {
                    for day in [1, 15, 28] {
                        let now = date(year, month, day, 23, c)
                        for sport in allSports {
                            let first = sport.monthRange[0], last = sport.monthRange.count > 1 ? sport.monthRange[1] : first
                            let running = first <= last ? (first...last).contains(month) : month >= first || month <= last
                            let season = SeasonDefaults.dates(for: sport, calendar: c, now: now)
                            let label = "\(sport.name), \(year)-\(month)-\(day), \(zone)"
                            XCTAssertLessThan(season.start, season.end, label)
                            // F048: a season that ended up to 4 weeks ago is still offered (post-season), never an older one.
                            XCTAssertGreaterThanOrEqual(season.end, c.date(byAdding: .day, value: -28, to: c.startOfDay(for: now))!, "\(label): the season offered is long over")
                            let phase = PhaseCalculator.phase(today: now, seasonStart: season.start, seasonEnd: season.end, calendar: c, preSeasonStart: nil)
                            if running { XCTAssertEqual(phase, .inSeason, "\(label): \(phase)") } else { XCTAssertNotEqual(phase, .inSeason, "\(label): \(phase)") }
                            XCTAssertLessThanOrEqual(c.dateComponents([.day], from: now, to: season.start).day!, 366, label)
                        }
                    }
                }
            }
        }
    }

    func testAWinterSportOnTheSeasonsFirstAndLastDay() {
        let c = calendar()
        // November to February over a leap year's 29 February.
        let last = SeasonDefaults.dates(startMonth: 11, endMonth: 2, calendar: c, now: date(2028, 2, 29, 23, c))
        XCTAssertEqual(last.start, date(2027, 11, 1, 0, c))
        XCTAssertEqual(last.end, date(2028, 2, 29, 0, c))
        XCTAssertEqual(SeasonDefaults.dates(startMonth: 11, endMonth: 2, calendar: c, now: date(2028, 3, 1, 0, c)).start, date(2027, 11, 1, 0, c), "the day after: still the one that just ended (F048)")
        XCTAssertEqual(SeasonDefaults.dates(startMonth: 11, endMonth: 2, calendar: c, now: date(2028, 4, 5, 0, c)).start, date(2028, 11, 1, 0, c), "more than 4 weeks after: the next one")
        XCTAssertEqual(SeasonDefaults.dates(startMonth: 1, endMonth: 12, calendar: c, now: date(2027, 6, 1, 0, c)).start, date(2027, 1, 1, 0, c))
    }

    // MARK: A2 · Equipment

    /// General exercises never need a machine their tags don't name.
    func testExercisesThatNeedAMachineSaySo() {
        XCTAssertFalse(Self.catalogue.itemsBySlug.isEmpty)
        for item in Self.catalogue.itemsBySlug.values where item.itemSportSlug == nil {
            let text = (item.name + " " + item.setup.joined(separator: " ")).lowercased()
            for word in ["stationary", "rowing machine", "treadmill", "elliptical", "heavy rope", "cable machine"] where text.contains(word) {
                XCTAssertFalse(PlanGenerator.hasEquipment(item, available: []), "\(item.slug) needs a \(word) but claims no equipment")
            }
        }
    }

    /// No kit, any conditioning, any age: what comes out can be done with nothing.
    func testConditioningWithoutEquipmentNeverPrescribesAMachine() {
        let usable: (String) -> Bool = { slug in Self.catalogue.item(slug).map { PlanGenerator.isEligibleForEquipment($0, available: []) } ?? false }
        for type in ConditioningType.allCases {
            for low in [false, true] {
                for (age, experience) in [(13, TrainingExperience.beginner), (17, .experienced)] {
                    guard let rx = ConditioningEngine.prescribe(type, minutes: 22, lowImpact: low, age: age, experience: experience, afterLifting: false, usable: usable) else { continue }
                    XCTAssertTrue(PlanGenerator.hasEquipment(Self.catalogue.item(rx.itemSlug)!, available: []), "\(type): \(rx.itemSlug)")
                }
            }
        }
    }

    /// An easy recovery ride never turns into a run when there is no bike: landing on every step isn't recovery.
    func testARecoveryDayWithoutABikeIsNeverARun() {
        for low in [false, true] {
            for minutes in [15, 20, 40] {
                let rx = ConditioningEngine.prescribe(.recovery, minutes: minutes, lowImpact: low, age: 16, experience: .intermediate,
                                                      afterLifting: false, usable: { $0 == "continuous-easy-run" })
                XCTAssertNil(rx, "recovery became \(rx?.itemSlug ?? "")")
            }
        }
    }

    // MARK: A3 · Experience

    func testNotSureIsKeptApartFromAnAnswerAndStartsCarefully() {
        let key = TrainingExperience.saved
        defer { TrainingExperience.saved = key }
        TrainingExperience.saved = nil
        XCTAssertTrue(TrainingExperience.wasNeverAsked)
        XCTAssertEqual(TrainingExperience.current, .intermediate, "an athlete from before keeps the plan they train on, until asked")
        TrainingExperience.answerUnsure()
        XCTAssertNil(TrainingExperience.saved, "nothing is claimed")
        XCTAssertTrue(TrainingExperience.isUnsure)
        XCTAssertEqual(TrainingExperience.current, .beginner)
        TrainingExperience.saved = .experienced
        XCTAssertFalse(TrainingExperience.isUnsure)
        XCTAssertEqual(TrainingExperience.current, .experienced)
    }

    // MARK: A6 · After a break

    private let squat = Dose(kind: "reps", sets: 3, reps: 8)
    private func session(_ day: Date, _ kg: Double) -> ProgressionSession {
        ProgressionSession(start: day, sets: Array(repeating: LoggedSet(reps: 8, weightKg: kg), count: 3), rpe: 7, deload: false)
    }

    func testAfterThreeWeeksAwayNoLiftStartsHeavierThanItEnded() {
        let c = calendar(), last = date(2027, 3, 1, 17, c), today = date(2027, 3, 23, 17, c)
        let history = [session(date(2027, 2, 26, 17, c), 60), session(last, 60)]
        let reference = ProgressionReference.from(history)!
        func next(_ day: Date, strengthDays: [Date]) -> ProgressionTarget? {
            ProgressionEngine.next(last: reference.last, dose: squat, sessionRPE: 7, isYouth: true, stepKg: 2.5, previous: reference.previous, previousRPE: 7,
                                   comeback: reference.isAfterBreak(strengthDays: strengthDays, today: day, calendar: c))
        }
        XCTAssertEqual(next(today, strengthDays: [last])?.weightKg, 60)
        // The easing-in sessions trained other lifts: this one still comes back at its last weight.
        XCTAssertEqual(next(date(2027, 3, 27, 17, c), strengthDays: [last, today, date(2027, 3, 25, 17, c)])?.weightKg, 60)
        // Trained all along: the earned step up.
        XCTAssertEqual(next(date(2027, 3, 8, 17, c), strengthDays: [last, date(2027, 3, 4, 17, c)])?.weightKg, 62.5)
    }

    // MARK: A7 · Effort

    func testAnOldPresetSixIsNoAnswerButARealOneIs() {
        let suite = UserDefaults(suiteName: "CorrectnessTests.effort")!
        suite.removePersistentDomain(forName: "CorrectnessTests.effort")
        let before = Date(timeIntervalSince1970: 1_000), since = Date(timeIntervalSince1970: 2_000), after = Date(timeIntervalSince1970: 3_000)
        XCTAssertNil(EffortProvenance.ownAnswer(6, sessionStart: after, suite))
        EffortProvenance.markOpenQuestion(since, suite)
        EffortProvenance.markOpenQuestion(after, suite)
        XCTAssertNil(EffortProvenance.ownAnswer(6, sessionStart: before, suite))
        XCTAssertEqual(EffortProvenance.ownAnswer(6, sessionStart: after, suite), 6)
        XCTAssertEqual(EffortProvenance.ownAnswer(8, sessionStart: before, suite), 8, "a number they changed is theirs")
        XCTAssertNil(EffortProvenance.ownAnswer(nil, sessionStart: after, suite))
    }

    // MARK: C8 · A workout carried on later

    func testAWorkoutCarriedOnKeepsItsExercisesAndItsRealLength() throws {
        let start = Date(timeIntervalSince1970: 10_000)
        var swapped = GeneratedPlannedItem(itemSlug: "push-up", order: 0, dose: squat, restSec: 60, rationale: "", quality: "")
        swapped.origin = .athleteSwap
        let rest = GeneratedPlannedItem(itemSlug: "goblet-squat", order: 1, dose: squat, restSec: 90, rationale: "", quality: "")
        let open = OpenWorkout(sessionID: "a", title: "Full body", items: [swapped, rest], skipped: [1], lastActive: start.addingTimeInterval(20 * 60))
        let suite = UserDefaults(suiteName: "CorrectnessTests.open")!
        suite.removePersistentDomain(forName: "CorrectnessTests.open")
        OpenWorkoutStore.save(open, suite)
        XCTAssertNil(OpenWorkoutStore.load(sessionID: "another", suite))
        let back = try XCTUnwrap(OpenWorkoutStore.load(sessionID: "a", suite))
        XCTAssertEqual(back, open)
        XCTAssertEqual(back.planned(on: start)?.items, [swapped, rest])
        // Twenty minutes, four hours away, ten more: thirty minutes of training.
        let resumed = back.resumed(at: start.addingTimeInterval(20 * 60 + 4 * 3600))
        XCTAssertEqual(OpenWorkout.activeSeconds(start: start, now: resumed.lastActive.addingTimeInterval(600), away: resumed.awaySeconds), 1800)
    }

    func testAWorkoutEndsAtFinishNotWhenTheQuestionIsAnswered() throws {
        let start = Date(timeIntervalSince1970: 10_000)
        var open = OpenWorkout(sessionID: "a", lastActive: start.addingTimeInterval(41 * 60), awaySeconds: 60)
        XCTAssertEqual(open.length(start: start, away: open.awaySeconds), 2400, "left open: until it was last on screen")
        open.finishedAt = start.addingTimeInterval(46 * 60)
        XCTAssertEqual(open.length(start: start, away: open.awaySeconds), 2700)
        XCTAssertEqual(try JSONDecoder().decode(OpenWorkout.self, from: JSONEncoder().encode(open)), open)
        // Kept by a version that didn't know Finish: still read, still open.
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(open)) as? [String: Any])
        old["finishedAt"] = nil
        XCTAssertNil(try JSONDecoder().decode(OpenWorkout.self, from: JSONSerialization.data(withJSONObject: old)).finishedAt)
    }

    /// Every set done and the phone put away: only the tap on Finish is missing, so there is nothing to carry on with.
    func testAWorkoutWithEverySetDoneIsOverWithoutFinish() {
        func item(_ slug: String, _ order: Int, sets: Int) -> GeneratedPlannedItem {
            GeneratedPlannedItem(itemSlug: slug, order: order, dose: Dose(kind: "reps", sets: sets, reps: 8), restSec: 60, rationale: "", quality: "")
        }
        // Push-ups come twice: three sets and one.
        let items = [item("push-up", 0, sets: 3), item("goblet-squat", 1, sets: 2), item("push-up", 2, sets: 1)]
        var open = OpenWorkout(sessionID: "a", items: items, lastActive: .now)
        XCTAssertFalse(open.isOver(logged: [:]))
        XCTAssertFalse(open.isOver(logged: ["push-up": 3, "goblet-squat": 2]), "the last push-ups are still to do")
        XCTAssertEqual(open.donePositions(logged: ["push-up": 3, "goblet-squat": 1]), [0])
        XCTAssertTrue(open.isOver(logged: ["push-up": 4, "goblet-squat": 2]))
        XCTAssertTrue(open.isOver(logged: ["push-up": 5, "goblet-squat": 2]), "one more than planned")
        // Skipped isn't gone: they may come back for it.
        open.skipped = [1]
        XCTAssertFalse(open.isOver(logged: ["push-up": 4]))
        // An own workout without a list ends only by hand.
        open = OpenWorkout(sessionID: "a", lastActive: .now)
        XCTAssertFalse(open.isOver(logged: ["push-up": 4]))
        open.finishedAt = .now
        XCTAssertTrue(open.isOver(logged: [:]))
    }

    // MARK: B · What the app says

    func testTheCheckInIsOnlyCalledGoodWhenItWas() {
        func reason(energy: Int, sleep: Int, soreness: Int, stress: Int) -> String? {
            ReadinessRule.readiness(answers: MorningAnswers(sleepQuality: sleep, sleepHours: 8, energy: energy, soreness: soreness, stress: stress),
                                    personalBand: nil, pain: nil, yesterday: nil)?.reason
        }
        XCTAssertEqual(reason(energy: 4, sleep: 4, soreness: 1, stress: 2), "You're feeling good — train as planned.")
        XCTAssertEqual(reason(energy: 4, sleep: 4, soreness: 3, stress: 4), "Nothing in your check-in changes today's plan.")
    }

    func testAPerformanceThatFellIsSaidAndIsNoImprovement() {
        var input = ChangesInput(now: Date(timeIntervalSince1970: 1_790_000_000))
        func record(_ name: String, _ values: [Double], higher: Bool) -> PerformanceRecord {
            PerformanceRecord(id: name, name: name, unit: "kg", higherIsBetter: higher,
                              history: values.enumerated().map { TwinPoint(date: input.now.addingTimeInterval(Double($0.offset - values.count) * 14 * 86_400), value: $0.element) },
                              source: .custom(name))
        }
        input.performances = [record("Bench", [60, 70, 55], higher: true), record("Sprint", [3.4, 3.2], higher: false)]
        let changes = TwinChanges.build(input)
        XCTAssertEqual(changes.first { $0.name == "Bench" }?.change, "−5 kg", "the best in between doesn't hide it")
        XCTAssertEqual(changes.first { $0.name == "Bench" }?.better, false)
        XCTAssertEqual(changes.first { $0.name == "Sprint" }?.better, true)
    }

    func testTemperatureNeverCountsAlone() {
        var morning = HeartMorning(lastTwo: [], raised: false, variabilityLow: false)
        morning.temperatureRaised = true
        XCTAssertFalse(morning.temperatureCounts)
        XCTAssertEqual(morning.signs, 0)
        morning.breathingRaised = true
        XCTAssertTrue(morning.temperatureCounts)
        XCTAssertEqual(morning.signs, 2)
    }
}

/// A5: never the opposite of what the athlete said, and the head before everything.
final class TellMeaningTests: XCTestCase {
    private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; c.firstWeekday = 2; return c }
    /// Wednesday 16 December 2026, 14:00.
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 14))! }
    private func day(_ d: Int, _ hour: Int = 0) -> Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))! }
    private func parse(_ text: String) -> TellParser.Result { TellParser.parse(text, now: now, calendar: calendar, locale: Locale(identifier: "en_US")) }
    private func changes(_ text: String, games: [Date]) -> [TellParser.Proposal] {
        let r = parse(text)
        return r.moves.flatMap { TellParser.moved($0, known: games, now: now, calendar: calendar) } + r.proposals
    }

    func testMissingPracticeIsNeverPractice() {
        for text in ["I can't make practice today", "I won't be at practice today", "practice is cancelled today", "Ich kann heute nicht zum Training", "no puedo ir al entrenamiento hoy"] {
            let on = parse(text).proposals.contains { if case .practice(_, _, true) = $0 { true } else { false } }
            XCTAssertFalse(on, text)
        }
        XCTAssertEqual(parse("I can't make practice today").proposals, [.practice(from: day(16), days: 1, happening: false)])
        XCTAssertEqual(parse("practice today is not cancelled").proposals, [.practice(from: day(16), days: 1, happening: true)])
    }

    func testAGameThatIsNotPlayedIsNeverAdded() {
        for text in ["no game on Saturday", "we're not going to the tournament on Saturday", "I won't make the game Saturday", "Am Samstag ist kein Spiel"] {
            XCTAssertEqual(parse(text).proposals, [.competitionOff(date: day(19))], text)
        }
    }

    func testAMovedGameLeavesItsOldDay() {
        XCTAssertEqual(changes("the game got moved to Sunday", games: [day(19, 15)]),
                       [.competitionOff(date: day(19)), .competition(date: day(20), kind: .game, note: nil, hasTime: false)])
        XCTAssertEqual(changes("the game on Saturday is moved to Sunday", games: [day(19, 15), day(26, 15)]).first, .competitionOff(date: day(19)))
        XCTAssertEqual(changes("the game today got moved to 8pm", games: [day(16, 18)]), [.competition(date: day(16, 20), kind: .game, note: nil, hasTime: true)])
    }

    func testATimeNeedsNoAt() {
        XCTAssertEqual(parse("match Saturday 4pm").proposals, [.competition(date: day(19, 16), kind: .game, note: nil, hasTime: true)])
    }

    func testTheThreePartSentence() {
        let all = changes("My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today.", games: [day(19, 10)])
        XCTAssertEqual(all, [.competitionOff(date: day(19)), .competition(date: day(20), kind: .meet, note: nil, hasTime: false),
                             .practice(from: day(17), days: 1, happening: false), .time(day: day(16), minutes: 25)])
    }

    func testAHeadInjuryAlwaysPausesAndEmergenciesAlwaysSpeak() {
        for text in ["I have a concussion", "got elbowed in the head", "I hit my head at practice", "Hab eine Gehirnerschütterung"] {
            XCTAssertTrue(parse(text).proposals.contains(.headKnock), text)
            XCTAssertEqual(parse(text).safety, TellParser.headLine, text)
        }
        for text in ["I passed out at practice", "chest pain when I run", "I can't breathe properly", "bin beim Training umgekippt"] {
            XCTAssertEqual(parse(text).safety, TellSafety.emergency, text)
        }
    }

    func testPainThatIsGoneOrAskedAboutIsNoNewPain() {
        for text in ["knee pain is gone", "my knee doesn't hurt anymore", "what does knee pain mean?", "I didn't say I have knee pain. I was asking what knee pain means.", "Mein Knie tut nicht mehr weh"] {
            XCTAssertFalse(parse(text).proposals.contains { if case .pain = $0 { true } else { false } }, text)
        }
        XCTAssertTrue(parse("my knee hurts").proposals.contains { if case .pain = $0 { true } else { false } })
    }

    func testOtherPeopleAndMaybesChangeNothingAndAreShown() {
        for text in ["my sister is sick", "maybe we have practice on Friday", "mein Bruder ist krank"] {
            let r = parse(text)
            XCTAssertEqual(r.proposals, [], text)
            XCTAssertFalse(r.unread.isEmpty, "\(text): shown as not used")
        }
    }

    func testNextTuesdayOnAWednesdayIsTheComingOne() {
        XCTAssertEqual(parse("game next Tuesday").proposals, [.competition(date: day(22), kind: .game, note: nil, hasTime: false)])
        XCTAssertEqual(parse("game next Friday").proposals, [.competition(date: day(25), kind: .game, note: nil, hasTime: false)])
    }
}
