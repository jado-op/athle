import Foundation

// EXPERIMENTAL, internal prototyping only (tools/browser-planner/README.md). Never training advice for a real athlete.
// The page sends a made-up athlete and a day as JSON; the app's own planner, Home card and
// "Tell ATHLE" reader answer. Nothing here decides training: every rule lives in the copied app files. What the app keeps in
// SwiftData or on the phone (schedule, games, answers) comes in with the request, and the order of the calls mirrors
// `TodayEngine.trainingDay` / `todaysPick` and `WeeklyPlan.generate`.

struct Req: Codable {
    struct Now: Codable { var y: Int; var m: Int; var d: Int; var h: Int; var min: Int }
    struct GameIn: Codable { var inDays: Int; var start: Int?; var kind: String?; var rated: Bool?; var later: Bool? }
    struct Ath: Codable {
        var id: String?
        var sport: String
        var position: String?
        var format: String?
        var age: Int
        var experience: String
        var place: String
        var extras: [String]?
        var practiceDays: [Int]
        var practiceStart: Int?
        var games: [GameIn]?
        var gameWeekday: Int?          // a match every week on this weekday (1 = Sunday)
        var goals: [String]?
        var phase: String?             // nil: the season isn't known (first days)
        var pro: Bool?                 // Pro eases every game of the week, free the next one
        var seasonStartsIn: Int?       // exact season, in days from today; wins over the example dates of `phase`
        var seasonEndsIn: Int?
        var finished: Int?             // workouts finished with ATHLE; nil: long past the first days
        var joinedDaysAgo: Int?
        var gymDays: Int?
        var lowerDaysAgo: Int?
        var upperDaysAgo: Int?
        var coreDaysAgo: Int?
        var coach: Bool?
    }
    struct Today: Codable {
        var minutes: Int?
        var noGym: Bool?
        var placeNow: String?          // here | gym
        var practice: String?          // off | light | normal | hard
        var pain: [String]?            // said today
        var painLevel: String?
        var painOpen: [String]?        // said earlier, not yet gone
        var painEasing: [String: Int]?
        var illness: String?
        var illnessReturnDay: Int?
        var readiness: String?
        var soreLegs: Bool?
        var status: String?            // normal | sick | paused | travel | holiday
        var cantTrain: Bool?
        var busyOn: [Int]?             // days the athlete can't train (`BusyDays`), in days from today
        var minutesOn: [String: Int]?  // told minutes for days ahead: {"3": 25}
        var noGymOn: [Int]?            // days ahead without a gym
        var skipPracticeOn: [Int]?     // days from today
        var addPracticeOn: [Int]?
        var checkedIn: Bool?
        var checkInSkipped: Bool?
        var usualDayKnown: Bool?
        var eveningAnswered: Bool?
        var eveningSkipped: Bool?
        var practiceAnswered: Bool?
        var workoutDone: Bool?
        var openDone: Int?
        var openTotal: Int?
        var sleepHours: Double?
        var recovery: Int?
        var firstWorkoutFinished: Bool?
        var isFirstDay: Bool?
        var lesson: String?
        var lessonMinutes: Int?
        var practiceDaysUnknown: Bool?
        var seasonDue: Bool?
        var questionsOpen: Int?
        var gameDone: Bool?
    }
    /// How the phone counts weeks (US phones start on Sunday). Without it: Monday.
    struct Week: Codable { var first: Int; var minDays: Int }
    var now: Now
    var week: Week?
    var athlete: Ath
    var today: Today?
    var days: Int?
}

struct ItemOut: Codable { var slug, name, block, blockTitle, why: String; var sets: Int; var amount: String; var rest: Int; var effort: String?; var main: Bool; var warmUp: Bool; var kit: [String] }
struct ReasonOut: Codable { var code, line: String; var more: String?; var fromBody: Bool }
struct SessionOut: Codable {
    var title: String; var minutes: Int; var type: String; var summary: String?; var trains: String?; var howHard: String?
    var items: [ItemOut]; var reasons: [ReasonOut]; var codes: [String]; var starter: [String]; var shortLine: String?
}
struct DayOut: Codable { var inDays: Int; var weekday: Int; var date, name, short: String; var practice: Bool; var practiceStart: Int?; var game: Bool; var gameStart: Int?; var workout: SessionOut?; var off: Bool }
struct PageOut: Codable { var title, line: String; var card: String?; var button, action: String; var link: String?; var linkAction: String?; var otherRow: String? }
struct CardOut: Codable {
    struct B: Codable { var label, action: String }
    var state, tone, title, line: String; var buttons: [B]; var link: B?; var painLine: String?; var bodyLine, coming: String?
}
struct RowOut: Codable { var kind, title: String; var value: String?; var done, planned: Bool }
struct ChangeOut: Codable { var id, title: String }
struct WordsOut: Codable { var event, Event, events, practice, Practice, question, gameQuestion, eventDay, eventTomorrow: String; var team: Bool }
struct PlanOut: Codable {
    var phase: String; var today: SessionOut?; var other: SessionOut?; var easy: SessionOut?; var days: [DayOut]
    var page: PageOut; var home: CardOut; var list: [RowOut]; var hidden: Int; var change: [ChangeOut]; var words: WordsOut; var held: String?; var gate: String
}

private func tone(_ s: String) -> String { AppLanguage.t(s) }

