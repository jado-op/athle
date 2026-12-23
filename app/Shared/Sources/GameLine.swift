import Foundation

/// The words of the games hub, built from whole translated sentences (B169, N059, N087, F215, F216): the sport's
/// word is filled in after the template is translated, so a German athlete never reads "Spiel · Home".
public enum GameLine {
    /// "Game · Home" / "Game · Away" (or just the word when home or away was never said), then the note. The home
    /// or away word is left out when the note already says it ("Away at Westfield"). `word` is the sport's word.
    public static func title(word: String, isHome: Bool?, notes: String?, withNote: Bool = true) -> String {
        let note = notes.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
        var head = AppLanguage.t(word)
        if let isHome, !saysEither(note) { head = isHome ? tr("\(word) · Home") : tr("\(word) · Away") }
        return [head, withNote ? note : nil].compactMap { $0 }.joined(separator: " · ")
    }

    /// Whether a note already names the venue side.
    static func saysEither(_ note: String?) -> Bool {
        guard let note else { return false }
        var normalized = " "
        for char in note.lowercased() { normalized.append(char.isLetter || char.isNumber ? char : " ") }
        normalized.append(" ")
        return ["home", "away", "heim", "auswärts", "heimspiel", "auswärtsspiel"].contains { normalized.contains(" \($0) ") }
    }

    /// The record in words, zero parts left out: "2 wins · 1 loss". nil when nothing was won, drawn or lost
    /// (a race, a judged sport): no record then.
    public static func record(wins: Int, draws: Int, losses: Int) -> String? {
        var parts: [String] = []
        if wins > 0 { parts.append(wins == 1 ? tr("1 win") : tr("\(wins) wins")) }
        if draws > 0 { parts.append(draws == 1 ? tr("1 draw") : tr("\(draws) draws")) }
        if losses > 0 { parts.append(losses == 1 ? tr("1 loss") : tr("\(losses) losses")) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// "3 tips".
    public static func tips(_ count: Int) -> String {
        count == 1 ? tr("1 tip") : tr("\(count) tips")
    }

    /// F211: the one game worth asking about on top of the hub: the most recent one that is over, at most
    /// `days` days back, with no result yet. Newest first in, nil when none.
    public static func askResult(pastGames: [(id: String, date: Date)], results: Set<String>, now: Date = .now,
                                 days: Int = 7, calendar: Calendar = .current) -> String? {
        let today = calendar.startOfDay(for: now)
        for game in pastGames.sorted(by: { $0.date > $1.date }) {
            let age = calendar.dateComponents([.day], from: calendar.startOfDay(for: game.date), to: today).day ?? 0
            if age > days { return nil }
            if age >= 0, !results.contains(game.id) { return game.id }
        }
        return nil
    }

    /// F211: the next game's second line, "Friday · in 3 days · 4:00 PM" (time only when it is known).
    public static func whenLine(weekday: String, days: Int, time: String?) -> String {
        let away = days == 0 ? tr("today") : days == 1 ? tr("tomorrow") : tr("in \(days) days")
        return [weekday, away, time].compactMap { $0 }.joined(separator: " · ")
    }
}

/// K15: "Your chance" is picked in words, nothing preset. Each word stores one value inside its own band of
/// `CompetitionCoach.chanceWord`, so older builds read the same word back.
public enum ChanceChoice: Int, CaseIterable, Sendable {
    case underdog = 20, tough = 40, even = 50, good = 65, favourite = 85

    public var title: String { CompetitionCoach.chanceWord(rawValue) }

    /// The choice a stored value belongs to.
    public static func from(chance: Int) -> ChanceChoice {
        allCases.first { CompetitionCoach.chanceWord($0.rawValue) == CompetitionCoach.chanceWord(chance) } ?? .even
    }
}
