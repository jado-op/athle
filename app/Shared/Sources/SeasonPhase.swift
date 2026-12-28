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

/// The setup's season picture (`SeasonPlanChart`): the phases ahead from today, as shares of the width. The first part
/// is the phase the athlete is in now, the same one `PhaseCalculator` gives.
public enum SeasonOutline {
    public struct Part: Equatable, Sendable {
        public let phase: SeasonPhase
        /// 0…1 across the picture.
        public let from: Double
        public let to: Double
    }

    /// Today's phase stays readable however few days of it are left.
    static let minimumFirst = 0.15
    /// Thinner than this isn't drawn.
    static let minimumShare = 0.04

    public static func parts(today: Date, seasonStart: Date, seasonEnd: Date, calendar: Calendar = .current) -> [Part] {
        // Whole calendar days, so a clock change never shifts a border.
        let today = calendar.startOfDay(for: today)
        func days(to date: Date) -> Double { Double(calendar.dateComponents([.day], from: today, to: date).day ?? 0) }
        var start = calendar.startOfDay(for: seasonStart)
        var end = calendar.startOfDay(for: seasonEnd)
        // The season is over: recover, then build up to next year's.
        var recovery = 0.0
        if end < today {
            recovery = max(0, days(to: end) + 29) // the 28th day still counts, as in `PhaseCalculator`
            for _ in 0..<100 where end < today {
                guard let nextStart = calendar.date(byAdding: .year, value: 1, to: start),
                      let nextEnd = calendar.date(byAdding: .year, value: 1, to: end) else { break }
                start = nextStart
                end = nextEnd
            }
        }
        let untilStart = max(0, days(to: start))
        let recover = min(recovery, untilStart)
        let prepare = min(56, untilStart - recover)
        let build = untilStart - recover - prepare
        let season = max(days(to: end) - untilStart, 7)
        var lengths: [(phase: SeasonPhase, length: Double)] = [
            (.postSeason, recover), (.offSeason, build), (.preSeason, prepare), (.inSeason, season),
        ]
        // Recovery is drawn once: now, or after the season ahead.
        if recover == 0 { lengths.append((.postSeason, 28)) }
        lengths.removeAll { $0.length <= 0 }
        let total = lengths.reduce(0) { $0 + $1.length }
        let shown = lengths.enumerated().filter { $0.offset == 0 || $0.element.length / total > minimumShare }.map(\.element)
        guard let first = shown.first else { return [] }
        let rest = shown.dropFirst().reduce(0) { $0 + $1.length }
        guard rest > 0 else { return [Part(phase: first.phase, from: 0, to: 1)] }
        let firstShare = max(first.length / (first.length + rest), minimumFirst)
        var parts = [Part(phase: first.phase, from: 0, to: firstShare)]
        var x = firstShare
        for (phase, length) in shown.dropFirst() {
            let next = x + length / rest * (1 - firstShare)
            parts.append(Part(phase: phase, from: x, to: next))
            x = next
        }
        return parts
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

    /// "Winter season", "All year".
    static func label(_ season: String) -> String {
        switch season.uppercased() {
        case "WINTER": "Winter season"
        case "SPRING": "Spring season"
        case "SUMMER": "Summer season"
        case "FALL": "Fall season"
        default: "All year"
        }
    }
}
