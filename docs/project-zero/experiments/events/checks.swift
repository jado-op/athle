import Foundation

// Tests 1, 2 and 5 from stage 6 and the smaller ones: today's app code against the prototype. Prints results.md's tables.

func phone(_ zone: String, week: Int = 2) -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: zone)!; c.firstWeekday = week; return c }
func short(_ z: String) -> String { z.components(separatedBy: "/").last!.replacingOccurrences(of: "_", with: " ") }
func clock(_ d: Date, _ c: Calendar) -> String { let p = c.dateComponents([.hour, .minute], from: d); return String(format: "%02d:%02d", p.hour!, p.minute!) }
func at(_ c: Calendar, _ day: EventDay, _ time: String) -> Date {
    let p = day.key.split(separator: "-").map { Int($0)! }, t = time.split(separator: ":").map { Int($0)! }
    return c.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: t[0], minute: t[1]))!
}

nonisolated(unsafe) var results: [(String, Bool, String)] = []
func check(_ name: String, _ ok: Bool, _ detail: String = "") { results.append((name, ok, detail)) }
/// Through the backup's own JSON and back, as every stored thing goes.
func stored<T: Codable>(_ v: T) -> T {
    let e = JSONEncoder(), d = JSONDecoder(); e.dateEncodingStrategy = .secondsSince1970; d.dateDecodingStrategy = .secondsSince1970
    return try! d.decode(T.self, from: e.encode(v))
}

// MARK: 1 · Time zones

