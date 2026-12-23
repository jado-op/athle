import Foundation

/// Small pure helpers of the team, schedule and emergency-card pages (#40), kept Foundation-only so the harness tests them.

/// "1 game (away)", "3 games (1 away)", "1 practice", "1 exam": a count of one has its own sentence (B168).
public enum ScheduleCountWords {
    /// `short` is the list-row form "3 games (1 away)"; the long one reads "3 games — 1 away".
    public static func lines(games: Int, away: Int, practices: Int, exams: Int, short: Bool = false) -> [String] {
        var lines: [String] = []
        if games == 1 {
            lines.append(away > 0 ? tr("1 game (away)") : tr("1 game (home)"))
        } else if games > 1 {
            lines.append(short ? tr("\(games) games (\(away) away)") : tr("\(games) games — \(away) away"))
        }
        if practices == 1 { lines.append(tr("1 practice")) } else if practices > 1 { lines.append(tr("\(practices) practices")) }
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
