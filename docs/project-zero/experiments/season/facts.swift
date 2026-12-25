import Foundation

// Project Zero stage 6: what the app's own code does with season sentences, calendar files and a phone that changes time zone.
// Compiled with the engine sources plus the Foundation parts of CalendarImport.swift, DayStatus.swift and ProgressModels.swift (run.sh).

func cal(_ zone: String) -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: zone)!; c.firstWeekday = 2; return c }
let ny = cal("America/New_York"), berlin = cal("Europe/Berlin"), la = cal("America/Los_Angeles")
func at(_ c: Calendar, _ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date { c.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))! }
func show(_ d: Date, _ c: Calendar) -> String { let p = c.dateComponents([.hour, .minute], from: d); return DayKey.of(d, calendar: c) + String(format: " %02d:%02d", p.hour!, p.minute!) }

func describe(_ p: TellParser.Proposal, _ c: Calendar) -> String {
    func k(_ d: Date) -> String { String(DayKey.of(d, calendar: c).dropFirst(5)) }
    switch p {
    case .competition(let d, let kind, _, _): return "\(kind.rawValue) \(k(d))"
    case .competitionOff(let d): return "remove competition \(k(d))"
    case .dayStatus(let s, let f, let n): return "\(s) \(k(f)) for \(n) d"
    case .noGym(let f, let n): return "no gym \(k(f)) for \(n) d"
    case .practice(let f, let n, let on): return "practice \(on ? "on" : "off") \(k(f)) for \(n) d"
    case .examWeek(let d): return "exam week of \(k(d))"
    case .season(let s, let d): return "season \(s) \(k(d))"
    case .busy(let f, let n): return "can't train \(k(f)) for \(n) d"
    default: return "\(p)".components(separatedBy: "(").first ?? ""
    }
}

print("## Tell (now = Friday 10 January 2031, New York)\n")
let now = at(ny, 2031, 1, 10, 12)
let known = [at(ny, 2031, 1, 12, 9), at(ny, 2031, 1, 18, 9), at(ny, 2031, 1, 19, 9)]
print("Already in the app: races on Sunday 12, Saturday 18 and Sunday 19 January.\n\n| Sentence | Changes offered | Shown as not understood |\n|---|---|---|")
for s in [
    "race on Saturday January 18", "races on January 18 and January 19", "tournament Friday to Sunday", "tournament from January 20 to January 26",
    "state championship on February 8", "important race on February 8", "qualifier on February 8, and if I qualify the final is on March 1",
    "Sunday's race is cancelled because of the weather", "Sunday's race got postponed", "the race on Sunday is moved to Wednesday", "the race on Sunday is postponed to Wednesday",
    "the race on Sunday was cancelled and is now on Wednesday",
    "training camp from January 18 to January 26", "ski camp in Austria from January 18 to January 26", "I'm flying to Europe on January 17 and back on January 27",
    "I'm travelling from January 17 to January 27", "winter break until January 20", "exams from February 3 to February 7", "exams next week",
    "practice every Monday and Wednesday from now on", "no practice next week", "season starts on November 15", "my basketball season starts on February 1",
    "I'm not playing soccer anymore", "we have a new coach", "two games on Saturday", "we might have a game on Sunday", "race on Sunday if the weather is good",
] {
    let r = TellParser.parse(s, now: now, calendar: ny, locale: Locale(identifier: "en_US"))
    let changes = r.moves.flatMap { TellParser.moved($0, known: known, now: now, calendar: ny) } + r.proposals
    print("| \(s) | \(changes.map { describe($0, ny) }.joined(separator: "; ")) | \(r.unread.isEmpty ? "" : "yes") |")
}

func ics(_ body: String) -> String { "BEGIN:VCALENDAR\nVERSION:2.0\n" + body + "\nEND:VCALENDAR" }
func event(_ uid: String, _ title: String, _ start: String, _ end: String? = nil, _ more: String = "") -> String {
    "BEGIN:VEVENT\nUID:\(uid)\nSUMMARY:\(title)\nDTSTART\(start)\n" + (end.map { "DTEND\($0)\n" } ?? "") + more + "END:VEVENT"
}
let window = DateInterval(start: at(ny, 2031, 1, 1), end: at(ny, 2031, 6, 30))
func read(_ text: String, _ c: Calendar) -> [ScheduleEvent] { ICSParser.events(from: text, feedID: "team", schoolCalendar: false, window: window, calendar: c) }

