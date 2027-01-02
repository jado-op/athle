import Foundation

/// Two phones that both changed one backup document (#25): the two are joined item by item instead of the later upload
/// replacing the earlier one. Three copies decide: `base` (what this phone and the server last agreed on), `mine` and
/// `theirs`. Everything here works on the documents `CloudSync` sends, whose format stays the same (Foundation only, so
/// the harness tests it).
///
/// Rules: added on either side stays. Deleted on one side and untouched on the other stays deleted; deleted on one and
/// edited on the other keeps the edit. The same thing edited twice: the one said later where it carries a time, else
/// `mine` (the last sync wins, as before; the other phone then takes the joined copy, so both end up the same). Pain,
/// head injury and illness: both are kept and the more careful one counts.
enum ThreeWayMerge {
    typealias JSON = GuestMerge.JSON

    /// The three copies of one document as one, with sorted keys. Nil: this document can't be joined (unknown, or not
    /// readable), the caller's own rule decides.
    static func merged(key: String, base: Data, mine: Data, theirs: Data) -> Data? {
        guard let base = JSON(base), let mine = JSON(mine), let theirs = JSON(theirs) else { return nil }
        if key.hasPrefix("settings.") {
            guard case .object(let b) = base, case .object(let m) = mine, case .object(let t) = theirs else { return nil }
            return settings(b, m, t).data
        }
        guard let rule = documents[key], fits(rule, base), fits(rule, mine), fits(rule, theirs) else { return nil }
        guard let joined = join(base, mine, theirs, rule) else { return nil }
        return (key == "sports" ? sports(joined, base, mine, theirs) : joined).data
    }

    // MARK: Which value is made of what

    /// How one value is joined when both sides have it.
    indirect enum Rule: Sendable {
        /// One side's, never a mix.
        case whole
        case highest, lowest
        /// A count both phones add to: both additions, also when they are alike. So `base` has to be right: a copy this
        /// phone sent itself, whose answer got lost, is the base and never `theirs` alone.
        case count
        /// An object with named fields, each on its own. `together`: fields that only mean something as a group.
        case fields([String: Rule] = [:], together: [[String]] = [])
        /// An object from ids or days to things.
        case table(Rule)
        /// A list of things told apart by these fields, in the order its store keeps (nil: as it is, new ones last).
        /// `same`: two things new on both phones with these fields alike are one.
        case list([String], Rule, order: String? = nil, newestFirst: Bool = false, same: [String] = [])
        /// A list of plain values, each there or not.
        case values
        /// "2026-12-20=yes": one answer a day. `careful`: the answer that counts when they differ, first wins.
        case answers(careful: [String] = [])
        /// Ids in one text, with commas.
        case ids
        /// A list where the same value can be there several times (routines done on a day).
        case tally
        case pain, dayStatus, contextEvent
        /// `BackupDictionaries`: a group's dictionaries by key.
        case pack
    }

    private static let documents: [String: Rule] = [
        "profile": .fields(["equipmentAvailable": .values]),
        "sports": .list(["id"], .fields(together: [["sportSlug", "positionSlug", "formatSlug"], ["seasonStart", "seasonEnd"]]),
                        order: "id", same: ["sportSlug"]),
        "competitions": .list(["id"], .fields(), order: "id"),
        "skillBlocks": .list(["id"], .whole, order: "id", same: ["sportSlug", "skillSlug"]),
    ]

