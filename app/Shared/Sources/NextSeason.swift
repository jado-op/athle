import Foundation

/// The next season, offered once the last one is over (Project Zero 3B, Dominik's decision 4). Dates are only ever a
/// suggestion: nothing changes until the athlete confirms them.
public enum NextSeason {
    public enum Offer: Sendable, Equatable {
        /// The season and its recovery weeks are over. Dates a year on from the last ones; nil: no sensible guess.
        case next(DateInterval?)
        /// The dates say it's over, the calendar has a game coming up.
        case stillCompeting(Date)
    }

    /// The recovery weeks (`PhaseCalculator`) and the season review's month come first: new dates end both.
    static let waitDays = 30
    static let soonDays = 14
    /// "Not sure yet": how long the offer stays away.
    public static let quietDays = 28

    public static func offer(start: Date, end: Date, games: [Date], quietSince: Date?, today: Date, calendar: Calendar = .current) -> Offer? {
        let now = calendar.startOfDay(for: today)
        func days(_ from: Date, _ to: Date) -> Int {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
        }
        guard days(end, now) > 0 else { return nil }
        if let quietSince, days(quietSince, now) < quietDays { return nil }
        if let game = games.filter({ (0...soonDays).contains(days(now, $0)) }).min() { return .stillCompeting(game) }
        guard days(end, now) > waitDays else { return nil }
        return .next(dates(after: start, end, today: now, calendar: calendar))
    }

    /// The same days of the year, moved on by whole years until the season isn't over. Under two weeks or close to a whole
    /// year long isn't a season to copy.
    static func dates(after start: Date, _ end: Date, today: Date, calendar: Calendar) -> DateInterval? {
        let length = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
        guard (14...330).contains(length) else { return nil }
        for years in 1..<50 {
            guard let from = calendar.date(byAdding: .year, value: years, to: calendar.startOfDay(for: start)),
                  let to = calendar.date(byAdding: .year, value: years, to: calendar.startOfDay(for: end)) else { return nil }
            if to >= calendar.startOfDay(for: today) { return DateInterval(start: from, end: to) }
        }
        return nil
    }
}
