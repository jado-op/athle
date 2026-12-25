import Foundation

// The prototype from stage 6 ("four fields"): what an event would look like, and what today's engine would be handed.
// A test model. Nothing in the app uses it.

/// A set of deliberate faults (EV_BREAK), so that every check can be seen failing.
enum Break { static let on = Set((ProcessInfo.processInfo.environment["EV_BREAK"] ?? "").split(separator: ",").map(String.init)) }

/// A calendar day, never a moment: "2031-02-08".
struct EventDay: Codable, Hashable, Comparable, CustomStringConvertible {
    var key: String
    init(_ key: String) { self.key = key }
    /// The day the phone shows for a moment. Used once, when the athlete picks a day.
    init(_ date: Date, on phone: Calendar) { key = DayKey.of(date, calendar: phone) }
    init(from decoder: Decoder) throws { key = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(key) }
    private static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    private var noon: Date { date(in: Self.utc).addingTimeInterval(43_200) }
    /// The start of this day on a phone: for today's code, which still asks for moments.
    func date(in phone: Calendar) -> Date {
        let p = key.split(separator: "-").map { Int($0)! }
        return phone.startOfDay(for: phone.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12))!)
    }
    func adding(_ n: Int) -> EventDay { EventDay(noon.addingTimeInterval(Double(n) * 86_400), on: Self.utc) }
    func days(to other: EventDay) -> Int { Int((other.noon.timeIntervalSince(noon) / 86_400).rounded()) }
    static func < (a: EventDay, b: EventDay) -> Bool { a.key < b.key }
    var description: String { key }
}

enum EventKind: String, Codable { case game = "GAME", tournament = "TOURNAMENT", meet = "MEET", camp, trip }
enum Importance: String, Codable, CaseIterable { case normal, matters, main }
enum Level: String, Codable { case confirmed, proposed, assumed }

struct PlannedEvent: Codable, Equatable {
    var id: String                       // the competition it belongs to, or the calendar's own identity (`CalendarReader`)
    var sport: String
    var kind: EventKind
    var first: EventDay
    var last: EventDay
    var time: String? = nil              // "09:30", as said at the place
    var zone: String? = nil              // the place's zone, only when known
    var importance = Importance.normal
    var level = Level.confirmed
    var cancelled = false                // beside the level: a cancelled "maybe" comes back as a "maybe"
    var home = true
    var notes: String? = nil
    var removed = false                  // calendar events only: the athlete took it out
    var edited = false                   // calendar events only: the athlete's version stays
    var calendarTitle: String? = nil     // the calendar's own title, for recognising it (the note is the athlete's)
    var gone = false                     // not in the last download: remembered, not counted

    var countsForTraining: Bool { !cancelled && !removed && !gone && (level == .confirmed || Break.on.contains("proposed")) }
    var days: [EventDay] {
        let end = Break.on.contains("lastday") ? first : max(first, last)
        return (0...first.days(to: end)).map(first.adding)
    }
    /// What today's competition list calls it. Importance is not read here on purpose.
    var engineKind: EventKind {
        if Break.on.contains("importance"), kind == .game, importance == .main { return .tournament }
        return kind
    }
}

/// Exams, a season: only the days.
struct DaySpan: Codable { var first: EventDay; var last: EventDay; func contains(_ d: EventDay) -> Bool { first <= d && d <= last } }

// MARK: What the simulator is handed

/// The list as the athlete has it from `announced` on (nil = from the start).
struct Snapshot { var announced: Int?; var events: [PlannedEvent] }

enum Adapter {
    static let day0 = EventDay("2031-01-06")

