import Foundation
import SwiftData

/// ATHLE-Films demo athlete (marketing/capture.sh copies this file into a throwaway build only;
/// it is never part of the app). Launched with `-demoData -demoAthlete alex`.
///
/// Alex, 17, varsity basketball guard, experienced lifter (performance stage), in season with a
/// home game tomorrow evening. About four months of consistent history: daily check-ins, watch
/// nights, resting heart and HRV, two gym sessions a week, three practices a week, weekly games.
/// Every value stays inside Alex's own usual, so the app shows no heart note, pain line, low-energy
/// card or empty state — what it shows is what the real engine makes of this history.
///
/// `-demoAlexMorning`: the same Alex before this morning's check-in (for the check-in screenshot).
@MainActor
enum DemoAlex {
    static var isRequested: Bool {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-demoAthlete"), args.indices.contains(i + 1) else { return false }
        return args[i + 1] == "alex"
    }

    private static var beforeCheckIn: Bool { ProcessInfo.processInfo.arguments.contains("-demoAlexMorning") }

    static let historyDays = 120
    /// Days from today (negative = past) of the weekly home/away games; tomorrow is the next one.
    static let gameOffsets = stride(from: -6, through: -48, by: -7).map { $0 }

    static func seedIfNeeded(context: ModelContext, now: Date = .now) {
        guard ((try? context.fetchCount(FetchDescriptor<Athlete>())) ?? 0) == 0 else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        func day(_ offset: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
            let d = calendar.date(byAdding: .day, value: offset, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: d) ?? d
        }
        let weekday = { (offset: Int) in calendar.component(.weekday, from: day(offset)) }

        let athlete = Athlete(
            appleUserId: "demo-alex", displayName: "Alex",
            birthDate: calendar.date(byAdding: .day, value: -(17 * 365 + 140), to: today) ?? now,
            trainsUnderCoach: true,
            equipmentAvailable: ["ball", "cones", "band", "med-ball", "box", "dumbbell", "barbell", "trap-bar", "bench", "pull-up-bar", "cable", "jump-rope"]
        )
        context.insert(athlete)
        UserDefaults.standard.set(TrainingExperience.experienced.rawValue, forKey: "profile.trainingExperience")
        // Basketball's season runs November to March: in season now.
        let seasonStart = day(-41), seasonEnd = calendar.date(byAdding: .day, value: 84, to: today) ?? now
        context.insert(AthleteSport(sportSlug: "basketball", positionSlug: "guard", seasonStart: seasonStart, seasonEnd: seasonEnd,
                                    isPrimary: true, athlete: athlete))

        // Tomorrow's home game, the next away game, and the season so far (all rated by Alex).
        context.insert(Competition(sportSlug: "basketball", date: day(1, 19, 0), kind: .game, isHome: true, notes: "vs. Central", athlete: athlete))
        context.insert(Competition(sportSlug: "basketball", date: day(8, 19, 0), kind: .game, isHome: false, notes: "Away at Westfield", athlete: athlete))
        let results: [(CompetitionResult.Outcome, String, Int)] = [
            (.win, "64–58", 4), (.win, "71–66", 4), (.loss, "55–61", 3), (.win, "68–52", 5), (.win, "59–57", 4), (.loss, "60–63", 3), (.win, "73–65", 4),
        ]
        for (index, offset) in gameOffsets.enumerated() {
            let date = day(offset, 19, 0)
            let game = Competition(sportSlug: "basketball", date: date, kind: .game, isHome: index % 2 == 0, notes: nil, athlete: athlete)
            context.insert(game)
            let r = results[index % results.count]
            CompetitionStore.save(CompetitionResult(id: game.id, outcome: r.0, score: r.1, rating: r.2,
                                                    savedAt: date.addingTimeInterval(3 * 3600)))
        }
        let gameDays = Set(gameOffsets)

        // Practice: three set weekdays (never today: the day before a game has no practice), 3:30–5:30 pm.
        let practiceOffsets = [-1, -3, -5]
        let practiceWeekdays = Set(practiceOffsets.map { weekday($0) })
        PracticeSchedule.weekdays = practiceWeekdays
        PracticeTimes.all = Dictionary(uniqueKeysWithValues: practiceWeekdays.map { ($0, PracticeTime(start: 15 * 60 + 30, end: 17 * 60 + 30)) })
        let types = SportPractice.types(for: "basketball")
        for back in 1...historyDays {
            let offset = -back
            guard practiceWeekdays.contains(weekday(offset)), !gameDays.contains(offset) else { continue }
            let picked = [types[back % types.count], types[(back * 3 + 1) % types.count]]
            PracticeLogStore.save(PracticeLog(day: DayKey.of(day(offset), calendar: calendar), sportSlug: "basketball",
                                              types: Array(Set(picked)).sorted(), hard: 2 + back % 2, went: 4, mood: 3 + back % 2,
                                              minutes: 120, ratings: back % 2 == 0 ? ["Shooting": 4, "Ball handling": 4, "Defense": 3] : [:],
                                              rpe: 5 + back % 3))
        }

        // Every morning's check-in: Alex's steady usual (no low-energy run, sore only after games).
        for back in (beforeCheckIn ? 1 : 0)...historyDays {
            let offset = -back
            let afterGame = gameDays.contains(offset - 1)
            let gameMorning = gameDays.contains(offset)
            let checkIn = CheckIn(
                date: day(offset, 7, 20 + back % 15),
                sleepQuality: back == 0 ? 4 : (gameMorning ? 3 : 3 + (back % 3 == 0 ? 0 : 1)),
                sleepHours: nightHours(back),
                soreness: back == 0 ? 1 : (afterGame ? 3 : 1 + back % 2),
                energy: back == 0 ? 4 : (afterGame ? 3 : 4 + (back % 4 == 0 ? 1 : 0)),
                stress: back == 0 ? 2 : 2 + (back % 5 == 0 ? 1 : 0),
                readinessBand: .green, readinessZ: back == 0 ? 0.6 : nil, athlete: athlete
            )
            context.insert(checkIn)
        }

        // Two gym sessions a week (lower / upper), the lifts slowly climbing over four months.
        // Lower body four days ago, upper body three days ago (a morning lift before that day's practice), and two days
        // ago a full day off: fresh for tomorrow, and no long run of training days in a row.
        for back in stride(from: historyDays - 2, through: 2, by: -1) {
            let offset = -back
            let lower = (back - 4) % 7 == 0, upper = (back - 3) % 7 == 0
            guard lower || upper, !gameDays.contains(offset), !gameDays.contains(offset + 1) else { continue }
            let progress = Double(historyDays - back) / Double(historyDays)   // 0 … 1 over the history
            let sets: [DemoAlexSet]
            if lower {
                let trap = round2_5(82.5 + 22.5 * progress), split = round2(14 + 6 * progress)
                sets = [
                    .init("countermovement-jump", 4), .init("countermovement-jump", 4), .init("countermovement-jump", 4),
                    .init("trap-bar-deadlift", 5, trap), .init("trap-bar-deadlift", 5, trap), .init("trap-bar-deadlift", 5, trap),
                    .init("bulgarian-split-squat", 6, split), .init("bulgarian-split-squat", 6, split),
                    .init("nordic-hamstring-curl", 5), .init("nordic-hamstring-curl", 5),
                    .init("copenhagen-plank", nil), .init("pallof-press", 10),
                ]
            } else {
                let bench = round2(22 + 6 * progress), row = round2(26 + 8 * progress)
                sets = [
                    .init("med-ball-rotational-throw", 5), .init("med-ball-rotational-throw", 5),
                    .init("dumbbell-bench-press", 8, bench), .init("dumbbell-bench-press", 8, bench), .init("dumbbell-bench-press", 8, bench),
                    .init("dumbbell-row", 8, row), .init("dumbbell-row", 8, row), .init("dumbbell-row", 8, row),
                    .init("pull-up", 6 + Int(progress * 3)), .init("pull-up", 6 + Int(progress * 3)),
                    .init("side-plank", nil),
                ]
            }
            let start = day(offset, 7, 0)
            let minutes = lower ? 52 : 46
            let session = Session(startedAt: start, endedAt: start.addingTimeInterval(Double(minutes) * 60),
                                  sessionRPE: lower ? 7 : 6, minutes: minutes, source: .phone, syncedAt: start, athlete: athlete)
            context.insert(session)
            for (index, set) in sets.enumerated() {
                context.insert(SetLog(itemSlug: set.slug, setIndex: index, reps: set.reps, weightKg: set.weightKg, session: session))
            }
            SessionKinds.record(session.clientId, .gym)
        }
        // This morning: 25 easy minutes of mobility before school (movement, not a workout).
        if !beforeCheckIn {
            let start = day(0, 6, 50)
            let mobility = Session(startedAt: start, endedAt: start.addingTimeInterval(25 * 60), sessionRPE: 3, minutes: 25,
                                   source: .phone, syncedAt: start, athlete: athlete)
            context.insert(mobility)
            SessionKinds.record(mobility.clientId, .mobility)
        }
        try? context.save()
        seedStores(now: now, today: today, calendar: calendar, day: { day($0) })
    }