final class Engine: @unchecked Sendable {
    static let shared = Engine()
    var packs: [String: Data] = [:]
    var catalogue = Catalogue()
    /// What the server has withdrawn or switched off (`KnowledgeRelease`, the format the app downloads). Nothing loaded means
    /// "not known", never "nothing is withdrawn": `about` says so and the page shows it.
    var release: KnowledgeRelease?
    var calendar: Calendar = Engine.calendar(first: 2, minDays: 4)
    static func calendar(first: Int, minDays: Int) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC") ?? .current
        c.firstWeekday = first
        c.minimumDaysInFirstWeek = minDays
        return c
    }

    func rebuildCatalogue() {
        var items: [String: CatalogueItem] = [:], sports: [String: SportInfo] = [:]
        let decoder = JSONDecoder()
        for (_, data) in packs.sorted(by: { $0.key < $1.key }) {
            guard let pack = try? decoder.decode(CataloguePack.self, from: ContentL10n.localize(data)) else { continue }
            for item in pack.items { items[item.slug] = item }
            if let sport = pack.sport { sports[sport.slug] = sport }
        }
        for slug in release?.quarantinedItems ?? [] { items[slug] = nil }
        catalogue = Catalogue(itemsBySlug: items, sportsBySlug: sports)
    }

    // MARK: One request

    struct Run {
        let e: Engine, r: Req, a: Req.Ath, t: Req.Today, now: Date, today: Date, cal: Calendar
        let sport: SportInfo?, words: SportLanguage, experience: TrainingExperience, birth: Date, season: (start: Date, end: Date)
        let place: SetupPlace

        init(_ e: Engine, _ r: Req) {
            self.e = e; self.r = r; a = r.athlete; t = r.today ?? Req.Today(); cal = r.week.map { Engine.calendar(first: $0.first, minDays: $0.minDays) } ?? e.calendar
            now = cal.date(from: DateComponents(year: r.now.y, month: r.now.m, day: r.now.d, hour: r.now.h, minute: r.now.min))!
            today = cal.startOfDay(for: now)
            BrowserClock.now = now
            sport = e.catalogue.sportsBySlug[r.athlete.sport] ?? allSportsBySlug[r.athlete.sport]
            words = SportLanguage.of(r.athlete.sport, format: r.athlete.format)
            // Under 14 always trains at beginner level (the app's `TodayEngine.experience`).
            let said = TrainingExperience(rawValue: r.athlete.experience) ?? .beginner
            experience = r.athlete.age < 14 ? .beginner : said
            birth = cal.date(byAdding: DateComponents(year: -r.athlete.age, day: -40), to: today)!
            let day = today, c = cal, moment = now
            func at(_ n: Int) -> Date { c.date(byAdding: .day, value: n, to: day)! }
            let phaseDates: (start: Date, end: Date)
            switch r.athlete.phase {
            case "IN_SEASON": phaseDates = (at(-40), at(60))
            case "PRE_SEASON": phaseDates = (at(25), at(120))
            case "OFF_SEASON": phaseDates = (at(150), at(240))
            case "POST_SEASON": phaseDates = (at(-120), at(-10))
            default: phaseDates = sport.map { SeasonDefaults.dates(for: $0, calendar: c, now: moment) } ?? (at(150), at(240))
            }
            season = (r.athlete.seasonStartsIn.map(at) ?? phaseDates.start, r.athlete.seasonEndsIn.map(at) ?? phaseDates.end)
            place = SetupPlace(rawValue: r.athlete.place) ?? .none
        }

        func date(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: today)! }
        func offset(_ d: Date) -> Int { cal.dateComponents([.day], from: today, to: cal.startOfDay(for: d)).day ?? 0 }
        func weekday(_ n: Int) -> Int { cal.component(.weekday, from: date(n)) }

        func practiceOn(_ n: Int) -> Bool {
            if t.skipPracticeOn?.contains(n) == true { return false }
            if t.addPracticeOn?.contains(n) == true { return true }
            if n == 0, t.practice == "off" { return false }
            if n == 0, t.practice != nil { return true }
            return a.practiceDays.contains(weekday(n))
        }
        func practice(_ n: Int) -> PracticeIntensity? {
            guard practiceOn(n) else { return nil }
            guard n == 0 else { return .normal }
            return switch t.practice { case "light": .light; case "hard": .hard; default: .normal }
        }
        var games: [(n: Int, start: Int?, key: Bool)] {
            var out = (a.games ?? []).map { (n: $0.inDays, start: $0.start, key: $0.kind != nil && $0.kind != "game") }
            if let w = a.gameWeekday { for n in -7...20 where weekday(n) == w && !out.contains(where: { $0.n == n }) { out.append((n, nil, false)) } }
            // Nothing is said about games before the athlete joined.
            if let joined = a.joinedDaysAgo { out.removeAll { $0.n < -joined } }
            return out.sorted { $0.n < $1.n }
        }
        func gameOn(_ n: Int) -> Bool { games.contains { $0.n == n } }

        var kitTags: Set<String> { place.kit.union(a.extras ?? []) }
        var seasonUnknown: Bool { a.phase == nil }
        var status: DayFacts.Status { DayFacts.Status(rawValue: t.status ?? "normal") ?? .normal }
        var travelling: Bool { status == .travel || status == .holiday }
        func areas(_ s: [String]?) -> [PainArea] { (s ?? []).compactMap(PainArea.init(rawValue:)) }
        var hurting: Set<PainArea> { Set(areas(t.pain) + areas(t.painOpen)) }
        var easing: [PainArea: Int] { Dictionary(uniqueKeysWithValues: (t.painEasing ?? [:]).compactMap { k, v in PainArea(rawValue: k).map { ($0, v) } }) }

        // MARK: Gate (`PlanningRules.today`)
        var evaluation: PlanningEvaluation {
            var c = PlanningContext()
            let key = DayKey.of(today, calendar: cal)
            c.headPainToday = areas(t.pain).contains(.head)
            c.trainingPausedAfterHeadInjury = status == .paused
            if let said = t.pain, !said.isEmpty { c.painToday = PainReport(day: key, areas: areas(said), level: PainLevel(rawValue: t.painLevel ?? "some") ?? .some) }
            if let open = t.painOpen, !open.isEmpty { c.painFollowUp = PainReport(day: DayKey.of(date(-1), calendar: cal), areas: areas(open), level: .some) }
            c.illness = t.illness.flatMap(IllnessAnswer.init(rawValue:))
            c.experience = experience
            c.supervised = a.coach ?? false
            c.checkedInToday = t.checkedIn ?? false
            c.practiceToday = practiceOn(0)
            c.competitionToday = gameOn(0)
            c.competitionTomorrow = gameOn(1)
            c.returningFromIllnessDay = t.illnessReturnDay
            c.daysTrainedInARow = inARow(before: 0)
            return PlanningRules.evaluate(c, disabled: Set(e.release?.disabledRules ?? []))
        }
        var hold: TrainingHold? { TrainingGate.hold(evaluation, sickToday: status == .sick) }

        /// The past week as the app reads it before anything is logged: scheduled practices and games count, workouts are unknown.
        func recent(before n: Int) -> RecentLoad {
            RecentLoad(days: (1...7).map { back in DayLoad(daysAgo: back, practice: practice(n - back), game: gameOn(n - back), practiceReported: practice(n - back).map { _ in n - back == 0 && t.practice != nil && t.practice != "normal" }) })
        }
        func inARow(before n: Int) -> Int { TrainingStreak.completedInARow { practiceOn(n - $0) || gameOn(n - $0) } }

        // MARK: A day for the planner (`TodayEngine.trainingDay`)
        func trainingDay(_ n: Int, gymDay: Bool, placeNow: String?) -> TrainingDay {
            let g = games
            let next = g.filter { $0.n > n }.first.map { $0.n - n }
            let last = g.filter { $0.n < n }.last.map { n - $0.n }
            var context = ContextSignals()
            if n == 0 { context.minutes = t.minutes }
            if let told = t.minutesOn?["\(n)"] { context.minutes = told }
            var readiness: ReadinessLevel = .normal
            var causes: Set<ReadinessCause> = [.checkIn]
            if n == 0 {
                readiness = switch t.readiness { case "low": .low; case "belowNormal": .belowNormal; case "good": .good; default: .normal }
                // Pain makes the day lighter by the app's own rule (`DailyLoop.decided` → `ReadinessRule`), before any check-in.
                func report(_ said: [String]?, _ day: Int) -> PainReport? {
                    let named = areas(said)
                    return named.isEmpty ? nil : PainReport(day: DayKey.of(date(day), calendar: cal), areas: named, level: PainLevel(rawValue: t.painLevel ?? "some") ?? .some)
                }
                if let decided = ReadinessRule.decided(answers: nil, personalBand: nil, pain: report(t.pain, 0), yesterday: nil, painFollowUp: report(t.painOpen, -1)) {
                    let level = ReadinessLevel(decided.level)
                    if level < readiness { causes = decided.causes } else if level == readiness { causes.formUnion(decided.causes) }
                    readiness = min(readiness, level)
                }
                if t.illness == "unsure" {
                    if readiness > .belowNormal { causes = [.maybeIll] } else if readiness == .belowNormal { causes.insert(.maybeIll) }
                    readiness = min(readiness, .belowNormal)
                }
            }
            // `PrepMoment.at`: days ahead are asked at their midnight, as the app does.
            let minute = n == 0 ? r.now.h * 60 + r.now.min : 0, busy = practiceOn(n) || gameOn(n)
            let start = gameOn(n) ? g.first { $0.n == n }?.start : a.practiceStart
            let before = busy && minute < (start ?? 15 * 60)
            var day = TrainingDay(
                date: date(n), phase: PhaseCalculator.phase(today: date(n), seasonStart: season.start, seasonEnd: season.end),
                age: a.age, experience: experience, demands: SportDemandsTable.demands(sport: sport, position: a.position),
                goals: (a.goals ?? []).compactMap(Capacity.fromGoal), practice: practice(n), gameToday: gameOn(n),
                daysToNextGame: next, daysSinceLastGame: last, readiness: readiness, soreLegs: n == 0 && t.soreLegs == true,
                painAreas: n == 0 ? hurting : [], illnessReturnDay: n == 0 ? t.illnessReturnDay : nil, examOrLongDay: false,
                daysTrainedInARow: inARow(before: n), availableMinutes: nil, recent: recent(before: n), reflection: nil, plannedGymDay: gymDay,
                travelling: n >= 0 && travelling, beforeSession: before, evening: busy ? !before : minute >= 18 * 60, twin: [], said: [])
            day.strengthAfterPractice = gymDay && day.practice != nil
            day.daysToKeyEvent = g.filter { $0.key && $0.n > n }.first.map { $0.n - n }
            day.context = context
            if n == 0 { day.painReturn = easing }
            day.readinessCauses = causes
            day.finishedWorkouts = a.finished
            day.hasTrainedBefore = (a.finished ?? 9) > 0
            // The first two strength sessions are lighter, asked for today only (`TrainingDay.isComeback`); breaks of 14+ days aren't simulated.
            day.gymComeback = n == 0 && (a.finished ?? 9) < 2
            day.joinedToday = a.joinedDaysAgo == 0
            day.seasonUnknown = seasonUnknown
            if n == 0, a.finished != nil {
                day.rightHere = switch placeNow {
                case "here": true
                case "gym": false
                default: StarterRules.startsRightHere(finishedWorkouts: a.finished, experience: experience, daysSinceJoining: a.joinedDaysAgo, daysToNextGame: next)
                }
            }
            if let start = cal.dateInterval(of: .weekOfYear, for: date(n))?.start {
                day.deloadWeek = Deload.isDeloadWeek(weekStart: start, anchor: date(-(a.joinedDaysAgo ?? 0)), phase: day.phase, calendar: cal)
            }
            day.practiceConfirmed = n == 0 && day.practice != nil && (t.practice == "hard" || t.practice == "light")
            day.event = words.event; day.events = words.events; day.eventPast = words.past; day.practiceWord = words.practice
            var since: [GymRegion: Int] = [:]
            if let v = a.lowerDaysAgo { since[.lower] = v + n }
            if let v = a.upperDaysAgo { since[.upper] = v + n }
            // Trunk work rides along in every gym session ATHLE builds, and the app counts it from the logged sets:
            // without a word about it, it is as old as the newest session. Leaving it out would claim two weeks without any.
            if let v = a.coreDaysAgo ?? [a.lowerDaysAgo, a.upperDaysAgo].compactMap({ $0 }).min() { since[.core] = v + n }
            var history = GymHistory(daysSince: since)
            history.everTrained = day.hasTrainedBefore
            let advice = GymAdvisor.advise(day: day, history: history)
            var gym = GymRequest(focus: advice.focus, length: advice.length, anchorSeed: "\(a.id ?? "demo")|\(GymRequest.block(for: date(n)))", note: advice.reason)
            gym.details = advice.details
            gym.noMeaningfulFocus = advice.noMeaningfulFocus
            if let told = context.minutes, gym.length.minutes > told {
                gym.length = GymLength.allCases.filter { $0.minutes <= told }.max { $0.minutes < $1.minutes } ?? .quick
            } else if let told = context.minutes, told >= GymLength.full.minutes { gym.length = .full }
            day.gym = gym
            return day
        }

        func build(_ ask: SessionType?, _ n: Int, gymDay: Bool, placeNow: String? = nil) -> (GeneratedSession, TrainingDay)? {
            guard !e.catalogue.itemsBySlug.isEmpty else { return nil }
            let day = trainingDay(n, gymDay: gymDay, placeNow: placeNow ?? t.placeNow)
            let decision = SessionPlanner.decide(day, requested: ask)
            guard decision.sessionType != .rest else { return nil }
            let equipment: Set<String> = day.context.equipment ?? (n >= 0 && travelling || n == 0 && t.noGym == true || t.noGymOn?.contains(n) == true ? ["none"] : kitTags)
            let kit = AthleteKit(catalogue: e.catalogue, sport: sport, positionSlug: a.position, formatSlug: a.format, equipment: equipment,
                                 trainsUnderCoach: a.coach ?? false, contactsLeft: experience.contactCap(PlanGenerator.weeklyContactCap(age: a.age)),
                                 seed: "\(a.id ?? "demo")-\(DayKey.of(date(n), calendar: cal))")
            let session = SessionBuilder.build(decision, day: day, kit: kit)
            return session.items.isEmpty ? nil : (session, day)
        }

        // MARK: The week (`WeeklyPlan.generate`)
        func week(of n: Int) -> [Int: GeneratedSession] {
            guard let sport else { return [:] }
            let start = cal.dateInterval(of: .weekOfYear, for: date(n))!.start
            let position = a.position.flatMap { slug in sport.positions.first { $0.slug == slug }?.qualityProfile }
            let input = PlanGeneratorInput(
                sportProfile: sport.qualityProfile, positionProfile: position, seasonStart: season.start, seasonEnd: season.end, weekStart: start,
                birthDate: birth, trainsUnderCoach: a.coach ?? false, equipmentAvailable: kitTags, catalogue: e.catalogue,
                seed: "\(a.id ?? "demo")-\(Int(start.timeIntervalSince1970))", timeBudgetMinutesPerSession: 60, now: now,
                sportSlug: a.sport, positionSlug: a.position, formatSlug: a.format,
                sessionsPerWeek: a.gymDays ?? (seasonUnknown ? StarterRules.unknownSeasonGymDays : nil), experience: experience)
            let gameDays = games.map { date($0.n) }
            let tapered = TaperApplier.apply(to: PlanGenerator.generate(input), competitions: ProGate.competitionsForTaper(gameDays, isPro: a.pro ?? false, now: max(date(n), now), calendar: cal),
                                             contactLevel: sport.contactLevel, calendar: cal)
            let freed = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }.filter { d in
                let o = offset(d); return o >= 0 && a.practiceDays.contains(cal.component(.weekday, from: d)) && !practiceOn(o)
            }
            for day in t.busyOn ?? [] where !BusyDays.contains(date(day), calendar: cal) { BusyDays.toggle(date(day), calendar: cal) }
            defer { for day in t.busyOn ?? [] where BusyDays.contains(date(day), calendar: cal) { BusyDays.toggle(date(day), calendar: cal) } }
            // `notHere`: freed days that can't hold a gym session, placed as if practice were still on there.
            func place(_ notHere: [Date]) -> GeneratedWeek? {
                let isPractice: (Date) -> Bool = { practiceOn(offset($0)) || notHere.contains($0) }
                var week = WeekPlacement.align(tapered, isPracticeDay: isPractice, preferredDays: freed.filter { !notHere.contains($0) }, gameDays: gameDays,
                                               isDryLandDay: { _ in false }, isHardPracticeDay: { practice(offset($0)) == .hard }, calendar: cal)
                if let joined = a.joinedDaysAgo, let at = cal.date(byAdding: .day, value: -joined, to: now), cal.isDate(at, equalTo: start, toGranularity: .weekOfYear) {
                    week = week.map { WeekPlacement.joinWeek($0, joined: at, isNew: experience == .beginner, isPracticeDay: isPractice, gameDays: gameDays, calendar: cal) }
                }
                return BusyDays.moveOff(week, isPracticeDay: { practiceOn(offset($0)) }, gameDays: gameDays, calendar: cal)
            }
            func built(_ w: GeneratedWeek) -> GeneratedWeek {
                GeneratedWeek(phase: w.phase, weekStart: w.weekStart, sessions: w.sessions.map { planned in
                    guard var s = plannedSession(offset(planned.date))?.0 else { return planned }
                    s.slot = planned.slot; return s
                })
            }
            guard let aligned = place([]) else { return [:] }
            var week = built(aligned)
            let easy = week.sessions.filter { s in freed.contains { cal.isDate($0, inSameDayAs: s.date) } && WeekPlacement.isEasy(s) }
            if !easy.isEmpty, let usual = place(easy.map { cal.startOfDay(for: $0.date) }) { week = WeekPlacement.giveBack(built(usual), easy: easy, calendar: cal) }
            if Deload.isDeloadWeek(weekStart: start, anchor: date(-(a.joinedDaysAgo ?? 0)), phase: week.phase, calendar: cal) { week = Deload.apply(to: week) }
            return Dictionary(week.sessions.map { (offset($0.date), $0) }) { first, _ in first }
        }

        func plannedSession(_ n: Int) -> (GeneratedSession, TrainingDay)? {
            let beside = gameOn(n - 1) || gameOn(n + 1)
            // `daysToNextGame` isn't asked here, as in the app's week.
            let here = n == 0 && a.finished != nil && (t.placeNow == "here" || t.placeNow == nil && StarterRules.startsRightHere(
                finishedWorkouts: a.finished, experience: experience, daysSinceJoining: a.joinedDaysAgo, daysToNextGame: nil))
            return build(practiceOn(n) ? .afterPractice : beside || here ? nil : .gymDevelopment, n, gymDay: true)
        }

        /// `TodayEngine.todaysPick`.
        func pick(gymDay: Bool, placeNow: String? = nil) -> (GeneratedSession, TrainingDay)? {
            guard status != .sick, status != .paused, !gameOn(0), t.cantTrain != true, t.busyOn?.contains(0) != true, evaluation.decision.allowsAddedTraining else { return nil }
            let built: (GeneratedSession, TrainingDay)?
            if travelling { built = build(.travel, 0, gymDay: gymDay, placeNow: placeNow) }
            else if practiceOn(0) { built = build(gymDay ? .afterPractice : nil, 0, gymDay: gymDay, placeNow: placeNow) }
            else { built = build(nil, 0, gymDay: gymDay, placeNow: placeNow) }
            guard let built else { return nil }
            return checked(built)
        }

        func checked(_ built: (GeneratedSession, TrainingDay)) -> (GeneratedSession, TrainingDay)? {
            guard let hold else { return built }
            let check = TrainingGate.check(built.0.items, type: built.0.decision?.sessionType, source: .engine, hold: hold, hurting: hurting,
                                           easing: easing.filter { !hurting.contains($0.key) }, age: a.age, trainsUnderCoach: a.coach ?? false, catalogue: e.catalogue)
            guard !check.isBlocked else { return nil }
            guard !check.leftOut.isEmpty else { return built }
            var easy = GeneratedSession(date: built.0.date, title: built.0.title, focusQualities: built.0.focusQualities, estimatedMinutes: built.0.estimatedMinutes,
                                        items: built.0.items.indices.filter { check.leftOut[$0] == nil }.map { built.0.items[$0] }, slot: nil, decision: built.0.decision)
            easy.explanation = built.0.explanation
            return (easy, built.1)
        }

        func amount(_ d: Dose) -> String {
            let side = d.perSide == true
            switch d.kind {
            case "time": return side ? tr("\(d.seconds ?? 0) s each side") : tr("\(d.seconds ?? 0) s")
            case "distance": return "\(Int(d.metres ?? 0)) m"
            case "contacts": return "\(d.contacts ?? 0)"
            default: return side ? tr("\(d.reps ?? 0) each side") : "\(d.reps ?? 0)"
            }
        }

        func out(_ built: (GeneratedSession, TrainingDay)?) -> SessionOut? {
            guard let (s, _) = built, let decision = s.decision else { return nil }
            let why = s.explanation
            let facts = DayFacts.Workout(title: s.title, minutes: s.estimatedMinutes, reasons: decision.reasons)
            return SessionOut(
                title: AppLanguage.t(s.title), minutes: s.estimatedMinutes, type: decision.sessionType.rawValue, summary: why?.summary, trains: why?.trains, howHard: why?.howHard,
                items: s.items.sorted { $0.order < $1.order }.map { i in
                    let info = e.catalogue.item(i.itemSlug)
                    let block = i.block ?? .primaryStrength
                    return ItemOut(slug: i.itemSlug, name: info?.name ?? i.itemSlug, block: block.rawValue, blockTitle: AppLanguage.t(block.title), why: AppLanguage.t(i.rationale),
                                   sets: i.dose.sets, amount: amount(i.dose), rest: i.restSec, effort: i.effort.map(AppLanguage.t), main: i.mainLift ?? false,
                                   warmUp: block.part != .workout, kit: Array(info?.equipment ?? []).sorted())
                },
                reasons: (why?.today ?? []).map { ReasonOut(code: $0.code, line: $0.line, more: $0.more, fromBody: $0.fromBody) },
                codes: decision.reasons.map(\.rawValue), starter: StarterReasonList.of(decision), shortLine: NowCard.reasonLine(facts, words: words))
        }

        func isTraining(_ b: (GeneratedSession, TrainingDay)?) -> Bool {
            switch b?.0.decision?.sessionType { case nil, .mobility?, .recovery?, .rest?, .primer?: false; default: true }
        }

        func run() -> PlanOut {
            let count = r.days ?? 7
            var planned: [Int: GeneratedSession] = [:]
            for ahead in stride(from: 0, through: max(7, count - 1 + 6), by: 7) { planned.merge(week(of: ahead)) { first, _ in first } }
            let todayGym = planned[0] != nil
            let todayPick = pick(gymDay: todayGym)
            var days: [DayOut] = []
            for n in 0..<count {
                let d = date(n)
                let built = n == 0 ? todayPick : gameOn(n) ? nil : planned[n].map { ($0, trainingDay(n, gymDay: true, placeNow: nil)) }
                let f = DateFormatter(); f.locale = AppLanguage.locale; f.timeZone = cal.timeZone
                f.dateFormat = "EEEE"; let name = f.string(from: d); f.dateFormat = "EEE"; let short = f.string(from: d).replacingOccurrences(of: ".", with: "")
                f.setLocalizedDateFormatFromTemplate("dMMM"); let label = f.string(from: d)
                let g = games.first { $0.n == n }
                days.append(DayOut(inDays: n, weekday: weekday(n), date: label, name: name, short: short, practice: practiceOn(n), practiceStart: practiceOn(n) ? a.practiceStart : nil,
                                   game: g != nil, gameStart: g?.start, workout: out(built), off: n == 0 && t.cantTrain == true))
            }
            let easy = hold?.allowsGentle == false ? nil : build(.mobility, 0, gymDay: false)
            // The other place, built for real.
            let hereNow = todayPick?.0.decision?.starts(.rightHere) ?? false
            let other = a.finished != nil && isTraining(todayPick) ? pick(gymDay: todayGym, placeNow: hereNow ? "gym" : "here") : nil

            var facts = FirstWorkoutPage.Facts(hour: r.now.h, experience: experience, place: place)
            facts.gameDayTitle = SetupWeek.eventDay(words); facts.gameTomorrowTitle = SetupWeek.eventTomorrow(words)
            facts.gameToday = gameOn(0); facts.gameTomorrow = gameOn(1); facts.practiceToday = practiceOn(0)
            if isTraining(todayPick), let p = todayPick { facts.workout = .init(title: p.0.title, minutes: p.0.estimatedMinutes, rightHere: hereNow) }
            facts.otherMinutes = other.flatMap { $0.0.estimatedMinutes == todayPick?.0.estimatedMinutes ? nil : $0.0.estimatedMinutes }
            facts.easyMinutes = easy?.0.estimatedMinutes
            facts.next = days.prefix(8).dropFirst().first { $0.workout != nil && !$0.game }.map { ($0.name, $0.workout!.title) }
            let page = FirstWorkoutPage.decide(facts)

            let homeParts = home(days, todayPick, easy?.0.estimatedMinutes, todayGym)
            return PlanOut(phase: PhaseCalculator.phase(today: today, seasonStart: season.start, seasonEnd: season.end).rawValue, today: out(todayPick), other: out(other), easy: out(easy), days: days,
                           page: PageOut(title: page.title, line: page.line, card: page.card, button: page.button, action: "\(page.action)", link: page.link, linkAction: page.link == nil ? nil : "\(page.linkAction)", otherRow: page.otherRow),
                           home: homeParts.card, list: homeParts.list, hidden: homeParts.hidden, change: homeParts.change, words: wordsOut(), held: hold.map { "\($0.reason)" }, gate: evaluation.decision.rawValue)
        }

        func wordsOut() -> WordsOut {
            func low(_ s: String) -> String { AppLanguage.current == "de" ? s : s.prefix(1).lowercased() + s.dropFirst() }
            return WordsOut(event: low(AppLanguage.t(words.event)), Event: AppLanguage.t(words.Event), events: AppLanguage.t(words.events), practice: low(AppLanguage.t(words.practice)), Practice: AppLanguage.t(words.Practice),
                     question: SetupWeek.question(sportSlug: a.sport, language: words), gameQuestion: SetupWeek.gameQuestion(words),
                     eventDay: AppLanguage.t(SetupWeek.eventDay(words)), eventTomorrow: AppLanguage.t(SetupWeek.eventTomorrow(words)), team: words.team)
        }

        // MARK: Home's one card (`DayFactsBuilder` → `NowCard.decide`)
        func home(_ days: [DayOut], _ p: (GeneratedSession, TrainingDay)?, _ easyMinutes: Int?, _ gymDay: Bool) -> (card: CardOut, list: [RowOut], hidden: Int, change: [ChangeOut]) {
            var f = DayFacts(minute: r.now.h * 60 + r.now.min)
            f.isSunday = weekday(0) == 1
            f.status = status
            f.pain = DayFacts.Pain(today: areas(t.pain), level: t.painLevel.flatMap(PainLevel.init(rawValue:)), open: areas(t.painOpen), easing: easing)
            f.illness = t.illness.flatMap(IllnessAnswer.init(rawValue:))
            f.illnessReturnDay = t.illnessReturnDay
            f.hold = hold
            f.easyMinutes = easyMinutes
            f.checkedIn = t.checkedIn ?? false; f.checkInSkipped = t.checkInSkipped ?? false; f.usualDayKnown = t.usualDayKnown ?? false
            f.eveningAnswered = t.eveningAnswered ?? false; f.eveningSkipped = t.eveningSkipped ?? false
            f.words = words
            if practiceOn(0) { f.practice = .init(start: a.practiceStart, answered: t.practiceAnswered ?? false) }
            f.games = (a.games ?? []).filter { $0.inDays == 0 }.map { .init(id: "g", start: $0.start, allDay: false, rated: $0.rated ?? false, putOff: $0.later ?? false) }
            if f.games.isEmpty, gameOn(0) { f.games = [.init(id: "g")] }
            if let p, !p.0.items.isEmpty {
                f.workout = .init(title: p.0.title, minutes: p.0.estimatedMinutes, reasons: p.0.decision?.reasons ?? [],
                                  noEquipment: p.0.items.allSatisfy { (e.catalogue.item($0.itemSlug)?.equipment ?? []).filter { $0 != "none" }.isEmpty }, travel: travelling)
                f.workout?.isEasy = p.0.decision?.sessionType == .mobility || p.0.decision?.sessionType == .recovery
            }
            f.noWorkoutBecauseOfPain = gymDay && p == nil && !hurting.isEmpty
            f.workoutDone = t.workoutDone ?? false
            f.somethingHappened = f.workoutDone
            if let total = t.openTotal, let p { f.open = .init(title: p.0.title, done: t.openDone ?? 0, total: total) }
            f.cantTrain = t.cantTrain ?? false
            f.isFirstDay = t.isFirstDay ?? false; f.firstWorkoutFinished = t.firstWorkoutFinished ?? false
            func ahead(_ d: DayOut) -> DayFacts.Ahead {
                let title = d.game ? words.Event : d.workout?.title ?? (d.practice ? words.Practice : "Rest day")
                return .init(date: date(d.inDays), title: AppLanguage.t(title), minutes: d.workout?.minutes, isTomorrow: d.inDays == 1, isWorkout: d.workout != nil)
            }
            f.nextWorkout = days.dropFirst().first { $0.workout != nil && !$0.game }.map(ahead)
            f.tomorrow = days.count > 1 ? ahead(days[1]) : nil
            if f.cantTrain { f.movedTo = f.nextWorkout }
            f.sleepHours = t.sleepHours
            f.recovery = t.recovery.map { .of(percent: $0, checkInZ: nil) }
            f.eventTomorrow = gameOn(1)
            let c = NowCard.decide(f), meta = f.cardMeta(date: "", name: nil)
            var x = HomeExtras()
            x.daysHere = a.joinedDaysAgo ?? 60
            if f.workoutDone, let p { x.finished = [.init(id: "w", title: p.0.title, minutes: p.0.estimatedMinutes)] }
            if let l = t.lesson { x.lesson = .init(id: "l", title: l, minutes: t.lessonMinutes ?? 2) }
            x.practiceDaysUnknown = t.practiceDaysUnknown ?? false; x.seasonDue = t.seasonDue ?? false; x.questionsOpen = t.questionsOpen ?? 0
            let made = HomeList.make(f, card: c, extras: x)
            let list = made.rows(open: false).map { RowOut(kind: "\($0.kind)", title: AppLanguage.t($0.title), value: $0.value, done: $0.done, planned: $0.isPlanned) }
            let change = ChangeToday.rows(status: status, ill: f.illness == .yes, cantTrain: f.cantTrain, workoutPending: NowCard.pending(f) != nil, held: f.isHeld)
                .map { ChangeOut(id: $0.rawValue, title: AppLanguage.t($0.title)) }
            let card = CardOut(state: c.state.rawValue, tone: c.tone.rawValue, title: c.title, line: c.line, buttons: c.buttons.map { .init(label: $0.label, action: $0.action.rawValue) },
                           link: c.link.map { .init(label: $0.label, action: $0.action.rawValue) }, painLine: f.painLine, bodyLine: f.bodyLine, coming: meta.isEmpty ? nil : String(meta.dropFirst(3)))
            return (card, list, made.hidden, change)
        }
    }

    // MARK: Tell ATHLE

    struct TellReq: Codable { var text: String; var now: Req.Now }
    struct TellOut: Codable {
        struct P: Codable { var kind: String; var days: [Int]?; var inDays: Int?; var length: Int?; var values: [String]?; var level: String?; var minutes: Int?; var start: Int?; var happening: Bool? }
        var proposals: [P]; var asks: [String]; var needs: Int; var unread: [String]; var safety: String?; var emergency: Bool; var support: Bool
    }
    func tell(_ q: TellReq) -> TellOut {
        let now = calendar.date(from: DateComponents(year: q.now.y, month: q.now.m, day: q.now.d, hour: q.now.h, minute: q.now.min))!
        let result = TellParser.parse(q.text, now: now, calendar: calendar, locale: AppLanguage.locale)
        let start = calendar.startOfDay(for: now)
        func n(_ d: Date) -> Int { calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: d)).day ?? 0 }
        func clock(_ d: Date) -> Int { calendar.component(.hour, from: d) * 60 + calendar.component(.minute, from: d) }
        typealias P = TellOut.P
        let list = result.proposals.map { p -> P in
            switch p {
            case let .competition(date, kind, _, hasTime): P(kind: "game", inDays: n(date), level: kind.rawValue, start: hasTime ? clock(date) : nil)
            case let .pain(areas, level): P(kind: "pain", values: areas, level: level)
            case .headKnock: P(kind: "headKnock")
            case let .examWeek(d): P(kind: "examWeek", inDays: n(d))
            case let .dayStatus(s, from, days): P(kind: "status", inDays: n(from), length: days, level: s)
            case let .noGym(from, days): P(kind: "noGym", inDays: n(from), length: days)
            case let .practice(from, days, on): P(kind: "practice", inDays: n(from), length: days, happening: on)
            case let .goals(g): P(kind: "goals", values: g)
            case let .season(s, from): P(kind: "season", inDays: n(from), level: s)
            case let .fatigue(day, regions, level): P(kind: "tired", inDays: n(day), values: regions, level: "\(level)")
            case let .equipment(from, days, tags): P(kind: "equipment", inDays: n(from), length: days, values: tags)
            case let .time(day, minutes): P(kind: "time", inDays: n(day), minutes: minutes)
            case let .busy(from, days): P(kind: "busy", inDays: n(from), length: days)
            case let .practiceDays(d): P(kind: "practiceDays", days: d)
            default: P(kind: "other", level: String(describing: p).components(separatedBy: "(").first)
            }
        }
        return TellOut(proposals: list, asks: result.asks.map { String(describing: $0).components(separatedBy: "(").first ?? "" }, needs: result.needs.count, unread: result.unread,
                       safety: result.safety, emergency: result.emergency, support: result.support)
    }

    struct SportOut: Codable { struct P: Codable { var slug, name: String }; var slug, name: String; var positions: [P]; var team: Bool; var featured: Bool }
    func sports() -> [SportOut] {
        allSportsBySlug.values.map { s in
            SportOut(slug: s.slug, name: ContentL10n.text(s.name) ?? AppLanguage.t(s.name), positions: s.positions.map { .init(slug: $0.slug, name: ContentL10n.text($0.name) ?? AppLanguage.t($0.name)) },
                     team: SportLanguage.of(s.slug).team, featured: s.featured ?? false)
        }.sorted { $0.name < $1.name }
    }

    struct Refusal: Codable { var error: String; var what: [String] }

    /// Everything in the question the planner has no meaning for: unknown words, unknown fields, impossible values.
    func notUnderstood(_ r: Req, _ data: Data) -> [String] {
        let a = r.athlete, t = r.today ?? Req.Today()
        var out: [String] = []
        func check(_ field: String, _ value: String?, _ known: [String]) { if let value, !known.contains(value) { out.append("\(field): \(value)") } }
        if !packs.keys.contains(a.sport) || catalogue.sportsBySlug[a.sport] == nil { out.append("sport: \(a.sport)") }
        if a.age < 13 || a.age > 100 { out.append("age: \(a.age)") }
        check("experience", a.experience, TrainingExperience.allCases.map(\.rawValue))
        check("place", a.place, SetupPlace.allCases.map(\.rawValue))
        for extra in a.extras ?? [] { check("extras", extra, SetupPlace.extras + Array(SetupPlace.gym.kit)) }
        check("phase", a.phase, ["IN_SEASON", "PRE_SEASON", "OFF_SEASON", "POST_SEASON", "given"])
        for day in a.practiceDays + (a.gameWeekday.map { [$0] } ?? []) where !(1...7).contains(day) { out.append("weekday: \(day)") }
        for area in (t.pain ?? []) + (t.painOpen ?? []) + Array((t.painEasing ?? [:]).keys) { check("pain", area, PainArea.allCases.map(\.rawValue)) }
        check("painLevel", t.painLevel, PainLevel.allCases.map(\.rawValue))
        check("illness", t.illness, IllnessAnswer.allCases.map(\.rawValue))
        check("status", t.status, ["normal", "sick", "paused", "travel", "holiday"])
        check("practice", t.practice, ["off", "light", "normal", "hard"])
        check("readiness", t.readiness, ["low", "belowNormal", "normal", "good"])
        check("placeNow", t.placeNow, ["here", "gym"])
        // A field with a typo would be dropped by the decoder without a word.
        func lost(_ asked: Any, _ read: Any?, _ at: String) {
            if let asked = asked as? [String: Any] {
                for (key, value) in asked where !(value is NSNull) {
                    guard let read = (read as? [String: Any])?[key] else { out.append("field: \(at)\(key)"); continue }
                    lost(value, read, at + key + ".")
                }
            } else if let asked = asked as? [Any], let read = read as? [Any], asked.count == read.count {
                for (one, other) in zip(asked, read) { lost(one, other, at) }
            }
        }
        if let asked = try? JSONSerialization.jsonObject(with: data), let again = try? JSONEncoder().encode(r) { lost(asked, try? JSONSerialization.jsonObject(with: again), "") }
        return out.sorted()
    }

    func call(_ name: String, _ data: Data) throws -> Data {
        let enc = JSONEncoder(), dec = JSONDecoder()
        switch name {
        case "language":
            struct L: Codable { var code: String; var ui: [String: String]?; var content: [String: String]? }
            let l = try dec.decode(L.self, from: data), store = AppLanguage.Store.shared
            store.code = l.code
            if let ui = l.ui { store.ui = ui }
            if let c = l.content { store.texts = c }
            rebuildCatalogue()
            return Data("{}".utf8)
        case "pack":
            struct N: Codable { var name: String }
            let split = data.firstIndex(of: 10)!
            let n = try dec.decode(N.self, from: data[data.startIndex..<split])
            packs[n.name] = Data(data[(split + 1)...])
            return Data("{}".utf8)
        case "release": release = try dec.decode(KnowledgeRelease.self, from: data); rebuildCatalogue(); return Data("{}".utf8)
        case "about":
            struct A: Codable { var items: Int; var packs: [String]; var release: String?; var withdrawn: Int?; var rulesOff: Int? }
            return try enc.encode(A(items: catalogue.itemsBySlug.count, packs: packs.keys.sorted(), release: release?.release,
                                    withdrawn: release?.quarantinedItems.count, rulesOff: release?.disabledRules.count))
        case "ready": rebuildCatalogue(); return Data("{\"items\":\(catalogue.itemsBySlug.count)}".utf8)
        case "plan":
            let asked = try dec.decode(Req.self, from: data), not = notUnderstood(asked, data)
            // An answer this planner doesn't know must never turn into a plan that quietly leaves it out ("lower back" → no pain).
            guard not.isEmpty else { return try enc.encode(Refusal(error: "not understood", what: not)) }
            return try enc.encode(Run(self, asked).run())
        case "tell": return try enc.encode(tell(dec.decode(TellReq.self, from: data)))
        case "sports": return try enc.encode(sports())
        default: return Data("{\"error\":\"unknown\"}".utf8)
        }
    }
}

