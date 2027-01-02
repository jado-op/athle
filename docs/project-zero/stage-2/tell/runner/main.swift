// Reads lines "id<TAB>now(yyyy-MM-dd HH:mm)<TAB>sentence", runs the real TellParser, prints one JSON object per line.
// Compiled into the same module as the parser sources (see run.sh), so nothing in them is changed.
import Foundation

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "UTC")!
calendar.firstWeekday = 2
func formatter(_ pattern: String) -> DateFormatter {
    let f = DateFormatter()
    f.calendar = calendar; f.timeZone = calendar.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = pattern
    return f
}
let dayFormat = formatter("yyyy-MM-dd"), timeFormat = formatter("yyyy-MM-dd'T'HH:mm"), nowFormat = formatter("yyyy-MM-dd HH:mm")
func d(_ date: Date) -> String { dayFormat.string(from: date) }
func n(_ value: Int?) -> String { value.map(String.init) ?? "-" }

func text(_ p: TellParser.Proposal) -> String {
    switch p {
    case .competition(let date, let kind, let note, let hasTime):
        return "comp:\(kind.rawValue):\(hasTime ? timeFormat.string(from: date) : d(date))" + (note.map { " (\($0))" } ?? "")
    case .pain(let areas, let level): return "pain:\(areas.joined(separator: "+")):\(level)"
    case .headKnock: return "head"
    case .examWeek(let date): return "exam:\(d(date))"
    case .dayStatus(let kind, let from, let days): return "status:\(kind):\(d(from))+\(days)"
    case .noGym(let from, let days): return "noGym:\(d(from))+\(days)"
    case .practice(let from, let days, let on): return "practice:\(on ? "on" : "off"):\(d(from))+\(days)"
    case .goals(let goals): return "goals:" + goals.joined(separator: "+")
    case .season(let part, let from): return "season:\(part):\(d(from))"
    case .fatigue(let day, let regions, let level): return "fatigue:\(d(day)):\(regions.joined(separator: "+")):\(level)"
    case .training(let day, let qualities, let level): return "training:\(d(day)):\(qualities.joined(separator: "+")):\(level)"
    case .workout(let day, _, _, let names, let level, let minutes):
        return "workout:\(d(day)):\(names.joined(separator: "+")):\(level):\(n(minutes))"
    case .equipment(let from, let days, let tags): return "equip:\(d(from))+\(days):\(tags.joined(separator: "+"))"
    case .time(let day, let minutes): return "time:\(d(day)):\(minutes)"
    case .result(let day, let outcome, let score, let placement, let rating):
        return "result:\(d(day)):\(outcome):\(score ?? "-"):\(n(placement)):\(n(rating))"
    case .busy(let from, let days): return "busy:\(d(from))+\(days)"
    case .pushUps(let day, let count): return "push:\(d(day)):\(count)"
    case .competitionOff(let date): return "compOff:\(d(date))"
    case .wellAgain: return "well"
    }
}

while let line = readLine() {
    let parts = line.components(separatedBy: "\t")
    guard parts.count >= 3, let now = nowFormat.date(from: parts[1]) else { continue }
    let r = TellParser.parse(parts[2], now: now, calendar: calendar, locale: Locale(identifier: "en_US"))
    var proposals = r.proposals
    #if MOVES
    let known = (parts.count > 3 ? parts[3] : "").split(separator: ",").compactMap { dayFormat.date(from: String($0)) }
    proposals = r.moves.flatMap { TellParser.moved($0, known: known, now: now, calendar: calendar) } + proposals
    #endif
    let out: [String: Any] = ["id": parts[0], "proposals": proposals.map(text), "unread": r.unread, "questions": r.questions,
                              "safety": r.safety ?? "", "corrected": TellSpelling.correct(parts[2].lowercased())]
    print(String(data: try JSONSerialization.data(withJSONObject: out, options: [.sortedKeys]), encoding: .utf8)!)
}
