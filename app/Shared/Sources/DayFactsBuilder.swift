import Foundation
import SwiftData

/// Fills `DayFacts` from the stores that exist (#40). Nothing is worked out twice: the workout is
/// `TodayEngine.todaysPick`, what may start is `TodayEngine.startCheck`, the hold is `TodayEngine.trainingHold`, days
/// ahead come from `PlanStore`'s record. Pages ask for it once per change, not per redraw.
@MainActor
enum DayFactsBuilder {
    /// `pick`: today's decision when the page has it already. `history`: the gym planner's own, for the recovery word.
    static func build(athlete: Athlete, week: GeneratedWeek?, catalogue: Catalogue, sessions: [Session]? = nil,
                      pick: (mode: WorkoutMode, session: GeneratedSession)? = nil, history: GymHistory? = nil,
                      now: Date = .now, calendar: Calendar = .current) -> DayFacts {
        let sessions = sessions ?? athlete.sessions
        let day = DayKey.of(now, calendar: calendar)
        let sport = athlete.activeSport ?? athlete.sports.first
        var f = DayFacts(minute: minutes(of: now, calendar))
        f.isSunday = calendar.component(.weekday, from: now) == 1
        f.words = SportLanguage.of(sport?.sportSlug, format: sport?.formatSlug)

        // Health.
        f.status = status(DayStatusStore.status(on: now, calendar: calendar))
        f.pain = pain(on: now, calendar: calendar)
        f.illness = IllnessStore.answer(on: now, calendar: calendar)
        f.illnessReturnDay = IllnessReturn.day(on: now, calendar: calendar)
        f.hold = TodayEngine.trainingHold()

        // Answers.
        let checkIn = athlete.checkIns.first { calendar.isDate($0.date, inSameDayAs: now) }
        f.checkedIn = checkIn != nil
        f.checkInSkipped = PutOff.isSet(.checkIn, on: now, calendar: calendar)
        f.usualDayKnown = checkIn == nil && QuickCheckIn.isOffered(athlete, now: now)
        f.eveningAnswered = MindsetStore.reflection(on: now, calendar: calendar) != nil
        f.eveningSkipped = PutOff.isSet(.evening, on: now, calendar: calendar)
        if f.minute < NowCard.nightEnd {
            f.yesterdayOpen = MindsetStore.reflection(on: ReflectionSheet.reflectionDay(now, calendar: calendar), calendar: calendar) == nil
        }

        // The day.
        f.games = games(athlete, on: now, calendar: calendar)
        f.practice = practice(athlete, on: now, calendar: calendar)
        f.exercisesLoaded = TodayEngine.isAvailable(catalogue)
        f.workoutDone = TodayEngine.workoutDone(athlete, calendar: calendar)
        f.enoughForToday = PutOff.isSet(.workout, on: now, calendar: calendar)
        f.cantTrain = BusyDays.contains(now, calendar: calendar)
        f.movedTo = f.cantTrain ? MovedWorkoutStore.today(now, plan: { PlanStore.shared.day(on: $0, calendar: calendar) }, calendar: calendar) : nil
        let today = sessions.filter { calendar.isDate($0.startedAt, inSameDayAs: now) }
        f.somethingHappened = today.contains { $0.endedAt != nil } || TodayEngine.practiceConfirmed(on: now, calendar: calendar)
            || f.games.contains { $0.rated }

        if !catalogue.itemsBySlug.isEmpty {
            let decided = pick ?? TodayEngine.todaysPick(athlete: athlete, sessions: sessions, week: week, catalogue: catalogue, calendar: calendar)
            // A plan without exercises (a new phone, still loading) isn't a workout anybody could start: never "0 min".
            f.workout = decided.flatMap { $0.session.items.isEmpty ? nil : workout($0.mode, $0.session, catalogue: catalogue, history: history) }
            let plannedToday = week?.sessions.contains { calendar.isDate($0.date, inSameDayAs: now) } ?? false
            f.noWorkoutBecauseOfPain = decided == nil && plannedToday && f.pain.any && f.games.isEmpty && !f.cantTrain
            if !f.isHeld {
                f.easyMinutes = TodayEngine.workout(.mobility, athlete: athlete, sessions: sessions, catalogue: catalogue,
                                                    context: TodayEngine.modeContext(athlete, catalogue: catalogue, calendar: calendar),
                                                    plannedGymDay: false)?.knownMinutes
            }
            f.coach = coach(athlete, today: today, catalogue: catalogue)
            f.open = open(sessions, athlete: athlete, catalogue: catalogue, now: now, calendar: calendar)
        }

        // The athlete.
        f.isFirstDay = isFirstDay(athlete, sessions: sessions, now: now, calendar: calendar)
        f.firstWorkoutFinished = f.isFirstDay && today.contains { $0.endedAt != nil && !HealthWorkoutInbox.isImported($0) }
        ahead(&f, catalogue: catalogue, now: now, calendar: calendar)
        f.eventTomorrow = calendar.date(byAdding: .day, value: 1, to: now).map { TodayEngine.gameOn(athlete, date: $0, calendar: calendar) } ?? false

        // The body line.
        if let measured = MeasuredSleepStore.all()[day] {
            f.sleepHours = measured
        } else if let hours = checkIn?.sleepHours, hours > 0 {
            f.sleepBand = CheckInOptions.nearest(hours, in: CheckInOptions.sleepHours).map { AppLanguage.t($0.title) }
        }
        if let recovery = BodyScoresStore.today(athlete, history: history, now: now, calendar: calendar).recovery {
            f.recovery = DayFacts.RecoveryWord.of(percent: recovery.percent, checkInZ: checkIn?.readinessZ)
        }
        return f
    }