    /// The settings with a rule of their own. Any other key is taken whole.
    private static let keys: [String: Rule] = [
        // Safety
        "dayStatus.v1": .dayStatus,
        "safety.pain": .list(["day"], .pain, order: "day"),
        "safety.painCleared": .list(["day"], .pain, order: "day"),
        "safety.painResolvedAreas": .list(["day"], .fields(["areas": .values]), order: "day"),
        "safety.painResolved": .values,
        "safety.illness": .answers(careful: ["yes", "unsure"]),
        "safety.concussionStep": .lowest,
        "safety.lowEnergySnoozedUntil": .lowest,
        "safety.athleteContext": .list(["id"], .contextEvent, order: "createdAt"),
        "safety.oneTapDays": .values,
        "safety.assumedItems": .table(.whole),
        "safety.watchCheckIns": .list(["day"], .whole, order: "day"),
        // Schedule and plan
        "schedule.practiceWeekdays": .values,
        "schedule.practiceTimes": .table(.whole),
        "schedule.practiceKinds": .table(.whole),
        "schedule.practiceKindOnDay": .table(.whole),
        "schedule.extraPractices": .list(["id"], .fields(), order: "day"),
        "schedule.busyDays": .values,
        "schedule.noGymDays": .values,
        "schedule.examWeeks": .values,
        "schedule.examWeekKeys": .values,
        "schedule.venueUnsaid": .values,
        "schedule.practiceAsked": .values,
        "schedule.dayChoices": .answers(),
        "schedule.dayOverrides": .answers(),
        "schedule.optionalOffers": .list(["day"], .whole, order: "day"),
        "schedule.optionalAnswers": .values,
        "schedule.nextSeasonQuiet": .table(.highest),
        "calendar.feeds": .list(["id"], .fields(), order: "addedAt", same: ["url"]),
        "calendar.hiddenGames": .values,
        "calendar.editedGames": .values,
        "plans.custom": .fields(["settings": .whole, "sessions": .table(.whole)]),
        "plans.myWorkouts": .list(["id"], .whole, order: "updatedAt", newestFirst: true),
        "plans.deletedSkillPlanDates": .values,
        "freeSportSwitchDates": .values,
        "reminderSettings": .fields(together: [["checkInHour", "checkInMinute"], ["reflectionHour", "reflectionMinute"]]),
        // Logs and results
        "progress.practiceLogs": .list(["day", "sportSlug"], .fields(["types": .values, "tiredMuscles": .values, "ratings": .table(.whole)],
                                                                     together: [["hard", "rpe"], ["note", "fromWatch"]]),
                                       order: "day", newestFirst: true),
        "progress.pushUps": .fields(["days": .table(.count)]),
        "progress.pushUpWorkoutSets": .table(.whole),
        "progress.pushUpWatchTaps": .table(.whole),
        "progress.competitionOutlooks": .table(.whole),
        "progress.sessionKinds": .table(.whole),
        "progress.frozenDays": .values,
        "progress.effortAskedOpenlySince": .highest,
        "benchmark.results": .list(["id"], .fields(), order: "date"),
        "benchmark.goals": .list(["testID"], .whole),
        // Mind
        "mindset.reflections": .list(["day"], .fields(["body": .highest], together: [["win", "wentWell"], ["lesson", "needsWork"], ["feeling", "practice"]]),
                                     order: "day", newestFirst: true),
        "mindset.competitionResults": .table(.fields(["wentWell": .values, "toImprove": .values], together: [["outcome", "placement", "score"]])),
        "mindset.gameEvenings": .table(.fields(["wentWell": .values, "toImprove": .values], together: [["played", "rpe"]])),
        "mindset.seasonReviews": .list(["season"], .fields(["enjoyed": .values, "tooMuch": .values]), order: "writtenAt"),
        "mindset.routines": .table(.tally),
        "mindset.eveningNoPractice": .values,
        "mindset.skillFeedback": .values,
        "academyTwin.state.v3": .fields([
            "version": .highest, "intake": .table(.whole), "read": .table(.whole),
            "performances": .list(["id"], .fields(["entries": .values])),
            "knowledgeHidden": .table(.whole), "knowledgeFirstSeen": .table(.lowest),
        ]),
        "profile.recruiting": .fields(),
        // Campus
        "campus.learned": .ids,
        "campus.guidesPassed": .values,
        "campus.newLessonDates": .values,
        "campus.helpLessonDates": .values,
        "campus.review": .table(.whole),
        "campus.weekLessons": .table(.count),
        "campus.revisionSeen": .table(.highest),
    ]

    private static func rule(_ key: String) -> Rule {
        if BackupDictionaries.isPack(key) { return .pack }
        // How often a hint was shown.
        return keys[key] ?? (key.hasPrefix("tip.hint.") ? .highest : .whole)
    }

