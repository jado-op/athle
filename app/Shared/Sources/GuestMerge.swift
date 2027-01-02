import Foundation

/// A guest who signs in to an account that already has data (B181): what is on this phone and what the account has are
/// put together instead of the account's copy replacing the phone's. Everything here works on the documents `CloudSync`
/// sends (Foundation only, so the harness tests it).
///
/// Rules: nothing either side has is dropped. The same thing on both sides (a sport, a game of that day and kind, a
/// day's answer) stays once, in the account's version. Preferences follow the account. Safety only ever gets stricter:
/// a head-injury pause on either side stays, and pain said on both sides for one day is joined.
enum GuestMerge {
    // MARK: What still has to be merged

    /// Kept until every document went through one merge, so a lost connection never falls back to replacing.
    struct Pending: Codable, Equatable {
        /// Documents (`CloudSync.documentKeys`) already merged and uploaded.
        var done: Set<String> = []
        /// This phone's game id → the account's id for the same game.
        var gameIDs: [String: String] = [:]
    }

    /// This phone's own bookkeeping: never backed up.
    static let pendingKey = "cloud.guestMerge"

    static func pending(_ defaults: UserDefaults = .standard) -> Pending? {
        defaults.data(forKey: pendingKey).flatMap { try? JSONDecoder().decode(Pending.self, from: $0) }
    }

    static func setPending(_ pending: Pending?, _ defaults: UserDefaults = .standard) {
        guard let pending else { return defaults.removeObject(forKey: pendingKey) }
        defaults.set(try? JSONEncoder().encode(pending), forKey: pendingKey)
    }

    /// Called when a guest signs in, before the first sync.
    static func begin(_ defaults: UserDefaults = .standard) { setPending(Pending(), defaults) }

    // MARK: Documents

    /// Both copies of one document as one, or nil when this document isn't merged (the account's copy is taken).
    static func merged(_ key: String, phone: Data, account: Data, gameIDs: [String: String] = [:]) -> Data? {
        guard let mine = JSON(phone), let theirs = JSON(account) else { return nil }
        let result: JSON
        switch key {
        case "profile": result = profile(mine, theirs)
        case "sports": result = sports(mine, theirs)
        case "competitions": result = games(mine, theirs, gameIDs: gameIDs)
        case "skillBlocks": result = unique(theirs.items + mine.items, by: { $0["id"]?.text }, { block in
            guard let sport = block["sportSlug"]?.text, let skill = block["skillSlug"]?.text else { return nil }
            return sport + "|" + skill
        })
        default:
            guard key.hasPrefix("settings."), case .object = mine, case .object = theirs else { return nil }
            result = settings(mine, theirs, gameIDs: gameIDs)
        }
        return result.data
    }

    /// The account's profile; its equipment only when it has some.
    private static func profile(_ mine: JSON, _ theirs: JSON) -> JSON {
        guard case .object(var out) = theirs, case .object(let phone) = mine else { return theirs }
        for (key, value) in phone where out[key] == nil || out[key] == .null { out[key] = value }
        if theirs["equipmentAvailable"]?.items.isEmpty ?? true { out["equipmentAvailable"] = mine["equipmentAvailable"] }
        return .object(out)
    }

    /// By sport: the account's own first, this phone's others added. One main sport.
    private static func sports(_ mine: JSON, _ theirs: JSON) -> JSON {
        guard !theirs.items.isEmpty else { return mine }
        let known = Set(theirs.items.compactMap { $0["sportSlug"]?.text })
        let added = mine.items.filter { $0["sportSlug"]?.text.map { !known.contains($0) } ?? false }
        return .array(theirs.items + added.map { $0.setting("isPrimary", .bool(false)) })
    }

    private static func games(_ mine: JSON, _ theirs: JSON, gameIDs: [String: String]) -> JSON {
        let known = Set(theirs.items.compactMap { $0["id"]?.text })
        var out = theirs.items
        for game in mine.items {
            guard let id = game["id"]?.text else { continue }
            if let same = gameIDs[id] {
                // The same game: the account's, with this phone's note when it has none.
                if let index = out.firstIndex(where: { $0["id"]?.text == same }), out[index]["notes"]?.text == nil, let note = game["notes"], note != .null {
                    out[index] = out[index].setting("notes", note)
                }
            } else if !known.contains(id) {
                out.append(game)
            }
        }
        return .array(out)
    }

