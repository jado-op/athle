import Foundation

// Tests 3 and 4 and the levels: writes what the simulator plays, once as stage 6 entered it, once through the prototype.
// `<name>.json` = as entered today, `<name>--new.json` = the prototype.

func writeJourneys(season: String, lab: String, to out: String) {
    let fm = FileManager.default, ny = phone("America/New_York")
    let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
    func load(_ path: String) -> SimRequest? { fm.contents(atPath: path).flatMap { try? JSONDecoder().decode(SimRequest.self, from: $0) } }
    func save(_ r: SimRequest, _ name: String) { try! encoder.encode(r).write(to: URL(fileURLWithPath: "\(out)/\(name).json")) }
    let competition: Set<String> = ["gameAdded", "keyEvent", "gameCancelled", "gameMoved"]
    func isCompetition(_ e: SimEvent) -> Bool { competition.contains(e.kind) }
    func life(_ r: SimRequest) -> [SimEvent] { (r.events ?? []).filter { !isCompetition($0) } }
    func with(_ r: SimRequest, _ events: [SimEvent], _ title: String? = nil) -> SimRequest { var r = r; r.events = events; r.title = title ?? r.title; return r }
    func d(_ n: Int) -> EventDay { Adapter.day0.adding(n) }

    // Test 4. Journeys as they are: every competition goes into today's list as today (one row, a date), is stored, read back on
    // a phone, turned into a prototype event without new fields, and handed to the engine.
    func through(_ r: SimRequest) -> SimRequest {
        var rows: [String: CloudDocs.CompetitionDoc] = [:], snaps: [Snapshot] = [], passed: [SimEvent] = []
        func add(_ day: Int, _ kind: String) { rows["\(day)"] = .init(id: "\(day)", sportSlug: r.athlete.sport, date: d(day).date(in: ny), kind: kind == "keyEvent" ? "MEET" : "GAME", isHome: true, notes: nil) }
        let list = (r.events ?? []).filter(isCompetition)
        let times = Set(list.map { $0.announced ?? Int.min }).sorted()
        for t in times {
            for e in list where (e.announced ?? Int.min) == t {
                switch e.kind {
                case "gameAdded", "keyEvent": for x in e.day...(e.until ?? e.day) { add(x, e.kind) }
                case _ where rows["\(e.day)"] == nil: passed.append(e)        // the weekly game of the schedule, not in the list
                case "gameMoved": let k = rows.removeValue(forKey: "\(e.day)")!.kind; add(e.to!, k == "MEET" ? "keyEvent" : "gameAdded")
                default: rows["\(e.day)"] = nil
                }
            }
            snaps.append(Snapshot(announced: t == Int.min ? nil : t, events: rows.values.map { Store.event(stored($0), phone: ny) }))
        }
        return with(r, Adapter.simEvents(snaps, life: life(r) + passed))
    }
    var seasons: [String: SimRequest] = [:]
    for f in try! fm.contentsOfDirectory(atPath: season).sorted() where f.hasSuffix(".json") {
        let name = String(f.dropLast(5)), r = load("\(season)/\(f)")!
        seasons[name] = r; save(r, "season-\(name)"); save(through(r), "season-\(name)--new")
    }
    var same = 0, all = 0
    for f in (try! fm.contentsOfDirectory(atPath: lab)).sorted() where f.hasSuffix(".json") {
        guard let r = load("\(lab)/\(f)") else { continue }
        all += 1
        if (r.events ?? []).contains(where: isCompetition) { save(r, "lab-\(f.dropLast(5))"); save(through(r), "lab-\(f.dropLast(5))--new") } else { same += 1 }
    }
    try! "\(same) of \(all)".write(toFile: "\(out)/untouched.txt", atomically: true, encoding: .utf8)

    // Test 3 and its relatives.
    func event(_ sport: String, _ kind: EventKind, _ a: Int, _ b: Int? = nil, _ change: (inout PlannedEvent) -> Void = { _ in }) -> PlannedEvent {
        var e = PlannedEvent(id: "\(kind)\(a)", sport: sport, kind: kind, first: d(a), last: d(b ?? a)); change(&e); return stored(e)
    }
    let soccer = seasons["b1-tournament-one-entry"]!, league = [5, 6, 12].map { event("soccer", .game, $0) }
    func soc(_ events: [Snapshot], _ title: String) -> SimRequest { with(soccer, Adapter.simEvents(events, life: []), title) }
    save(soc([Snapshot(events: league + [event("soccer", .tournament, 18, 20)])], "Tournament entered once, 24 to 26 January"), "b-tournament-once--new")
    // A week-long tournament: through Tell today it is its first day.
    save(with(soccer, [5, 6, 12].map { SimEvent(day: $0, kind: "gameAdded") } + [SimEvent(day: 14, kind: "keyEvent")], "Week-long tournament, first day only"), "b-week-today")
    save(soc([Snapshot(events: league + [event("soccer", .tournament, 14, 20)])], "Week-long tournament, 20 to 26 January"), "b-week--new")

    // The ski racer with a real camp, a trip, two race weekends entered once, and the Sunday that moves to Wednesday.
    let ski = seasons["a2-camp-as-practice"]!, exams = life(ski).filter { $0.kind == "examWeek" }, racesNow = (ski.events ?? []).filter(isCompetition)
    let away = [SimEvent(day: 11, kind: "travelNoGym"), SimEvent(day: 21, kind: "travelNoGym"), SimEvent(day: 12, until: 20, kind: "travelEquipment", value: "bodyweight")]
    let camp = [event("skiing", .camp, 12, 20)]
    let first = event("skiing", .game, 33, 34), second = event("skiing", .game, 40, 41)
    var shorter = first; shorter.last = d(33)
    let weather = [Snapshot(events: camp + [first, second]), Snapshot(announced: 33, events: camp + [shorter, second, event("skiing", .game, 37)])]
    save(with(ski, exams + away + [SimEvent(day: 12, kind: "extraPractice")] + racesNow, "Camp read from a calendar today: one practice, on its first day"), "a-camp-today")
    save(with(ski, exams + away + racesNow, "Camp not stored at all"), "a-camp-none")
    save(with(ski, Adapter.simEvents(weather, life: exams + away), "Camp as a range, race weekends entered once, Sunday moved to Wednesday"), "a-camp--new")
    let harder = Adapter.simEvents(weather, life: exams + away).map { e -> SimEvent in var e = e; if e.kind == "extraPractice" { e.intensity = "hard" }; return e }
    save(with(ski, harder, "The same, camp practice marked as hard"), "a-camp-hard--new")

    // Importance: every value, same requests.
    let swim = seasons["c2-only-big-ones"]!
    for i in Importance.allCases {
        let list = [5, 19, 33, 54].map { event("swimming-diving", .game, $0) { $0.importance = i } } + [event("swimming-diving", .meet, 40) { $0.importance = i }, event("swimming-diving", .meet, 67, 69) { $0.importance = i }]
        save(with(swim, Adapter.simEvents([Snapshot(events: list)], life: []), "Importance: \(i.rawValue)"), "c-importance-\(i.rawValue)--new")
    }
    // "If I qualify": the championship is a maybe until the evening of the qualifier.
    func meets(_ level: Level, cancelled: Bool = false) -> [PlannedEvent] {
        [5, 19, 33, 54].map { event("swimming-diving", .game, $0) } + [event("swimming-diving", .meet, 40), event("swimming-diving", .meet, 67, 69) { $0.level = level; $0.cancelled = cancelled }]
    }
    save(with(swim, Adapter.simEvents([Snapshot(events: meets(.proposed))], life: []), "Championship stays a maybe"), "c-maybe--new")
    save(with(swim, Adapter.simEvents([Snapshot(events: meets(.proposed)), Snapshot(announced: 41, events: meets(.confirmed))], life: []), "Championship confirmed the day after the qualifier"), "c-confirmed--new")

    // "We might play on Tuesday the 21st."
    func might(_ level: Level?, cancelled: Bool = false) -> [PlannedEvent] { league + (level.map { l in [event("soccer", .game, 15) { $0.level = l; $0.cancelled = cancelled }] } ?? []) }
    save(soc([Snapshot(events: might(nil))], "No game"), "p-none")
    save(soc([Snapshot(events: might(.confirmed))], "Game known from the start (how \"tentative\" in a calendar counts today)"), "p-certain")
    save(soc([Snapshot(events: might(.proposed))], "Might play, never answered"), "p-maybe--new")
    save(soc([Snapshot(events: might(.assumed))], "Our guess, never answered"), "p-assumed--new")
    save(soc([Snapshot(events: might(.proposed)), Snapshot(announced: 8, events: might(.confirmed))], "Might play, confirmed a week before"), "p-week--new")
    save(soc([Snapshot(events: might(.proposed)), Snapshot(announced: 15, events: might(.confirmed))], "Might play, confirmed on the day"), "p-day--new")
    save(soc([Snapshot(events: might(.confirmed)), Snapshot(announced: 8, events: might(.confirmed, cancelled: true)), Snapshot(announced: 9, events: might(.confirmed))], "Cancelled a week before, back a day later"), "p-restored--new")
    save(soc([Snapshot(events: might(.confirmed)), Snapshot(announced: 13, events: might(.confirmed, cancelled: true)), Snapshot(announced: 14, events: might(.confirmed))], "Cancelled two days before, back one day before"), "p-restored-late--new")

    // Two sports, each game under its own.
    let two = seasons["d1-soccer-stays-active"]!
    let mine = (two.events ?? []).filter(isCompetition).map { e in event([5, 12].contains(e.day) ? "soccer" : "basketball", .game, e.day) }
    save(with(two, Adapter.simEvents([Snapshot(events: mine)], life: life(two)), "Soccer active, every game under its own sport"), "d-own-sports--new")
}
