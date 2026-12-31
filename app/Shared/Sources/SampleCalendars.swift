import Foundation

#if os(iOS) && !APP_EXTENSION
/// An invented phone's calendars for the UI tests and their pictures: a simulator has none, and its permission question can't be
/// answered there. Only in the setup's empty test store and only with this launch argument, so never on an athlete's phone.
@MainActor
enum SampleCalendars {
    static var isOn: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-onboardingTestStore") && arguments.contains("-sampleCalendars")
    }

    static let choices = [
        PhoneCalendars.Choice(id: "family", title: "Family", account: "iCloud"),
        PhoneCalendars.Choice(id: "holidays", title: "Holidays", account: "Subscribed"),
        PhoneCalendars.Choice(id: "team", title: "Ski Team 2027", account: "Google"),
    ]

    /// Eight weeks: training on the second, fifth and sixth day from today, a race on the fourth day of every second week.
    static func events(_ id: String, feed: CalendarFeed, now: Date, calendar: Calendar) -> [ScheduleEvent] {
        guard id == "team" else {
            return id == "family" ? [event("Dinner at Grandma's", day: 2, hour: 18, feed: feed, now: now, calendar: calendar)].compactMap { $0 } : []
        }
        return (0..<8).flatMap { week -> [ScheduleEvent] in
            var all = [1, 4, 5].compactMap { event("Training", day: $0 + 7 * week, hour: 16, feed: feed, now: now, calendar: calendar) }
            if week % 2 == 0, let race = event("Race", day: 3 + 7 * week, hour: 9, feed: feed, now: now, calendar: calendar) { all.append(race) }
            return all
        }
        .sorted { $0.start < $1.start }
    }

    private static func event(_ title: String, day: Int, hour: Int, feed: CalendarFeed, now: Date, calendar: Calendar) -> ScheduleEvent? {
        guard let date = calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: now)),
              let start = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date) else { return nil }
        return ScheduleEvent(id: "\(feed.id)|\(title)|\(Int(start.timeIntervalSince1970))", title: title, location: nil,
                             start: start, end: start.addingTimeInterval(5400), allDay: false,
                             kind: ScheduleClassifier.kind(title: title, categories: nil, schoolCalendar: feed.role == .school),
                             cancelled: false, isAway: false, competitionKind: ScheduleClassifier.competitionKind(title: title))
    }
}
#endif
