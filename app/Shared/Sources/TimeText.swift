import Foundation

/// N060 (#40): one way to write a duration and one way to write a short date, in the athlete's language and the
/// phone's region, so "9h 0m", "8 h 30 min" and "Dec 22" stop appearing side by side. Foundation only.
public enum TimeText {
    /// "45 min", "9 h", "8 h 30 min" (never "9h 0m").
    public static func duration(minutes: Int) -> String {
        let total = max(0, minutes)
        let h = total / 60, m = total % 60
        if h == 0 { return tr("\(m) min") }
        if m == 0 { return tr("\(h) h") }
        return tr("\(h) h \(m) min")
    }

    public static func duration(hours: Double) -> String { duration(minutes: Int((hours * 60).rounded())) }

    /// "22 Dec" or "Dec 22" by the region's own order.
    public static func shortDate(_ date: Date, calendar: Calendar = .current) -> String {
        formatted(date, template: "dMMM", calendar: calendar)
    }

    /// "Monday".
    public static func weekday(_ date: Date, calendar: Calendar = .current) -> String {
        formatted(date, template: "EEEE", calendar: calendar)
    }

    /// "Mon".
    public static func weekdayShort(_ date: Date, calendar: Calendar = .current) -> String {
        formatted(date, template: "EEE", calendar: calendar)
    }

    static func formatted(_ date: Date, template: String, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = AppLanguage.locale
        formatter.calendar = calendar
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
}
