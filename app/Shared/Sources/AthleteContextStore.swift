import Foundation

/// The athlete's context events on the phone (`AthleteContext`). Body
/// feedback is sensitive, so it lives in the sealed `safety.` group: backed up
/// only encrypted with the athlete's own key (CloudSeal), never readable on
/// our server, never shown to coaches or parents.
@MainActor
enum AthleteContextStore {
    private static let key = "safety.athleteContext"
    private static let revisionKey = "context.revision"

    static var all: [AthleteContextEvent] {
        get {
            let events = UserDefaults.day.data(forKey: key)
                .flatMap { try? JSONDecoder().decode([AthleteContextEvent].self, from: $0) } ?? []
            return AthleteContext.expire(events, now: .now)
        }
        set {
            UserDefaults.day.set(try? JSONEncoder().encode(newValue), forKey: key)
            UserDefaults.day.set(stored + 1, forKey: revisionKey)
        }
    }

    /// Changes whenever an event is added or answered (plans cache by it).
    static var revision: Int { DaySandbox.revision(stored) }
    private static var stored: Int { UserDefaults.day.integer(forKey: revisionKey) }

    static func add(_ event: AthleteContextEvent) {
        all = AthleteContext.adding(event, to: all)
    }

    static func answer(_ answer: ContextQuestion.Answer, to question: ContextQuestion, now: Date = .now) {
        var events = all
        if let target = events.first(where: { $0.id == question.id }) {
            if target.kind == .fatigue {
                events = AthleteContext.answering(answer, to: target.id, in: events, now: now)
            } else if let fatigue = AthleteContext.fatigueFromAnswer(answer, to: target, now: now) {
                events = AthleteContext.adding(fatigue, to: events)
            } else {
                // Fresh after the hard session: remembered, so it isn't asked again.
                var noted = AthleteContextEvent(from: now, kind: .fatigue, source: .morningCheckIn, reported: ["Legs fresh this morning"],
                                                regions: [.legs], level: 0, status: .resolved, relatedID: target.id)
                noted.checks = [.init(day: Calendar.current.startOfDay(for: now), level: 0)]
                events = AthleteContext.adding(noted, to: events)
            }
        } else if question.id == AthleteContext.practiceQuestionID(Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: now)) ?? now) {
            // The question after a practice reported hard (no event to hang it on): remembered by its id.
            events = AthleteContext.adding(AthleteContext.legsAnswer(answer, relatedTo: question.id, now: now), to: events)
        }
        all = events
    }

    static func signals(on date: Date) -> ContextSignals {
        var s = AthleteContext.signals(all, on: date)
        // How the body feels is about now: a later day of the week plan doesn't inherit it.
        if !Calendar.current.isDateInToday(date) {
            s.fatigue = [:]
            s.fatigueRegions = []
        }
        return s
    }

    static func questions(athlete: Athlete? = nil, now: Date = .now) -> [ContextQuestion] {
        AthleteContext.questions(all, now: now, hardPractice: hardPractice(athlete, now: now))
    }

    /// Yesterday's practice, when the athlete reported it hard and the sport's practice loads the legs (phase 2.4).
    static func hardPractice(_ athlete: Athlete?, now: Date = .now) -> AthleteContext.HardPractice? {
        guard let athlete, let active = athlete.activeSport else { return nil }
        let calendar = Calendar.current
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)),
              let read = TodayEngine.practiceRead(on: yesterday, calendar: calendar), read.intensity == .hard, read.reported,
              SportDemandsTable.demands(sport: allSportsBySlug[active.sportSlug], position: active.positionSlug).practiceLegLoad >= 2
        else { return nil }
        let key = DayKey.of(yesterday, calendar: calendar)
        let logs = PracticeLogStore.logs
        let earlier = logs.filter { $0.day < key }.sorted { $0.day > $1.day }.prefix(28).compactMap(\.rpe)
        let harder = logs.first { $0.day == key }?.rpe.flatMap { PracticeReport.harderThanUsual(rpe: $0, earlier: Array(earlier)) }
        return .init(harderThanUsual: harder == true, word: SportLanguage.of(active.sportSlug, format: active.formatSlug).practice)
    }

    /// What ATHLE is using right now, newest first: open fatigue, equipment and
    /// time still ahead, and exposures from the last three days (resolved notes left out).
    static func remembered(now: Date = .now, calendar: Calendar = .current) -> [AthleteContextEvent] {
        let today = calendar.startOfDay(for: now)
        let recent = calendar.date(byAdding: .day, value: -3, to: today) ?? today
        return all.filter { event in
            guard event.status == .open, !event.reported.isEmpty else { return false }
            switch event.kind {
            case .fatigue: return true
            case .equipment, .time: return calendar.startOfDay(for: event.until ?? event.from) >= today
            case .exposure: return event.from >= recent
            }
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    /// "That's wrong": the event goes, and the plan stops using it.
    static func remove(_ id: UUID) {
        all = all.filter { $0.id != id && $0.relatedID != id }
    }

    /// A told workout deleted from Training History: the plan forgets it too.
    static func forgetToldWorkout(on day: Date, calendar: Calendar = .current) {
        all = all.filter { !($0.kind == .exposure && !$0.practice && $0.source == .tellATHLE && calendar.isDate($0.from, inSameDayAs: day)) }
    }

    /// Forgets every context event on this phone.
    static func clear() {
        UserDefaults.day.removeObject(forKey: key)
        UserDefaults.day.set(stored + 1, forKey: revisionKey)
    }
}
