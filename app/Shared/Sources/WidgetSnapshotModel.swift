import Foundation

/// The small, read-only picture of "today" the widget and the Watch
/// complication show (§16): written by the app into the shared App Group
/// container, never the full relational store.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public var day: Date
    public var sportName: String
    public var sessionTitle: String?
    public var sessionMinutes: Int?
    public var exerciseCount: Int
    public var isGameDay: Bool
    public var checkedIn: Bool
    public var readiness: String?
    public var nextGameDate: Date?
    public var sessionsThisWeek: Int
    public var plannedThisWeek: Int
    /// The athlete's word for a competition ("Match", "Race"); nil in older snapshots.
    public var eventWord: String?
    /// Today's session is already done.
    public var doneToday: Bool?
    /// What shaped today, short: "Game in 2 days · legs tired" (the lock-screen card).
    public var why: String?
    /// Tomorrow, decided the evening before (owner, 2026-11-27: "decided before
    /// you look"): after midnight the card shows it until the app writes a new day.
    public var tomorrowDay: Date?
    public var tomorrowTitle: String?
    public var tomorrowMinutes: Int?
    public var tomorrowWhy: String?
    public var tomorrowIsGame: Bool?
    /// Today's push-ups (the Watch complication; written by the Watch).
    public var pushUpsToday: Int?
    /// B177: the language picked in the app (nil = like the iPhone); widgets adopt it when they read the snapshot.
    public var language: String?
    /// F277 / B219: team practice today (the whole training on many in-season days) and its start; nil in older snapshots.
    public var practiceTitle: String?
    public var practiceStart: Date?
    /// Today is a day off or can't train (sick, paused, away): the Lock Screen says only "Rest day".
    public var todayIsOff: Bool?
    /// Tomorrow's practice, for "Tomorrow: Practice" on a finished day.
    public var tomorrowPracticeTitle: String?
    /// Monday to Sunday: "done", "planned", "game" or "" (F281's seven day marks).
    public var weekMarks: [String]?

    public init(
        day: Date, sportName: String, sessionTitle: String?, sessionMinutes: Int?, exerciseCount: Int,
        isGameDay: Bool, checkedIn: Bool, readiness: String?, nextGameDate: Date?,
        sessionsThisWeek: Int, plannedThisWeek: Int
    ) {
        self.day = day
        self.sportName = sportName
        self.sessionTitle = sessionTitle
        self.sessionMinutes = sessionMinutes
        self.exerciseCount = exerciseCount
        self.isGameDay = isGameDay
        self.checkedIn = checkedIn
        self.readiness = readiness
        self.nextGameDate = nextGameDate
        self.sessionsThisWeek = sessionsThisWeek
        self.plannedThisWeek = plannedThisWeek
    }

    public static let placeholder = WidgetSnapshot(
        day: .now, sportName: "Soccer", sessionTitle: "Speed session", sessionMinutes: 42, exerciseCount: 4,
        isGameDay: false, checkedIn: false, readiness: nil, nextGameDate: Calendar.current.date(byAdding: .day, value: 3, to: .now),
        sessionsThisWeek: 1, plannedThisWeek: 3
    )


    /// Whether this snapshot still describes today.
    public var isCurrent: Bool { Calendar.current.isDateInToday(day) }
}