func timeZones() {
    let zones = ["Pacific/Honolulu", "America/Los_Angeles", "America/New_York", "America/Santiago", "Europe/Berlin", "Africa/Cairo",
                 "Asia/Kathmandu", "Asia/Tokyo", "Australia/Sydney", "Pacific/Auckland", "Pacific/Kiritimati", "Pacific/Pago_Pago"]
    // An ordinary day, days on which clocks change (US, EU, Cairo, Sydney/Auckland, Santiago), a year's end, a leap day.
    let days = ["2031-02-08", "2031-03-09", "2031-03-30", "2031-04-06", "2031-04-25", "2031-09-07", "2031-10-26", "2031-11-02", "2031-12-31", "2032-02-29"].map { EventDay($0) }
    struct Count { var home = 0, homeAll = 0, away = 0, awayAll = 0 }
    var table: [(String, Count, Count)] = []
    func run(_ name: String, _ f: (Calendar, Calendar, EventDay) -> (Bool, Bool)) {
        var today = Count(), new = Count()
        for a in zones { for b in zones { for d in days {
            let (t, n) = f(phone(a), phone(b), d)
            if a == b { today.homeAll += 1; new.homeAll += 1; today.home += t ? 0 : 1; new.home += n ? 0 : 1 }
            else { today.awayAll += 1; new.awayAll += 1; today.away += t ? 0 : 1; new.away += n ? 0 : 1 }
        } } }
        table.append((name, today, new))
    }
    func rowThenEvent(_ e: PlannedEvent, _ a: Calendar, _ b: Calendar) -> PlannedEvent {
        if Break.on.contains("moment") { return Store.event(Store.row(e, phone: a)!, phone: b) }
        return stored(e)
    }
    func race(_ d: EventDay, _ time: String? = nil, _ zone: String? = nil) -> PlannedEvent { PlannedEvent(id: "r", sport: "skiing", kind: .meet, first: d, last: d, time: time, zone: zone) }
    run("Race without a time: same day") { a, b, d in
        let row = stored(Competition(sportSlug: "skiing", date: d.date(in: a), kind: .meet).doc)
        return (DayKey.of(row.date, calendar: b) == d.key, rowThenEvent(race(d), a, b).first == d)
    }
    for t in ["09:30", "19:30"] {
        run("Race at \(t) where it was typed in: same day, same clock time") { a, b, d in
            let row = stored(Competition(sportSlug: "skiing", date: at(a, d, t), kind: .meet).doc)
            let e = rowThenEvent(race(d, t, a.timeZone.identifier), a, b)
            return (DayKey.of(row.date, calendar: b) == d.key && clock(row.date, b) == t, e.first == d && e.time == t)
        }
    }
    run("Race at 09:30 at a place far away, typed in at home, read there") { a, b, d in
        let row = stored(Competition(sportSlug: "skiing", date: at(a, d, "09:30"), kind: .meet).doc)
        let e = rowThenEvent(race(d, "09:30", b.timeZone.identifier), a, b)
        // Shown as said, and the moment for a reminder is right at the place.
        return (DayKey.of(row.date, calendar: b) == d.key && clock(row.date, b) == "09:30", e.first == d && e.time == "09:30" && clock(Store.moment(e, phone: a), b) == "09:30")
    }
    run("Exam week marked by hand: Monday to Sunday are in it, the days beside it aren't") { a, b, d in
        ScheduleStore.manualExamWeeks = [ScheduleStore.weekStart(of: at(a, d, "12:00"), calendar: a).timeIntervalSince1970]
        let monday = EventDay(a.dateInterval(of: .weekOfYear, for: at(a, d, "12:00"))!.start, on: a), week = stored(DaySpan(first: monday, last: monday.adding(6)))
        let wanted = (-1...7).map { (0...6).contains($0) }
        return ((-1...7).map { ScheduleStore.isManualExamWeek(at(b, monday.adding($0), "12:00"), calendar: b) } == wanted,
                (-1...7).map { week.contains(EventDay(at(b, monday.adding($0), "12:00"), on: b)) } == wanted)
    }
    run("Season's first and last day: still in season, the day after isn't") { a, b, d in
        let span = stored(DaySpan(first: d.adding(-60), last: d))
        func phases(_ s: Date, _ e: Date) -> Bool {
            [(d.adding(-60), true), (d, true), (d.adding(1), false)].allSatisfy { day, inside in
                (PhaseCalculator.phase(today: at(b, day, "12:00"), seasonStart: s, seasonEnd: e, calendar: b, preSeasonStart: nil) == .inSeason) == inside
            }
        }
        return (phases(d.adding(-60).date(in: a), d.date(in: a)), phases(span.first.date(in: b), span.last.date(in: b)))
    }
    print("## 1 · Time zones\n\nEvery pair of \(zones.count) zones (\(zones.map(short).joined(separator: ", "))) on \(days.count) dates: an ordinary one, days on which the clocks change in five places, New Year's Eve, a leap day. Numbers are wrong answers.\n")
    print("| Fact | Today, same zone | Today, another zone | Prototype, same zone | Prototype, another zone |\n|---|---|---|---|---|")
    for (n, t, p) in table {
        print("| \(n) | \(t.home) of \(t.homeAll) | **\(t.away) of \(t.awayAll)** | \(p.home) of \(p.homeAll) | \(p.away) of \(p.awayAll) |")
        check("Zones: \(n)", p.home + p.away == 0, "\(p.home + p.away) wrong")
    }
    let ny = phone("America/New_York"), sunday = phone("America/New_York", week: 1), tue = EventDay("2031-02-04")
    ScheduleStore.manualExamWeeks = [ScheduleStore.weekStart(of: at(ny, tue, "12:00"), calendar: ny).timeIntervalSince1970]
    print("\nSame zone, but the phone's week is changed from Monday to Sunday: is Tuesday still in the exam week? Today: \(ScheduleStore.isManualExamWeek(at(sunday, tue, "12:00"), calendar: sunday) ? "yes" : "**no**"). Prototype: yes, the days don't depend on it.")

    print("\n### The same cases as in stage 6\n\n| Fact | Entered in | Read in | Today | Prototype |\n|---|---|---|---|---|")
    for (a, b, time, place) in [("America/New_York", "Europe/Berlin", nil, nil), ("America/New_York", "America/Los_Angeles", nil, nil), ("Europe/Berlin", "America/New_York", nil, nil),
                                ("America/New_York", "Europe/Berlin", "09:30", "Europe/Vienna"), ("America/New_York", "Pacific/Auckland", "19:30", "America/New_York"),
                                ("Pacific/Auckland", "Pacific/Honolulu", nil, nil)] as [(String, String, String?, String?)] {
        let d = EventDay("2031-02-08"), old = time.map { at(phone(a), d, $0) } ?? d.date(in: phone(a)), e = rowThenEvent(race(d, time, place), phone(a), phone(b))
        print("| Race on 8 February, \(time.map { "\($0) in \(short(place!))" } ?? "no time") | \(short(a)) | \(short(b)) | \(DayKey.of(old, calendar: phone(b)).dropFirst(5)) \(clock(old, phone(b))) | \(e.first.key.dropFirst(5))\(e.time.map { " \($0) (\(short(e.zone ?? "")))" } ?? ", no time") |")
    }

    // Where it doesn't help.
    var wrong = 0, all = 0, moved = 0
    for a in zones { for b in zones where a != b { for d in days {
        all += 1
        let e = Store.event(Competition(sportSlug: "skiing", date: d.date(in: phone(a)), kind: .meet).doc, phone: phone(b))
        if e.first != d { wrong += 1 }
        if e.time != nil { moved += 1 }
    } } }
    print("\n### Where the prototype doesn't help\n")
    print("- **The first conversion.** Races stored today without a time, converted while the phone is in another zone: \(wrong) of \(all) land on the wrong day for good, and \(moved) get a time nobody entered. Converted at home: none.")
    let auckland = phone("Pacific/Auckland"), honolulu = phone("Pacific/Honolulu"), d = EventDay("2031-02-08"), start = at(auckland, d, "09:00")
    print("- **Counting days before a flight over the date line.** A race in Auckland on 8 February at 09:00 starts when a phone still in Honolulu says \(DayKey.of(start, calendar: honolulu).dropFirst(5)) \(clock(start, honolulu)). At that moment the prototype still says \"in \(EventDay(start, on: honolulu).days(to: d)) day\". It is right again after landing. The day that the flight skips is never planned as a day before the race, with either model.")
    check("Known loss: converting away from home goes wrong", wrong > 0)
}
extension Competition { var doc: CloudDocs.CompetitionDoc { .init(id: id, sportSlug: sportSlug, date: date, kind: kind.rawValue, isHome: isHome, notes: notes) } }

