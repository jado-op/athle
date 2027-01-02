import Foundation

/// The app side of the V6 workout engine: turns the athlete's real day —
/// sport, season, schedule, games, check-in, pain, last night's reflection,
/// the last week of training — into a TrainingDay, and asks the engine.
/// Everything the engine decides it decides here; the old patch-up layers
/// (readiness, taper, exam lightening) don't touch its sessions again.
@MainActor
enum TodayEngine {
    /// Whether the downloaded packs carry exercise profiles (V6 content).
    static func isAvailable(_ catalogue: Catalogue) -> Bool {
        catalogue.itemsBySlug.values.first?.profile != nil || catalogue.itemsBySlug.values.contains { $0.profile != nil }
    }

    static func goals() -> [Capacity] {
        var out: [Capacity] = []
        for struggle in Struggles.selected {
            let capacity = Capacity.fromGoal(struggle.rawValue)
            if let capacity, !out.contains(capacity) { out.append(capacity) }
        }
        return out
    }

    /// The day's practice happened and the athlete said so (Q20): a practice log with an answer, that evening's
    /// reflection, or Tell about the practice. The schedule, a calendar title or a plan said ahead never confirm it.
    static func practiceConfirmed(on date: Date, calendar: Calendar = .current) -> Bool {
        let key = DayKey.of(date, calendar: calendar)
        if let logged = PracticeLogStore.log(on: key), logged.rpe != nil || logged.saidHard != nil { return true }
        if MindsetStore.reflection(on: date, calendar: calendar)?.hardness != nil { return true }
        let told = AthleteContext.signals(AthleteContextStore.all, on: date, calendar: calendar)
        return told.hardPractice || told.lightPractice
    }

    static func practiceIntensity(on date: Date, calendar: Calendar = .current) -> PracticeIntensity? {
        practiceRead(on: date, calendar: calendar)?.intensity
    }

    /// The day's practice as ATHLE knows it (phase 2.4): its intensity, and whether that came from the athlete
    /// (evening rating, practice log, Tell, the day's own answer) or only from the schedule / calendar title.
    /// "Didn't go" in the evening = no practice; a practice logged on a day without one scheduled counts.
    static func practiceRead(on date: Date, calendar: Calendar = .current) -> (intensity: PracticeIntensity, reported: Bool)? {
        let key = DayKey.of(date, calendar: calendar)
        let logged = PracticeLogStore.log(on: key)
        // The athlete's own word on the day ("What's on today?") wins over the schedule.
        let said = DayChoiceStore.answer(on: date, calendar: calendar).flatMap { $0.isAuto ? nil : $0 }
        if let said {
            guard said.choices.contains(.practice) else { return nil }
        } else {
            guard logged != nil || PracticeSchedule.hasPractice(on: date, calendar: calendar) else { return nil }
        }
        if logged == nil, EveningPractice.skipped(on: key, .day) { return nil }
        // That evening's reflection says how hard it was, when there is one;
        // before it, how hard the athlete said it would be.
        switch MindsetStore.reflection(on: date, calendar: calendar)?.hardness {
        case 3?, 4?: return (.hard, true)
        case 1?: return (.light, true)
        default:
            // The practice log's own effort (0–10, else its 1–5), when the athlete gave one.
            if let logged, let reported = PracticeReport.intensity(rpe: logged.rpe, hard: logged.rpe == nil ? logged.saidHard : nil) {
                return (reported, true)
            }
            if let said = said?.practice { return (said, true) }
            // What the athlete told ATHLE about that practice ("brutal", "barely ran").
            let told = AthleteContext.signals(AthleteContextStore.all, on: date, calendar: calendar)
            if told.hardPractice { return (.hard, true) }
            if told.lightPractice { return (.light, true) }
            // What the athlete said ahead about it ("hard practice tomorrow").
            if let expected = PracticeSchedule.expected(on: date, calendar: calendar) { return (expected, false) }
            // The calendar's own word for it ("Scrimmage", "Walkthrough"): expected, not reported.
            let character = ScheduleStore.imported.practices(on: date, calendar: calendar)
                .filter { !$0.cancelled }.compactMap { ScheduleClassifier.practiceCharacter(title: $0.title) }
            if character.contains(true) { return (.hard, false) }
            if character.contains(false) { return (.light, false) }
            return (.normal, false)
        }
    }

    /// The athlete's answer for that day, when they decided (nil: left to ATHLE).
    static func said(on date: Date, calendar: Calendar = .current) -> DayAnswer? {
        DayChoiceStore.answer(on: date, calendar: calendar).flatMap { $0.isAuto ? nil : $0 }
    }

    /// A game that day: the athlete's word first, then the competitions.
    static func gameOn(_ athlete: Athlete, date: Date, calendar: Calendar = .current) -> Bool {
        if let answer = Self.said(on: date, calendar: calendar) { return answer.choices.contains(.game) }
        return PlannedGame.of(athlete).contains { calendar.isDate($0.date, inSameDayAs: date) }
    }

    /// Opened and left again without a set: no training, no streak, nothing the plan rests from (N010, N017, N078). Workouts from
    /// Health and told ones have no sets either, but they happened.
    static func isOnlyOpened(_ session: Session) -> Bool {
        session.sets.isEmpty && !HealthWorkoutInbox.isImported(session) && !HealthWorkoutInbox.isTold(session)
    }

    /// The level every engine rule uses for this athlete (`TrainingExperience.level`): never the bare answer.
    static func experience(of athlete: Athlete, on date: Date = .now, calendar: Calendar = .current) -> TrainingExperience {
        TrainingExperience.effective(birthDate: athlete.birthDate, today: date,
                                     hasTrained: athlete.sessions.contains { $0.endedAt != nil && !isOnlyOpened($0) }, calendar: calendar)
    }

    /// ATHLE workouts finished before `date`'s day: a set logged, not stretching, not from a watch, not told. Counted only as far
    /// as the start rules ask (`StarterRules.learningWorkouts`): this runs for every plan, also with years of history.
    static func finishedWorkouts(_ sessions: [Session], before date: Date, calendar: Calendar = .current) -> Int {
        let day = calendar.startOfDay(for: date)
        var count = 0
        for session in sessions where session.startedAt < day && session.endedAt != nil && !session.sets.isEmpty {
            if HealthWorkoutInbox.isImported(session) || HealthWorkoutInbox.isTold(session) || SessionKinds.kind(of: session.clientId) == .mobility { continue }
            count += 1
            if count == StarterRules.learningWorkouts { break }
        }
        return count
    }