    /// Alex's watch night (hours) `back` mornings ago: a steady ~7 h 35 min usual, shorter before
    /// early games, 7 h 40 min last night.
    static func nightHours(_ back: Int) -> Double {
        if back == 0 { return 7 + 40.0 / 60 }
        let wobble = [0.0, 0.25, -0.15, 0.35, -0.25, 0.1, -0.05][back % 7]
        return ((7.55 + wobble) * 12).rounded() / 12   // five-minute steps
    }

    private static func seedStores(now: Date, today: Date, calendar: Calendar, day: (Int) -> Date) {
        let defaults = UserDefaults.standard
        defaults.set(true, forKey: "home.introSeen")
        defaults.set(true, forKey: "appTourSeen")
        defaults.set(true, forKey: "healthPermissionAsked")

        // Watch nights, bedtimes (~10:50 pm), steps.
        var nights: [String: Double] = [:], beds: [String: Double] = [:], steps: [String: Double] = [:]
        for back in 0...min(historyDays, 119) {
            if beforeCheckIn && back == 0 { continue }
            let key = DayKey.of(day(-back), calendar: calendar)
            nights[key] = nightHours(back)
            beds[key] = -70 + Double([0, 10, -15, 5, 20, -5, 0][back % 7])
            if back > 0 { steps[key] = Double(8_400 + (back * 731) % 3_600) }
        }
        defaults.set(nights, forKey: "sleep.measured")
        defaults.set(beds, forKey: "sleep.bedtime")
        defaults.set(steps, forKey: "health.steps.daily")
        defaults.set(true, forKey: "sleep.fromHealth")

        // Resting heart and HRV from one watch, 120 days: the season's conditioning brings the
        // usual resting heart down a little (57 → 54); the last week sits right on the usual.
        var resting: [String: [String: Double]] = [:], variability: [String: [String: Double]] = [:]
        for back in 0...historyDays {
            let key = DayKey.of(day(-back), calendar: calendar)
            let base = back > 60 ? 57.0 : 54.0
            let r = back == 0 ? 52.0 : base + Double([0, 1, -1, 0, 1, -1, 0][back % 7])
            let v = back == 0 ? 67.0 : (back <= 7 ? 65.0 + Double(back % 3) : 61.0 + Double([0, 2, -2, 1, 3, -1, 0][back % 7]))
            resting[key] = ["com.apple.health.demo": r]
            variability[key] = ["com.apple.health.demo": v]
        }
        defaults.set(resting, forKey: "health.heart.resting.v2")
        defaults.set(variability, forKey: "health.heart.variability.v2")

        // Push-ups: most days, a few more over time.
        var pushUps = PushUpLog()
        for back in 0...42 where back % 6 != 4 {
            pushUps.add(10 * (3 + (42 - back) / 14 + back % 2), on: PushUpLog.key(day(-back), calendar: calendar))
        }
        PushUpStore.save(pushUps)

        // Campus: a few lessons learned, one review due.
        let lessons = campusTopics.prefix(3).flatMap(\.lessons).prefix(9).map(\.id)
        defaults.set(lessons.sorted().joined(separator: ","), forKey: CampusProgress.learnedKey)
        CampusLog.recordLesson(on: day(-1))
        for id in lessons.prefix(4) { CampusReview.schedule(id, today: day(-5)) }

        // The twin's interview, a briefing read, and tests that moved the right way.
        var state = AcademyStore.answering([
            "drive": "mastery", "pressure": "wantBall", "mistake": "reset", "confidence": "preparation", "feedback": "ask",
            "teammates": "leader", "sleep": "seven", "gameFood": "meal",
            "goal": "Start at point guard and shoot 40 % from three",
            "injuries": "None",
        ], in: AcademyState(), at: day(-100))
        state = AcademyStore.reading("recovery-after-games", in: state, at: day(-30))
        for (back, cm) in [(110, 58.0), (75, 60.0), (40, 62.0), (9, 64.0)] {
            state = AcademyStore.recording("Vertical jump", unit: "cm", higherIsBetter: true, value: cm, at: day(-back), in: state)
        }
        AcademyStore.save(state)

        let wins = [("Hit four threes in the second half", "Get my feet set earlier on the catch"),
                    ("Kept my man under ten points", "Talk more on switches"),
                    ("Calm at the free-throw line late", "Same routine every time")]
        for (offset, entry) in wins.enumerated() {
            MindsetStore.saveReflection(win: entry.0, lesson: entry.1, feeling: 4, on: day(gameOffsets[offset]))
        }

        let first = day(-90), second = day(-9)
        let tests: [(BenchmarkTest, Double, Double)] = [
            (BenchmarkCatalog.jump, 58, 64), (BenchmarkCatalog.sprint10, 1.82, 1.76), (BenchmarkCatalog.plank, 110, 135),
            (BenchmarkCatalog.pushUps, 34, 41), (BenchmarkCatalog.sportTest(for: "basketball"), 6, 8),
        ]
        for (test, before, after) in tests {
            BenchmarkStore.record(before, for: test, on: first)
            BenchmarkStore.record(after, for: test, on: second)
        }
    }

    private static func round2_5(_ kg: Double) -> Double { (kg / 2.5).rounded() * 2.5 }
    private static func round2(_ kg: Double) -> Double { (kg / 2).rounded() * 2 }
}

private struct DemoAlexSet {
    let slug: String
    let reps: Int?
    let weightKg: Double?
    init(_ slug: String, _ reps: Int?, _ weightKg: Double? = nil) {
        self.slug = slug
        self.reps = reps
        self.weightKg = weightKg
    }
}