// MARK: 2 · A calendar race the athlete removed or changed

func ics(_ events: String..., head: String = "") -> String { "BEGIN:VCALENDAR\nVERSION:2.0\n\(head)" + events.joined(separator: "\n") + "\nEND:VCALENDAR" }
func vevent(_ uid: String?, _ title: String, _ start: String, _ more: String = "") -> String {
    "BEGIN:VEVENT\n" + (uid.map { "UID:\($0)\n" } ?? "") + "SUMMARY:\(title)\nDTSTART\(start)\n\(more)END:VEVENT"
}

struct FeedCase {
    var what: String, before: String, between: String? = nil, after: String, fly = false
    var pick = 0                          // which event the athlete removes (in order of time)
    var wantsBack = false                 // true: afterwards it is really another event and has to appear
    var watch = "2031-01"                 // which events count afterwards (part of the day)
    var expect = (true, true)             // prototype with the calendar's ID only, and with title and day as well: right?
}

@MainActor func calendars() {
    let ny = phone("America/New_York"), berlin = phone("Europe/Berlin"), now = at(ny, EventDay("2031-01-10"), "12:00")
    let window = DateInterval(start: now.addingTimeInterval(-7 * 86_400), end: now.addingTimeInterval(183 * 86_400))
    let Z = ";TZID=America/New_York:", D = ";VALUE=DATE:"
    func race(_ start: String, uid: String? = "e1", title: String = "Slalom Race", _ more: String = "") -> String { ics(vevent(uid, title, start, more)) }
    let weekly = "RRULE:FREQ=WEEKLY;COUNT=4\n"
    let cases = [
        FeedCase(what: "Nothing changed, read again", before: race(Z + "20310118T093000"), after: race(Z + "20310118T093000")),
        FeedCase(what: "Moved from 09:30 to 10:00", before: race(Z + "20310118T093000"), after: race(Z + "20310118T100000")),
        FeedCase(what: "Moved to the next day", before: race(Z + "20310118T093000"), after: race(Z + "20310119T093000")),
        FeedCase(what: "All-day race, flight to Berlin", before: race(D + "20310118"), after: race(D + "20310118"), fly: true),
        FeedCase(what: "Time without a zone, flight", before: race(":20310118T093000"), after: race(":20310118T093000"), fly: true),
        FeedCase(what: "Zone name the phone doesn't know, flight", before: race(";TZID=Team Time:20310118T093000"), after: race(";TZID=Team Time:20310118T093000"), fly: true),
        FeedCase(what: "Time with its zone, flight", before: race(Z + "20310118T093000"), after: race(Z + "20310118T093000"), fly: true),
        FeedCase(what: "Moved by 30 minutes and a flight", before: race(D + "20310118"), after: race(":20310118T100000"), fly: true),
        FeedCase(what: "One race of a weekly series moved by 30 minutes", before: ics(vevent("s", "League Match", Z + "20310111T093000", weekly)),
                 after: ics(vevent("s", "League Match", Z + "20310111T093000", weekly), vevent("s", "League Match", Z + "20310118T100000", "RECURRENCE-ID;TZID=America/New_York:20310118T093000\n")), pick: 1, watch: "2031-01-18"),
        FeedCase(what: "The same, the calendar names the date in UTC", before: ics(vevent("s", "League Match", Z + "20310111T193000", weekly)),
                 after: ics(vevent("s", "League Match", Z + "20310111T193000", weekly), vevent("s", "League Match", Z + "20310118T200000", "RECURRENCE-ID:20310119T003000Z\n")), pick: 1, watch: "2031-01-18"),
        FeedCase(what: "The whole series moved by 30 minutes", before: ics(vevent("s", "League Match", Z + "20310111T093000", weekly)), after: ics(vevent("s", "League Match", Z + "20310111T100000", weekly)), pick: 1, watch: "2031-01-18"),
        FeedCase(what: "The whole series moved from Saturday to Sunday", before: ics(vevent("s", "League Match", Z + "20310111T093000", weekly)), after: ics(vevent("s", "League Match", Z + "20310112T093000", weekly)), pick: 1, watch: "2031-01-19", expect: (false, false)),
        FeedCase(what: "\"This and all following\" edited: the rest becomes a new series with a new ID", before: ics(vevent("s", "League Match", Z + "20310111T093000", weekly)),
                 after: ics(vevent("s", "League Match", Z + "20310111T093000", "RRULE:FREQ=WEEKLY;COUNT=1\n"), vevent("s2", "League Match", Z + "20310118T100000", "RRULE:FREQ=WEEKLY;COUNT=3\n")), pick: 1, watch: "2031-01-18", expect: (false, true)),
        FeedCase(what: "The calendar gives new IDs on every download, nothing moved", before: race(Z + "20310118T093000", uid: "x1"), after: race(Z + "20310118T093000", uid: "x2"), expect: (false, true)),
        FeedCase(what: "New IDs on every download, moved by 30 minutes", before: race(Z + "20310118T093000", uid: "x1"), after: race(Z + "20310118T100000", uid: "x2"), expect: (false, true)),
        FeedCase(what: "New IDs on every download, moved to the next day", before: race(Z + "20310118T093000", uid: "x1"), after: race(Z + "20310119T093000", uid: "x2"), expect: (false, false)),
        FeedCase(what: "No ID in the file, moved by 30 minutes", before: race(Z + "20310118T093000", uid: nil), after: race(Z + "20310118T100000", uid: nil)),
        FeedCase(what: "No ID, all-day, flight", before: race(D + "20310118", uid: nil), after: race(D + "20310118", uid: nil), fly: true),
        FeedCase(what: "No ID, moved to the next day", before: race(Z + "20310118T093000", uid: nil), after: race(Z + "20310119T093000", uid: nil), expect: (false, false)),
        FeedCase(what: "No ID, title corrected", before: race(Z + "20310118T093000", uid: nil), after: race(Z + "20310118T093000", uid: nil, title: "Slalom Race Oberstdorf"), expect: (false, false)),
        FeedCase(what: "Cancelled by the coach, then on again", before: race(Z + "20310118T093000"), between: race(Z + "20310118T093000", "STATUS:CANCELLED\n"), after: race(Z + "20310118T093000", "SEQUENCE:2\n")),
        FeedCase(what: "Missing from one download, then back", before: race(Z + "20310118T093000"), between: ics(vevent("other", "Team Dinner", Z + "20310120T180000")), after: race(Z + "20310118T093000")),
        FeedCase(what: "*Another* game: the removed one is deleted, a new one with the same title is added that day", before: ics(vevent("g1", "Home Game", Z + "20310118T093000")), after: ics(vevent("g2", "Home Game", Z + "20310118T160000")), wantsBack: true, expect: (true, false)),
        FeedCase(what: "*Another* game: two games without IDs, same title and day; the second is removed, then the coach deletes the first and adds one at 18:00", before: ics(vevent(nil, "Home Game", Z + "20310118T093000"), vevent(nil, "Home Game", Z + "20310118T130000")),
                 after: ics(vevent(nil, "Home Game", Z + "20310118T130000"), vevent(nil, "Home Game", Z + "20310118T180000")), pick: 1, wantsBack: true, watch: "18:00", expect: (false, false)),
    ]
    func today(_ c: FeedCase, edit: Bool) -> (Bool, [String]) {
        ScheduleStore.hiddenGameIDs = []; ScheduleStore.editedGameIDs = []
        let a = Athlete(["skiing"]), ctx = ModelContext(a)
        func load(_ text: String, _ cal: Calendar) {
            let events = ICSParser.events(from: text, feedID: "team", schoolCalendar: false, window: window, calendar: cal)
            CalendarSync.applyGames(ImportedSchedule(byFeed: ["team": events]), athlete: a, context: ctx, now: now, calendar: cal)
        }
        load(c.before, ny)
        let game = a.competitions.sorted { $0.date < $1.date }[c.pick]
        if edit { CalendarSync.keepAthleteVersion(of: game); game.notes = "my note" } else { CalendarSync.removeForAthlete(game, context: ctx, calendar: ny) }
        let cal = c.fly ? berlin : ny
        if let text = c.between { load(text, ny) }
        load(c.after, cal)
        let hits = a.competitions.filter { DayKey.of($0.date, calendar: cal).hasPrefix(c.watch) || clock($0.date, cal) == c.watch }
        return (edit ? hits.contains { $0.notes == "my note" } : hits.isEmpty, hits.map { DayKey.of($0.date, calendar: cal) })
    }
    func proto(_ c: FeedCase, edit: Bool, _ reader: CalendarReader) -> Bool {
        var list = stored(reader.read(c.before, feed: "team", sport: "skiing", window: window, phone: ny).map(\.event).sorted { ($0.first.key, $0.time ?? "") < ($1.first.key, $1.time ?? "") })
        if edit { list[c.pick].edited = true; list[c.pick].notes = "my note" } else { list[c.pick].removed = true }
        if let text = c.between { list = stored(reader.refresh(list, with: reader.read(text, feed: "team", sport: "skiing", window: window, phone: ny))) }
        list = stored(reader.refresh(list, with: reader.read(c.after, feed: "team", sport: "skiing", window: window, phone: c.fly ? berlin : ny)))
        let hits = list.filter { !$0.gone }.filter { $0.first.key.hasPrefix(c.watch) || $0.time == c.watch }
        return edit ? hits.contains { $0.notes == "my note" } : hits.allSatisfy { !$0.countsForTraining }
    }
    let own = CalendarReader(), both = CalendarReader(titleAndDay: true)
    print("\n## 2 · A calendar race that the athlete removed\n\nThe athlete removes it, then the calendar is read again. \"Today\" is the app's own `CalendarSync` and calendar reader. Bold = wrong.\n")
    print("| What happens in between | Today | Prototype: the calendar's own ID | ID, or else title and day |\n|---|---|---|---|")
    var right = [0, 0, 0], kept = [0, 0, 0], real = 0
    for c in cases {
        let gone = [today(c, edit: false).0, proto(c, edit: false, own), proto(c, edit: false, both)]
        let ok = gone.map { $0 != c.wantsBack }
        for i in 0..<3 where ok[i] { right[i] += 1 }
        let words = zip(gone, ok).map { g, o in let w = c.wantsBack ? (g ? "hidden" : "appears") : (g ? "stays removed" : "comes back"); return o ? w : "**\(w)**" }
        print("| \(c.what) | \(words.joined(separator: " | ")) |")
        check("Calendar, ID only: \(c.what)", ok[1] == c.expect.0, c.expect.0 ? "" : "known loss")
        check("Calendar, ID or title and day: \(c.what)", ok[2] == c.expect.1, c.expect.1 ? "" : "known loss")
        if !c.wantsBack { real += 1; for (i, k) in [today(c, edit: true).0, proto(c, edit: true, own), proto(c, edit: true, both)].enumerated() where k { kept[i] += 1 } }
    }
    print("| **Right** | \(right[0]) of \(cases.count) | \(right[1]) of \(cases.count) | \(right[2]) of \(cases.count) |")
    print("\nThe same, but the athlete *wrote a note* on the race instead of removing it. Note still there in: today \(kept[0]), ID only \(kept[1]), ID or title and day \(kept[2]) of \(real) cases (the last two rows left out).")

    // The day of an evening game that the file gives in UTC.
    print("\n### Evening game, 18 January 20:00 in New York, written in UTC\n\n| File | Phone | Today | Prototype |\n|---|---|---|---|")
    let utc = vevent("u", "Home Game", ":20310119T010000Z")
    for (name, text) in [("No zone in the file", ics(utc)), ("Calendar names its zone (X-WR-TIMEZONE)", ics(utc, head: "X-WR-TIMEZONE:America/New_York\n"))] {
        let firstNY = own.read(text, feed: "t", sport: "s", window: window, phone: ny).map(\.event)
        for (label, cal, list) in [("New York", ny, firstNY), ("then Berlin", berlin, own.refresh(firstNY, with: own.read(text, feed: "t", sport: "s", window: window, phone: berlin))),
                                   ("connected for the first time in Berlin", berlin, own.read(text, feed: "t", sport: "s", window: window, phone: berlin).map(\.event))] {
            let old = ICSParser.events(from: text, feedID: "t", schoolCalendar: false, window: window, calendar: cal)[0]
            print("| \(name) | \(label) | \(DayKey.of(old.start, calendar: cal).dropFirst(5)) \(clock(old.start, cal)) | \(list[0].first.key.dropFirst(5)) \(list[0].time ?? "") (\(short(list[0].zone ?? "no zone"))) |")
        }
    }

    // Reading days and status.
    print("\n### What the prototype reads from a file\n\n| Event in the file | Today | Prototype |\n|---|---|---|")
    let list: [(String, String, (String, String, Level))] = [
        ("State Championship, 14 to 16 March, all day", ics(vevent("a", "State Championship", D + "20310314", "DTEND" + D + "20310317\n")), ("2031-03-14", "2031-03-16", .confirmed)),
        ("Winter Cup, Friday 18:00 to Sunday 16:00", ics(vevent("b", "Winter Cup", Z + "20310124T180000", "DTEND" + Z + "20310126T160000\n")), ("2031-01-24", "2031-01-26", .confirmed)),
        ("Home Game 19:00 to 00:30", ics(vevent("c", "Home Game", Z + "20310124T190000", "DTEND" + Z + "20310125T003000\n")), ("2031-01-24", "2031-01-24", .confirmed)),
        ("Race, status TENTATIVE", ics(vevent("d", "Slalom Race", D + "20310118", "STATUS:TENTATIVE\n")), ("2031-01-18", "2031-01-18", .proposed)),
        ("Home Game vs. TBD (only the opponent is open)", ics(vevent("e", "Home Game vs. TBD", D + "20310118")), ("2031-01-18", "2031-01-18", .confirmed)),
    ]
    for (label, text, want) in list {
        let old = ICSParser.events(from: text, feedID: "t", schoolCalendar: false, window: window, calendar: ny)[0], e = own.read(text, feed: "t", sport: "s", window: window, phone: ny)[0].event
        print("| \(label) | \(DayKey.of(old.start, calendar: ny).dropFirst(5)), certain | \(e.first.key.dropFirst(5))\(e.last == e.first ? "" : " to \(e.last.key.dropFirst(5))"), \(e.level.rawValue) |")
        check("Read: \(label)", e.first.key == want.0 && e.last.key == want.1 && e.level == want.2)
    }
    let orphan = ics(vevent("z", "Home Game", Z + "20310118T100000", "RECURRENCE-ID;TZID=America/New_York:20310118T093000\n"))
    print("| One date of a series, without the series itself (as when only that date was shared) | \(ICSParser.events(from: orphan, feedID: "t", schoolCalendar: false, window: window, calendar: ny).isEmpty ? "**nothing**" : "read") | \(own.read(orphan, feed: "t", sport: "s", window: window, phone: ny).isEmpty ? "**nothing**, same rule kept" : "read") |")

    // The removed list that phones have now: fingerprints of the old identity.
    print("\n### Races already removed before the update\n\nToday's list holds only fingerprints that include the old start. Is the race still recognised as removed at the update?\n\n| Since it was removed | Same start only | Trying every quarter of an hour, 14 h either way |\n|---|---|---|")
    for (label, before, after, cal) in [("Nothing changed", race(D + "20310118"), race(D + "20310118"), ny), ("Flight to Berlin", race(D + "20310118"), race(D + "20310118"), berlin),
                                        ("Moved by 30 minutes", race(Z + "20310118T093000"), race(Z + "20310118T100000"), ny), ("Moved to the next day", race(Z + "20310118T093000"), race(Z + "20310119T093000"), ny)] {
        let hidden = CalendarSync.competitionID(for: ICSParser.events(from: before, feedID: "t", schoolCalendar: false, window: window, calendar: ny)[0])
        let new = own.read(after, feed: "t", sport: "s", window: window, phone: cal)[0]
        func matches(_ offset: Int) -> Bool { CalendarSync.competitionID(for: ScheduleEvent(id: new.oldID(new.start.addingTimeInterval(Double(offset) * 900)), title: "", start: now, kind: .game)) == hidden }
        print("| \(label) | \(matches(0) ? "yes" : "**no**") | \((-56...56).contains(where: matches) ? "yes" : "**no**") |")
    }
}