    /// Fields this app leaves out when they are empty: only for these does a missing one mean "taken back". Any other
    /// missing field is one the app that wrote the copy doesn't know: the other side's stays. A new optional field that
    /// the athlete can empty belongs here.
    private static let canBeEmpty: Set<String> = [
        "notes", "positionSlug", "formatSlug", "displayName", "note", "minutes", "intent", "enjoyment", "rpe", "kind", "fromWatch",
        "feeling", "hardness", "body", "practice", "wentWell", "needsWork", "learned", "placement", "score", "rating", "played",
        "until", "time", "relatedID", "graduationYear", "heightCm", "school", "highlights",
        "intakeDoneAt", "intakeDraft", "letterClosed", "knowledgeHidden", "knowledgeFirstSeen",
    ]

    // MARK: Joining

    /// Nil stands for "not there", on the way in and out.
    private static func join(_ base: JSON?, _ mine: JSON?, _ theirs: JSON?, _ rule: Rule) -> JSON? {
        if case .count = rule {
            let both: Double = (mine?.number ?? 0) + (theirs?.number ?? 0)
            let count = both - (base?.number ?? 0)
            return count > 0 ? number(count) : nil
        }
        guard let mine, let theirs else {
            let left = mine ?? theirs
            return left == base ? nil : left
        }
        // A shape this app doesn't know: one side's.
        guard fits(rule, mine), fits(rule, theirs) else { return one(base, mine, theirs) }
        let before = base.flatMap { fits(rule, $0) ? $0 : nil }
        switch rule {
        case .whole, .count: return one(base, mine, theirs)
        case .highest, .lowest:
            guard mine != base, theirs != base, let a = mine.number, let b = theirs.number else { return one(base, mine, theirs) }
            if case .highest = rule { return a >= b ? mine : theirs }
            return a <= b ? mine : theirs
        case .fields(let rules, let together): return fields(before, mine, theirs, rules, together)
        case .table(let rule): return .object(table(before?.entries ?? [:], mine.entries, theirs.entries) { _ in rule })
        case .list(let identity, let rule, let order, let newestFirst, let same):
            return list(before?.items ?? [], mine.items, theirs.items, identity, rule, order, newestFirst, same)
        case .values: return .array(values(before?.items ?? [], mine.items, theirs.items))
        case .answers(let careful): return answers(before?.items ?? [], mine.items, theirs.items, careful)
        case .ids:
            func ids(_ json: JSON?) -> [JSON] { (json?.text ?? "").split(separator: ",").map { .string(String($0)) } }
            return .string(values(ids(before), ids(mine), ids(theirs)).compactMap(\.text).joined(separator: ","))
        case .tally: return tally(before?.items ?? [], mine.items, theirs.items)
        case .pack: return pack(before?.entries ?? [:], mine.entries, theirs.entries)
        case .pain:
            let joined = fields(base, mine, theirs, [:], [])
            guard mine != base, theirs != base else { return joined }
            let both = GuestMerge.painReport(mine, theirs)
            return joined.setting("areas", .array(sorted(both["areas"]?.items ?? []))).setting("level", both["level"] ?? .null)
        case .dayStatus: return mine != base && theirs != base ? dayStatus(mine, theirs) : one(base, mine, theirs)
        case .contextEvent:
            let joined = fields(base, mine, theirs, ["level": .highest, "checks": .list(["day"], .fields(["level": .highest]), order: "day")], [])
            // Answered "back to normal" on one phone and "still tired" on the other: still open.
            let open = JSON.string("open")
            return mine != base && theirs != base && (mine["status"] == open || theirs["status"] == open) ? joined.setting("status", open) : joined
        }
    }

    /// The side that changed; both: the one said later where it says when, else mine.
    private static func one(_ base: JSON?, _ mine: JSON, _ theirs: JSON) -> JSON {
        if theirs == base { return mine }
        if mine == base { return theirs }
        return saidLater(theirs, than: mine) ? theirs : mine
    }

    private static func saidLater(_ one: JSON, than other: JSON) -> Bool {
        for field in ["savedAt", "writtenAt", "updatedAt", "generatedAt"] {
            if let a = one[field]?.number, let b = other[field]?.number { return a > b }
        }
        return false
    }

