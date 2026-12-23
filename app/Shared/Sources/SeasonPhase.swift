import Foundation

/// §10's four training phases.
public enum SeasonPhase: String, Sendable, Codable, CaseIterable {
    case offSeason = "OFF_SEASON"
    case preSeason = "PRE_SEASON"
    case inSeason = "IN_SEASON"
    case postSeason = "POST_SEASON"

    /// What the gym work is for in this phase, in one line (the Workout tab).
    public var focus: String {
        switch self {
        case .offSeason: "Off-season: building strength and power while there are no games."
        case .preSeason: "Pre-season: turning strength into speed for the season ahead."
        case .inSeason: "In season: two short sessions to keep what you built, fresh for games."
        case .postSeason: "After the season: lighter weeks to recover before building again."
        }
    }
}

/// §10 describes the four phases with qualitative ranges ("3–8 weeks out",
/// "2–4 weeks after the last game"), not hard day-counts tied to a specific
/// field. This implementation anchors them to the athlete's own declared
/// season window (`AthleteSport.seasonStart`/`seasonEnd`) rather than
/// inferring a competition cadence from scattered `Competition` rows, which
/// would be fragile with a sparse calendar and, more importantly, is a
/// different concern: §10's day-by-day game-week taper (M7) already owns
/// competition-proximity logic at the SESSION level. This function answers
/// a coarser question — which phase governs the whole week — from a field
/// that already exists on the model for exactly this purpose.
public enum PhaseCalculator {
    public static func phase(
        today: Date, seasonStart: Date, seasonEnd: Date, calendar: Calendar = .current,
        preSeasonStart: Date? = PreSeasonStore.start
    ) -> SeasonPhase {
        let today = calendar.startOfDay(for: today)
        let start = calendar.startOfDay(for: seasonStart)
        let end = calendar.startOfDay(for: seasonEnd)

        if today >= start && today <= end {
            return .inSeason
        }
        // The athlete said when pre-season training starts ("dryland from the
        // first week of December"): that day, not a fixed eight weeks, opens it.
        if today < start, let pre = preSeasonStart.map({ calendar.startOfDay(for: $0) }),
           pre < start, start.timeIntervalSince(pre) <= 26 * 7 * 86_400 {
            if today >= pre { return .preSeason }
            let daysSince = calendar.dateComponents([.day], from: end, to: today).day ?? Int.max
            return daysSince >= 0 && daysSince <= 4 * 7 ? .postSeason : .offSeason
        }
        if today < start {
            let daysOut = calendar.dateComponents([.day], from: today, to: start).day ?? Int.max
            return daysOut <= 8 * 7 ? .preSeason : .offSeason
        }
        let daysSince = calendar.dateComponents([.day], from: end, to: today).day ?? Int.max
        return daysSince <= 4 * 7 ? .postSeason : .offSeason
    }
}

/// The day pre-season training starts, when the athlete has said so (Tell
/// ATHLE: "dryland starts the first week of December"). Used by
/// `PhaseCalculator` only while it lies before the season start.
public enum PreSeasonStore {
    static let key = "season.preSeasonStart"

    /// Kept as seconds since 1970 (a plain number) so the settings backup
    /// (`CloudSync`) carries it; an older build's stored Date still reads.
    public static var start: Date? {
        get {
            let stored = UserDefaults.standard.object(forKey: key)
            if let date = stored as? Date { return date }
            if let seconds = stored as? NSNumber { return Date(timeIntervalSince1970: seconds.doubleValue) }
            return nil
        }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue.timeIntervalSince1970, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }
}

/// The usual season of a sport, pre-filled when the athlete picks it (editable).
public enum SeasonDefaults {
    /// The season under way today, or the next one when none is. A winter sport's season wraps into the next year (an end
    /// month below the start month), so in January the season that began last November is the current one: always
    /// starting from this calendar year pre-filled next winter's dates and planned an off-season (Project Zero A1).
    public static func dates(for sport: SportInfo, calendar: Calendar = .current, now: Date = .now) -> (start: Date, end: Date) {
        dates(startMonth: sport.monthRange.first ?? 1,
              endMonth: sport.monthRange.count > 1 ? sport.monthRange[1] : sport.monthRange.first ?? 1, calendar: calendar, now: now)
    }

    static func dates(startMonth: Int, endMonth: Int, calendar: Calendar, now: Date) -> (start: Date, end: Date) {
        let today = calendar.startOfDay(for: now)
        let year = calendar.component(.year, from: now)
        func season(_ year: Int) -> (start: Date, end: Date)? {
            guard let start = calendar.date(from: DateComponents(year: year, month: startMonth, day: 1)),
                  // Day 0 of the month after: the end month's last day, leap years included.
                  let end = calendar.date(from: DateComponents(year: endMonth < startMonth ? year + 1 : year, month: endMonth + 1, day: 0))
            else { return nil }
            return (start, end)
        }
        // The window that contains today, else the one that ended up to 4 weeks ago (it is still post-season), else the next
        // one (F048).
        let windows = (year - 1...year + 1).compactMap(season)
        let grace = calendar.date(byAdding: .day, value: -28, to: today) ?? today
        return windows.first { $0.start <= today && $0.end >= today }
            ?? windows.first { $0.end < today && $0.end >= grace }
            ?? windows.first { $0.start > today }
            ?? season(year) ?? (now, now)
    }

    static func label(_ season: String) -> String {
        season.replacingOccurrences(of: "_", with: " ").capitalized
    }
}