    // MARK: Pieces other pages read on their own

    static func status(_ status: DayStatus) -> DayFacts.Status {
        switch status {
        case .active: .normal
        case .sick: .sick
        case .concussion: .paused
        case .travel: .travel
        case .holiday: .holiday
        }
    }

    static func pain(on now: Date = .now, calendar: Calendar = .current) -> DayFacts.Pain {
        let today = PainStore.report(on: now, calendar: calendar)
        let open = PainFollowUp.pending(on: now, calendar: calendar)?.areas ?? []
        let easing = PainFollowUp.returning(on: now, calendar: calendar)
        return DayFacts.Pain(today: today?.areas ?? [], level: today?.level, open: open,
                             easing: easing.filter { !(today?.areas.contains($0.key) ?? false) && !open.contains($0.key) })
    }

    static func games(_ athlete: Athlete, on now: Date = .now, calendar: Calendar = .current) -> [DayFacts.Game] {
        // The athlete's own word on the day wins over the list, as everywhere.
        guard TodayEngine.gameOn(athlete, date: now, calendar: calendar) else { return [] }
        let putOff = PutOff.isSet(.game, on: now, calendar: calendar)
        let listed = athlete.competitions.filter { calendar.isDate($0.date, inSameDayAs: now) }.sorted { $0.date < $1.date }
        // A game told only for today has nothing to rate it with: the evening asks instead.
        if listed.isEmpty { return [DayFacts.Game(id: "today", rated: true)] }
        return listed.map { game in
            let minute = minutes(of: game.date, calendar)
            return DayFacts.Game(id: game.id, start: minute == 0 ? nil : minute, allDay: game.kind != .game,
                                 rated: CompetitionStore.rating(for: game.id) != nil || CompetitionStore.results()[game.id] != nil, putOff: putOff)
        }
    }

    static func practice(_ athlete: Athlete, on now: Date = .now, calendar: Calendar = .current) -> DayFacts.Practice? {
        guard TodayEngine.practiceRead(on: now, calendar: calendar) != nil else { return nil }
        var practice = DayFacts.Practice(answered: TodayEngine.practiceConfirmed(on: now, calendar: calendar),
                                         putOff: PutOff.isSet(.practice, on: now, calendar: calendar))
        if let event = ScheduleStore.imported.practices(on: now, calendar: calendar).first(where: { !$0.cancelled }), !event.allDay {
            practice.start = minutes(of: event.start, calendar)
            if let end = event.end, calendar.isDate(end, inSameDayAs: event.start), end > event.start { practice.end = minutes(of: end, calendar) }
        } else if let time = PracticeSchedule.time(on: now, calendar: calendar) {
            practice.start = time.start
            practice.end = time.end > time.start ? time.end : nil
        }
        return practice
    }