// MARK: 5 · An older version saves its list

@MainActor func olderVersions() {
    let ny = phone("America/New_York"), now = at(ny, EventDay("2031-01-10"), "12:00")
    let encoder = JSONEncoder(), decoder = JSONDecoder()
    encoder.dateEncodingStrategy = .secondsSince1970; encoder.outputFormatting = [.sortedKeys]; decoder.dateDecodingStrategy = .secondsSince1970
    let meet = PlannedEvent(id: "typed-1", sport: "swimming-diving", kind: .meet, first: EventDay("2031-03-14"), last: EventDay("2031-03-16"), time: "09:00", zone: "America/Chicago", importance: .main, notes: "State meet")
    let maybe = PlannedEvent(id: "typed-2", sport: "swimming-diving", kind: .meet, first: EventDay("2031-02-15"), last: EventDay("2031-02-15"), level: .proposed)
    let off = PlannedEvent(id: "typed-3", sport: "swimming-diving", kind: .meet, first: EventDay("2031-02-08"), last: EventDay("2031-02-08"), cancelled: true)
    let camp = PlannedEvent(id: "typed-4", sport: "swimming-diving", kind: .camp, first: EventDay("2031-01-18"), last: EventDay("2031-01-26"))
    let events = [meet, maybe, off, camp]

    /// An older version on another phone: takes the list, the athlete does something, saves it (the app's own lines).
    func older(_ json: Data, _ act: (Athlete, ModelContext) -> Void = { _, _ in }) -> Data {
        let a = Athlete(["swimming-diving"]), ctx = ModelContext(a)
        CloudDocs.importCompetitions(json, athlete: a, context: ctx, decoder: decoder)
        act(a, ctx)
        return CloudDocs.exportCompetitions(a)
    }
    print("\n## 5 · An older version saves its list\n\n| What the older version does | New fields inside today's list | New fields in a second list |\n|---|---|---|")
    // (a) In the list itself (option B as drawn).
    struct Wide: Codable { var id, sportSlug: String; var date: Date; var kind: String; var isHome: Bool; var notes: String?; var lastDay: EventDay?; var importance: Importance?; var status: String?; var timeZone: String? }
    let row = Store.row(meet, phone: ny)!
    let wide = try! encoder.encode([Wide(id: row.id, sportSlug: row.sportSlug, date: row.date, kind: row.kind, isHome: row.isHome, notes: row.notes, lastDay: meet.last, importance: .main, status: "confirmed", timeZone: meet.zone)])
    let back = try! decoder.decode([Wide].self, from: older(wide))[0]
    let left = [back.lastDay != nil, back.importance != nil, back.status != nil, back.timeZone != nil].filter { $0 }.count

    // (b) Beside it. The second list travels as a setting; the older version stores and returns it with the app's own lines.
    let rows = try! encoder.encode(events.compactMap { Store.row($0, phone: ny) })
    let beside = events.map { Beside(event: $0, rowDate: Store.row($0, phone: ny)?.date) }
    let suite = UserDefaults(suiteName: "older-\(UUID().uuidString)")!
    CloudSettings.applySettings(["schedule.events": .data(try! encoder.encode(beside)), "schedule.days": .numbers([2, 4])], group: "schedule", to: suite)
    suite.set([1, 3], forKey: "schedule.days")      // the older version changes something else in the same group
    let travelled = try! decoder.decode([String: CloudSettings.SettingValue].self, from: encoder.encode(CloudSettings.exportSettings(group: "schedule", suite)))
    var second: [Beside] = []
    if case .data(let d)? = travelled["schedule.events"] { second = (try? decoder.decode([Beside].self, from: d)) ?? [] }
    if Break.on.contains("inlist") { second = [] }
    func after(_ act: (Athlete, ModelContext) -> Void) -> [PlannedEvent] {
        Store.join(rows: try! decoder.decode([CloudDocs.CompetitionDoc].self, from: older(rows, act)), beside: second, phone: ny)
    }
    let same = after { _, _ in }
    print("| Opens and saves, changes nothing | **\(left) of 4 left** | \(same.sorted { $0.id < $1.id } == events ? "all 4 events unchanged" : "**changed**") |")
    check("Older version: in today's list the fields are lost (the reason for the second list)", left == 0)
    check("Older version: second list survives", same.sorted { $0.id < $1.id } == events)
    let noted = after { a, _ in a.competitions[0].notes = "Bring goggles" }.first { $0.id == meet.id }
    print("| Changes the note | lost | \(noted?.notes == "Bring goggles" && noted?.last == meet.last ? "note new, three days kept" : "**wrong**") |")
    check("Older version: a changed note and the days both survive", noted?.notes == "Bring goggles" && noted?.last == meet.last && noted?.importance == .main)
    let shifted = after { a, _ in a.competitions[0].date = at(ny, EventDay("2031-03-21"), "10:00") }.first { $0.id == meet.id }
    print("| Moves the race by a week | lost | \(shifted?.first.key ?? "gone") to \(shifted?.last.key ?? ""), \(shifted?.time ?? ""), place's zone \(shifted?.zone ?? "forgotten") |")
    check("Older version: a moved race keeps its length", shifted?.first.key == "2031-03-21" && shifted?.last.key == "2031-03-23")
    let deleted = after { a, c in c.delete(a.competitions[0]) }
    print("| Deletes the race | gone | \(deleted.contains { $0.id == meet.id } ? "**still there**" : "gone"), the \(deleted.count) others stay |")
    check("Older version: a deleted race is gone, the others stay", deleted.map(\.id).sorted() == ["typed-2", "typed-3", "typed-4"])
    let counted = Athlete(["swimming-diving"]); CloudDocs.importCompetitions(rows, athlete: counted, context: ModelContext(counted), decoder: decoder)
    print("\nThe older version sees \(counted.competitions.count) of the 4 events: the confirmed race, and only its first day. The cancelled one, the maybe and the camp are kept out of its list, because it would train as if they were on.")

    // (c) Calendar events and two versions at once: the older one deletes what it doesn't recognise.
    let text = ics(vevent("e1", "Slalom Race", ";TZID=America/New_York:20310118T093000")), window = DateInterval(start: now.addingTimeInterval(-7 * 86_400), end: now.addingTimeInterval(183 * 86_400))
    let schedule = ImportedSchedule(byFeed: ["t": ICSParser.events(from: text, feedID: "t", schoolCalendar: false, window: window, calendar: ny)])
    var new = CalendarReader().read(text, feed: "t", sport: "skiing", window: window, phone: ny)[0]
    new.event.importance = .main
    ScheduleStore.hiddenGameIDs = []; ScheduleStore.editedGameIDs = []
    print("\n### Calendar events with an older version on a second phone\n\n| The row's ID in today's list | After the older phone reads the calendar | Importance still found |\n|---|---|---|")
    for (label, id) in [("The new, stable identity", "cal-new-" + new.event.id), ("The old identity, kept only for the row", CalendarSync.competitionID(for: schedule.events[0]))] {
        let a = Athlete(["skiing"]), ctx = ModelContext(a)
        ctx.insert(Competition(id: id, sportSlug: "skiing", date: new.start, kind: .meet, notes: "Slalom Race", athlete: a))
        CalendarSync.applyGames(schedule, athlete: a, context: ctx, now: now, calendar: ny)
        let kept = a.competitions.contains { $0.id == id }
        // Linked by the row's ID, or by the calendar's own ID when the new version reads the calendar itself.
        let again = CalendarReader().refresh([new.event], with: CalendarReader().read(text, feed: "t", sport: "skiing", window: window, phone: ny))[0]
        print("| \(label) | \(kept ? "row untouched" : "**row deleted and added again under the old ID**") | linked by the row: \(kept ? "yes" : "**no**"); linked by the calendar's ID: \(again.importance == .main ? "yes" : "**no**") |")
        check("Second phone: \(label.lowercased())", kept == label.hasPrefix("The old") && again.importance == .main)
    }
}

