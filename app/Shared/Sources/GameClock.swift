import Foundation

/// A game's start time. A game saved without one is stored at midnight (the form's "I know the start time"
/// is off by default), so midnight means "unknown" and must never be shown as "12:00 AM" (B154).
public enum GameClock {
    public static func hasStartTime(_ date: Date, calendar: Calendar = .current) -> Bool {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date) > 0
    }

    /// "4:00 PM", or nil when the start time isn't known.
    public static func timeText(_ date: Date, calendar: Calendar = .current) -> String? {
        hasStartTime(date, calendar: calendar) ? date.formatted(date: .omitted, time: .shortened) : nil
    }
}