    /// The day the athlete joined (F312): the account's creation, or the oldest workout or check-in when that is earlier.
    static func joinDay(_ athlete: Athlete, calendar: Calendar = .current) -> Date {
        let oldest = [athlete.sessions.map(\.startedAt).min(), athlete.checkIns.map(\.date).min()].compactMap { $0 }.min()
        return JoinDay.of(createdAt: athlete.createdAt, oldestEntry: oldest, calendar: calendar)
    }

    /// Whether today's gym workout is the one done "right here", without equipment: said so today, or the very first one.
    static func rightHere(_ athlete: Athlete, sessions: [Session], date: Date, experience: TrainingExperience, daysToNextGame: Int?,
                          calendar: Calendar = .current) -> Bool {
        guard calendar.isDateInToday(date) else { return false }
        switch RightHereStore.place(on: DayKey.of(date, calendar: calendar), .day) {
        case .here?: return true
        case .gym?: return false
        case nil:
            // A focus picked on the gym page means the athlete is going there.
            guard !GymChoiceStore.pickedOnGymPage(on: date, calendar: calendar) else { return false }
            return StarterRules.startsRightHere(finishedWorkouts: finishedWorkouts(sessions, before: date, calendar: calendar), experience: experience,
                                                daysSinceJoining: JoinDay.daysSince(joinDay(athlete, calendar: calendar), today: date, calendar: calendar),
                                                daysToNextGame: daysToNextGame)
        }
    }

    /// What a logged session trained, from its exercises' profiles.
    /// A recovery or mobility session is part of resting, not a training day (`TrainingStreak`).
    static func countsAsTraining(_ session: Session, catalogue: Catalogue) -> Bool {
        !isOnlyOpened(session) && TrainingStreak.counts(session.sets.map { catalogue.item($0.itemSlug)?.planProfile }, minutes: session.minutes)
    }

    /// Whether anything demanding happened on a past day (`TrainingStreak`): a
    /// game, a logged practice, a scheduled practice not reported skipped and
    /// not a sick or head-injury day, or a session with real work (ATHLE's own,
    /// Health's or a told one). Mobility on a practice day leaves it a practice day.
    static func demandingDay(_ date: Date, athlete: Athlete, sessions: [Session], catalogue: Catalogue,
                             calendar: Calendar = .current) -> Bool {
        let key = DayKey.of(date, calendar: calendar)
        if PlannedGame.of(athlete).contains(where: { calendar.isDate($0.date, inSameDayAs: date) }) { return true }
        if sessions.contains(where: { calendar.isDate($0.startedAt, inSameDayAs: date) && countsAsTraining($0, catalogue: catalogue) }) {
            return true
        }
        if PracticeLogStore.log(on: key) != nil { return true }
        guard PracticeSchedule.hasPractice(on: date, calendar: calendar), !EveningPractice.skipped(on: key, .day) else { return false }
        let status = DayStatusStore.status(on: date, calendar: calendar)
        return status != .sick && status != .concussion
    }

    /// The one count of completed demanding days in a row before `date`, for the planner and the safety gate.
    static func demandingDaysInARow(_ athlete: Athlete, sessions: [Session], catalogue: Catalogue, before date: Date,
                                    calendar: Calendar = .current) -> Int {
        TrainingStreak.completedInARow(before: date, calendar: calendar) {
            demandingDay($0, athlete: athlete, sessions: sessions, catalogue: catalogue, calendar: calendar)
        }
    }

    /// Days with loaded lifting: logged strength sets, or a Health / told workout the athlete said worked their legs or
    /// upper body. Read for the easing-in sessions and for each lift's first weight after a break.
    static func strengthDays(_ sessions: [Session], catalogue: Catalogue) -> [Date] {
        sessions.filter { session in
            session.sets.contains { set in
                guard let profile = catalogue.item(set.itemSlug)?.planProfile else { return false }
                return profile.role == "primary" || profile.role == "secondary"
            } || (HealthWorkoutInbox.answer(for: session).map { !$0.cardio } ?? false
                  && HealthWorkoutInbox.regions(of: session).keys.contains { $0 == .lower || $0 == .upper })
        }.map(\.startedAt)
    }

    static func load(of session: Session, daysAgo: Int, catalogue: Catalogue) -> DayLoad {
        var capacities: [Capacity] = []
        var lower: String?
        var upper: String?
        var heavyLower = false
        var conditioningSeconds = 0
        // In the order they were done (first appearance), never a Set's order: the first main push or pull decides the
        // day's upper pattern, and a Set's order changes with each launch's hash seed (phase 2.2 determinism audit).
        var seen = Set<String>()
        let slugs = session.sets.map(\.itemSlug).filter { seen.insert($0).inserted }
        for slug in slugs {
            guard let item = catalogue.item(slug) else { continue }
            let p = item.planProfile
            if let top = item.qualities.max(by: { $0.value < $1.value }), top.value >= 0.7, let c = Capacity.fromQuality[top.key], !capacities.contains(c) {
                capacities.append(c)
            }
            if p.role == "primary" || p.role == "secondary" {
                if p.isLower, lower == nil { lower = ["hinge"].contains(p.pattern) ? "hinge" : "squat" }
                if p.isUpper, !p.isLower, upper == nil, ["push", "pull"].contains(p.pattern) { upper = p.pattern }
            }
            let loadedSets = session.sets.filter { $0.itemSlug == slug && ($0.weightKg ?? 0) > 0 }.count
            if RecentLoad.heavyLower(isLower: p.isLower, fatigue: p.fatigue, role: p.role, loadedSets: loadedSets) { heavyLower = true }
            if p.role == "conditioning" {
                conditioningSeconds += session.sets.filter { $0.itemSlug == slug }.reduce(0) { $0 + ($1.seconds ?? 30) }
            }
        }
        // A workout from Apple Health with no exercises: what the athlete said
        // it trained. Strength regions count as strength (very hard legs =
        // heavy legs); a run, a ride, or one not answered yet is conditioning.
        if slugs.isEmpty {
            let answer = HealthWorkoutInbox.answer(for: session)
            let strength = answer.map { $0.bands.keys.contains(.lower) || $0.bands.keys.contains(.upper) } ?? false
            if strength, let answer {
                heavyLower = WorkoutTagging.trainedBands(answer)[.lower] == .veryHard && !answer.cardio
                if answer.cardio { conditioningSeconds = session.minutes * 30; capacities = [.aerobic] }
                return DayLoad(daysAgo: daysAgo, capacities: capacities, heavyLower: heavyLower,
                               conditioningMinutes: conditioningSeconds / 60, sessionType: .gymDevelopment)
            }
            conditioningSeconds = session.minutes * 60
            capacities = [.aerobic]
        }
        return DayLoad(daysAgo: daysAgo, capacities: capacities, lowerPattern: lower, upperPattern: upper, heavyLower: heavyLower,
                       conditioningMinutes: conditioningSeconds / 60,
                       sessionType: slugs.count >= 6 ? .gymDevelopment : slugs.isEmpty ? .conditioning : .afterPractice)
    }

