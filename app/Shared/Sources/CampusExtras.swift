import Foundation

/// Campus beyond single lessons: lessons per week (for the parent summary)
/// and spaced review of what's been learned. Everything lives under
/// `campus.` and is backed up with the athlete's settings.

// MARK: - Weekly log

public enum CampusLog {
    static let weekLessonsKey = "campus.weekLessons"
    /// Retired with Campus points, streaks and leagues (2026-11-18); cleared on the next lesson.
    static let retiredKeys = ["campus.weekXP", "campus.perfect", "campus.reviewsDone", "campus.bestStreak", "campus.xp",
                              "campus.streak", "campus.lastDay", "campus.badges"]

    /// The Monday that starts `date`'s week, YYYY-MM-DD.
    public static func weekKey(_ date: Date = .now, calendar: Calendar = .current) -> String {
        var cal = calendar
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4
        let start = cal.dateInterval(of: .weekOfYear, for: date)?.start ?? date
        let c = cal.dateComponents([.year, .month, .day], from: start)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// A new lesson learned (the parent summary shows the week's count).
    public static func recordLesson(on date: Date = .now, calendar: Calendar = .current, defaults: UserDefaults = .standard) {
        for key in retiredKeys where defaults.object(forKey: key) != nil { defaults.removeObject(forKey: key) }
        var lessons = dictionary(weekLessonsKey, defaults)
        lessons[weekKey(date, calendar: calendar), default: 0] += 1
        save(lessons, weekLessonsKey, defaults)
    }

    public static func lessons(inWeekOf date: Date = .now, calendar: Calendar = .current, defaults: UserDefaults = .standard) -> Int {
        dictionary(weekLessonsKey, defaults)[weekKey(date, calendar: calendar)] ?? 0
    }

    /// Stored as JSON so the backup (CloudSync) carries it.
    private static func dictionary(_ key: String, _ defaults: UserDefaults) -> [String: Int] {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) } ?? [:]
    }

    /// Keeps the last 12 weeks.
    private static func save(_ value: [String: Int], _ key: String, _ defaults: UserDefaults) {
        let kept = Set(value.keys.sorted().suffix(12))
        defaults.set(try? JSONEncoder().encode(value.filter { kept.contains($0.key) }), forKey: key)
    }
}

// MARK: - Spaced review

/// Lessons come back for a quick review after 1, 3, 7, 14, 30 and 60 days
/// (a Leitner box): right answers push a lesson further out, a mistake
/// brings it back to tomorrow. That's what makes knowledge stick.
public enum CampusReview {
    static let key = "campus.review"
    public static let intervals = [1, 3, 7, 14, 30, 60]
    /// Lessons in one review session.
    public static let lessonsPerReview = 3

    struct Card: Codable, Equatable {
        var box: Int
        /// YYYY-MM-DD
        var due: String
    }

    static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private static func cards(_ defaults: UserDefaults) -> [String: Card] {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([String: Card].self, from: $0) } ?? [:]
    }

    private static func save(_ cards: [String: Card], _ defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(cards), forKey: key)
    }

    /// A lesson just finished for the first time: review it tomorrow.
    public static func schedule(_ lessonID: String, today: Date = .now, calendar: Calendar = .current, defaults: UserDefaults = .standard) {
        var all = cards(defaults)
        guard all[lessonID] == nil else { return }
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        all[lessonID] = Card(box: 0, due: dayKey(tomorrow, calendar: calendar))
        save(all, defaults)
    }

    /// Learned lessons due today (the most overdue first). Lessons learned before reviews existed count as
    /// due. Only lessons that are still shown and have scored questions come back (Project 3 §10): a lesson
    /// held for review or retired leaves the queue without touching its reading history.
    public static func due(learned: Set<String>, today: Date = .now, calendar: Calendar = .current,
                           defaults: UserDefaults = .standard) -> [String] {
        migrateIfNeeded(defaults: defaults, today: today, calendar: calendar)
        let all = cards(defaults)
        let todayKey = dayKey(today, calendar: calendar)
        var due: [(id: String, day: String)] = []
        for id in learned where CampusCatalog.isReviewable(id) {
            let day: String = all[id]?.due ?? "0000-00-00"
            if day <= todayKey { due.append((id: id, day: day)) }
        }
        due.sort { a, b in a.day == b.day ? a.id < b.id : a.day < b.day }
        return due.map { $0.id }
    }

    /// Two questions from each lesson, different ones from day to day, each tagged with its lesson.
    public static func items(for lessonIDs: [String], today: Date = .now, calendar: Calendar = .current) -> [CampusReviewItem] {
        let day = calendar.ordinality(of: .day, in: .era, for: today) ?? 0
        return lessonIDs.flatMap { id -> [CampusReviewItem] in
            let pool = CampusCatalog.reviewItems(for: id)
            guard !pool.isEmpty else { return [] }
            let first = pool[day % pool.count]
            let second = pool[(day + 1) % pool.count]
            return pool.count > 1 ? [first, second] : [first]
        }
    }

    public static func questions(for lessonIDs: [String], today: Date = .now, calendar: Calendar = .current) -> [CampusQuestion] {
        items(for: lessonIDs, today: today, calendar: calendar).map(\.question)
    }

    /// Which lesson a question belongs to, across every pool the review uses (nil = unknown, never a success).
    public static func lesson(of question: CampusQuestion) -> String? {
        for id in CampusCatalog.visibleIDs.sorted() where CampusCatalog.reviewItems(for: id).contains(where: { $0.question == question }) {
            return id
        }
        return nil
    }

    /// Records a finished review session from its own items (Project 3 §10).
    public static func record(items: [CampusReviewItem], wrong: Set<CampusQuestion>, today: Date = .now,
                              calendar: Calendar = .current, defaults: UserDefaults = .standard) {
        let outcome = CampusCatalog.reviewOutcome(items: items, wrong: wrong)
        let advanced = outcome.advanced.sorted()
        let missed = outcome.missed.sorted()
        record(reviewed: advanced + missed, wrong: Set(missed), today: today, calendar: calendar, defaults: defaults)
    }

    static let versionKey = "campus.reviewVersion"
    /// Before version 2, a wrong answer to a question from a newer lesson pool couldn't be traced to its lesson,
    /// so those lessons moved on anyway. Once, every lesson reviewed from such a pool goes back to the second
    /// box at most and is due by tomorrow. What was read stays read.
    static func migrateIfNeeded(defaults: UserDefaults, today: Date, calendar: Calendar) {
        guard defaults.integer(forKey: versionKey) < 2 else { return }
        var all = cards(defaults)
        let tomorrow = dayKey(calendar.date(byAdding: .day, value: 1, to: today) ?? today, calendar: calendar)
        for (id, card) in all where campusQuestions[id] == nil || CampusPackStore.lesson(id) != nil {
            all[id] = Card(box: min(card.box, 1), due: min(card.due, tomorrow))
        }
        save(all, defaults)
        defaults.set(2, forKey: versionKey)
    }

    /// After a review: right → the next box, wrong → back to tomorrow.
    public static func record(reviewed: [String], wrong: Set<String>, today: Date = .now, calendar: Calendar = .current,
                              defaults: UserDefaults = .standard) {
        var all = cards(defaults)
        for id in reviewed {
            let box = wrong.contains(id) ? 0 : min((all[id]?.box ?? 0) + 1, intervals.count - 1)
            let next = calendar.date(byAdding: .day, value: intervals[box], to: today) ?? today
            all[id] = Card(box: box, due: dayKey(next, calendar: calendar))
        }
        save(all, defaults)
    }
}
