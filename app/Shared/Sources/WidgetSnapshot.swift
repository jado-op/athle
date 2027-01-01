import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

extension WidgetSnapshot {
    static var fileURL: URL? {
        AppIdentifiers.sharedContainer?.appending(path: "widget-snapshot.json")
    }

    /// The snapshot, or nil if none has been written (or the App Group is
    /// missing — §16's silent failure mode).
    public static func load() -> WidgetSnapshot? {
        guard let url = fileURL, let data = try? Data(contentsOf: url) else { return nil }
        guard let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else { return nil }
        #if APP_EXTENSION
        AppLanguage.adopt(snapshot.language)
        #endif
        return snapshot
    }

}

@MainActor
enum WidgetSnapshotWriter {
    /// What the widget will say, without writing it.
    static func snapshot(for athlete: Athlete, week: GeneratedWeek?) -> WidgetSnapshot {
        let calendar = Calendar.current
        let today = Date.now
        let checkIn = AthleteStats.todaysCheckIn(athlete)
        let catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        let adjusted = TodayEngine.todaysWorkout(athlete: athlete, week: week, catalogue: catalogue, calendar: calendar)
        // F231: Monday-first like the app's "This week", whatever the region says.
        let weekInterval = Calendar.mondayFirst.dateInterval(of: .weekOfYear, for: today)
        // Workouts against the week's planned gym days, as on Home: mobility
        // alone doesn't count, and the ring stops at the plan (never 5/3).
        // A plan built for another week (a US Sunday builds Sunday to Saturday) is not this week's: count the plan of
        // record's days in this Monday-first week instead.
        let planned: Int = {
            if let week, let weekInterval, weekInterval.contains(week.weekStart) { return week.sessions.count }
            guard let weekInterval, let record = PlanStore.shared.record else { return week?.sessions.count ?? 0 }
            return record.days.filter { weekInterval.contains($0.date) && $0.items.contains { $0.kind == .workout } }.count
        }()
        let trained = athlete.sessions.filter {
            (weekInterval?.contains($0.startedAt) ?? false) && SessionKinds.kind(of: $0.clientId) != .mobility
        }.count
        let sessionsThisWeek = planned > 0 ? min(trained, planned) : trained

        var snapshot = WidgetSnapshot(
            day: today,
            sportName: AthleteStats.sportName(athlete),
            sessionTitle: adjusted?.title,
            sessionMinutes: adjusted?.knownMinutes,
            exerciseCount: adjusted?.items.count ?? 0,
            isGameDay: athlete.competitions.contains { calendar.isDateInToday($0.date) },
            checkedIn: checkIn != nil,
            readiness: checkIn == nil ? nil : DailyLoop.today(athlete)?.level.band.rawValue,
            nextGameDate: AthleteStats.upcomingCompetitions(athlete).first?.date,
            sessionsThisWeek: sessionsThisWeek,
            plannedThisWeek: planned
        )
        snapshot.language = AppLanguage.chosen
        if let weekInterval {
            let monday = Calendar.mondayFirst
            // The same facts per day as the Workout tab's strip and the calendar (one model).
            let source = CalendarSource(athlete: athlete, sessions: athlete.sessions, week: week, catalogue: catalogue, calendar: calendar)
            snapshot.weekMarks = (0..<7).map { offset in
                guard let day = monday.date(byAdding: .day, value: offset, to: weekInterval.start) else { return "" }
                if source.items(on: day).contains(where: { $0.state == .done && $0.kind != .mobility && $0.kind != .off }) { return "done" }
                guard day >= calendar.startOfDay(for: today), let planned = PlanStore.shared.day(on: day, calendar: calendar) else { return "" }
                if planned.items.contains(where: { $0.kind == .game }) { return "game" }
                return planned.items.contains { $0.kind == .workout || $0.kind == .practice } ? "planned" : ""
            }
        }
        // B219: practice is often the whole training; the widget, the Lock Screen, Siri and the Watch must say so.
        if let day = PlanStore.shared.day(on: today, calendar: calendar) {
            // Sick or paused on a game day too: never "Match day. Just warm up." then.
            snapshot.todayIsOff = day.isDayOff || [.sick, .concussion].contains(DayStatusStore.status(on: today, calendar: calendar)) ? true : nil
            if let practice = day.openPractice {
                snapshot.practiceTitle = practice.title
                if let time = PracticeSchedule.time(on: today, calendar: calendar) {
                    snapshot.practiceStart = calendar.date(bySettingHour: time.start / 60, minute: time.start % 60, second: 0, of: today)
                }
            }
        }
        snapshot.eventWord = AcademyContent.family(forSport: athlete.activeSport?.sportSlug).tokens["Event"]
        // As on Home: a short mobility session alone isn't "done for today".
        snapshot.doneToday = TodayEngine.workoutDone(athlete, calendar: calendar)
        let event = snapshot.eventWord ?? "Game"
        let pick = TodayEngine.todaysPick(athlete: athlete, week: week, catalogue: catalogue, calendar: calendar)
        // The Lock Screen shows no body, health or mood words (P13).
        snapshot.why = pick?.session.decision.flatMap { PlanExplanation.lockScreenBecause($0.reasons, event: event) }
        // Tomorrow, decided tonight: the card is right when the athlete wakes up.
        // Read from the plan of record, the same day Home's Tomorrow shows.
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: today)),
           let day = PlanStore.shared.day(on: tomorrow, calendar: calendar) {
            snapshot.tomorrowDay = tomorrow
            snapshot.tomorrowIsGame = day.isGame ? true : nil
            // The Lock Screen is seen by anyone nearby: a sick, paused or away
            // day says only "Rest day" there (Home says the rest).
            let off = day.kind == .off
            snapshot.tomorrowTitle = off ? "Rest day" : day.isGame ? tr("\(day.title) day") : day.title
            snapshot.tomorrowMinutes = day.minutes
            snapshot.tomorrowWhy = off && !PlanRecord.isOwnDayOff(day.title) ? nil : day.publicBecause
            snapshot.tomorrowPracticeTitle = day.items.first { $0.kind == .practice }?.title
        }
        return snapshot
    }

    static func write(for athlete: Athlete, week: GeneratedWeek?) {
        let snapshot = Self.snapshot(for: athlete, week: week)
        guard let url = WidgetSnapshot.fileURL, let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        // Same moments the watch needs a fresh "today": a regenerated week,
        // a check-in, a finished session.
        #if os(iOS) && !APP_EXTENSION
        PhoneWatchBridge.shared.sendToday(athlete: athlete, week: week)
        #endif
    }
}