print("\n## Calendar file\n\n| Event in the file | ATHLE reads |\n|---|---|")
let D = ";VALUE=DATE:"
for (label, text) in [
    ("Slalom Race, 18 Jan", event("1", "Slalom Race", D + "20310118")),
    ("Giant Slalom - FIS Oberstdorf, 18 Jan", event("2", "Giant Slalom - FIS Oberstdorf", D + "20310118")),
    ("State Championship, 14-16 March (one event)", event("3", "State Championship", D + "20310314", D + "20310317")),
    ("Winter Cup, 24-26 Jan (one event)", event("4", "Winter Cup", D + "20310124", D + "20310127")),
    ("Training Camp Austria, 18-26 Jan (one event)", event("5", "Training Camp Austria", D + "20310118", D + "20310127")),
    ("Race, status TENTATIVE", event("6", "Slalom Race", D + "20310118", nil, "STATUS:TENTATIVE\n")),
    ("Race, status CANCELLED", event("7", "Slalom Race", D + "20310119", nil, "STATUS:CANCELLED\n")),
    ("Race postponed (in the title)", event("8", "Slalom Race - postponed", D + "20310119")),
    ("Game (TBD)", event("9", "Playoff Game TBD vs. TBD", D + "20310308")),
    ("Team flight to Munich", event("10", "Team flight to Munich", D + "20310117")),
    ("Practice monthly rule", event("11", "Practice", ":20310106T160000", ":20310106T180000", "RRULE:FREQ=MONTHLY;BYDAY=1MO\n")),
] {
    let out = read(ics(text), ny).map { "\($0.kind.rawValue)\($0.kind == .game ? " (\($0.competitionKind.lowercased()))" : "") \(DayKey.of($0.start, calendar: ny))\($0.cancelled ? ", cancelled" : "")" }
    print("| \(label) | \(out.isEmpty ? "nothing" : out.joined(separator: "; ")) |")
}

print("\n## The same facts after the phone changes time zone\n\n| Fact | Set in | Then read in | Before | After |\n|---|---|---|---|---|")
func row(_ what: String, _ a: (String, Calendar), _ b: (String, Calendar), _ d: Date) { print("| \(what) | \(a.0) | \(b.0) | \(show(d, a.1)) | \(show(d, b.1)) |") }
row("Race without a time (midnight)", ("New York", ny), ("Berlin", berlin), at(ny, 2031, 2, 8))
row("Race without a time (midnight)", ("New York", ny), ("Los Angeles", la), at(ny, 2031, 2, 8))
row("Race without a time (midnight)", ("Berlin", berlin), ("New York", ny), at(berlin, 2031, 2, 8))
row("Race in Austria at 09:30, typed in at home", ("New York", ny), ("Berlin", berlin), at(ny, 2031, 1, 25, 9, 30))
func exam(_ set: Calendar, _ get: Calendar) -> String {
    ScheduleStore.manualExamWeeks = [ScheduleStore.weekStart(of: at(set, 2031, 2, 3, 12), calendar: set).timeIntervalSince1970]
    return "\(ScheduleStore.isManualExamWeek(at(set, 2031, 2, 4, 12), calendar: set)) | \(ScheduleStore.isManualExamWeek(at(get, 2031, 2, 4, 12), calendar: get))"
}
print("| Exam week 3-9 Feb marked by hand: is Tuesday in it? | New York | Berlin | \(exam(ny, berlin)) |")
print("| Exam week 3-9 Feb marked by hand: is Tuesday in it? | Berlin | New York | \(exam(berlin, ny)) |")
DayStatusStore.schedule(.travel, from: at(ny, 2031, 1, 17), days: 11, now: now, calendar: ny)
func away(_ c: Calendar) -> String { (15...30).filter { DayStatusStore.status(on: at(c, 2031, 1, $0, 12), calendar: c) == .travel }.map(String.init).joined(separator: " ") }
print("| Travelling 17-27 January, told at home: which days count, at noon | New York | Berlin | \(away(ny)) | \(away(berlin)) |")
let start = at(berlin, 2031, 2, 1), end = at(berlin, 2031, 3, 31)
print("| Season 1 Feb - 31 March: phase on 31 March | Berlin | New York | \(PhaseCalculator.phase(today: at(berlin, 2031, 3, 31, 12), seasonStart: start, seasonEnd: end, calendar: berlin, preSeasonStart: nil).rawValue) | \(PhaseCalculator.phase(today: at(ny, 2031, 3, 31, 12), seasonStart: start, seasonEnd: end, calendar: ny, preSeasonStart: nil).rawValue) |")