    /// Today's practice and games that have a known time and aren't answered yet.
    static func starts(_ athlete: Athlete, on now: Date = .now, calendar: Calendar = .current) -> [(isGame: Bool, start: Date)] {
        var minutes = games(athlete, on: now, calendar: calendar).filter { !$0.rated }.compactMap(\.start).map { (isGame: true, minute: $0) }
        if let practice = practice(athlete, on: now, calendar: calendar), !practice.answered, let start = practice.start { minutes.append((isGame: false, minute: start)) }
        return minutes.compactMap { entry in
            calendar.date(bySettingHour: entry.minute / 60, minute: entry.minute % 60, second: 0, of: now).map { (isGame: entry.isGame, start: $0) }
        }
    }

    static func workout(_ mode: WorkoutMode, _ session: GeneratedSession, catalogue: Catalogue, history: GymHistory? = nil) -> DayFacts.Workout {
        let focus = session.decision?.gymFocus?.shownTitle
        var workout = DayFacts.Workout(
            title: focus ?? session.title, minutes: session.estimatedMinutes, reasons: session.decision?.reasons ?? [],
            noEquipment: !session.items.isEmpty && session.items.allSatisfy { planned in
                catalogue.item(planned.itemSlug).map { $0.equipment.allSatisfy { $0 == "none" } } ?? false
            }, travel: mode == .travel)
        workout.isPrimer = session.decision?.sessionType == .primer
        workout.isEasy = session.decision?.sessionType == .mobility || session.decision?.sessionType == .recovery
        workout.legsRestAfterRun = history?.legCardio.map { $0.daysAgo == 1 && $0.activity == "Run" } ?? false
        return workout
    }

    /// The coach's workout still open today. One is done when a workout started from it was finished.
    static func openAssignment(today: [Session]) -> APIClient.Assignment? {
        let finished = today.filter { $0.endedAt != nil && SessionKinds.kind(of: $0.clientId) == .coach }.count
        return CoachAssignments.today().dropFirst(finished).first
    }

    private static func coach(_ athlete: Athlete, today: [Session], catalogue: Catalogue) -> DayFacts.CoachWorkout? {
        guard let assignment = openAssignment(today: today) else { return nil }
        let session = CoachAssignments.session(assignment, catalogue: catalogue)
        let check = TodayEngine.startCheck(session.items, decision: nil, coach: true, athlete: athlete, catalogue: catalogue)
        return DayFacts.CoachWorkout(id: assignment.id, title: assignment.title, team: assignment.teamName ?? "", exercises: session.items.count,
                                     minutes: session.estimatedMinutes, partLoadsPain: !check.leftOut.isEmpty, blocked: check.isBlocked)
    }

    /// The workout with sets in it that was never finished: one of today, or one the app hasn't filed yet
    /// (`SessionLogger.keptOpen`). Started at 23:40, it is still the one to finish at 0:10.
    static func openSession(_ sessions: [Session], now: Date = .now, calendar: Calendar = .current) -> Session? {
        let since = min(calendar.startOfDay(for: now), now.addingTimeInterval(-SessionLogger.keptOpen))
        guard let open = sessions.filter({ $0.startedAt >= since && $0.endedAt == nil && !$0.sets.isEmpty }).max(by: { $0.startedAt < $1.startedAt })
        else { return nil }
        // Finish was tapped: done, also when the effort question was never answered (`SessionLogger.endFinished` files it).
        if OpenWorkoutStore.load(sessionID: open.clientId)?.finishedAt != nil { return nil }
        // Pain that ended training yesterday holds only for yesterday: midnight is no reason to go on with that workout.
        // (A sore spot said then stays out of it anyway: `TodaysPain.areas`.)
        if !calendar.isDate(open.startedAt, inSameDayAs: now), let pain = PainStore.report(on: open.startedAt, calendar: calendar),
           pain.level == .lot || pain.areas.contains(.chest) || pain.areas.contains(.head) { return nil }
        return open
    }