    /// This phone's games the account has too: same sport, same kind, same day. Each account game matches one at most,
    /// the closest in time first, so two games on one day stay two.
    static func sameGames(phone: Data, account: Data, calendar: Calendar = .current) -> [String: String] {
        struct Game { var id: String; var kind: String; var date: Date }
        func read(_ data: Data) -> [Game] {
            (JSON(data)?.items ?? []).compactMap { item in
                guard let id = item["id"]?.text, let sport = item["sportSlug"]?.text, let kind = item["kind"]?.text,
                      let seconds = item["date"]?.number else { return nil }
                return Game(id: id, kind: sport + "|" + kind, date: Date(timeIntervalSince1970: seconds))
            }
        }
        let theirs = read(account)
        let ids = Set(theirs.map(\.id))
        let mine = read(phone)
        let mineIDs = Set(mine.map(\.id))
        var pairs: [(phone: String, account: String, apart: Double)] = []
        for game in mine where !ids.contains(game.id) {
            for other in theirs where other.kind == game.kind && !mineIDs.contains(other.id) && calendar.isDate(other.date, inSameDayAs: game.date) {
                pairs.append((game.id, other.id, abs(other.date.timeIntervalSince(game.date))))
            }
        }
        var out: [String: String] = [:]
        var taken = Set<String>()
        for pair in pairs.sorted(by: { ($0.apart, $0.phone, $0.account) < ($1.apart, $1.phone, $1.account) })
        where out[pair.phone] == nil && !taken.contains(pair.account) {
            out[pair.phone] = pair.account
            taken.insert(pair.account)
        }
        return out
    }

    // MARK: Settings

    /// Lists whose order or length means something: the account's when it has any.
    private static let accountLists: Set<String> = ["profile.struggles"]
    /// One value made of parts that belong together (put together field by field, all lists joined).
    private static let deepValues: Set<String> = ["academyTwin.state.v3"]
    /// One log a day and sport, whatever its id.
    private static let perDayAndSport: Set<String> = ["progress.practiceLogs"]

    /// `{ "<key>": { "<type>": value } }`, the shape of `CloudSync.SettingValue`.
    private static func settings(_ mine: JSON, _ theirs: JSON, gameIDs: [String: String]) -> JSON {
        guard case .object(let phone) = mine, case .object(var out) = theirs else { return theirs }
        for (key, value) in phone {
            let mine = renaming(value, gameIDs)
            out[key] = out[key].map { setting(key, phone: mine, account: $0) } ?? mine
        }
        return .object(out)
    }

    /// Results, chances and evenings are kept by game id: they follow the account's id for the same game.
    private static func renaming(_ value: JSON, _ gameIDs: [String: String]) -> JSON {
        guard !gameIDs.isEmpty else { return value }
        if let stored = value["data"]?.text, let raw = Data(base64Encoded: stored), let json = JSON(raw),
           let data = json.renaming(gameIDs).data {
            return .object(["data": .string(data.base64EncodedString())])
        }
        return value.renaming(gameIDs)
    }

    private static func setting(_ key: String, phone: JSON, account: JSON) -> JSON {
        // Lessons learned: ids in one text.
        if key == "campus.learned", let a = account["string"]?.text, let b = phone["string"]?.text {
            var seen = Set<String>()
            let all = (a.split(separator: ",") + b.split(separator: ",")).map(String.init).filter { seen.insert($0).inserted }
            return .object(["string": .string(all.joined(separator: ","))])
        }
        // The doctor's step after a head injury: the earlier one.
        if key == "safety.concussionStep", let a = account["number"]?.number, let b = phone["number"]?.number { return a <= b ? account : phone }
        // From when an effort answer is surely the athlete's own: the later one.
        if key == "progress.effortAskedOpenlySince", let a = account["number"]?.number, let b = phone["number"]?.number { return a >= b ? account : phone }
        if case .array(let a)? = account["strings"], case .array(let b)? = phone["strings"] {
            guard !accountLists.contains(key) else { return a.isEmpty ? phone : account }
            return .object(["strings": texts(account: a, phone: b)])
        }
        if let a = account["data"]?.text.flatMap({ Data(base64Encoded: $0) }), let b = phone["data"]?.text.flatMap({ Data(base64Encoded: $0) }),
           let theirs = JSON(a), let mine = JSON(b), let data = value(key, phone: mine, account: theirs).data {
            return .object(["data": .string(data.base64EncodedString())])
        }
        return account
    }

