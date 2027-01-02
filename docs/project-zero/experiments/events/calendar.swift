import Foundation

// Recognising a calendar event by the calendar's own ID. The file is read with the app's own parser functions
// (rawEvents, parseDate, expand, the classifier); only the identity, the days and the status are new.

struct CalendarReader {
    /// Also accept a new ID as the same event when the old ID is gone and title and day are the same.
    var titleAndDay = false

    struct Incoming { var event: PlannedEvent; var title: String; var hasID: Bool; var oldID: (Date) -> String; var start: Date; var utc: Bool }

    static let fixed: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()

    func read(_ text: String, feed: String, sport: String, window: DateInterval, phone: Calendar) -> [Incoming] {
        let raw = ICSParser.rawEvents(from: text)
        // A calendar that writes its times in UTC often names its zone once, at the top.
        let calendarZone = text.components(separatedBy: "\n").first { $0.hasPrefix("X-WR-TIMEZONE:") }
            .map { String($0.dropFirst("X-WR-TIMEZONE:".count)).trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { TimeZone(identifier: $0) }
        /// The zone the event itself names; nil = "09:30" with no place.
        func ownZone(_ p: ICSParser.Property) -> TimeZone? { p.value.hasSuffix("Z") ? calendarZone : p.params["TZID"].flatMap { TimeZone(identifier: $0) } }
        func cal(_ z: TimeZone) -> Calendar { var c = Self.fixed; c.timeZone = z; return c }
        /// Day and clock time as the file writes them.
        func said(_ p: ICSParser.Property, as zone: TimeZone?) -> (day: EventDay, time: String?)? {
            let utc = p.value.hasSuffix("Z")
            guard let (date, allDay) = ICSParser.parseDate(.init(name: p.name, params: utc ? p.params : p.params.filter { $0.key == "VALUE" }, value: p.value), calendar: Self.fixed) else { return nil }
            let c = utc ? cal(zone ?? phone.timeZone) : Self.fixed
            return (EventDay(date, on: c), allDay ? nil : String(format: "%02d:%02d", c.component(.hour, from: date), c.component(.minute, from: date)))
        }
        let exceptions = raw.filter { $0.first("RECURRENCE-ID") != nil && $0.first("UID") != nil }
        var out: [Incoming] = [], nameless: [String: Int] = [:]
        for master in raw where master.first("RECURRENCE-ID") == nil || master.first("UID") == nil {
            guard let p = master.first("DTSTART"), let (start, allDay) = ICSParser.parseDate(p, calendar: phone), let at = said(p, as: ownZone(p)) else { continue }
            let zone = ownZone(p), uid = master.first("UID")?.value
            func make(_ e: ICSParser.RawEvent, _ prop: ICSParser.Property, day: EventDay, time: String?, start: Date, slot: EventDay?) {
                let title = ICSParser.unescape(e.first("SUMMARY")?.value ?? "")
                guard ScheduleClassifier.kind(title: title, schoolCalendar: false) == .game else { return }
                var last = day
                if let endProp = e.first("DTEND") ?? master.first("DTEND"), let a = said(prop, as: zone), let b = said(endProp, as: zone) {
                    // An all-day end is the day after. A game that ends after midnight is still one day.
                    let nights = a.day.days(to: b.day)
                    if a.time == nil { last = day.adding(max(0, nights - 1)) } else if nights > 1 || (nights == 1 && b.time! > a.time!) { last = day.adding(nights) }
                }
                let name: String
                if Break.on.contains("identity") { name = "\(uid ?? title)|\(Int(start.timeIntervalSince1970))" }
                else if let uid { name = slot.map { "\(uid)#\($0)" } ?? uid }
                else { let base = "~\(title)|\(day)"; nameless[base, default: 0] += 1; name = "\(base)|\(nameless[base]!)" }
                let oldUID = uid ?? "\(start.timeIntervalSince1970)-\(e.first("SUMMARY")?.value ?? "")"
                let status = e.first("STATUS")?.value
                out.append(Incoming(event: PlannedEvent(
                    id: "\(feed)|\(name)", sport: sport, kind: EventKind(rawValue: ScheduleClassifier.competitionKind(title: title))!, first: day, last: last,
                    time: time, zone: (zone ?? (prop.value.hasSuffix("Z") ? phone.timeZone : nil))?.identifier, level: status?.uppercased() == "TENTATIVE" ? .proposed : .confirmed,
                    cancelled: ScheduleClassifier.isCancelled(title: title, status: status), home: !ScheduleClassifier.isAway(title: title), notes: title, calendarTitle: title),
                    title: title, hasID: uid != nil, oldID: { "\(feed)|\(oldUID)|\(Int($0.timeIntervalSince1970))" }, start: start, utc: p.value.hasSuffix("Z") && calendarZone == nil))
            }
            guard let rule = master.first("RRULE") else { make(master, p, day: at.day, time: at.time, start: start, slot: nil); continue }
            // Repeating: each date is named after the day the rule gives it, in the event's own zone.
            let own = cal(zone ?? phone.timeZone)
            for date in ICSParser.expand(rule.value, start: start, zone: allDay ? phone.timeZone : own.timeZone, window: window) {
                let slot = EventDay(date, on: allDay ? phone : own)
                let moved = exceptions.first { x in
                    x.first("UID")?.value == uid && x.first("RECURRENCE-ID").flatMap { ICSParser.parseDate($0, calendar: phone) }.map { EventDay($0.date, on: allDay ? phone : own) } == slot
                }
                if let moved, let mp = moved.first("DTSTART"), let mat = said(mp, as: ownZone(mp)), let ms = ICSParser.parseDate(mp, calendar: phone) {
                    make(moved, mp, day: mat.day, time: mat.time, start: ms.date, slot: slot)
                } else { make(master, p, day: slot, time: at.time, start: date, slot: slot) }
            }
        }
        return out.filter { $0.event.last.date(in: phone) >= window.start && $0.event.first.date(in: phone) <= window.end }
    }

    /// One download put into the stored list. What the athlete removed or changed stays with the event.
    func refresh(_ stored: [PlannedEvent], with incoming: [Incoming]) -> [PlannedEvent] {
        var left = stored
        let ids = Set(incoming.map(\.event.id))
        let now = incoming.map { new -> PlannedEvent in
            var i = left.firstIndex { $0.id == new.event.id }
            if i == nil, titleAndDay { i = left.firstIndex { !ids.contains($0.id) && $0.first == new.event.first && $0.calendarTitle == new.event.calendarTitle } }
            guard let i else { return new.event }
            let old = left.remove(at: i)
            var e = old.edited ? old : new.event
            e.id = new.event.id; e.removed = old.removed; e.sport = old.sport; e.importance = old.importance; e.gone = false
            // UTC and no place in the file: the day and time first read are kept while the moment is the same.
            if new.utc, !old.edited, let z = old.zone.flatMap(TimeZone.init(identifier:)) {
                var c = Self.fixed; c.timeZone = z
                let length = new.event.first.days(to: new.event.last)
                e.first = EventDay(new.start, on: c); e.last = e.first.adding(length); e.zone = old.zone
                e.time = String(format: "%02d:%02d", c.component(.hour, from: new.start), c.component(.minute, from: new.start))
            }
            return e
        }
        // Not in this download: what the athlete said about it is kept, in case it comes back.
        return now + left.filter { $0.removed || $0.edited || $0.importance != .normal }.map { var e = $0; e.gone = true; return e }
    }
}
