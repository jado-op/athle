import Foundation

/// The shortest way to say it: "Mon Wed Fri", "Mo Mi Fr", "Monday through Thursday". The reader wants whole names joined by
/// "and", so a list or a span is written out for it. The page asks for practice days: days alone mean practice, and what was
/// read is confirmed before it counts.
enum WeekdayList {
    /// Weekday (1 = Sunday) by the lowercase word, English and German.
    private static let names: [String: Int] = [
        "sunday": 1, "sundays": 1, "sun": 1, "sonntag": 1, "sonntags": 1, "monday": 2, "mondays": 2, "mon": 2, "montag": 2, "montags": 2,
        "tuesday": 3, "tuesdays": 3, "tue": 3, "tues": 3, "dienstag": 3, "dienstags": 3, "wednesday": 4, "wednesdays": 4, "wed": 4, "weds": 4,
        "mittwoch": 4, "mittwochs": 4, "thursday": 5, "thursdays": 5, "thu": 5, "thur": 5, "thurs": 5, "donnerstag": 5, "donnerstags": 5,
        "friday": 6, "fridays": 6, "fri": 6, "freitag": 6, "freitags": 6, "saturday": 7, "saturdays": 7, "sat": 7, "samstag": 7, "samstags": 7,
    ]
    /// Two letters are words too ("do", "so"): only with a capital, and only beside another day.
    private static let short = ["So": 1, "Mo": 2, "Di": 3, "Mi": 4, "Do": 5, "Fr": 6, "Sa": 7]
    private static let german: Set<String> = ["sonntag", "montag", "dienstag", "mittwoch", "donnerstag", "freitag", "samstag"]
    private static let english = ["", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private static let deutsch = ["", "Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
    private static let joins: Set<String> = ["and", "und", "&", "+", ",", "y", "et", "e", "と", "や", "・", "、"]
    private static let spans: Set<String> = ["to", "through", "thru", "till", "until", "bis", "-", "–", "a", "à", "al", "au", "até", "から", "〜"]

    private static func day(_ word: String) -> Int? { names[word.lowercased()] ?? short[word] }

    /// Spanish, French, Portuguese, Italian or Japanese with its days and "practice" in English; nil when no day is in it.
    static func inEnglish(_ text: String) -> String? {
        var plain = text.lowercased().replacingOccurrences(of: "曜日", with: "曜")
        let own = plain
        for mark in ["と", "や", "・", "、", "から", "〜"] { plain = plain.replacingOccurrences(of: mark, with: " \(mark) ") }
        let english = TellSpelling.translate(plain)
        guard english != plain else { return nil }
        var words = english.split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.contains(where: { day($0.trimmingCharacters(in: .punctuationCharacters)) != nil }) else { return nil }
        // Small words that only tie a Japanese sentence together.
        if own.unicodeScalars.contains(where: TellSpelling.isUnspaced) { words.removeAll { ["に", "は", "の", "が", "を", "まで", "です", "があります"].contains($0) } }
        // "de lunes a jueves", "du lundi au jeudi", "los lunes": nothing in front of the day.
        let before: Set<String> = ["de", "du", "da", "dal", "dalla", "di", "el", "los", "le", "les", "il", "na", "nas", "às"]
        for index in words.indices.dropLast().reversed() where before.contains(words[index]) && day(words[index + 1]) != nil { words.remove(at: index) }
        return words.joined(separator: " ")
    }

    /// "Friday", "morgen": a day is in these words (English and German; the others through `inEnglish`).
    static func namesADay(_ text: String) -> Bool {
        text.lowercased().split(whereSeparator: { !$0.isLetter }).contains { names[String($0)] != nil || relative.contains(String($0)) }
    }

    /// The days a word names, seen from `today`: "Friday" the next one, "tomorrow", "weekend" both of its days. Whole words only.
    static func dates(_ word: String, from today: Date, calendar: Calendar) -> [Date] {
        let word = word.lowercased(), week = LivingWeek.dates(from: today, calendar: calendar)
        if let day = names[word] { return week.filter { calendar.component(.weekday, from: $0) == day } }
        if ["weekend", "wochenende"].contains(word) { return week.filter { [1, 7].contains(calendar.component(.weekday, from: $0)) } }
        let ahead = ["today": 0, "tonight": 0, "heute": 0, "tomorrow": 1, "morgen": 1, "übermorgen": 2]
        return ahead[word].map { [week[$0]] } ?? []
    }

    private static let relative: Set<String> = ["today", "tonight", "tomorrow", "weekend", "heute", "morgen", "übermorgen", "wochenende"]

    static func written(_ text: String) -> String {
        var spaced = text
        for mark in [",", "&", "+", "–", "/"] { spaced = spaced.replacingOccurrences(of: mark, with: mark == "/" ? " , " : " \(mark) ") }
        // "Mon-Thu", but not "off-season".
        let words = spaced.split(whereSeparator: \.isWhitespace).flatMap { word -> [String] in
            let parts = word.split(separator: "-").map(String.init)
            return parts.count == 2 && parts.allSatisfy { day($0) != nil } ? [parts[0], "-", parts[1]] : [String(word)]
        }
        var out: [String] = [], index = 0, wroteList = false, onlyDays = true
        while index < words.count {
            guard let first = day(words[index]) else {
                if !joins.contains(words[index].lowercased()) { onlyDays = false }
                out.append(words[index]); index += 1
                continue
            }
            var found = [first], end = index + 1, isGerman = short[words[index]] != nil || words[index].lowercased().hasSuffix("tag") || words[index].lowercased().hasPrefix("mittwoch")
            while end < words.count {
                var next = end
                let word = words[next].lowercased()
                let isSpan = spans.contains(word)
                if isSpan || joins.contains(word) { next += 1 }
                // ", and"
                if !isSpan, next > end, next < words.count, joins.contains(words[next].lowercased()) { next += 1 }
                guard next < words.count, let other = day(words[next]) else { break }
                if isSpan, var step = found.last {
                    for _ in 0..<7 where step != other { step = step % 7 + 1; found.append(step) }
                } else { found.append(other) }
                if german.contains(words[next].lowercased()) { isGerman = true }
                end = next + 1
            }
            if found.count == 1 {
                // A two-letter word alone is a word, not a day.
                if names[words[index].lowercased()] == nil { onlyDays = false }
                out.append(words[index])
            } else {
                var seen = Set<Int>()
                let list = found.filter { seen.insert($0).inserted }.map { isGerman ? deutsch[$0] : english[$0] }
                let practiceFollows = end < words.count && ["practice", "training", "practices", "trainings"].contains(words[end].lowercased())
                if practiceFollows { out.append(words[end]); end += 1 }
                out.append(isGerman ? "am" : "on")
                out.append(list.joined(separator: isGerman ? " und " : " and "))
                wroteList = true
            }
            index = end
        }
        guard onlyDays, !out.isEmpty else { return wroteList ? out.joined(separator: " ").replacingOccurrences(of: " ,", with: ",") : text }
        return "practice " + (wroteList ? "" : "on ") + out.joined(separator: " ")
    }
}