    static func recentLoad(_ athlete: Athlete, sessions: [Session], catalogue: Catalogue, before date: Date,
                           calendar: Calendar = .current) -> RecentLoad {
        let today = calendar.startOfDay(for: date)
        var days: [DayLoad] = []
        for daysAgo in 1...7 {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) else { continue }
            let practice = practiceRead(on: day, calendar: calendar)
            var load = DayLoad(daysAgo: daysAgo, practice: practice?.intensity,
                               game: gameOn(athlete, date: day, calendar: calendar), practiceReported: practice?.reported)
            for session in sessions where calendar.isDate(session.startedAt, inSameDayAs: day) && !isOnlyOpened(session) {
                let logged = self.load(of: session, daysAgo: daysAgo, catalogue: catalogue)
                load.capacities = Array(Set(load.capacities + logged.capacities)).sorted { $0.rawValue < $1.rawValue }
                load.lowerPattern = load.lowerPattern ?? logged.lowerPattern
                load.upperPattern = load.upperPattern ?? logged.upperPattern
                load.heavyLower = load.heavyLower || logged.heavyLower
                load.conditioningMinutes += logged.conditioningMinutes
                load.sessionType = load.sessionType ?? logged.sessionType
            }
            days.append(load)
        }
        // Workouts and practices the athlete told ATHLE about count like logged ones.
        for told in AthleteContext.pastLoads(AthleteContextStore.all, before: date, calendar: calendar) {
            guard let index = days.firstIndex(where: { $0.daysAgo == told.daysAgo }) else { continue }
            var load = days[index]
            load.capacities = Array(Set(load.capacities + told.capacities)).sorted { $0.rawValue < $1.rawValue }
            load.lowerPattern = load.lowerPattern ?? told.lowerPattern
            load.upperPattern = load.upperPattern ?? told.upperPattern
            load.heavyLower = load.heavyLower || told.heavyLower
            load.sessionType = load.sessionType ?? told.sessionType
            if load.practice == nil, let practice = told.practice, !PracticeSchedule.hasPractice(on: calendar.date(byAdding: .day, value: -told.daysAgo, to: today) ?? today, calendar: calendar) {
                load.practice = practice
            }
            days[index] = load
        }
        return RecentLoad(days: days)
    }

    /// Today (or another day this week) as the engine sees it.
    static func trainingDay(_ athlete: Athlete, sessions: [Session], catalogue: Catalogue, date: Date = .now,
                            plannedGymDay: Bool, gymDraft: GymChoiceStore.Choice? = nil, calendar: Calendar = .current) -> TrainingDay? {
        guard let active = athlete.activeSport else { return nil }
        let sport = catalogue.sportsBySlug[active.sportSlug] ?? allSportsBySlug[active.sportSlug]
        let isToday = calendar.isDateInToday(date)
        let day = calendar.startOfDay(for: date)
        let planned = PlannedGame.of(athlete)
        let games = planned.map { calendar.startOfDay(for: $0.date) }
        let next = games.filter { $0 > day }.min().flatMap { calendar.dateComponents([.day], from: day, to: $0).day }
        let last = games.filter { $0 < day }.max().flatMap { calendar.dateComponents([.day], from: $0, to: day).day }

        var readiness: ReadinessLevel = .normal
        var causes: Set<ReadinessCause> = [.checkIn]
        var soreLegs = false
        // What the athlete told ATHLE (tired legs, sprint-heavy practice, temporary equipment or time).
        let context = AthleteContextStore.signals(on: date)
        var pain: Set<PainArea> = []
        var reflection: ReflectionSignal?
        if isToday {
            // "Train as planned instead" chosen today: full readiness (pain
            // and illness are still handled on their own).
            if !ReadinessOverride.isOn(date, calendar: calendar) {
                let decided = DailyLoop.decided(athlete)
                readiness = ReadinessLevel(decided?.level)
                causes = decided?.causes ?? causes
            }
            // "Not sure if you're ill? … until then today stays light" (DATA-UNKNOWN-04): the rule said so, the plan didn't
            // hear it (stage 1C). The usual lighter day, also over "Train as planned instead".
            if IllnessStore.answer(on: date, calendar: calendar) == .unsure {
                if readiness > .belowNormal { causes = [.maybeIll] } else if readiness == .belowNormal { causes.insert(.maybeIll) }
                readiness = min(readiness, .belowNormal)
            }
            if let checkIn = AthleteStats.todaysCheckIn(athlete) { soreLegs = checkIn.soreness >= 5 }
            if context.lowerFatigue >= 2 { soreLegs = true }
            pain = TodaysPain.areas(now: date)
            if let yesterday = calendar.date(byAdding: .day, value: -1, to: day), let last = MindsetStore.reflection(on: yesterday, calendar: calendar) {
                reflection = ReflectionSignal(dayFelt: last.hardness, bodyFelt: last.body)
            }
        }
        // Completed demanding days in a row, up to yesterday (`TrainingStreak`, shared with the gate).
        let inARow = demandingDaysInARow(athlete, sessions: sessions, catalogue: catalogue, before: day, calendar: calendar)
        // Days told ahead (Tell ATHLE: "holiday Friday until Monday") count on their own day.
        let status = isToday ? DayStatusStore.status() : DayStatusStore.status(on: date, calendar: calendar)
        let said = Self.said(on: date, calendar: calendar)
        let gameToday = said.map { $0.choices.contains(.game) } ?? games.contains(day)
        let moment = PrepMoment.at(date, gameToday: gameToday)
        let custom = PlanCustomizationStore.load()
        let experience = Self.experience(of: athlete, on: date, calendar: calendar)
        var built = TrainingDay(
            date: date,
            phase: PhaseCalculator.phase(today: date, seasonStart: active.seasonStart, seasonEnd: active.seasonEnd),
            age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: date),
            experience: experience,
            demands: SportDemandsTable.demands(sport: sport, position: active.positionSlug),
            goals: goals(),
            practice: practiceIntensity(on: date, calendar: calendar).map { isToday || said != nil || PracticeSchedule.expected(on: date, calendar: calendar) != nil ? $0 : .normal },
            gameToday: gameToday,
            daysToNextGame: next,
            daysSinceLastGame: last,
            readiness: readiness,
            soreLegs: soreLegs,
            painAreas: pain,
            illnessReturnDay: isToday ? IllnessReturn.day(on: date, calendar: calendar) : nil,
            examOrLongDay: ScheduleStore.isExamWeek(date, calendar: calendar) || SchoolHours.isLongDay(date, calendar: calendar),
            daysTrainedInARow: inARow,
            availableMinutes: custom.settings.effectiveMinutesPerSession,
            recent: recentLoad(athlete, sessions: sessions, catalogue: catalogue, before: date, calendar: calendar),
            reflection: reflection,
            plannedGymDay: plannedGymDay,
            travelling: status == .travel || status == .holiday,
            beforeSession: moment == .beforePractice,
            evening: moment == .evening,
            twin: twinSteers(athlete, date: date, calendar: calendar),
            said: said?.engineChoices ?? []
        )
        // The week put its strength session on a practice day: after practice it's the real thing.
        built.strengthAfterPractice = plannedGymDay && built.practice != nil
        // Taper: the next tournament or meet (not a weekly game) within ten days.
        built.daysToKeyEvent = planned
            .filter { $0.kind != .game }
            .map { calendar.startOfDay(for: $0.date) }
            .filter { $0 > day }
            .min()
            .flatMap { calendar.dateComponents([.day], from: day, to: $0).day }
        built.context = context
        built.readinessCauses = causes
        // Optional extra sessions paused after a few weren't done, or for as long as the athlete's answer says.
        built.optionalPaused = !plannedGymDay && OptionalSessionStore.paused(on: date, sessions: sessions, calendar: calendar)
        // An area whose pain the athlete said is gone comes back over ten days (`PainReturn`).
        built.painReturn = PainFollowUp.returning(on: date, calendar: calendar)
        // The first two strength sessions for a new lifter or after 14+ days
        // without one are a bit lighter (twin priors step 5; only adds caution).
        // Loaded lifting only: logged strength sets, or a Health / told workout the
        // athlete said worked their legs or upper body (HIIT or core alone isn't it).
        // Today only: days ahead aren't marked before the sessions in between happen.
        let strengthDays = Self.strengthDays(sessions, catalogue: catalogue)
        built.gymComeback = isToday && TrainingDay.isComeback(strengthDays: strengthDays, before: date, calendar: calendar)
        built.hasTrainedBefore = !strengthDays.isEmpty
        // The first days and workouts (`StarterRules`): only ever shorter or lighter.
        built.finishedWorkouts = finishedWorkouts(sessions, before: date, calendar: calendar)
        built.seasonUnknown = SeasonAnswer.isUnknown()
        built.joinedToday = calendar.isDate(joinDay(athlete, calendar: calendar), inSameDayAs: date)
        built.rightHere = gymDraft == nil && Self.rightHere(athlete, sessions: sessions, date: date, experience: experience, daysToNextGame: next, calendar: calendar)
        // The sport's own words for the reasons ("Race tomorrow — legs stay fresh").
        let words = SportLanguage.of(active.sportSlug, format: active.formatSlug)
        built.event = words.event
        built.events = words.events
        built.eventPast = words.past
        built.practiceWord = words.practice
        // The day's kind of practice (on snow, dry land…): what it already trains.
        if built.practice != nil, let kind = PracticeSchedule.kind(on: date, sport: words, calendar: calendar) {
            built.practiceCovers = kind.covers == .sport ? nil : kind.covers
            built.practiceKindNoun = kind.noun
        }
        if built.practice != nil { built.practiceConfirmed = practiceConfirmed(on: date, calendar: calendar) }
        // The week behind the session (`WeekBalance`): a hard run or game still in the legs, pulling
        // behind pushing, regions at the week's set ceiling. Read from the same history as the advisor.
        let history = GymHistoryBuilder.history(athlete, catalogue: catalogue, now: isToday ? .now : date, calendar: calendar)
        built.legCardio = history.legCardio
        built.pullBehind = history.sides.pullBehind
        built.pushUpsThisWeek = history.sides.pushUps > 0
        built.setsFull = WeekBalance.fullRegions(history.groupSets, stage: built.stage, phase: built.phase)
        // The lighter week of the cycle, counted from the week the athlete started (the same rule the week view uses).
        if let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start {
            built.deloadWeek = Deload.isDeloadWeek(weekStart: weekStart, anchor: athlete.createdAt, phase: built.phase, calendar: calendar)
        }
        // A gym day: what to train and for how long — the athlete's pick, or the advisor's.
        var gym = GymHistoryBuilder.request(athlete, day: built, catalogue: catalogue, draft: gymDraft, calendar: calendar).0
        built.gymLengthChosen = (gymDraft ?? GymChoiceStore.choice(on: date, calendar: calendar))?.length != nil || GymChoiceStore.lastLength != nil
        // Told "only 30 minutes": the session is composed for the length that
        // fits (anchors first), not a longer one cut off at the end.
        if let told = context.minutes, gym.length.minutes > told {
            gym.length = GymLength.allCases.filter { $0.minutes <= told }.max { $0.minutes < $1.minutes } ?? .quick
        } else if let told = context.minutes, told >= GymLength.full.minutes {
            // "Plenty of time Saturday": room for the full session.
            gym.length = .full
        }
        built.gym = gym
        return built
    }

    /// What the athlete's twin has found that changes training (TwinSteer):
    /// the same analysis the Academy shows, read by the planner. It describes
    /// the athlete, not the date, so it is worked out once per day (and per
    /// change in the data it reads) and every day of the week reuses it.
    private static var twinCache: (key: String, decisions: [TwinAgent.Decision])?

    static func twinSteers(_ athlete: Athlete, date: Date, calendar: Calendar = .current) -> Set<TwinSteer> {
        TwinAgent.steers(twinDecisions(athlete, calendar: calendar))
    }

    /// The twin agent's decisions for today (`TwinAgent`): what it changes and why, in the athlete's own numbers.
    /// The workout shows the ones behind today's reasons (`TwinAgent.lines`).
    static func twinDecisions(_ athlete: Athlete, calendar: Calendar = .current) -> [TwinAgent.Decision] {
        let now = Date.now
        let todayStart = calendar.startOfDay(for: now)
        // Sessions before today only: today's own workout doesn't reshape itself.
        let earlier = athlete.sessions.filter { $0.startedAt < todayStart }.count
        let games = PlannedGame.of(athlete).map { DayKey.of($0.date, calendar: calendar) }.sorted().joined(separator: ",")
        let key = [DayKey.of(now, calendar: calendar), "\(earlier)", "\(athlete.checkIns.count)", games,
                   "\(MindsetStore.reflections.count)", "\(PracticeLogStore.logs.count)", "\(BenchmarkStore.results.count)",
                   "\(HealthWorkoutInbox.revision)", "\(MeasuredSleepStore.all().count)", "\(AcademyStore.load().knowledgeHidden?["body.flat"] == nil)",
                   AthleteStats.todaysCheckIn(athlete).map { "\($0.soreness)\($0.energy)\($0.stress)\($0.sleepQuality)" } ?? ""].joined(separator: "|")
        if let twinCache, twinCache.key == key { return twinCache.decisions }
        let state = AcademyStore.load()
        let input = TwinInputBuilder.input(athlete: athlete, state: state, now: now, calendar: calendar)
        let insights = TwinAnalysis.report(input, calendar: calendar).insights
        // The body steer needs the athlete's own answers too: one-tap and usual-filled energy never count.
        let energies = athlete.checkIns
            .filter { !OneTapCheckIns.isWholeDay($0.date, calendar: calendar) && !OneTapCheckIns.items(on: $0.date, calendar: calendar).contains("energy") }
            .map { (date: $0.date, value: $0.energy) }
        // "It's not true for me": the plan stops using it, as the app says when the line is hidden.
        let flat = state.knowledgeHidden?["body.flat"] == nil && HeartSignals.flat(HeartStore.morning(now: now, calendar: calendar), energies: energies, now: now, calendar: calendar)
        let nights = input.mornings.compactMap { morning in morning.sleepHours.map { (date: morning.date, hours: $0) } }
        let decisions = TwinAgent.decide(TwinAgent.Input(insights: insights, nights: nights, bodyFlat: flat, now: now), calendar: calendar)
        twinCache = (key, decisions)
        return decisions
    }

    static func kit(_ athlete: Athlete, catalogue: Catalogue, date: Date, recent: RecentLoad, calendar: Calendar = .current) -> AthleteKit {
        let active = athlete.activeSport
        let sport = active.flatMap { catalogue.sportsBySlug[$0.sportSlug] ?? allSportsBySlug[$0.sportSlug] }
        let age = PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: date)
        // The athlete's own calendar day: the same picks all day long, and the
        // same session whether it is asked for at 07:00 or at 23:00.
        let day = DayKey.of(date, calendar: calendar)
        // The 7 days before today: jumps already landed come off the weekly cap,
        // and yesterday's exercises step back so sessions vary. Today's own
        // sessions don't count, so the workout doesn't change once it's started.
        let dayStart = calendar.startOfDay(for: date)
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: dayStart) ?? dayStart.addingTimeInterval(-7 * 86_400)
        let dayAgo = calendar.date(byAdding: .day, value: -1, to: dayStart) ?? dayStart.addingTimeInterval(-86_400)
        var landed = 0, landedYesterday = 0
        var recentSlugs: Set<String> = []
        for session in athlete.sessions where session.startedAt >= weekAgo && session.startedAt < dayStart {
            for set in session.sets {
                if session.startedAt >= dayAgo { recentSlugs.insert(set.itemSlug) }
                guard let group = catalogue.item(set.itemSlug)?.planProfile.group, group.hasPrefix("jump") else { continue }
                landed += set.contacts ?? set.reps ?? 0
                if session.startedAt >= dayAgo { landedYesterday += set.contacts ?? set.reps ?? 0 }
            }
        }
        let cap = experience(of: athlete, on: date, calendar: calendar).contactCap(PlanGenerator.weeklyContactCap(age: age))
        // Equipment: on the road only what needs none.
        // No gym that day (told ahead or travelling): bodyweight only.
        let travelling = DayStatusStore.status(on: date) == .travel || DayStatusStore.status(on: date) == .holiday || NoGymDays.contains(date)
        // Equipment told for these days ("hotel has dumbbells and a bench") wins
        // over both; the usual setup returns by itself after the last day.
        let context = AthleteContextStore.signals(on: date)
        let equipment = context.equipment ?? (travelling ? ["none"] : Set(athlete.equipmentAvailable))
        var kit = AthleteKit(catalogue: catalogue, sport: sport, positionSlug: active?.positionSlug, formatSlug: active?.formatSlug,
                             equipment: equipment, trainsUnderCoach: athlete.trainsUnderCoach,
                             avoidSlugs: recentSlugs, contactsLeft: max(0, cap - landed),
                             seed: PlanVariant.seed("\(athlete.id)-\(day)"))
        // A real jump block yesterday (20+ landings): jumps wait 48 hours (Part 2, A10).
        kit.jumpedYesterday = landedYesterday >= 20 || context.jumpedYesterday
        return kit
    }

    /// The session the engine builds for `type` on `date` (nil: rest, or
    /// no V6 content yet). `requested` is what the athlete opened.
    /// Built sessions, by everything they depend on: a screen asks for the
    /// same session many times per render, and a build isn't free.
    private static var cache: [String: (at: Date, session: GeneratedSession?)] = [:]

    /// What the athlete said about practice today and in the seven days the plan reads.
    private static func practiceFingerprint(before date: Date, calendar: Calendar) -> String {
        (0...7).compactMap { back -> String? in
            guard let day = calendar.date(byAdding: .day, value: -back, to: date) else { return nil }
            let key = DayKey.of(day, calendar: calendar)
            if EveningPractice.skipped(on: key, .day) { return "\(back)x" }
            return PracticeLogStore.log(on: key).map { "\(back):\($0.rpe ?? -1),\($0.saidHard ?? -1)" }
        }.joined(separator: ";")
    }

    private static func fingerprint(_ requested: SessionType?, athlete: Athlete, sessions: [Session], catalogue: Catalogue,
                                    date: Date, plannedGymDay: Bool, calendar: Calendar = .current) -> String {
        let checkIn = AthleteStats.todaysCheckIn(athlete)
        let answers = checkIn.map { "\($0.sleepQuality),\($0.sleepHours ?? -1),\($0.soreness),\($0.energy),\($0.stress)" } ?? "none"
        return [requested?.rawValue ?? "auto", "\(plannedGymDay)", DayKey.of(date, calendar: calendar),
                "\(catalogue.itemsBySlug.count)", answers, "\(sessions.count)", PlannedGame.of(athlete).map { "\(Int($0.date.timeIntervalSince1970))\($0.kind.rawValue)" }.sorted().joined(separator: ","),
                (IllnessStore.answer(on: date, calendar: calendar)?.rawValue ?? "") + (IllnessReturn.day(on: date, calendar: calendar).map(String.init) ?? ""),
                "\(ScheduleStore.isExamWeek(date, calendar: calendar))\(PainStore.report()?.level.rawValue ?? "")",
                DayStatusStore.status(on: date, calendar: calendar).rawValue + "\(NoGymDays.contains(date, calendar: calendar))", "\(ReadinessOverride.isOn(date, calendar: calendar))", TodaysPain.areas().map(\.rawValue).sorted().joined(),
                PainFollowUp.returning(on: date, calendar: calendar).map { "\($0.key.rawValue)\($0.value)" }.sorted().joined(),
                Struggles.selected.map(\.rawValue).joined(), experience(of: athlete, on: date, calendar: calendar).rawValue,
                "\(finishedWorkouts(sessions, before: date, calendar: calendar))\(SeasonAnswer.isUnknown())\(RightHereStore.place(on: DayKey.of(date, calendar: calendar), .day)?.rawValue ?? "")",
                "\(PracticeSchedule.hasPractice(on: date, calendar: calendar))",
                // Practices logged or skipped: one tap ("Hard", "Didn't go") changes today's plan at once, not after two minutes.
                practiceFingerprint(before: date, calendar: calendar),
                DayChoiceStore.answer(on: date, calendar: calendar)?.encoded ?? "auto",
                "\(MindsetStore.reflections.first?.day ?? "")\(MindsetStore.reflections.first?.hardness ?? 0)\(MindsetStore.reflections.first?.body ?? 0)",
                athlete.activeSport.map { "\($0.sportSlug)\($0.positionSlug ?? "")\($0.seasonStart.timeIntervalSince1970)\($0.seasonEnd.timeIntervalSince1970)\(PreSeasonStore.start?.timeIntervalSince1970 ?? 0)" } ?? "",
                athlete.equipmentAvailable.sorted().joined(), "\(PlanVariant.current)",
                GymChoiceStore.fingerprint(on: date, calendar: calendar), "\(MeasuredSleepStore.all().count)", "\(HealthWorkoutInbox.revision)", "\(AthleteContextStore.revision)",
                // The week's pushing vs pulling and sets per muscle (`WeekBalance`) read these.
                "\(PushUpStore.load().total)", "\(sessions.reduce(0) { $0 + $1.sets.count })",
                // The day's kind of practice (on snow, dry land) changes the plan.
                PracticeSchedule.kind(on: date, sport: SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug),
                                      calendar: calendar)?.name ?? "",
                twinSteers(athlete, date: date, calendar: calendar).map(\.rawValue).sorted().joined(),
                OptionalSessionStore.fingerprint].joined(separator: "|")
    }

    /// Nil on a day training is held (`TrainingGate`): nothing that is offered for today can miss a reported illness or a
    /// head knock. `offered: false` is only for the week plan's own calculation, which asks the same rules day by day.
    static func session(_ requested: SessionType?, athlete: Athlete, sessions: [Session], catalogue: Catalogue,
                        date: Date = .now, plannedGymDay: Bool, offered: Bool = true) -> GeneratedSession? {
        let built = composed(requested, athlete: athlete, sessions: sessions, catalogue: catalogue, date: date, plannedGymDay: plannedGymDay)
        guard offered, Calendar.current.isDateInToday(date), let built else { return built }
        // Asked for training while ill: nothing takes its place. Easy mobility is there for whoever asks for it.
        if let requested, requested != .recovery, requested != .mobility, let hold = trainingHold(),
           hold.reason == .illness || hold.reason == .sick { return nil }
        return allowedToday(built, athlete: athlete, catalogue: catalogue)
    }

    /// Whether training is held right now, for every screen that offers, starts or carries on a workout.
    static func trainingHold() -> TrainingHold? {
        let evaluation = PlanningRules.evaluate(PlanningRules.healthContext(), disabled: Set(KnowledgeReleaseStore.current.disabledRules))
        return TrainingGate.hold(evaluation, sickToday: DayStatusStore.status() == .sick)
    }

    /// A workout checked again with what ATHLE knows at this moment: asked when it's offered, when it starts, when it's
    /// carried on and whenever the athlete tells something in between. Works offline: only this phone's own answers.
    static func startCheck(_ items: [GeneratedPlannedItem], decision: SessionDecision?, coach: Bool = false, done: Set<Int> = [],
                           athlete: Athlete, catalogue: Catalogue) -> StartCheck {
        TrainingGate.check(items, type: decision?.sessionType, source: coach ? .coach : decision == nil ? .own : .engine,
                           hold: trainingHold(), hurting: TodaysPain.areas(),
                           easing: PainFollowUp.returning().filter { !TodaysPain.areas().contains($0.key) },
                           age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now), trainsUnderCoach: athlete.trainsUnderCoach,
                           done: done, catalogue: catalogue)
    }

    /// Why a performance test isn't done today (nil: it may be), asked like every workout (S5).
    static func testRefusal(_ test: BenchmarkTest) -> StartCheck? {
        TestGate.refusal(test.id, hold: trainingHold(), hurting: TodaysPain.areas(), easing: PainFollowUp.returning())
    }

    /// The offered workout when training is held: nil, or the easy movement that's left of it.
    private static func allowedToday(_ session: GeneratedSession, athlete: Athlete, catalogue: Catalogue) -> GeneratedSession? {
        guard trainingHold() != nil else { return session }
        let check = startCheck(session.items, decision: session.decision, athlete: athlete, catalogue: catalogue)
        guard !check.isBlocked else { return nil }
        guard !check.leftOut.isEmpty else { return session }
        var easy = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                    estimatedMinutes: session.estimatedMinutes, items: session.items.indices.filter { check.leftOut[$0] == nil }.map { session.items[$0] },
                                    slot: session.slot, decision: session.decision)
        easy.explanation = session.explanation
        return easy
    }

    /// What pain does to the next target of `item` (N6), from the athlete's own reports.
    static func painProgression(_ item: CatalogueItem?) -> PainProgression {
        PainProgression.of(item, hurting: TodaysPain.areas(), easing: PainFollowUp.returning(),
                           reports: (PainStore.all() + PainStore.cleared()).map { PainReturn.Report(day: $0.day, areas: Set($0.areas)) })
    }

    private static func composed(_ requested: SessionType?, athlete: Athlete, sessions: [Session], catalogue: Catalogue,
                                 date: Date, plannedGymDay: Bool) -> GeneratedSession? {
        let key = fingerprint(requested, athlete: athlete, sessions: sessions, catalogue: catalogue, date: date, plannedGymDay: plannedGymDay)
        if let hit = cache[key], Date.now.timeIntervalSince(hit.at) < 120 { return hit.session }
        let built = build(requested, athlete: athlete, sessions: sessions, catalogue: catalogue, date: date, plannedGymDay: plannedGymDay)
        if cache.count > 40 { cache.removeAll() }
        cache[key] = (.now, built)
        return built
    }

    private static func build(_ requested: SessionType?, athlete: Athlete, sessions: [Session], catalogue: Catalogue,
                              date: Date, plannedGymDay: Bool) -> GeneratedSession? {
        guard isAvailable(catalogue),
              let day = trainingDay(athlete, sessions: sessions, catalogue: catalogue, date: date, plannedGymDay: plannedGymDay) else { return nil }
        let decision = SessionPlanner.decide(day, requested: requested)
        guard decision.sessionType != .rest else { return nil }
        var session = SessionBuilder.build(decision, day: day, kit: kit(athlete, catalogue: catalogue, date: date, recent: day.recent))
        session.slot = nil
        return session.items.isEmpty ? nil : session
    }

    /// The engine's view of today right now, to check a swap or an addition (phase 2.5). Never cached: pain
    /// told after the workout was planned, a new check-in or a changed kit count at the moment of the swap.
    /// The session type is the planned one, decided again with today's facts.
    static func substitutionCheck(athlete: Athlete, catalogue: Catalogue, requested: SessionType?) -> SubstitutionCheck? {
        guard isAvailable(catalogue),
              let day = trainingDay(athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true) else { return nil }
        let decision = SessionPlanner.decide(day, requested: requested ?? .gymDevelopment)
        return SubstitutionCheck(decision: decision, day: day, kit: kit(athlete, catalogue: catalogue, date: .now, recent: day.recent))
    }

    /// Today's decision on its own (for Home's "why" and rest days).
    static func decision(athlete: Athlete, sessions: [Session], catalogue: Catalogue, plannedGymDay: Bool) -> (SessionDecision, TrainingDay)? {
        guard let day = trainingDay(athlete, sessions: sessions, catalogue: catalogue, plannedGymDay: plannedGymDay) else { return nil }
        return (SessionPlanner.decide(day), day)
    }

    /// The athlete's own version of a workout, for that day: theirs, exactly as they made it, unless they said they have less
    /// time or other equipment than it needs. Then that day gets one that fits, and theirs stays saved.
    static func ownVersion(_ slot: PlanSlot, on date: Date, catalogue: Catalogue) -> CustomWorkout? {
        guard let mine = PlanCustomizationStore.load().workout(for: slot) else { return nil }
        // Without the exercises nothing else could be built.
        guard isAvailable(catalogue) else { return mine }
        let told = AthleteContextStore.signals(on: date)
        return mine.fits(minutes: told.minutes, equipment: told.equipment ?? (NoGymDays.contains(date) ? ["none"] : nil), catalogue: catalogue) ? mine : nil
    }

    /// The workout built in place of their own version says so.
    static func insteadOfOwn(_ session: GeneratedSession?, _ slot: PlanSlot?, on date: Date, catalogue: Catalogue) -> GeneratedSession? {
        guard var session, let slot, PlanCustomizationStore.load().workout(for: slot) != nil,
              ownVersion(slot, on: date, catalogue: catalogue) == nil else { return session }
        session.explanation?.setOwnAside()
        return session
    }

    /// The athlete's own version of a workout wins; then the engine; then the old builder.
    static func workout(_ mode: WorkoutMode, athlete: Athlete, sessions: [Session], catalogue: Catalogue,
                        context: WorkoutModeContext, plannedGymDay: Bool) -> GeneratedSession? {
        if let mine = ownVersion(.mode(mode), on: .now, catalogue: catalogue), !mine.items.isEmpty {
            return allowedToday(mine.session(date: .now, catalogue: catalogue), athlete: athlete, catalogue: catalogue)
        }
        let type: SessionType
        switch mode {
        case .afterPractice: type = .afterPractice
        case .gymDay: type = .gymDevelopment
        case .mobility: type = .mobility
        case .travel: type = .travel
        }
        if let built = session(type, athlete: athlete, sessions: sessions, catalogue: catalogue, plannedGymDay: plannedGymDay) {
            return insteadOfOwn(built, .mode(mode), on: .now, catalogue: catalogue)
        }
        return isAvailable(catalogue) ? nil
            : WorkoutModeBuilder.build(mode, context).flatMap { allowedToday($0, athlete: athlete, catalogue: catalogue) }
    }

    /// Today's training is done — one answer for Home, the Workout tab, the Watch and the widgets (`DayDone`). Stretching counts
    /// only when "something light" was the day's plan (B220); an easy run leaves a planned strength workout open (decision 11);
    /// a workout that was only opened never counts.
    static func workoutDone(_ athlete: Athlete, calendar: Calendar = .current) -> Bool {
        let finished = athlete.sessions
            .filter { calendar.isDateInToday($0.startedAt) && $0.endedAt != nil && !isOnlyOpened($0) }
            .map { session -> DayDone.Finished in
                if SessionKinds.kind(of: session.clientId) == .mobility { return DayDone.Finished(kind: .mobility, minutes: session.minutes) }
                let cardio = HealthWorkoutInbox.isImported(session) && !HealthWorkoutInbox.isTold(session)
                    && WorkoutTagging.kind(ofActivity: HealthWorkoutInbox.activity(of: session)) == .cardio
                return DayDone.Finished(kind: cardio ? .cardio : .workout, minutes: session.minutes,
                                        effort: HealthWorkoutInbox.answer(for: session)?.rating ?? session.sessionRPE)
            }
        let said = Self.said(on: .now, calendar: calendar)?.choices ?? []
        let planned = PlanStore.shared.thisWeek?.sessions.contains { calendar.isDateInToday($0.date) } ?? false
        return DayDone.isDone(finished, lightWasThePlan: said.contains(.light) && !said.contains(.gym), strengthPlanned: planned)
    }

    /// Today's main workout: one decision for Home, the Workout tab, the
    /// Watch and the widgets, so every screen shows the same session (owner,
    /// 2026-11-26: "one brain"). Nil: no added training today (rules, sick,
    /// a game, a rest day the athlete chose). Callers add only their own extras
    /// (the Workout tab offers mobility on a rest day; Home shows "Training done").
    static func todaysPick(athlete: Athlete, sessions: [Session]? = nil, week: GeneratedWeek?, catalogue: Catalogue,
                           calendar: Calendar = .current) -> (mode: WorkoutMode, session: GeneratedSession)? {
        let sessions = sessions ?? athlete.sessions
        let status = DayStatusStore.status()
        let said = Self.said(on: .now, calendar: calendar)
        guard status != .sick, status != .concussion, !gameOn(athlete, date: .now, calendar: calendar),
              said?.choices.contains(.rest) != true, !BusyDays.contains(.now, calendar: calendar) else { return nil }
        // The safety rules first (e.g. head pain: no added training anywhere).
        guard PlanningRules.today(athlete, sessions: sessions).decision.allowsAddedTraining else { return nil }
        let planned = week?.sessions.first { calendar.isDateInToday($0.date) }
        let context = modeContext(athlete, catalogue: catalogue)
        // Old packs without exercise profiles: the previous builder, with today's pain and readiness.
        func old(_ session: GeneratedSession) -> GeneratedSession {
            if session.decision != nil { return session }
            let safe = TodaysPain.apply(session, athlete: athlete, catalogue: catalogue)
            // "Not sure if you're ill" keeps the lighter day, also over the full version chosen earlier (S10).
            guard !ReadinessOverride.isOn(.now, calendar: calendar) || IllnessStore.answer() == .unsure, let band = DailyLoop.todayBand(athlete) else { return safe }
            return ReadinessApplier.apply(to: safe, band: band).session
        }
        func built(_ mode: WorkoutMode) -> (mode: WorkoutMode, session: GeneratedSession)? {
            workout(mode, athlete: athlete, sessions: sessions, catalogue: catalogue, context: context,
                    plannedGymDay: planned != nil).map { (mode: mode, session: old($0)) }
        }
        // "Something light" (and no gym): mobility, whatever else the day holds.
        if let said, said.choices.contains(.light), !said.choices.contains(.gym) { return built(.mobility) }
        if status == .travel || status == .holiday { return built(.travel) }
        // A practice day: after-practice work only with a reason — a gym day the week plan put here or the athlete
        // asking for the gym; otherwise the engine decides (practice alone is the day's training, or recovery).
        // The Workout tab's "After practice" is the athlete's explicit ask and goes through the same engine.
        if PracticeSchedule.hasPractice(on: .now, calendar: calendar) {
            if planned != nil || said?.choices.contains(.gym) == true { return built(.afterPractice) }
            if isAvailable(catalogue) {
                return session(nil, athlete: athlete, sessions: sessions, catalogue: catalogue, plannedGymDay: false)
                    .map { (mode: WorkoutMode.afterPractice, session: $0) }
            }
            return built(.afterPractice)
        }
        // The athlete's own version of this gym day stays exactly theirs, as long as it fits what they said about today.
        if let planned, let slot = planned.slot, ownVersion(.gym(slot), on: .now, catalogue: catalogue) != nil {
            return (mode: WorkoutMode.gymDay, session: old(planned))
        }
        // The engine decides: a development day, a primer before a game, recovery, conditioning, or rest.
        if isAvailable(catalogue) {
            let pick = session(nil, athlete: athlete, sessions: sessions, catalogue: catalogue, plannedGymDay: planned != nil)
            // A free day's extra conditioning is an offer, not the plan: remember it, so offers that keep going undone pause.
            if planned == nil, let type = pick?.decision?.sessionType, type == .conditioning {
                OptionalSessionStore.recordOffer(type, calendar: calendar)
            }
            return insteadOfOwn(pick, planned?.slot.map { .gym($0) }, on: .now, catalogue: catalogue).map { (mode: WorkoutMode.gymDay, session: $0) }
        }
        return planned.map { (mode: WorkoutMode.gymDay, session: old($0)) }
    }

    /// The gym workout the gym page would start with this choice. Nothing is saved: opening, trying and closing the page leaves
    /// today's plan and every later day as they were (B093).
    static func gymPreview(_ choice: GymChoiceStore.Choice, athlete: Athlete, catalogue: Catalogue) -> GeneratedSession? {
        guard isAvailable(catalogue),
              let day = trainingDay(athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true, gymDraft: choice) else { return nil }
        let decision = SessionPlanner.decide(day, requested: .gymDevelopment)
        guard decision.sessionType != .rest else { return nil }
        let session = SessionBuilder.build(decision, day: day, kit: kit(athlete, catalogue: catalogue, date: .now, recent: day.recent))
        return session.items.isEmpty ? nil : allowedToday(session, athlete: athlete, catalogue: catalogue)
    }

    /// The Watch and the widgets: just the session of `todaysPick`.
    static func todaysWorkout(athlete: Athlete, week: GeneratedWeek?, catalogue: Catalogue, calendar: Calendar = .current) -> GeneratedSession? {
        todaysPick(athlete: athlete, week: week, catalogue: catalogue, calendar: calendar)?.session
    }

    /// What the older workout builders need to know about the athlete today.
    static func modeContext(_ athlete: Athlete, catalogue: Catalogue, calendar: Calendar = .current) -> WorkoutModeContext {
        let gameToday = PlannedGame.of(athlete).contains { calendar.isDateInToday($0.date) }
        return WorkoutModeContext(
            catalogue: catalogue, sport: athlete.activeSport.flatMap { allSportsBySlug[$0.sportSlug] },
            positionSlug: athlete.activeSport?.positionSlug, formatSlug: athlete.activeSport?.formatSlug,
            equipment: Set(athlete.equipmentAvailable), trainsUnderCoach: athlete.trainsUnderCoach,
            age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now), struggles: Struggles.selected,
            prepMoment: PrepMoment.at(.now, gameToday: gameToday)
        )
    }
}

/// One moment's eligibility check for swaps and additions: the same rules the plan was built with.
struct SubstitutionCheck {
    let decision: SessionDecision
    let day: TrainingDay
    let kit: AthleteKit

    /// Replacements that do the same job and pass every rule, best first (empty = none fits today).
    func options(for slug: String, in session: Set<String>) -> [CatalogueItem] {
        Substitution.options(for: slug, sessionSlugs: session, decision: decision, day: day, kit: kit)
            .options.compactMap { kit.catalogue.item($0.slug) }
    }

    /// Why `item` may not replace `original` now, or nil when it may.
    func refusal(replacing original: String, with item: CatalogueItem, in session: Set<String>) -> SwapRefusal? {
        let refusals = Substitution.refusals(item, replacing: kit.catalogue.item(original), sessionSlugs: session,
                                             decision: decision, day: day, kit: kit)
        return refusals.first(where: \.isSafety) ?? refusals.first
    }

    /// The safety reason that keeps the athlete from adding `item` on their own, or nil.
    func additionBlocked(_ item: CatalogueItem) -> IneligibleReason? {
        Substitution.additionBlocked(item, decision: decision, day: day, kit: kit)
    }
}
