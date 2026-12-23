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
}
