import Foundation

/// Small pure helpers of the team, schedule and emergency-card pages (#40), kept Foundation-only so the harness tests them.

/// "4 races", "24 training sessions": the sport's own words, a whole sentence for every number and noun (B168).
public enum SportCount {
    public static func events(_ n: Int, _ language: SportLanguage) -> String {
        switch language.event {
        case "game": n == 1 ? AppLanguage.t("1 game") : tr("\(n) games")
        case "match": n == 1 ? AppLanguage.t("1 match") : tr("\(n) matches")
        case "race": n == 1 ? AppLanguage.t("1 race") : tr("\(n) races")
        case "meet": n == 1 ? AppLanguage.t("1 meet") : tr("\(n) meets")
        case "tournament": n == 1 ? AppLanguage.t("1 tournament") : tr("\(n) tournaments")
        case "regatta": n == 1 ? AppLanguage.t("1 regatta") : tr("\(n) regattas")
        case "contest": n == 1 ? AppLanguage.t("1 contest") : tr("\(n) contests")
        case "round": n == 1 ? AppLanguage.t("1 round") : tr("\(n) rounds")
        case "show": n == 1 ? AppLanguage.t("1 show") : tr("\(n) shows")
        default: n == 1 ? AppLanguage.t("1 competition") : tr("\(n) competitions")
        }
    }

    public static func practices(_ n: Int, _ language: SportLanguage) -> String {
        switch language.practice {
        case "training": n == 1 ? AppLanguage.t("1 training session") : tr("\(n) training sessions")
        case "rehearsal": n == 1 ? AppLanguage.t("1 rehearsal") : tr("\(n) rehearsals")
        case "session": n == 1 ? AppLanguage.t("1 session") : tr("\(n) sessions")
        default: n == 1 ? AppLanguage.t("1 practice") : tr("\(n) practices")
        }
    }
}

extension SportLanguage {
    /// Us against them, at our place or theirs. A race or a meet is neither.
    public var hasAway: Bool { result == .score }
}

/// What a calendar holds: "3 games", "1 away", "24 practices", "2 exams". Away only where the sport has it and the calendar
/// says so: nothing about it isn't "home".
public enum ScheduleCountWords {
    public static func lines(games: Int, away: Int, practices: Int, exams: Int, language: SportLanguage) -> [String] {
        var lines: [String] = []
        if games > 0 {
            let count = SportCount.events(games, language)
            lines.append(away > 0 && language.hasAway ? tr("\(count), \(away) away") : count)
        }
        if practices > 0 { lines.append(SportCount.practices(practices, language)) }
        if exams == 1 { lines.append(tr("1 exam")) } else if exams > 1 { lines.append(tr("\(exams) exams")) }
        return lines
    }
}

/// The number on the emergency card as a `tel:` address: digits and a leading plus only, so spaces and dashes never
/// break the call; too short to be a number = nil (F250).
public enum CallNumber {
    public static func url(_ phone: String) -> URL? {
        var digits = ""
        for character in phone {
            // Any script's digits, written as 0 to 9: a number typed on another keyboard still calls.
            if let value = character.wholeNumberValue, value < 10 { digits.append(String(value)) }
            else if character == "+", digits.isEmpty { digits.append(character) }
        }
        guard digits.filter { $0 != "+" }.count >= 3 else { return nil }
        return URL(string: "tel:\(digits)")
    }
}
