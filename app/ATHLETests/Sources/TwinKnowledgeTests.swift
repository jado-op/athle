import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// "What I know about you": nothing before its minimum, only the athlete's
/// own usual, patterns that repeat, and pain that comes back sent to someone.
final class TwinKnowledgeTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let now = Date(timeIntervalSince1970: 1_800_014_400) // 2027-01-15 12:00 UTC

    private func day(_ offset: Int, hour: Int = 8) -> Date {
        calendar.date(byAdding: .hour, value: offset * 24 + hour - 12, to: now)!
    }

    private func build(_ input: KnowledgeInput) -> TwinKnowledge { TwinKnowledgeEngine.build(input, calendar: calendar) }

    func testWithNoDataEverythingIsStillLearning() {
        let knowledge = build(KnowledgeInput(base: TwinInput(now: now)))
        XCTAssertTrue(knowledge.lines.isEmpty)
        let games = knowledge.learning.first { $0.id == "games.best" }
        XCTAssertEqual(games?.progress, "0 of 10 rated games so far")
        XCTAssertNil(knowledge.legRecoveryDays)
    }

    func testUsualSleepIsTheAthletesOwnMedian() {
        let mornings = (1...15).map { TwinInput.Morning(date: day(-$0), sleepHours: $0 == 1 ? 4 : 7.67, energy: 3, soreness: 2) }
        let knowledge = build(KnowledgeInput(base: TwinInput(mornings: mornings, now: now)))
        XCTAssertEqual(knowledge.lines.first { $0.id == "habits.sleep" }?.text, "You usually sleep about 7 h 40 min.")
        // B123: one minimum for the line, the band on the page and the plan. Never known and still learning at once.
        let few = build(KnowledgeInput(base: TwinInput(mornings: Array(mornings.prefix(13)), now: now)))
        XCTAssertNil(few.lines.first { $0.id == "habits.sleep" })
        let item = few.learning.first { $0.id == "habits.sleep" }
        XCTAssertEqual(item?.progress, "13 of 14 nights so far")
        XCTAssertEqual(item?.nearly, "One more night and ATHLE knows your usual sleep.")
    }

    /// F316: the "nearly there" is only said once something is counted, and never for a pattern being checked.
    func testNearlyThereIsTrueOrSilent() {
        var item = LearningItem(id: "habits.sleep", area: .habits, question: "", have: 12, need: 14, unit: "nights")
        XCTAssertEqual(item.nearly, "2 more nights and ATHLE knows your usual sleep.")
        item.have = 0
        XCTAssertNil(item.nearly)
        item.have = 14
        XCTAssertNil(item.nearly)
        XCTAssertNil(LearningItem(id: "games.best", area: .games, question: "", have: 11, need: 14, unit: "rated games", checking: true).nearly)
    }

    /// Rated games: every third one is best, after 8 h+ nights; the others after ~7 h.
    private func gamesInput(bestAfterLongSleep: Bool, count: Int = 12) -> KnowledgeInput {
        var mornings: [TwinInput.Morning] = []
        var rated: [KnowledgeInput.RatedGame] = []
        for index in 0..<count {
            let gameDay = -(count - index) * 5
            let best = index % 3 == 0
            let sleep = (best == bestAfterLongSleep) ? 8.3 : 7.0
            mornings.append(TwinInput.Morning(date: day(gameDay - 1), sleepHours: sleep, energy: 3, soreness: 2))
            mornings.append(TwinInput.Morning(date: day(gameDay), sleepHours: sleep, energy: 3, soreness: 2))
            rated.append(KnowledgeInput.RatedGame(date: day(gameDay, hour: 15), rating: best ? 5 : 3))
        }
        return KnowledgeInput(base: TwinInput(mornings: mornings, now: now), ratedGames: rated)
    }

    func testBestGamesPatternNeedsToHoldTwice() {
        // 12 games: seen, but it must still hold after 3 more (T6) — no direction yet.
        let early = build(gamesInput(bestAfterLongSleep: true))
        XCTAssertFalse(early.lines.contains { $0.area == .games })
        XCTAssertEqual(early.learning.first { $0.id == "games.best" }?.progress, "Checking it against your next rated games", "every further game is again the next (B124)")

        let knowledge = build(gamesInput(bestAfterLongSleep: true, count: 15))
        let line = knowledge.lines.first { $0.id == "games.best.sleep" }
        XCTAssertNotNil(line)
        XCTAssertTrue(line?.text.hasPrefix("Your best games came after two nights of") ?? false, line?.text ?? "")
        XCTAssertTrue(line?.basis.contains("5 best of 15 rated games") ?? false, line?.basis ?? "")
        XCTAssertTrue(line?.basis.contains("doesn't decide") ?? false)
        XCTAssertFalse(line?.text.contains("because") ?? true, "goes with, never causes (T7)")
    }

    func testTooFewGamesSaysNothingAboutThem() {
        let knowledge = build(gamesInput(bestAfterLongSleep: true, count: 9))
        XCTAssertFalse(knowledge.lines.contains { $0.area == .games })
        XCTAssertEqual(knowledge.learning.first { $0.id == "games.best" }?.progress, "9 of 10 rated games so far")
    }

    func testLessSleepBeforeGoodGamesIsNeverSaid() {
        let knowledge = build(gamesInput(bestAfterLongSleep: false, count: 15))
        XCTAssertFalse(knowledge.lines.contains { $0.id == "games.best.sleep" })
    }

    func testPainThatComesBackGoesToSomeone() {
        let pains = [
            KnowledgeInput.Pain(date: day(-30), areas: ["knee"]),
            KnowledgeInput.Pain(date: day(-29), areas: ["knee"]),   // same occasion
            KnowledgeInput.Pain(date: day(-6), areas: ["knee", "back"]),
            KnowledgeInput.Pain(date: day(-80), areas: ["back"])    // older than 8 weeks
        ]
        let knowledge = build(KnowledgeInput(base: TwinInput(now: now), pains: pains))
        let knee = knowledge.lines.first { $0.id == "body.pain.knee" }
        XCTAssertEqual(knee?.safety, true)
        let first = TwinKnowledgeEngine.short(day(-30), calendar), second = TwinKnowledgeEngine.short(day(-6), calendar)
        XCTAssertEqual(knee?.text, "Your knee hurt again: \(first) and \(second). Pain that comes back is worth showing to a physio or doctor.")
        XCTAssertNil(knowledge.lines.first { $0.id == "body.pain.back" }, "once in 8 weeks isn't 'again'")
        XCTAssertFalse(knowledge.lines.contains { $0.text.lowercased().contains("injury") || $0.text.contains("%") })
    }

    func testSlowLegRecoveryLengthensRestOnly() {
        // Usual soreness 2; after each hard leg day soreness stays 4 until day 4.
        var mornings: [TwinInput.Morning] = []
        var efforts: [KnowledgeInput.RegionEffort] = []
        for block in 0..<5 {
            let start = -60 + block * 10
            efforts.append(KnowledgeInput.RegionEffort(date: day(start, hour: 18), region: "legs", effort: 8))
            for offset in 1...9 {
                mornings.append(TwinInput.Morning(date: day(start + offset), sleepHours: 8, energy: 3, soreness: offset < 4 ? 4 : 2))
            }
        }
        let knowledge = build(KnowledgeInput(base: TwinInput(mornings: mornings, now: now), efforts: efforts))
        XCTAssertEqual(knowledge.legRecoveryDays, 4)
        XCTAssertTrue(knowledge.lines.first { $0.id == "body.legs" }?.text == "Your legs need 4 days after a hard leg day.")
        XCTAssertTrue(knowledge.lines.first { $0.id == "body.legs" }?.basis.contains("Your plan gives them that, not the usual 3 days.") ?? false)

        // Faster than the plan: said, but the plan's rest never shrinks (T10).
        let fast = mornings.map { TwinInput.Morning(date: $0.date, sleepHours: 8, energy: 3, soreness: 2) }
        let quick = build(KnowledgeInput(base: TwinInput(mornings: fast, now: now), efforts: efforts))
        XCTAssertNil(quick.legRecoveryDays)
        XCTAssertTrue(quick.lines.first { $0.id == "body.legs" }?.basis.contains("still keeps 3 days") ?? false)
    }

    func testShortNightsAndPractice() {
        var mornings: [TwinInput.Morning] = []
        var practices: [TwinInput.Practice] = []
        for index in 0..<24 {
            let offset = -48 + index * 2
            let short = index % 4 == 0
            mornings.append(TwinInput.Morning(date: day(offset), sleepHours: short ? 6 : 8, energy: 3, soreness: 2))
            practices.append(TwinInput.Practice(date: day(offset, hour: 17), went: short ? 2 : 4, hard: 3, minutes: 90))
        }
        let knowledge = build(KnowledgeInput(base: TwinInput(mornings: mornings, practices: practices, now: now)))
        let line = knowledge.lines.first { $0.id == "training.sleep" }
        XCTAssertEqual(line?.text, "After short nights you rate your practice lower.")
        XCTAssertTrue(line?.basis.hasPrefix("About one step of five lower, 6 of 6 times.") ?? false, line?.basis ?? "")

        // Exam, travel and sick days are left out: fewer than 5 short nights remain.
        let excluded = Set(mornings.enumerated().filter { $0.offset % 4 == 0 }.prefix(3).map { $0.element.date })
        let fewer = build(KnowledgeInput(base: TwinInput(mornings: mornings, practices: practices, now: now), excludedDays: excluded))
        XCTAssertNil(fewer.lines.first { $0.id == "training.sleep" })
    }

    func testLegDaysCloseTogetherSayNothingAboutRecovery() {
        // Hard legs every 2 days: each window holds the next session, so no
        // episode counts and rest is never lengthened from it (review finding).
        var mornings: [TwinInput.Morning] = []
        var efforts: [KnowledgeInput.RegionEffort] = []
        for index in 0..<10 {
            efforts.append(KnowledgeInput.RegionEffort(date: day(-40 + index * 2, hour: 18), region: "legs", effort: 8))
        }
        for back in 1...45 { mornings.append(TwinInput.Morning(date: day(-back), sleepHours: 8, energy: 3, soreness: 4)) }
        let knowledge = build(KnowledgeInput(base: TwinInput(mornings: mornings, now: now), efforts: efforts))
        XCTAssertNil(knowledge.legRecoveryDays)
        XCTAssertNil(knowledge.lines.first { $0.id == "body.legs" })
    }

    func testRatingsAllAlikeStayCheckingWithoutDirection() {
        var input = gamesInput(bestAfterLongSleep: true, count: 15)
        input.ratedGames = input.ratedGames.map { KnowledgeInput.RatedGame(date: $0.date, rating: 4) }
        let knowledge = build(input)
        XCTAssertFalse(knowledge.lines.contains { $0.area == .games })
        XCTAssertEqual(knowledge.learning.first { $0.id == "games.best" }?.checking, true)
    }

    func testPainThatNeverStopsIsAlsoSentToSomeone() {
        let pains = stride(from: 30, through: 6, by: -2).map { KnowledgeInput.Pain(date: day(-$0), areas: ["ankle"]) }
        let knowledge = build(KnowledgeInput(base: TwinInput(now: now), pains: pains))
        let line = knowledge.lines.first { $0.id == "body.pain.ankle" }
        XCTAssertEqual(line?.safety, true)
        XCTAssertTrue(line?.text.hasPrefix("Your ankle or foot has hurt on and off since") ?? false, line?.text ?? "")
    }

    /// Rated practices (evening CR-10): the usual length and effort in words,
    /// and a weekday only when it's clearly the hard one. Still learning before 6.
    func testUsualPracticeFromRatedPractices() {
        func practice(_ back: Int, rpe: Int?) -> TwinInput.Practice {
            TwinInput.Practice(date: day(-back, hour: 18), went: 3, hard: 3, minutes: 90, rpe: rpe)
        }
        let few = build(KnowledgeInput(base: TwinInput(practices: [1, 3, 8].map { practice($0, rpe: 5) }, now: now)))
        XCTAssertEqual(few.learning.first { $0.id == "training.practice" }?.have, 3)
        XCTAssertNil(few.lines.first { $0.id == "training.practice" })
        // Same weekday every week is hard (8), two days later easy (4).
        let weeks = [0, 7, 14, 21]
        let practices = weeks.map { practice($0 + 1, rpe: 8) } + weeks.map { practice($0 + 3, rpe: 4) }
        let line = build(KnowledgeInput(base: TwinInput(practices: practices, now: now))).lines.first { $0.id == "training.practice" }
        let hardDay = TwinKnowledgeEngine.weekdayName(day(-1, hour: 18), calendar)
        XCTAssertEqual(line?.text, "Your practices usually feel medium.")
        XCTAssertEqual(line?.basis, "They last about 1 h 30 min, 6 of 10 in effort. \(hardDay) is usually the hardest. The middle of 8 practices you rated in the last 8 weeks.")
        // Unrated practices only: nothing claimed.
        let unrated = build(KnowledgeInput(base: TwinInput(practices: weeks.map { practice($0 + 1, rpe: nil) }, now: now)))
        XCTAssertNil(unrated.lines.first { $0.id == "training.practice" })
        // N077: "how hard" said in the practice log (1-5) is a rating too; the form's own middle is none.
        let logged = weeks.map { TwinInput.Practice(date: day(-$0 - 1, hour: 18), went: 4, hard: 4, minutes: 60, saidHard: 4) }
            + weeks.prefix(2).map { TwinInput.Practice(date: day(-$0 - 3, hour: 18), went: 4, hard: 4, minutes: 60, saidHard: 4) }
        XCTAssertEqual(build(KnowledgeInput(base: TwinInput(practices: logged, now: now))).lines.first { $0.id == "training.practice" }?.text,
                       "Your practices usually feel hard.")
    }

    /// With a watch, the usual sleep is known from Apple Health's nights on day
    /// one — no check-ins needed; a measured night wins over a typed one.
    func testUsualSleepFromHealthNightsOnDayOne() {
        var input = KnowledgeInput(base: TwinInput(now: now))
        XCTAssertNotNil(build(input).learning.first { $0.id == "habits.sleep" })
        input.measuredSleep = Dictionary(uniqueKeysWithValues: (1...14).map { (calendar.startOfDay(for: day(-$0)), 7.5) })
        let line = build(input).lines.first { $0.id == "habits.sleep" }
        XCTAssertEqual(line?.text, "You usually sleep about 7 h 30 min.")
        XCTAssertEqual(line?.basis, "The middle of your last 14 nights.")
    }

    // MARK: Step 3 (owner, 2026-12-02): bedtimes, active days, runs and rides

    private func morningKey(_ back: Int) -> Date { calendar.startOfDay(for: calendar.date(byAdding: .day, value: -back, to: now)!) }

    func testBedtimeIsAPlainTimeNeverAScore() {
        var input = KnowledgeInput(base: TwinInput(now: now))
        for back in 0..<12 { input.bedtimes[morningKey(back)] = -70 + Double(back % 3) * 10 }  // 22:50 … 23:10
        let line = build(input).lines.first { $0.id == "habits.bedtime" }
        XCTAssertEqual(line?.text, "You usually fall asleep around \(SleepSchedule.clock(-60)).")
        XCTAssertTrue(line?.basis.hasPrefix("Most nights within half an hour of that.") ?? false)
        var few = KnowledgeInput(base: TwinInput(now: now))
        for back in 0..<5 { few.bedtimes[morningKey(back)] = -60 }
        XCTAssertEqual(build(few).learning.first { $0.id == "habits.bedtime" }?.have, 5)
    }

    func testActiveDaysAndSleepNeedTheSamePatternOldAndNew() {
        var input = KnowledgeInput(base: TwinInput(now: now))
        for back in 1...40 {
            let active = back % 2 == 0
            input.steps[morningKey(back)] = active ? 14000 : 6000
            input.bedtimes[morningKey(back - 1)] = active ? -90 : -50   // 22:30 after active days, 23:10 after quiet ones
        }
        XCTAssertEqual(build(input).lines.first { $0.id == "habits.activeSleep" }?.text,
                       "On more active days you fall asleep about 40 minutes earlier.")
        // Older half strongly one way (+60), newer half slightly the other (−15): overall still 20+, but it doesn't
        // hold now and before (T6), so nothing is said.
        for back in 21...40 { input.bedtimes[morningKey(back - 1)] = back % 2 == 0 ? -100 : -40 }
        for back in 1...20 { input.bedtimes[morningKey(back - 1)] = back % 2 == 0 ? -45 : -60 }
        XCTAssertNil(build(input).lines.first { $0.id == "habits.activeSleep" })
    }

    func testDistancesAndEasyRuns() {
        var input = KnowledgeInput(base: TwinInput(now: now))
        // 4 runs in the last 4 weeks at 6:00/km, heart 150; 4 runs 7–11 weeks ago at the same pace, heart 160.
        for back in [3, 10, 17, 24] {
            input.cardio.append(.init(date: day(-back), activity: "Run", minutes: 36, km: 6, averageHeartRate: 150))
        }
        for back in [50, 57, 64, 71] {
            input.cardio.append(.init(date: day(-back), activity: "Run", minutes: 36, km: 6, averageHeartRate: 160))
        }
        let lines = build(input).lines
        XCTAssertEqual(lines.first { $0.id == "training.distance" }?.text, "You ran 24 km in the last four weeks.")
        XCTAssertEqual(lines.first { $0.id == "body.easyRuns" }?.text,
                       "Your usual runs take about 10 fewer beats a minute than two months ago.")
        // A small change is noise: nothing said.
        input.cardio = input.cardio.map { var run = $0; if run.averageHeartRate == 160 { run.averageHeartRate = 152 }; return run }
        XCTAssertNil(build(input).lines.first { $0.id == "body.easyRuns" })
    }

    // MARK: #40

    /// F294: who to go to fits the country, a parent comes first under 16; when to go stays the same.
    func testPainNamesTheRightHelper() {
        XCTAssertEqual(SafetyHelper(region: "US", age: 17).painCameBack, "Pain that comes back is worth showing to an athletic trainer or doctor.")
        XCTAssertEqual(SafetyHelper(region: "DE", age: 17).painCameBack, "Pain that comes back is worth showing to a physio or doctor.")
        XCTAssertEqual(SafetyHelper(region: "DE", age: 15).painCameBack, "Tell a parent and show it to a physio or doctor.")
        XCTAssertEqual(SafetyHelper(region: "US", age: 13).painLasts, "Tell a parent and show it to an athletic trainer or doctor.")
        XCTAssertEqual(SafetyHelper(region: nil, age: nil).painLasts, "Pain that lasts is worth showing to a physio or doctor.")
        var input = KnowledgeInput(base: TwinInput(now: now), pains: [.init(date: day(-30), areas: ["knee"]), .init(date: day(-6), areas: ["knee"])])
        input.helper = SafetyHelper(region: "US", age: 14)
        XCTAssertTrue(build(input).lines.first?.text.hasSuffix("Tell a parent and show it to an athletic trainer or doctor.") ?? false)
    }

    /// B253, N073: day and month in the language's own order and words.
    func testDatesFollowTheLanguage() {
        let before = AppLanguage.chosen
        defer { AppLanguage.set(before) }
        AppLanguage.set("de")
        XCTAssertEqual(TwinKnowledgeEngine.short(day(-6), calendar), "9. Jan.")
        AppLanguage.set("en")
        // The order follows the phone's region (US "Jan 9", elsewhere "9 Jan").
        XCTAssertTrue(["Jan 9", "9 Jan"].contains(TwinKnowledgeEngine.short(day(-6), calendar)))
    }

    /// B125: one workout in four weeks is not "none".
    func testRareTrainingIsNotNoTraining() {
        let rare = build(KnowledgeInput(base: TwinInput(sessions: [day(-90), day(-5)], now: now))).lines.first { $0.id == "training.rhythm" }
        XCTAssertEqual(rare?.text, "You train less than once a week.")
        XCTAssertTrue(rare?.basis.contains("Days with a workout: 1.") ?? false, rare?.basis ?? "")
        let none = build(KnowledgeInput(base: TwinInput(sessions: [day(-90)], now: now))).lines.first { $0.id == "training.rhythm" }
        XCTAssertEqual(none?.text, "No workouts logged in the last few weeks.")
    }

    /// F112: about twelve words a line; a pain line may be longer.
    func testLinesAreOneShortSentence() {
        var input = gamesInput(bestAfterLongSleep: true, count: 15)
        input.measuredSleep = Dictionary(uniqueKeysWithValues: (1...20).map { (calendar.startOfDay(for: day(-$0)), 7.5) })
        for back in 0..<12 { input.bedtimes[morningKey(back)] = -70 }
        for line in build(input).lines where !line.safety && line.id != "body.flat" {
            XCTAssertLessThanOrEqual(line.text.split(separator: " ").count, 15, line.text)
            XCTAssertFalse(line.text.contains("median") || line.basis.contains("median"), line.basis)
        }
    }
}