    /// Turns the lists into the simulator's own events: a game or a key event per day, camps as practice, trips as days away.
    static func simEvents(_ snapshots: [Snapshot], life: [SimEvent]) -> [SimEvent] {
        var out: [SimEvent] = [], before: Set<String> = []
        for s in snapshots {
            var now: Set<String> = []
            for e in s.events where e.countsForTraining {
                switch e.kind {
                case .camp, .trip:
                    // The simulator knows these from the start, so a later change to a camp is not tested here.
                    guard s.announced == nil else { continue }
                    let a = day0.days(to: e.first), b = day0.days(to: e.days.last!)
                    out.append(SimEvent(day: a, until: b, kind: e.kind == .camp ? "extraPractice" : "travelNoGym"))
                default:
                    for d in e.days { now.insert("\(e.engineKind == .game ? "gameAdded" : "keyEvent")|\(day0.days(to: d))") }
                }
            }
            func split(_ k: String) -> (String, Int) { let p = k.split(separator: "|"); return (String(p[0]), Int(p[1])!) }
            let daysNow = Set(now.map { split($0).1 })
            for d in Set(before.subtracting(now).map { split($0).1 }).subtracting(daysNow).sorted() {
                out.append(SimEvent(day: d, kind: "gameCancelled", announced: s.announced))
            }
            for (kind, d) in now.subtracting(before).map(split).sorted(by: { ($0.1, $0.0) < ($1.1, $1.0) }) { out.append(SimEvent(day: d, kind: kind, announced: s.announced)) }
            before = now
        }
        return life + out
    }
}

// MARK: Stored beside today's list

/// Today's list stays as it is (one row per competition, its first day). The new fields live in a second list.
struct Beside: Codable {
    var event: PlannedEvent
    /// The row's date when this was written: an older version that moves the row leaves this behind.
    var rowDate: Date?
}

enum Store {
    /// The row an older app version can read. Camps, trips, cancelled and unconfirmed events have none: it would count them as on.
    static func row(_ e: PlannedEvent, phone: Calendar) -> CloudDocs.CompetitionDoc? {
        guard e.countsForTraining, e.kind != .camp, e.kind != .trip else { return nil }
        return .init(id: e.id, sportSlug: e.sport, date: moment(e, phone: phone), kind: e.kind.rawValue, isHome: e.home, notes: e.notes)
    }
    static func moment(_ e: PlannedEvent, phone: Calendar) -> Date {
        guard let t = e.time?.split(separator: ":").compactMap({ Int($0) }), t.count == 2 else { return e.first.date(in: phone) }
        var c = phone
        if let z = e.zone.flatMap(TimeZone.init(identifier:)) { c.timeZone = z }
        let p = e.first.key.split(separator: "-").map { Int($0)! }
        return c.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: t[0], minute: t[1]))!
    }
    /// A row from today's app becomes an event: one day, normal, confirmed. The day is read where the phone is now.
    static func event(_ r: CloudDocs.CompetitionDoc, phone: Calendar) -> PlannedEvent {
        let c = phone.dateComponents([.hour, .minute], from: r.date), day = EventDay(r.date, on: phone)
        return PlannedEvent(id: r.id, sport: r.sportSlug, kind: EventKind(rawValue: r.kind) ?? .game, first: day, last: day,
                            time: c.hour! + c.minute! > 0 ? String(format: "%02d:%02d", c.hour!, c.minute!) : nil, home: r.isHome, notes: r.notes)
    }
    /// Both lists read together after another version may have saved the first one.
    static func join(rows: [CloudDocs.CompetitionDoc], beside: [Beside], phone: Calendar) -> [PlannedEvent] {
        let known = Dictionary(uniqueKeysWithValues: beside.map { ($0.event.id, $0) })
        var out = rows.map { r -> PlannedEvent in
            let old = event(r, phone: phone)
            guard var b = known[r.id] else { return old }
            if let was = b.rowDate, was != r.date {          // moved by an older version: its day wins, the length stays
                let length = b.event.first.days(to: b.event.last)
                b.event.first = old.first; b.event.last = old.first.adding(length); b.event.time = old.time; b.event.zone = nil
            }
            b.event.sport = old.sport; b.event.kind = old.kind; b.event.home = old.home; b.event.notes = old.notes
            return b.event
        }
        // No row, on purpose: kept. A row that an older version deleted: gone.
        out += beside.filter { b in b.rowDate == nil && !rows.contains { $0.id == b.event.id } }.map(\.event)
        return out
    }
}