enum StarterReasonList { static func of(_ d: SessionDecision) -> [String] { StarterReason.allCases.filter { d.starts($0) }.map(\.rawValue) } }

private nonisolated(unsafe) var last = Data()

#if os(WASI)
@_expose(wasm, "athle_alloc")
#endif
@_cdecl("athle_alloc")
public func athleAlloc(_ n: Int32) -> UnsafeMutableRawPointer { UnsafeMutableRawPointer.allocate(byteCount: Int(max(n, 1)), alignment: 8) }
#if os(WASI)
@_expose(wasm, "athle_free")
#endif
@_cdecl("athle_free")
public func athleFree(_ p: UnsafeMutableRawPointer) { p.deallocate() }
/// name and JSON in, length of the answer out; the answer is copied with `athle_read`.
#if os(WASI)
@_expose(wasm, "athle_call")
#endif
@_cdecl("athle_call")
public func athleCall(_ n: UnsafeRawPointer, _ nl: Int32, _ p: UnsafeRawPointer, _ pl: Int32) -> Int32 {
    let name = String(decoding: UnsafeRawBufferPointer(start: n, count: Int(nl)), as: UTF8.self)
    let data = Data(bytes: p, count: Int(pl))
    do { last = try Engine.shared.call(name, data) } catch { last = Data("{\"error\":\"bad request\"}".utf8); print("athle:", name, error) }
    return Int32(last.count)
}
#if os(WASI)
@_expose(wasm, "athle_read")
#endif
@_cdecl("athle_read")
public func athleRead(_ p: UnsafeMutableRawPointer) { last.withUnsafeBytes { p.copyMemory(from: $0.baseAddress!, byteCount: $0.count) } }