    /// Both lists. "2026-12-20=yes": one answer a day, this phone's (said last).
    private static func texts(account: [JSON], phone: [JSON]) -> JSON {
        func day(_ item: JSON) -> String? {
            guard let text = item.text, let sign = text.firstIndex(of: "="), text.distance(from: text.startIndex, to: sign) == 10 else { return nil }
            return String(text[..<sign])
        }
        let said = Set(phone.compactMap(day))
        var out = account.filter { day($0).map { !said.contains($0) } ?? true }
        for item in phone where !out.contains(item) { out.append(item) }
        // Lists of days are kept oldest first (their stores cut the front).
        let texts = out.compactMap(\.text)
        if !texts.isEmpty, texts.allSatisfy({ isDay(String($0.prefix(10))) }) { return .array(texts.sorted().map(JSON.string)) }
        return .array(out)
    }

    private static func value(_ key: String, phone: JSON, account: JSON) -> JSON {
        switch key {
        case "dayStatus.v1":
            // A head-injury pause stays; else the one set last.
            if account["status"]?.text == "concussion" { return account }
            if phone["status"]?.text == "concussion" { return phone }
            return (phone["from"]?.number ?? 0) > (account["from"]?.number ?? 0) ? phone : account
        case "safety.pain", "safety.painCleared":
            return pain(phone, account)
        case "progress.pushUps":
            // Counted on two phones on one day: the higher count (one may already hold the other's).
            guard case .object(var days)? = account["days"], case .object(let mine)? = phone["days"] else { return joined(phone, account, deep: false) }
            for (day, count) in mine where (count.number ?? 0) > (days[day]?.number ?? 0) { days[day] = count }
            return account.setting("days", .object(days))
        case "plans.custom":
            // The plan's settings are the account's; workouts edited on either side stay.
            guard let theirs = account["sessions"], let mine = phone["sessions"] else { return joined(phone, account, deep: false) }
            return account.setting("sessions", joined(mine, theirs, deep: false))
        default:
            return joined(phone, account, deep: deepValues.contains(key) || BackupDictionaries.isPack(key), perDayAndSport: perDayAndSport.contains(key))
        }
    }

    /// One report a day: every area, the higher level.
    private static func pain(_ phone: JSON, _ account: JSON) -> JSON {
        var out = account.items
        for report in phone.items {
            guard let index = out.firstIndex(where: { $0["day"] == report["day"] }) else { out.append(report); continue }
            out[index] = painReport(out[index], report)
        }
        return .array(out.sorted { ($0["day"]?.text ?? "") < ($1["day"]?.text ?? "") })
    }

    /// Pain said twice for one day: every area, the higher level. A level only a newer app knows counts as the highest.
    static func painReport(_ one: JSON, _ other: JSON) -> JSON {
        func rank(_ report: JSON) -> Int { report["level"]?.text.map { ["little", "some", "lot"].firstIndex(of: $0) ?? 3 } ?? -1 }
        let areas = one["areas"]?.items ?? []
        let higher = rank(other) > rank(one) ? other : one
        return one.setting("areas", .array(areas + (other["areas"]?.items ?? []).filter { !areas.contains($0) }))
            .setting("level", higher["level"] ?? .string("little"))
    }

    /// Objects: every key of both, the account's where both have one (`deep`: joined further down). Lists: every item
    /// of both, one per identity. Anything else: the account's.
    private static func joined(_ phone: JSON, _ account: JSON, deep: Bool, perDayAndSport: Bool = false) -> JSON {
        switch (phone, account) {
        case (.object(let mine), .object(var out)):
            for (key, value) in mine {
                guard let theirs = out[key], theirs != .null, theirs != .string("") else { out[key] = value; continue }
                if deep { out[key] = joined(value, theirs, deep: true) }
            }
            return .object(out)
        case (.array(let mine), .array(let theirs)):
            return list(phone: mine, account: theirs, perDayAndSport: perDayAndSport)
        default:
            return account
        }
    }