    private static func fields(_ base: JSON?, _ mine: JSON, _ theirs: JSON, _ rules: [String: Rule], _ together: [[String]]) -> JSON {
        // The later one first, so a field both changed follows it.
        let swap = saidLater(theirs, than: mine)
        let (first, second) = swap ? (theirs.entries, mine.entries) : (mine.entries, theirs.entries)
        let before = base?.entries ?? [:]
        var out: [String: JSON] = [:]
        for group in together {
            func part(_ all: [String: JSON]) -> JSON { .object(all.filter { group.contains($0.key) }) }
            out.merge(one(base.map { part($0.entries) }, part(first), part(second)).entries) { a, _ in a }
        }
        let grouped = Set(together.joined())
        for key in Set(first.keys).union(second.keys) where !grouped.contains(key) {
            if first[key] == nil || second[key] == nil, !canBeEmpty.contains(key) {
                out[key] = first[key] ?? second[key]
            } else {
                out[key] = join(before[key], first[key], second[key], rules[key] ?? .whole)
            }
        }
        return .object(out)
    }

    private static func table(_ base: [String: JSON], _ mine: [String: JSON], _ theirs: [String: JSON], _ rule: (String) -> Rule) -> [String: JSON] {
        var out: [String: JSON] = [:]
        for key in Set(mine.keys).union(theirs.keys) { out[key] = join(base[key], mine[key], theirs[key], rule(key)) }
        return out
    }

    private static func list(_ base: [JSON], _ mine: [JSON], _ theirs: [JSON], _ identity: [String], _ rule: Rule,
                             _ order: String?, _ newestFirst: Bool, _ same: [String]) -> JSON {
        /// Each thing by its identity; a second one with the same gets its own, so none is dropped.
        func named(_ items: [JSON]) -> [(id: String, item: JSON)] {
            var seen: [String: Int] = [:]
            return items.map { item in
                let fields = identity.compactMap { item[$0] }
                let id = (fields.isEmpty ? [item] : fields).map(canonical).joined(separator: "|")
                seen[id, default: 0] += 1
                return (seen[id] == 1 ? id : "\(id)#\(seen[id] ?? 0)", item)
            }
        }
        let (b, m, t) = (named(base), named(mine), named(theirs))
        func byID(_ items: [(id: String, item: JSON)]) -> [String: JSON] { Dictionary(items.map { ($0.id, $0.item) }, uniquingKeysWith: { a, _ in a }) }
        let (before, ours, others) = (byID(b), byID(m), byID(t))
        var out = table(before, ours, others) { _ in rule }
        if !same.isEmpty {
            func alike(_ item: JSON) -> [String] { same.map { item[$0].map(canonical) ?? "" } }
            for (id, item) in m where others[id] == nil && before[id] == nil {
                // Added on both phones, each with its own id: one of them, the same on every phone.
                for (other, twin) in t where ours[other] == nil && before[other] == nil && alike(twin) == alike(item) { out[max(id, other)] = nil }
            }
        }
        var placed = (m + t.filter { ours[$0.id] == nil }).compactMap { entry in out[entry.id].map { (id: entry.id, item: $0) } }
        if let order {
            placed.sort { a, b in
                let (x, y) = (a.item[order] ?? .null, b.item[order] ?? .null)
                return x == y ? a.id < b.id : less(x, y) != newestFirst
            }
        }
        return .array(placed.map(\.item))
    }

    private static func values(_ base: [JSON], _ mine: [JSON], _ theirs: [JSON]) -> [JSON] {
        let (b, m, t) = (Set(base.map(canonical)), Set(mine.map(canonical)), Set(theirs.map(canonical)))
        let out = mine.filter { t.contains(canonical($0)) || !b.contains(canonical($0)) }
            + theirs.filter { !m.contains(canonical($0)) && !b.contains(canonical($0)) }
        // Days, times and lists kept sorted stay sorted; where the order says something, new ones come last.
        let inOrder = [mine, theirs].allSatisfy { $0 == sorted($0) }
        return inOrder || out.allSatisfy({ $0.number != nil }) ? sorted(out) : out
    }