    private static func open(_ sessions: [Session], athlete: Athlete, catalogue: Catalogue, now: Date, calendar: Calendar) -> DayFacts.OpenWorkoutFacts? {
        guard let session = openSession(sessions, now: now, calendar: calendar) else { return nil }
        let logged = Dictionary(grouping: session.sets, by: \.itemSlug).mapValues(\.count)
        guard let kept = OpenWorkoutStore.load(sessionID: session.clientId), !kept.items.isEmpty else {
            return DayFacts.OpenWorkoutFacts(title: tr("Workout"), done: logged.count, total: logged.count)
        }
        var left = logged
        var done = Set(kept.skipped)
        for (position, item) in kept.items.enumerated() where !done.contains(position) {
            let count = left[item.itemSlug, default: 0]
            if count >= item.dose.sets { done.insert(position); left[item.itemSlug] = count - item.dose.sets }
        }
        let check = TodayEngine.startCheck(kept.items, decision: kept.decision, coach: SessionKinds.kind(of: session.clientId) == .coach,
                                           done: done, athlete: athlete, catalogue: catalogue)
        let focus = kept.decision?.gymFocus?.shownTitle
        return DayFacts.OpenWorkoutFacts(title: focus ?? (kept.title.isEmpty ? "Workout" : kept.title), done: done.count - kept.skipped.count,
                                         total: kept.items.count - kept.skipped.count, partLoadsPain: !check.leftOut.isEmpty, nothingLeft: check.isBlocked)
    }

    /// The day somebody joined who never trained or checked in anywhere before: an account with history isn't new,
    /// whatever this phone's own date says (F295).
    static func isFirstDay(_ athlete: Athlete, sessions: [Session], now: Date = .now, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: now)
        return calendar.isDate(athlete.createdAt, inSameDayAs: now)
            && !sessions.contains { $0.startedAt < start } && !athlete.checkIns.contains { $0.date < start }
    }

    private static func ahead(_ f: inout DayFacts, catalogue: Catalogue, now: Date, calendar: Calendar) {
        guard let record = PlanStore.shared.record else { return }
        let start = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let sore = Set(f.pain.places)
        for day in record.days where day.date > start {
            let isTomorrow = calendar.isDate(day.date, inSameDayAs: tomorrow)
            if isTomorrow {
                f.tomorrow = DayFacts.Ahead(date: day.date, title: day.title, minutes: day.minutes, isTomorrow: true, isWorkout: day.kind == .workout)
            }
            if f.nextWorkout == nil, let item = day.items.first(where: { $0.kind == .workout && $0.state == .planned }) {
                f.nextWorkout = DayFacts.Ahead(date: day.date, title: item.title, minutes: day.minutes, isTomorrow: isTomorrow)
            }
            if f.pain.any, day.items.contains(where: { $0.kind == .workout && $0.state == .planned }),
               let planned = PlanStore.shared.planned(on: day.date, calendar: calendar),
               planned.items.contains(where: { catalogue.item($0.itemSlug).map { PainFilter.loads($0, areas: sore) } ?? false }) {
                f.sorelyPlanned.insert(calendar.startOfDay(for: day.date))
            }
        }
    }

    private static func minutes(of date: Date, _ calendar: Calendar) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}

extension GymFocus {
    /// The workout's name on a card ("Upper body"); nil while nobody picked a focus.
    var shownTitle: String? { self == .auto ? nil : title }
}

/// Where "Can't train today" sent the workout, so the card can still say it after the sheet closed. This day, this phone.
enum MovedWorkoutStore {
    static let key = "ui.movedWorkout"

    static func save(_ moved: (date: Date, title: String)?, on now: Date = .now, calendar: Calendar = .current) {
        guard let moved else { UserDefaults.standard.removeObject(forKey: key); return }
        UserDefaults.standard.set(["day": DayKey.of(now, calendar: calendar), "title": moved.title, "date": moved.date], forKey: key)
    }

    /// Only while the plan still has a workout that day, under the name it has there now: the week can change again after the
    /// workout moved, and the card never promises a day that is free.
    static func today(_ now: Date = .now, plan: (Date) -> PlannedDay?, calendar: Calendar = .current) -> DayFacts.Ahead? {
        guard let saved = UserDefaults.standard.dictionary(forKey: key), saved["day"] as? String == DayKey.of(now, calendar: calendar),
              let date = saved["date"] as? Date,
              let workout = plan(date)?.items.first(where: { $0.kind == .workout && $0.state == .planned }) else { return nil }
        return DayFacts.Ahead(date: date, title: workout.title)
    }
}