    private static func list(phone: [JSON], account: [JSON], perDayAndSport: Bool) -> JSON {
        func identity(_ item: JSON) -> String? {
            if perDayAndSport, let day = item["day"]?.text, let sport = item["sportSlug"]?.text { return day + "|" + sport }
            return item["id"]?.text ?? item["day"]?.text ?? item["testID"]?.text
        }
        guard case .array(let out) = unique(account + phone, by: identity) else { return .array(account) }
        // Kept in the order the store keeps it.
        let days = out.compactMap { $0["day"]?.text }
        guard days.count == out.count, days.count > 1 else { return .array(out) }
        let sample = (account.count > 1 ? account : phone).compactMap { $0["day"]?.text }
        let newestFirst = (sample.first ?? "") > (sample.last ?? "")
        return .array(out.enumerated().sorted { a, b in
            let (x, y) = (days[a.offset], days[b.offset])
            return x == y ? a.offset < b.offset : newestFirst ? x > y : x < y
        }.map(\.element))
    }

    /// The first of each identity; items without one are compared whole.
    private static func unique(_ items: [JSON], by identities: ((JSON) -> String?)...) -> JSON {
        var seen = identities.map { _ in Set<String>() }
        var whole: [JSON] = []
        var out: [JSON] = []
        for item in items {
            let ids = identities.map { $0(item) }
            if zip(ids, seen.indices).contains(where: { id, index in id.map { seen[index].contains($0) } ?? false }) { continue }
            if ids.allSatisfy({ $0 == nil }) {
                if whole.contains(item) { continue }
                whole.append(item)
            }
            for (index, id) in ids.enumerated() { if let id { seen[index].insert(id) } }
            out.append(item)
        }
        return .array(out)
    }

    static func isDay(_ text: String) -> Bool {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        return parts.count == 3 && parts.map(\.count) == [4, 2, 2] && parts.allSatisfy { $0.allSatisfy(\.isNumber) }
    }

    // MARK: JSON

    /// JSON as a value. Whole numbers stay whole, true and false stay themselves.
    enum JSON: Codable, Hashable {
        case null, bool(Bool), int(Int), double(Double), string(String), array([JSON]), object([String: JSON])

        init?(_ data: Data) {
            guard let value = try? JSONDecoder().decode(JSON.self, from: data) else { return nil }
            self = value
        }

        var data: Data? {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            return try? encoder.encode(self)
        }

        var text: String? { if case .string(let value) = self { value } else { nil } }
        var number: Double? {
            switch self {
            case .int(let value): Double(value)
            case .double(let value): value
            default: nil
            }
        }
        var items: [JSON] { if case .array(let value) = self { value } else { [] } }
        subscript(key: String) -> JSON? { if case .object(let value) = self { value[key] } else { nil } }

        func setting(_ key: String, _ value: JSON) -> JSON {
            guard case .object(var out) = self else { return self }
            out[key] = value
            return .object(out)
        }

        /// Every text (and key) that is one of `names`, replaced.
        func renaming(_ names: [String: String]) -> JSON {
            switch self {
            case .string(let value): .string(names[value] ?? value)
            case .array(let values): .array(values.map { $0.renaming(names) })
            case .object(let values):
                .object(Dictionary(values.map { (names[$0.key] ?? $0.key, $0.value.renaming(names)) }, uniquingKeysWith: { a, _ in a }))
            default: self
            }
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if c.decodeNil() { self = .null }
            else if let v = try? c.decode(Bool.self) { self = .bool(v) }
            else if let v = try? c.decode(Int.self) { self = .int(v) }
            else if let v = try? c.decode(Double.self) { self = .double(v) }
            else if let v = try? c.decode(String.self) { self = .string(v) }
            else if let v = try? c.decode([JSON].self) { self = .array(v) }
            else { self = .object(try c.decode([String: JSON].self)) }
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            switch self {
            case .null: try c.encodeNil()
            case .bool(let v): try c.encode(v)
            case .int(let v): try c.encode(v)
            case .double(let v): try c.encode(v)
            case .string(let v): try c.encode(v)
            case .array(let v): try c.encode(v)
            case .object(let v): try c.encode(v)
            }
        }
    }
}