    private static func answers(_ base: [JSON], _ mine: [JSON], _ theirs: [JSON], _ careful: [String]) -> JSON {
        func byDay(_ items: [JSON]) -> [String: JSON] {
            Dictionary(items.compactMap(\.text).map { text in
                guard GuestMerge.isDay(String(text.prefix(10))), text.dropFirst(10).first == "=" else { return (text, .string("")) }
                return (String(text.prefix(10)), .string(String(text.dropFirst(10))))
            }, uniquingKeysWith: { _, last in last })
        }
        let (b, m, t) = (byDay(base), byDay(mine), byDay(theirs))
        var out = table(b, m, t) { _ in .whole }
        for (day, answer) in out where m[day] != nil && t[day] != nil && m[day] != b[day] && t[day] != b[day] {
            out[day] = careful.map { .string("=" + $0) }.first { $0 == m[day] || $0 == t[day] } ?? answer
        }
        return .array(out.map { $0.key + ($0.value.text ?? "") }.sorted().map(JSON.string))
    }

    private static func tally(_ base: [JSON], _ mine: [JSON], _ theirs: [JSON]) -> JSON {
        func count(_ items: [JSON]) -> [JSON: Int] { Dictionary(items.map { ($0, 1) }, uniquingKeysWith: +) }
        let (b, m, t) = (count(base), count(mine), count(theirs))
        return .array(sorted(Set(mine + theirs).flatMap { item -> [JSON] in
            let both: Int = m[item, default: 0] + t[item, default: 0]
            return Array(repeating: item, count: max(0, both - b[item, default: 0]))
        }))
    }

    /// An emptied dictionary isn't in the pack any more. It stays in as an empty one, or the other phone would keep its own.
    private static func pack(_ base: [String: JSON], _ mine: [String: JSON], _ theirs: [String: JSON]) -> JSON {
        var out: [String: JSON] = [:]
        for key in Set(mine.keys).union(theirs.keys) {
            out[key] = join(base[key], mine[key] ?? .object([:]), theirs[key] ?? .object([:]), rule(key)) ?? .object([:])
        }
        return .object(out)
    }

    // MARK: Safety

    /// Both phones set what kind of day it is. A head-injury pause stays, and being sick is noted inside it as
    /// `DayStatusStore` does; sick counts before being away, for the longer time said; else the one set last.
    private static func dayStatus(_ mine: JSON, _ theirs: JSON) -> JSON {
        func status(_ json: JSON) -> String? { json["status"]?.text }
        func from(_ json: JSON) -> Double { json["from"]?.number ?? 0 }
        let (later, earlier) = from(theirs) > from(mine) ? (theirs, mine) : (mine, theirs)
        let sides = [later, earlier]
        if let pause = sides.first(where: { status($0) == "concussion" }) {
            let sick = sides.compactMap { status($0) == "sick" ? $0 : $0["illness"] }
            guard let first = sick.first else { return pause }
            let all = sick.dropFirst().reduce(first, longer)
            return pause.setting("illness", .object(all.entries.filter { ["from", "until"].contains($0.key) }))
        }
        guard let sick = sides.first(where: { status($0) == "sick" }) else { return later }
        if status(earlier) == "sick", status(later) == "sick" { return longer(later, earlier) }
        // Over before the other one began.
        if status(earlier) == "sick", let until = sick["until"]?.number, until < from(later) { return later }
        return sick
    }

    /// Being sick said twice (`IllnessDuringPause.joined`): from the earlier day, to the later one or open.
    private static func longer(_ one: JSON, _ other: JSON) -> JSON {
        var out = one.entries
        if let a = one["from"]?.number, let b = other["from"]?.number, b < a { out["from"] = other["from"] }
        if let a = one["until"]?.number, let b = other["until"]?.number { out["until"] = a >= b ? one["until"] : other["until"] } else { out["until"] = nil }
        return .object(out)
    }