print("\n## A connected calendar while travelling: does an event keep its identity?\n\nThe athlete removed it or changed it by hand; that is remembered under the event's id.\n\n| Event | Same id in Berlin as in New York? | Start in Berlin |\n|---|---|---|")
for (label, text) in [
    ("All day", event("a", "Slalom Race", D + "20310118")),
    ("09:30 with no zone", event("b", "Slalom Race", ":20310118T093000")),
    ("09:30 with its zone (TZID=America/New_York)", event("c", "Slalom Race", ";TZID=America/New_York:20310118T093000")),
    ("In UTC", event("d", "Slalom Race", ":20310118T143000Z")),
] {
    let a = read(ics(text), ny)[0], b = read(ics(text), berlin)[0]
    print("| \(label) | \(a.id == b.id ? "yes" : "**no**") | \(show(b.start, berlin)) |")
}
let first = read(ics(event("e", "Race", ";TZID=America/New_York:20310118T093000")), ny)[0], moved = read(ics(event("e", "Race", ";TZID=America/New_York:20310118T100000")), ny)[0]
print("| Same zone, start moved from 09:30 to 10:00 | \(first.id == moved.id ? "yes" : "**no**") | |")

print("\n## Practice from a calendar in a week without practice\n\nPractice set by hand: Monday and Wednesday. nil = the days set by hand apply again.\n\n| Week | Calendar says about Monday |\n|---|---|")
func says(_ v: Bool?) -> String { v.map(String.init) ?? "**nil**" }
let normal = ImportedSchedule(byFeed: ["t": read(ics(event("p", "Practice", ":20310113T160000")), ny)])
let called = ImportedSchedule(byFeed: ["t": read(ics(event("p", "Practice", ":20310113T160000", nil, "STATUS:CANCELLED\n")), ny)])
let holiday = ImportedSchedule(byFeed: ["t": read(ics(event("h", "Winter break - no school", D + "20310113", D + "20310118")), ny)])
for (label, s) in [("Practice on Monday", normal), ("Monday marked as cancelled", called), ("Winter break, practices taken out", holiday)] { print("| \(label) | \(says(s.practiceStatus(on: at(ny, 2031, 1, 13, 12), calendar: ny))) |") }

print("\n## Next season (season stored: 15 Nov 2030 - 31 March 2031)\n\n| Day | Phase | Offered on Home |\n|---|---|---|")
let s0 = at(ny, 2030, 11, 15), s1 = at(ny, 2031, 3, 31)
for (y, m, d) in [(2031, 3, 31), (2031, 4, 20), (2031, 5, 1), (2031, 9, 20), (2031, 11, 15), (2032, 1, 10)] {
    let t = at(ny, y, m, d, 12)
    let phase = PhaseCalculator.phase(today: t, seasonStart: s0, seasonEnd: s1, calendar: ny, preSeasonStart: nil).rawValue
    let offer: String
    switch NextSeason.offer(start: s0, end: s1, games: [], quietSince: nil, today: t, calendar: ny) {
    case .next(let dates?): offer = "\(DayKey.of(dates.start, calendar: ny)) to \(DayKey.of(dates.end, calendar: ny))"
    case .next(nil): offer = "dates open"
    case .stillCompeting: offer = "still competing"
    case nil: offer = "nothing"
    }
    print("| \(DayKey.of(t, calendar: ny)) | \(phase) | \(offer) |")
}

print("\n## What the athlete is told when the plan changes\n\n| Change | Line |\n|---|---|")
func day(_ offset: Int, _ items: [TrainingCalendar.Item]) -> PlannedDay { PlannedDay(date: ny.date(byAdding: .day, value: offset, to: ny.startOfDay(for: now))!, items: items) }
let race = TrainingCalendar.Item(kind: .game, state: .planned, title: "Race", detail: "9:00 AM · away"), later = TrainingCalendar.Item(kind: .game, state: .planned, title: "Race", detail: "2:00 PM · away")
let gym = TrainingCalendar.Item(kind: .workout, state: .planned, title: "Legs", detail: nil), second = TrainingCalendar.Item(kind: .game, state: .planned, title: "Race", detail: "3:00 PM · away")
for (label, offset, a, b) in [("Race cancelled, tomorrow", 1, [race], []), ("Race added on a gym day in 3 days", 3, [gym], [race]), ("Race moved from 9 am to 2 pm", 3, [race], [later]),
                              ("A second race the same day", 3, [race], [race, second]), ("Race cancelled today", 0, [race], [])] as [(String, Int, [TrainingCalendar.Item], [TrainingCalendar.Item])] {
    let changes = PlanChanges.compare(PlanRecord(builtAt: now, days: [day(offset, a)]), PlanRecord(builtAt: now, days: [day(offset, b)]), calendar: ny, now: now)
    print("| \(label) | \(changes.first.map { PlanChanges.line($0, event: "Race", calendar: ny, now: now) } ?? "nothing") |")
}
