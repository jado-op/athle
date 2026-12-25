import Foundation

func calendar() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "America/New_York")!; c.firstWeekday = 2; return c }

/// Reads each message with the app's own rules and compares with the facts written down before. Writes a Markdown table.
func readMessages() {
    let c = calendar()
    func at(_ m: Int, _ d: Int, _ h: Int) -> Date { c.date(from: DateComponents(year: 2031, month: m, day: d, hour: h))! }
    let now = at(1, 10, 12), known = [at(1, 18, 13), at(1, 25, 13)]
    func day(_ d: Date) -> String { let p = c.dateComponents([.month, .day], from: d); return String(format: "%02d-%02d", p.month!, p.day!) }
    func facts(_ p: TellParser.Proposal) -> [String] {
        switch p {
        case .competition(let d, let kind, _, let timed):
            let t = c.dateComponents([.hour, .minute], from: d)
            return ["\(kind == .meet ? "game" : kind.rawValue) \(day(d))" + (timed ? String(format: " %02d:%02d", t.hour!, t.minute!) : "")]
        case .competitionOff(let d): return ["-game \(day(d))"]
        case .practice(let f, let n, let on): return ["\(on ? "" : "-")practice \(day(f))" + (n > 1 ? " x\(n)" : "")]
        case .examWeek(let d): return ["exam \(day(d))"]
        case .dayStatus(let s, let f, let n): return [(s == "sick" ? "sick" : "away") + " \(day(f)) x\(n)"]
        case .result: return ["result"]
        default: return ["\(p)".components(separatedBy: ", unread").first!.replacingOccurrences(of: "|", with: "/")]
        }
    }
    var tally: [String: [String: Int]] = [:]
    var rows: [String] = []
    for m in messages {
        let r = TellParser.parse(m.text, now: now, calendar: c, locale: Locale(identifier: m.locale))
        let got = (r.moves.flatMap { TellParser.moved($0, known: known, now: now, calendar: c) } + r.proposals).flatMap(facts)
        func matches(_ g: String, _ e: String) -> Bool { g == e }
        func timeLost(_ g: String, _ e: String) -> Bool { e.hasPrefix(g + " ") && !e.contains(" x") }   // right day, time not read
        let right = m.expect.filter { e in got.contains { matches($0, e) } }
        let lost = m.expect.filter { e in !right.contains(e) && got.contains { timeLost($0, e) } }
        // Right first day, but fewer days than the message said ("away 01-20 x1" for x5): incomplete, not wrong.
        func tooShort(_ g: String, _ e: String) -> Bool { e.contains(" x") && !g.hasPrefix("game") && g.components(separatedBy: " x")[0] == e.components(separatedBy: " x")[0] && g != e }
        let short = m.expect.filter { e in got.contains { tooShort($0, e) } }
        let wrong = got.filter { g in !m.expect.contains { matches(g, $0) || timeLost(g, $0) || tooShort(g, $0) } }
        let verdict = !wrong.isEmpty ? "WRONG" : right.count == m.expect.count ? "right" : right.isEmpty && lost.isEmpty && short.isEmpty ? "missed" : "partly"
        tally[m.kind, default: [:]][verdict, default: 0] += 1
        let flat = m.text.replacingOccurrences(of: "\n", with: " ⏎ ").replacingOccurrences(of: "|", with: "/")
        rows.append("| \(m.id) | \(flat) | \(m.expect.isEmpty ? "nothing" : m.expect.joined(separator: "; ")) | \(got.isEmpty ? "nothing" : got.joined(separator: "; ")) | \(r.unread.count + r.unsure.count > 0 ? "yes" : "") | \(verdict) |")
    }
    let verdicts = ["right", "partly", "missed", "WRONG"]
    print("| Kind of message | " + verdicts.joined(separator: " | ") + " |\n|---|---|---|---|---|")
    var seen: [String] = []
    for m in messages where !seen.contains(m.kind) { seen.append(m.kind); print("| \(m.kind) | " + verdicts.map { "\(tally[m.kind]?[$0] ?? 0)" }.joined(separator: " | ") + " |") }
    print("| **All** | " + verdicts.map { v in "\(tally.values.reduce(0) { $0 + ($1[v] ?? 0) })" }.joined(separator: " | ") + " |\n")
    print("| # | Message | Facts in it | What Tell offered | Says something wasn't used | |\n|---|---|---|---|---|---|\n" + rows.joined(separator: "\n"))
}