// MARK: Status, and two sports

func smaller() {
    let ny = phone("America/New_York")
    var maybe = PlannedEvent(id: "m", sport: "soccer", kind: .game, first: EventDay("2031-02-02"), last: EventDay("2031-02-02"), time: "13:00", importance: .matters, level: .proposed, notes: "vs. Lions")
    let before = maybe
    maybe.cancelled = true; let hidden = !stored(maybe).countsForTraining
    maybe = stored(maybe); maybe.cancelled = false
    check("Cancelled and brought back: everything is as before, a maybe is a maybe", hidden && maybe == before)
    print("\n## Cancel and bring back, two sports\n\n| Test | Today | Prototype |\n|---|---|---|")
    print("| Cancel a race, bring it back | Deleted. Typed in again as a new event, without its result, note or chance (read) | \(maybe == before ? "The same event, nothing lost. A \"maybe\" is still a \"maybe\"" : "**changed**") |")
    // Soccer is active; a basketball game is typed in. Then soccer is deleted (SportsViews' own loop).
    let a = Athlete(["soccer", "basketball"]), ctx = ModelContext(a)
    ctx.insert(Competition(sportSlug: a.activeSport!.sportSlug, date: at(ny, EventDay("2031-02-01"), "18:00"), kind: .game, notes: "Basketball vs. Hawks", athlete: a))
    let own = [PlannedEvent(id: "b", sport: "basketball", kind: .game, first: EventDay("2031-02-01"), last: EventDay("2031-02-01"), notes: "Basketball vs. Hawks")]
    let stamp = a.competitions[0].sportSlug
    SportRemoval.remove(a.sports[0], athlete: a, modelContext: ctx)
    let left = own.filter { $0.sport != "soccer" }
    print("| Basketball game typed in while soccer is active | stored under **\(stamp)** | stored under \(own[0].sport), if the athlete is asked |")
    print("| Then soccer is deleted | \(a.competitions.count) of 1 basketball games left | \(left.count) of 1 left |")
    check("Two sports: deleting one leaves the other's game", left.count == 1)
}

@MainActor func runChecks(to file: String) {
    timeZones(); calendars(); olderVersions(); smaller()
    let lines = results.map { "\($0.1 ? "ok" : "FAIL")\t\($0.0)\t\($0.2)" }
    try! lines.joined(separator: "\n").appending("\n").write(toFile: file, atomically: true, encoding: .utf8)
}