    /// Exactly one main sport: the one chosen since the last sync, mine first. Never none at all.
    private static func sports(_ joined: JSON, _ base: JSON, _ mine: JSON, _ theirs: JSON) -> JSON {
        func main(_ json: JSON) -> JSON? { json.items.first { $0["isPrimary"] == .bool(true) } }
        var items = joined.items
        // One phone took out one sport, the other phone the other.
        if items.isEmpty, !theirs.items.isEmpty, let kept = main(mine) ?? mine.items.first { items = [kept] }
        let before = main(base)?["id"]
        let chosen = [main(mine), main(theirs)].compactMap { $0 }
        let order = chosen.filter { $0["id"] != before } + chosen + items.filter { $0["isPrimary"] == .bool(true) } + items
        // The same sport may have stayed with the other phone's id.
        let first = order.lazy.compactMap { sport in
            items.firstIndex { $0["id"] == sport["id"] } ?? items.firstIndex { $0["sportSlug"] == sport["sportSlug"] }
        }.first
        return .array(items.enumerated().map { $0.element.setting("isPrimary", .bool($0.offset == first)) })
    }

    // MARK: Settings

    /// `{ "<key>": { "<type>": value } }`, the shape of `CloudSync.SettingValue`.
    private static func settings(_ base: [String: JSON], _ mine: [String: JSON], _ theirs: [String: JSON]) -> JSON {
        var out: [String: JSON] = [:]
        for key in Set(mine.keys).union(theirs.keys) {
            let (b, m, t) = (base[key].map(opened), mine[key].map(opened), theirs[key].map(opened))
            if BackupDictionaries.isPack(key) {
                // Older apps never send it: missing there isn't deleted.
                out[key] = t == nil ? m.map(closed) : closed(Value(type: "data", json: join(b?.json, m?.json ?? .object([:]), t?.json, .pack) ?? .object([:])))
                continue
            }
            guard let m, let t, m.type == t.type else {
                // On one side only, or kept as another type since.
                if let m, let t { out[key] = closed(t == b ? m : m == b ? t : m) } else if let left = m ?? t, left != b { out[key] = closed(left) }
                continue
            }
            out[key] = join(b.flatMap { $0.type == m.type ? $0.json : nil }, m.json, t.json, rule(key)).map { closed(Value(type: m.type, json: $0)) }
        }
        return .object(out)
    }

    private struct Value: Equatable {
        /// "list" for `strings` and `numbers`: an empty one goes up as `strings` whatever it held.
        var type: String
        var json: JSON
    }

    /// A stored value without its type; a stored JSON document read.
    private static func opened(_ setting: JSON) -> Value {
        guard let (type, json) = setting.entries.first, setting.entries.count == 1 else { return Value(type: "", json: setting) }
        switch type {
        case "strings", "numbers": return Value(type: "list", json: json)
        case "data":
            if let raw = json.text.flatMap({ Data(base64Encoded: $0) }), let inner = JSON(raw) { return Value(type: "data", json: inner) }
            return Value(type: "", json: setting)
        default: return Value(type: type, json: json)
        }
    }

    private static func closed(_ value: Value) -> JSON {
        switch value.type {
        case "": value.json
        case "data": .object(["data": .string((value.json.data ?? Data()).base64EncodedString())])
        case "list": .object([value.json.items.first?.number == nil ? "strings" : "numbers": value.json])
        default: .object([value.type: value.json])
        }
    }

    // MARK: Small things

    private static func fits(_ rule: Rule, _ json: JSON) -> Bool {
        switch rule {
        case .whole, .highest, .lowest, .count: return true
        case .ids: return json.text != nil
        case .list, .values, .answers, .tally: if case .array = json { return true }
        case .fields, .table, .pain, .dayStatus, .contextEvent, .pack: if case .object = json { return true }
        }
        return false
    }

    private static func number(_ value: Double) -> JSON { Int(exactly: value).map(JSON.int) ?? .double(value) }

    private static func canonical(_ json: JSON) -> String { json.text ?? json.data.map { String(decoding: $0, as: UTF8.self) } ?? "" }

    private static func less(_ a: JSON, _ b: JSON) -> Bool {
        if let x = a.number, let y = b.number { return x < y }
        return canonical(a) < canonical(b)
    }

    private static func sorted(_ items: [JSON]) -> [JSON] { items.sorted(by: less) }
}

private extension GuestMerge.JSON {
    var entries: [String: GuestMerge.JSON] { if case .object(let value) = self { value } else { [:] } }
}
