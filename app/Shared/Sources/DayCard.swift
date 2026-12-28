import Foundation

/// F277 (#40): the one text for the day outside the app. The Home Screen widget, the Lock Screen card, Siri and the
/// Watch complication all read this, so no two places can say different things. Pure Foundation, tested in the harness.
/// Name first, minutes second, at most one public reason; never a body, health or mood word.
public struct DayCard: Equatable, Sendable {
    public enum Kind: String, Sendable { case workout, practice, game, rest, done, none }

    public var kind: Kind
    /// "Legs · 30 min", "Practice 4:00 PM", "Match day", "Rest day", "Done for today", "Open ATHLE".
    public var title: String
    /// One short second line; nil when there is nothing true to add.
    public var line: String?
    /// What Siri says.
    public var spoken: String
    /// The card's link; every kind that is not a workout or check-in opens Home.
    public var link: String

    /// The route name in a notification's userInfo for "open Home" (the game note).
    public static let todayRoute = "today"
    public static let todayLink = "athle://today"
    public static let workoutLink = "athle://workout"
    public static let checkInLink = "athle://checkin"

    /// A clock time in the athlete's language and the phone's own 12 / 24 hour style.
    public static func clock(_ date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = AppLanguage.locale
        formatter.calendar = calendar
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    static func daysBetween(_ from: Date, _ to: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
    }

    public static var none: DayCard {
        DayCard(kind: .none, title: "Open ATHLE", line: "Your training for today is one tap away.",
                spoken: tr("Open ATHLE once today and I'll know your plan."), link: todayLink)
    }

    /// The card for `date` (now, or a later timeline entry): today's snapshot, tomorrow's fields after midnight.
    public static func make(_ snapshot: WidgetSnapshot?, at date: Date, calendar: Calendar = .current) -> DayCard {
        guard let snapshot else { return .none }
        if calendar.isDate(snapshot.day, inSameDayAs: date) { return today(snapshot, at: date, calendar: calendar) }
        if let tomorrow = snapshot.tomorrowDay, calendar.isDate(tomorrow, inSameDayAs: date), let title = snapshot.tomorrowTitle {
            return tomorrowCard(snapshot, title: title)
        }
        return .none
    }

    static func eventCountdown(_ snapshot: WidgetSnapshot, at date: Date, calendar: Calendar) -> String? {
        guard let next = snapshot.nextGameDate else { return nil }
        let event = snapshot.eventWord ?? "Game"
        let days = daysBetween(date, next, calendar: calendar)
        switch days {
        case 1: return tr("\(event) tomorrow")
        case 2...7: return tr("\(event) in \(days) days")
        default: return nil
        }
    }

    static func today(_ s: WidgetSnapshot, at date: Date, calendar: Calendar) -> DayCard {
        let event = s.eventWord ?? "Game"
        if s.todayIsOff == true {
            // The Lock Screen is seen by anyone nearby: a sick, paused or away day says only "Rest day".
            return DayCard(kind: .rest, title: "Rest day", line: nil, spoken: tr("No workout planned today. Rest is part of the plan."), link: todayLink)
        }
        if s.isGameDay {
            var line = "Just warm up."
            var spoken = tr("It's game day. No workout — save your energy.")
            if let when = s.nextGameDate, calendar.isDate(when, inSameDayAs: date), calendar.component(.hour, from: when) != 0 {
                let time = clock(when, calendar: calendar)
                line = tr("\(time). Just warm up.")
                spoken = tr("\(event) at \(time). Just warm up.")
            }
            return DayCard(kind: .game, title: tr("\(event) day"), line: line, spoken: spoken, link: todayLink)
        }
        if s.doneToday == true {
            let next = s.tomorrowTitle ?? s.tomorrowPracticeTitle
            let line = next.map { tr("Tomorrow: \(AppLanguage.t($0))") } ?? "Recovery is training too"
            return DayCard(kind: .done, title: "Done for today", line: line,
                           spoken: "\(tr("Done for today")). \(tr("Recovery is training too."))", link: todayLink)
        }
        if let title = s.sessionTitle, s.sessionMinutes == nil {
            // Planned, but the exercises aren't on this phone yet: the name, never "Rest day" or "0 min".
            let name = AppLanguage.t(title)
            return DayCard(kind: .workout, title: name, line: eventCountdown(s, at: date, calendar: calendar) ?? s.why, spoken: name,
                           link: s.checkedIn ? workoutLink : checkInLink)
        }
        if let title = s.sessionTitle, let minutes = s.sessionMinutes {
            let spoken = s.checkedIn
                ? tr("\(AppLanguage.t(title)), about \(minutes) minutes, \(s.exerciseCount) exercises.")
                : tr("\(AppLanguage.t(title)), about \(minutes) minutes, \(s.exerciseCount) exercises. You haven't checked in yet.")
            return DayCard(kind: .workout, title: tr("\(AppLanguage.t(title)) · \(minutes) min"),
                           line: eventCountdown(s, at: date, calendar: calendar) ?? s.why, spoken: spoken,
                           link: s.checkedIn ? workoutLink : checkInLink)
        }
        if let practice = s.practiceTitle {
            let word = AppLanguage.t(practice)
            if let start = s.practiceStart {
                let time = clock(start, calendar: calendar)
                return DayCard(kind: .practice, title: "\(word) \(time)", line: "That's today's training.",
                               spoken: tr("\(word) at \(time). That's today's training."), link: todayLink)
            }
            return DayCard(kind: .practice, title: word, line: "That's today's training.",
                           spoken: tr("\(word) today. That's today's training."), link: todayLink)
        }
        return DayCard(kind: .rest, title: "Rest day", line: "Nothing to do today.",
                       spoken: tr("No workout planned today. Rest is part of the plan."), link: todayLink)
    }

    static func tomorrowCard(_ s: WidgetSnapshot, title: String) -> DayCard {
        let name = AppLanguage.t(title)
        let isGame = s.tomorrowIsGame == true
        let head = s.tomorrowMinutes.map { tr("\(name) · \($0) min") } ?? name
        return DayCard(kind: isGame ? .game : .workout, title: head, line: s.tomorrowWhy, spoken: head,
                       link: isGame ? todayLink : checkInLink)
    }
}

extension Calendar {
    /// F231: one Monday-first calendar for "this week" in the widget, the plan and the Workout tab.
    public static var mondayFirst: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }
}
