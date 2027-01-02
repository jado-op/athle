import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Two phones that both changed the same backup document (#25).
final class ThreeWayMergeTests: XCTestCase {
    private typealias JSON = GuestMerge.JSON

    private func json(_ text: String) throws -> JSON { try XCTUnwrap(JSON(Data(text.utf8)), text) }

    private func document(_ key: String, _ base: String, _ mine: String, _ theirs: String) throws -> JSON {
        let out = try XCTUnwrap(ThreeWayMerge.merged(key: key, base: Data(base.utf8), mine: Data(mine.utf8), theirs: Data(theirs.utf8)))
        XCTAssertEqual(JSON(out)?.data, out, "sorted keys")
        return try XCTUnwrap(JSON(out))
    }

    /// One setting: `"data"` takes the stored JSON itself. Nil: the key isn't there.
    private func setting(_ key: String, _ base: String?, _ mine: String?, _ theirs: String?, type: String = "data") throws -> JSON? {
        func wrap(_ value: String?) -> String {
            guard let value else { return "{}" }
            return "{\"\(key)\":{\"\(type)\":\(type == "data" ? "\"\(Data(value.utf8).base64EncodedString())\"" : value)}}"
        }
        let out = try document("settings.x", wrap(base), wrap(mine), wrap(theirs))[key]
        guard let stored = out?["data"]?.text else { return out?[type] }
        return Data(base64Encoded: stored).flatMap { JSON($0) }
    }

    // MARK: Documents

    func testGamesAddedDeletedAndEditedOnBothPhones() throws {
        let out = try document("competitions",
            #"[{"id":"a","date":1,"notes":"x"},{"id":"b","date":2},{"id":"c","date":3},{"id":"d","date":4}]"#,
            #"[{"id":"a","date":1,"notes":"mine"},{"id":"c","date":3},{"id":"d","date":4},{"id":"m","date":5}]"#,
            #"[{"id":"a","date":9,"notes":"x"},{"id":"b","date":2},{"id":"d","date":4,"new":true},{"id":"t","date":6}]"#)
        // b deleted here, c deleted there; a: a field from each; d: a newer app's field.
        XCTAssertEqual(out, try json(#"[{"id":"a","date":9,"notes":"mine"},{"id":"d","date":4,"new":true},{"id":"m","date":5},{"id":"t","date":6}]"#))
    }

    func testDeletedHereAndEditedThereKeepsTheEdit() throws {
        let base = #"[{"id":"a","date":1}]"#, edited = #"[{"id":"a","date":2}]"#
        XCTAssertEqual(try document("competitions", base, "[]", edited), try json(edited))
        XCTAssertEqual(try document("competitions", base, edited, "[]"), try json(edited))
        XCTAssertEqual(try document("competitions", base, "[]", base), try json("[]"))
    }

    func testEditedTwiceTakesTheLastSyncAndANoteCanBeTakenBack() throws {
        let out = try document("competitions", #"[{"id":"a","date":1,"notes":"x"}]"#, #"[{"id":"a","date":2}]"#, #"[{"id":"a","date":3,"notes":"x"}]"#)
        XCTAssertEqual(out, try json(#"[{"id":"a","date":2}]"#))
    }

    /// This app can't keep a field it doesn't know: missing in its copy isn't deleted.
    func testAFieldOnlyANewerAppKnowsSurvivesAnEditHere() throws {
        let newer = #"[{"id":"a","date":1,"venue":"Hall 2"}]"#
        XCTAssertEqual(try document("competitions", newer, #"[{"id":"a","date":2}]"#, newer), try json(#"[{"id":"a","date":2,"venue":"Hall 2"}]"#))
    }

    private func sport(_ id: String, _ slug: String, _ main: Bool, start: Int = 1, end: Int = 2) -> String {
        "{\"id\":\"\(id)\",\"sportSlug\":\"\(slug)\",\"isPrimary\":\(main),\"seasonStart\":\(start),\"seasonEnd\":\(end)}"
    }

    private func mains(_ sports: JSON) -> [String] { sports.items.filter { $0["isPrimary"] == .bool(true) }.compactMap { $0["sportSlug"]?.text } }

    func testExactlyOneMainSport() throws {
        let base = "[\(sport("1", "soccer", true)),\(sport("2", "golf", false)),\(sport("3", "tennis", false))]"
        let golf = "[\(sport("1", "soccer", false)),\(sport("2", "golf", true)),\(sport("3", "tennis", false))]"
        let tennis = "[\(sport("1", "soccer", false)),\(sport("2", "golf", false)),\(sport("3", "tennis", true))]"
        XCTAssertEqual(mains(try document("sports", base, golf, tennis)), ["golf"])
        XCTAssertEqual(mains(try document("sports", base, base, tennis)), ["tennis"])
        XCTAssertEqual(mains(try document("sports", base, golf, base)), ["golf"])
        // Each phone took out the other's only sport.
        let both = "[\(sport("1", "soccer", true)),\(sport("2", "golf", false))]"
        let left = try document("sports", both, "[\(sport("1", "soccer", true))]", "[\(sport("2", "golf", false))]")
        XCTAssertEqual(mains(left), ["soccer"])
    }

    func testTheSameSportAddedOnBothPhonesIsOneAndASeasonIsNeverMixed() throws {
        let base = "[\(sport("1", "soccer", true))]"
        let mine = "[\(sport("1", "soccer", false, start: 50, end: 60)),\(sport("9", "golf", true))]"
        let theirs = "[\(sport("1", "soccer", true, start: 1, end: 9)),\(sport("5", "golf", false))]"
        for (a, b) in [(mine, theirs), (theirs, mine)] {
            let out = try document("sports", base, a, b)
            XCTAssertEqual(out.items.compactMap { $0["id"]?.text }, ["1", "5"])
            XCTAssertEqual(mains(out), ["golf"])
            let season = [out.items[0]["seasonStart"]?.number, out.items[0]["seasonEnd"]?.number]
            XCTAssertTrue(season == [50, 60] || season == [1, 9])
        }
    }

    func testAnUnknownOrUnreadableDocumentIsLeftToTheCaller() {
        let empty = Data("[]".utf8)
        XCTAssertNil(ThreeWayMerge.merged(key: "summary", base: empty, mine: empty, theirs: empty))
        XCTAssertNil(ThreeWayMerge.merged(key: "competitions", base: empty, mine: Data("null".utf8), theirs: empty))
        XCTAssertNil(ThreeWayMerge.merged(key: "settings.safety", base: Data("{}".utf8), mine: Data("{}".utf8), theirs: Data("x".utf8)))
    }

    // MARK: Safety

    func testPainOnBothPhonesIsJoinedAndNeverLess() throws {
        let out = try setting("safety.pain",
            #"[{"day":"2026-12-01","areas":["knee"],"level":"some"}]"#,
            #"[{"day":"2026-12-01","areas":["knee","back"],"level":"little"},{"day":"2026-12-02","areas":["ankle"],"level":"little"}]"#,
            #"[{"day":"2026-12-01","areas":["knee"],"level":"lot"},{"day":"2026-12-03","areas":["hip"],"level":"some"}]"#)
        XCTAssertEqual(out, try json(#"""
            [{"day":"2026-12-01","areas":["back","knee"],"level":"lot"},{"day":"2026-12-02","areas":["ankle"],"level":"little"},
             {"day":"2026-12-03","areas":["hip"],"level":"some"}]
            """#))
        // Said gone here, more said there: still there.
        let more = #"[{"day":"2026-12-01","areas":["head"],"level":"lot"}]"#
        XCTAssertEqual(try setting("safety.pain", #"[{"day":"2026-12-01","areas":["knee"],"level":"some"}]"#, "[]", more), try json(more))
    }

    func testAHeadInjuryPauseStaysAndBeingSickIsNotedInIt() throws {
        let pause = #"{"status":"concussion","from":10}"#, sick = #"{"status":"sick","from":12,"until":20}"#, away = #"{"status":"holiday","from":15,"until":30}"#
        let both = try json(#"{"status":"concussion","from":10,"illness":{"from":12,"until":20}}"#)
        for base in [nil, away] as [String?] {
            XCTAssertEqual(try setting("dayStatus.v1", base, pause, sick), both)
            XCTAssertEqual(try setting("dayStatus.v1", base, sick, pause), both)
        }
        XCTAssertEqual(try setting("dayStatus.v1", nil, away, pause), try json(pause))
        // Cleared by a doctor on one phone, nothing new on the other.
        XCTAssertNil(try setting("dayStatus.v1", pause, nil, pause))
        XCTAssertNil(try setting("dayStatus.v1", pause, pause, nil))
        // Sick before away, unless it was over by then.
        XCTAssertEqual(try setting("dayStatus.v1", nil, away, sick), try json(sick))
        XCTAssertEqual(try setting("dayStatus.v1", nil, away, #"{"status":"sick","from":2,"until":5}"#), try json(away))
        XCTAssertEqual(try setting("dayStatus.v1", nil, sick, #"{"status":"sick","from":11}"#), try json(#"{"status":"sick","from":11}"#))
    }

    func testTheCarefulAnswerCounts() throws {
        XCTAssertEqual(try setting("safety.illness", "[]", #"["2026-12-01=no","2026-12-02=no"]"#, #"["2026-12-01=yes"]"#, type: "strings"),
                       try json(#"["2026-12-01=yes","2026-12-02=no"]"#))
        XCTAssertEqual(try setting("safety.concussionStep", "1", "4", "2", type: "number"), .int(2))
        XCTAssertEqual(try setting("safety.concussionStep", "1", "4", "1", type: "number"), .int(4))
        let open = #"[{"id":"A","createdAt":1,"level":2,"status":"open","checks":[]}]"#
        let fresh = #"[{"id":"A","createdAt":1,"level":2,"status":"resolved","checks":[{"day":5,"level":0}]}]"#
        let tired = #"[{"id":"A","createdAt":1,"level":2,"status":"open","checks":[{"day":5,"level":3}]}]"#
        XCTAssertEqual(try setting("safety.athleteContext", open, fresh, tired), try json(tired))
        XCTAssertEqual(try setting("safety.athleteContext", open, tired, fresh), try json(tired))
        XCTAssertEqual(try setting("safety.athleteContext", open, fresh, open), try json(fresh))
    }

    // MARK: Settings

    func testDaysAnswersAndListsOfEitherType() throws {
        XCTAssertEqual(try setting("schedule.busyDays", #"["2026-12-01","2026-12-05"]"#, #"["2026-12-03","2026-12-05"]"#, #"["2026-12-01","2026-12-02","2026-12-05"]"#, type: "strings"),
                       try json(#"["2026-12-02","2026-12-03","2026-12-05"]"#))
        // An empty list of numbers goes up as `strings`.
        let out = try document("settings.schedule", #"{"schedule.practiceWeekdays":{"numbers":[2]}}"#, #"{"schedule.practiceWeekdays":{"strings":[]}}"#,
                               #"{"schedule.practiceWeekdays":{"numbers":[2,4]}}"#)
        XCTAssertEqual(out, try json(#"{"schedule.practiceWeekdays":{"numbers":[4]}}"#))
        XCTAssertEqual(try setting("campus.learned", "\"a,b\"", "\"a,b,c\"", "\"a,d\"", type: "string"), .string("a,c,d"))
    }

    func testResultsKeepWhatEachPhoneAdded() throws {
        let out = try setting("mindset.competitionResults",
            #"{"g":{"id":"g","outcome":"win","score":"1-0","rating":0,"wentWell":["a"],"savedAt":1}}"#,
            #"{"g":{"id":"g","outcome":"win","score":"1-0","rating":4,"wentWell":["a","b"],"savedAt":2},"h":{"id":"h","savedAt":1}}"#,
            #"{"g":{"id":"g","outcome":"draw","score":"1-1","rating":3,"wentWell":["a","c"],"savedAt":3}}"#)
        XCTAssertEqual(out, try json(#"{"g":{"id":"g","outcome":"draw","score":"1-1","rating":3,"wentWell":["a","b","c"],"savedAt":3},"h":{"id":"h","savedAt":1}}"#))
    }

    func testPushUpsCountedOnBothPhonesAddUpAndOnePracticeADayStays() throws {
        XCTAssertEqual(try setting("progress.pushUps", #"{"days":{"2026-12-01":10}}"#, #"{"days":{"2026-12-01":20}}"#, #"{"days":{"2026-12-01":30,"2026-12-02":10}}"#),
                       try json(#"{"days":{"2026-12-01":40,"2026-12-02":10}}"#))
        // Ten more on each phone is twenty more, though both now say the same.
        let twenty = #"{"days":{"2026-12-01":20}}"#
        XCTAssertEqual(try setting("progress.pushUps", #"{"days":{"2026-12-01":10}}"#, twenty, twenty), try json(#"{"days":{"2026-12-01":30}}"#))
        let logs = try setting("progress.practiceLogs", "[]",
            #"[{"id":"1","day":"2026-12-01","sportSlug":"soccer","hard":3,"note":"n"}]"#,
            #"[{"id":"2","day":"2026-12-02","sportSlug":"soccer","hard":2},{"id":"3","day":"2026-12-01","sportSlug":"soccer","hard":3}]"#)
        XCTAssertEqual(logs?.items.compactMap { $0["id"]?.text }, ["2", "1"])
    }

    func testDictionariesAndOlderApps() throws {
        let pack = BackupDictionaries.key(group: "schedule")
        let both = #"{"schedule.practiceKinds":{"2":"Dry land"},"schedule.practiceKindOnDay":{"2026-12-01":"On snow"}}"#
        // An older app never sends them: not deleted.
        XCTAssertEqual(try setting(pack, both, both, nil), try json(both))
        // Emptied on one phone: sent as empty, so the other empties it too.
        XCTAssertEqual(try setting(pack, both, both, #"{"schedule.practiceKinds":{"2":"Dry land"}}"#),
                       try json(#"{"schedule.practiceKinds":{"2":"Dry land"},"schedule.practiceKindOnDay":{}}"#))
    }

    func testWhatItDoesNotKnowIsTakenWhole() throws {
        XCTAssertEqual(try setting("progress.later", #"{"a":1}"#, #"{"a":1,"b":1}"#, #"{"a":1,"c":1}"#), try json(#"{"a":1,"b":1}"#))
        XCTAssertEqual(try setting("progress.later", #"{"a":1}"#, #"{"a":1}"#, #"{"a":1,"c":1}"#), try json(#"{"a":1,"c":1}"#))
        // A known key in a shape of a newer app.
        XCTAssertEqual(try setting("safety.pain", "[]", "[]", #"{"v":2}"#), try json(#"{"v":2}"#))
        XCTAssertEqual(try setting("schedule.isSet", nil, nil, "true", type: "bool"), .bool(true))
        let raw = #"{"progress.x":{"data":"AAEC"}}"#
        XCTAssertEqual(try document("settings.progress", "{}", raw, "{}"), try json(raw))
    }

    /// The stored bytes of one value differ from write to write (keys in any order): the same content gives the same bytes.
    func testEqualContentGivesEqualBytes() throws {
        func doc(_ value: String) -> Data { Data("{\"progress.pushUps\":{\"data\":\"\(Data(value.utf8).base64EncodedString())\"}}".utf8) }
        let one = doc(#"{"days":{"2026-12-01":10,"2026-12-02":20}}"#), other = doc(#"{ "days":{"2026-12-02":20,"2026-12-01":10}}"#)
        XCTAssertEqual(ThreeWayMerge.merged(key: "settings.progress", base: one, mine: other, theirs: one),
                       ThreeWayMerge.merged(key: "settings.progress", base: one, mine: one, theirs: other))
    }

    // MARK: Many histories

    private static let keys = ["sports", "competitions", "settings.safety", "settings.schedule", "settings.progress"]

    /// What a phone holds and what it remembers of the server, as `CloudSync` will keep it.
    private struct Phone {
        var docs: [String: Data]
        var base: [String: Data]
        var seen: [String: Int]
        var sent: [String: (doc: Data, stamp: Int)] = [:]
    }

    private struct Server {
        var docs: [String: (doc: Data, stamp: Int)]
    }

    private struct Totals: Equatable {
        var histories = 0, added = 0, lost = 0, deleted = 0, returned = 0, pain = 0, painLost = 0, taps = 0, tapsLost = 0, apart = 0
        var text: String {
            "\(histories) histories: additions lost \(lost)/\(added), deletions returned \(returned)/\(deleted), pain notes lost \(painLost)/\(pain), push-ups lost \(tapsLost)/\(taps), phones apart \(apart)"
        }
    }

    private struct Random: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    private func read(_ doc: Data?) -> JSON { doc.flatMap { JSON($0) } ?? .null }
    private func inner(_ doc: Data?, _ key: String) -> JSON? { read(doc)[key]?["data"]?.text.flatMap { Data(base64Encoded: $0) }.flatMap { JSON($0) } }
    private func wrapped(_ value: JSON) -> JSON { .object(["data": .string((value.data ?? Data()).base64EncodedString())]) }

    /// One phone's sync. `joins`: the three-way rule; else today's (the later write replaces the document).
    /// `fetched`: what the server had when this phone asked, another phone may have written since. `cut`: 1 the connection drops before the upload, 2 only the answer gets lost.
    private func sync(_ phone: inout Phone, _ server: inout Server, clock: inout Int, joins: Bool, cut: Int, fetched: Server? = nil) {
        var out: [String: Data] = [:]
        for key in Self.keys {
            guard let remote = (fetched ?? server).docs[key], let local = phone.docs[key] else { continue }
            // Our last upload arrived, only its answer didn't.
            if let sent = phone.sent[key], remote.stamp >= sent.stamp { (phone.base[key], phone.seen[key]) = (sent.doc, sent.stamp) }
            let changed = phone.base[key] != local
            if remote.stamp == phone.seen[key] {
                if changed { out[key] = local }
            } else if !changed {
                (phone.docs[key], phone.base[key], phone.seen[key]) = (remote.doc, remote.doc, remote.stamp)
            } else if joins {
                guard let base = phone.base[key], let both = ThreeWayMerge.merged(key: key, base: base, mine: local, theirs: remote.doc) else { XCTFail(key); continue }
                XCTAssertEqual(ThreeWayMerge.merged(key: key, base: remote.doc, mine: both, theirs: remote.doc), both, "again changes nothing")
                (phone.docs[key], phone.base[key], phone.seen[key]) = (both, remote.doc, remote.stamp)
                if both != remote.doc { out[key] = both }
            } else {
                out[key] = local
            }
        }
        phone.sent = [:]
        guard cut != 1 else { return }
        for (key, doc) in out {
            clock += 1
            server.docs[key] = (doc, clock)
            phone.sent[key] = (doc, clock)
            if cut == 0 { (phone.base[key], phone.seen[key]) = (doc, clock) }
        }
        if cut == 0 { phone.sent = [:] }
    }

    private func run(histories: Int, phones count: Int, joins: Bool, atTheSameTime: Bool = false) -> Totals {
        var totals = Totals()
        for seed in 0..<histories {
            var random = Random(state: UInt64(seed &* 7919 &+ count))
            var clock = 1, next = 0
            let start: [String: Data] = [
                "sports": Data("[\(sport("s0", "soccer", true))]".utf8), "competitions": Data("[]".utf8),
                "settings.safety": Data("{}".utf8), "settings.schedule": Data("{}".utf8), "settings.progress": Data("{}".utf8),
            ]
            var server = Server(docs: start.mapValues { ($0, 1) })
            var phones = Array(repeating: Phone(docs: start, base: start, seen: start.mapValues { _ in 1 }), count: count)
            var added: [String: Set<String>] = [:], deleted: [String: Set<String>] = [:], pain: [String: Set<String>] = [:], taps = 0
            /// A game edited after it was made: a deletion elsewhere may lose to the edit.
            var edited: Set<String> = []

            func games(_ doc: Data?) -> Set<String> { Set(read(doc).items.compactMap { $0["id"]?.text }) }
            func days(_ doc: Data?) -> Set<String> { Set(read(doc)["schedule.busyDays"]?["strings"]?.items.compactMap(\.text) ?? []) }

            func act(_ phone: inout Phone) {
                next += 1
                let day = String(format: "2026-%02d-%02d", 1 + next / 28 % 12, 1 + next % 28)
                switch Int.random(in: 0..<10, using: &random) {
                case 0, 1:
                    let id = "g\(next)"
                    phone.docs["competitions"] = JSON.array(read(phone.docs["competitions"]).items + [.object(["id": .string(id), "date": .int(next)])]).data
                    added["competitions", default: []].insert(id)
                case 2:
                    guard let id = games(phone.docs["competitions"]).sorted().randomElement(using: &random) else { return }
                    phone.docs["competitions"] = JSON.array(read(phone.docs["competitions"]).items.filter { $0["id"]?.text != id }).data
                    deleted["competitions", default: []].insert(id)
                case 3:
                    guard let id = games(phone.docs["competitions"]).sorted().randomElement(using: &random) else { return }
                    phone.docs["competitions"] = JSON.array(read(phone.docs["competitions"]).items.map { $0["id"]?.text == id ? $0.setting("date", .int(next)) : $0 }).data
                    edited.insert(id)
                case 4, 5:
                    var all = days(phone.docs["settings.schedule"])
                    if next % 3 == 0, let gone = all.sorted().randomElement(using: &random) {
                        all.remove(gone)
                        deleted["settings.schedule", default: []].insert(gone)
                    } else {
                        all.insert(day)
                        added["settings.schedule", default: []].insert(day)
                    }
                    phone.docs["settings.schedule"] = read(phone.docs["settings.schedule"]).setting("schedule.busyDays", .object(["strings": .array(all.sorted().map(JSON.string))])).data
                case 6, 7:
                    // Few days, so two phones often say pain for the same one.
                    let when = "2026-11-0\(1 + next / 4 % 9)", area = ["knee", "back", "hip", "ankle"][next % 4]
                    var all = inner(phone.docs["settings.safety"], "safety.pain")?.items ?? []
                    let old = all.first { $0["day"]?.text == when }
                    all.removeAll { $0["day"]?.text == when }
                    let areas = Set((old?["areas"]?.items ?? []).compactMap(\.text)).union([area]).sorted()
                    all.append(.object(["day": .string(when), "level": .string("some"), "areas": .array(areas.map(JSON.string))]))
                    phone.docs["settings.safety"] = read(phone.docs["settings.safety"]).setting("safety.pain", wrapped(.array(all))).data
                    pain[when, default: []].insert(area)
                case 8:
                    let old = inner(phone.docs["settings.progress"], "progress.pushUps")?["days"]?["2026-12-01"]?.number ?? 0
                    let log = JSON.object(["days": .object(["2026-12-01": .int(Int(old) + 10)])])
                    phone.docs["settings.progress"] = read(phone.docs["settings.progress"]).setting("progress.pushUps", wrapped(log)).data
                    taps += 10
                default:
                    // A new sport, made the main one.
                    let old = read(phone.docs["sports"]).items.map { $0.setting("isPrimary", .bool(false)) }
                    let new = JSON.object(["id": .string("s\(next)"), "sportSlug": .string("sport\(next)"), "isPrimary": .bool(true), "seasonStart": .int(1), "seasonEnd": .int(2)])
                    phone.docs["sports"] = JSON.array((old + [new]).sorted { ($0["id"]?.text ?? "") < ($1["id"]?.text ?? "") }).data
                    added["sports", default: []].insert("s\(next)")
                }
            }

            for _ in 0..<(8 * count) {
                let index = Int.random(in: 0..<count, using: &random)
                // Offline for a while: several changes before the next sync.
                for _ in 0..<Int.random(in: 1...3, using: &random) { act(&phones[index]) }
                guard Int.random(in: 0..<3, using: &random) > 0 else { continue }
                if atTheSameTime, Int.random(in: 0..<10, using: &random) == 0 {
                    let fetched = server
                    sync(&phones[(index + 1) % count], &server, clock: &clock, joins: joins, cut: 0)
                    sync(&phones[index], &server, clock: &clock, joins: joins, cut: 0, fetched: fetched)
                    continue
                }
                sync(&phones[index], &server, clock: &clock, joins: joins, cut: [0, 0, 0, 1, 2][Int.random(in: 0..<5, using: &random)])
                if Bool.random(using: &random) { sync(&phones[index], &server, clock: &clock, joins: joins, cut: 0) }
            }
            // Everyone online again, in any order, twice.
            for _ in 0..<2 {
                for index in (0..<count).shuffled(using: &random) { sync(&phones[index], &server, clock: &clock, joins: joins, cut: 0) }
            }

            totals.histories += 1
            if phones.contains(where: { $0.docs != phones[0].docs || $0.docs != server.docs.mapValues(\.doc) }) { totals.apart += 1 }
            let end = phones[0].docs
            let left = ["competitions": games(end["competitions"]), "settings.schedule": days(end["settings.schedule"]), "sports": games(end["sports"])]
            for (key, all) in added {
                let gone = deleted[key] ?? []
                totals.added += all.subtracting(gone).count
                totals.lost += all.subtracting(gone).subtracting(left[key] ?? []).count
                totals.deleted += gone.subtracting(edited).count
                totals.returned += gone.subtracting(edited).intersection(left[key] ?? []).count
            }
            let reports = inner(end["settings.safety"], "safety.pain")?.items ?? []
            for (day, areas) in pain {
                totals.pain += areas.count
                totals.painLost += areas.subtracting((reports.first { $0["day"]?.text == day }?["areas"]?.items ?? []).compactMap(\.text)).count
            }
            totals.taps += taps
            totals.tapsLost += abs(taps - Int(inner(end["settings.progress"], "progress.pushUps")?["days"]?["2026-12-01"]?.number ?? 0))
            if joins { XCTAssertEqual(mains(read(end["sports"])).count, 1) }
        }
        return totals
    }

    /// Two and three phones, offline for a while, cut off before and after the upload, synced twice. AOS_HISTORIES=2000 for a long run.
    func testThousandsOfHistoriesLoseNothing() {
        let histories = ProcessInfo.processInfo.environment["AOS_HISTORIES"].flatMap(Int.init) ?? 300
        for phones in [2, 3] {
            let joined = run(histories: histories, phones: phones, joins: true)
            print("joined, \(phones) phones, \(joined.text)")
            XCTAssertGreaterThan(joined.added + joined.deleted, histories)
            XCTAssertEqual([joined.lost, joined.returned, joined.painLost, joined.tapsLost, joined.apart], [0, 0, 0, 0, 0])
            let whole = run(histories: histories / 2, phones: phones, joins: false)
            print("whole document, \(phones) phones, \(whole.text)")
            XCTAssertGreaterThan(whole.lost, 0)
            // One in ten syncs crosses another phone's, between its download and its upload: the server takes the later
            // write without asking what it was made from, so this can still lose something. The phones end up alike.
            let crossed = run(histories: histories / 2, phones: phones, joins: true, atTheSameTime: true)
            print("joined, syncs crossing, \(phones) phones, \(crossed.text)")
            XCTAssertEqual(crossed.apart, 0)
        }
    }

    /// For any three copies: nothing changed there gives mine, nothing changed here gives theirs, twice is once.
    func testTheRulesHoldForAnyCopies() {
        var random = Random(state: 42)
        func copy() -> [String: Data] {
            func some(_ n: Int) -> [Int] { (0..<n).filter { _ in Bool.random(using: &random) } }
            func list(_ make: (Int) -> String) -> String { "[" + some(5).map(make).joined(separator: ",") + "]" }
            func data(_ text: String) -> String { "{\"data\":\"\(Data(text.utf8).base64EncodedString())\"}" }
            let n = Int.random(in: 1...3, using: &random)
            let status = ["concussion", "sick", "holiday"][n - 1]
            return [
                "competitions": Data(list { "{\"id\":\"g\($0)\",\"date\":\(n)}" }.utf8),
                "settings.safety": Data("""
                    {"safety.pain":\(data(list { "{\"areas\":[\"knee\"],\"day\":\"2026-12-0\($0 + 1)\",\"level\":\"\(["little", "some", "lot"][n - 1])\"}" })),
                     "safety.painResolved":{"strings":\(list { "\"2026-12-0\($0 + 1)\"" })},"safety.concussionStep":{"number":\(n)}}
                    """.utf8),
                "settings.app": Data("{\"dayStatus.v1\":\(data("{\"from\":\(n),\"status\":\"\(status)\"}"))}".utf8),
            ]
        }
        for _ in 0..<200 {
            let (base, mine, theirs) = (copy(), copy(), copy())
            for key in base.keys.sorted() {
                guard let b = base[key], let m = mine[key], let t = theirs[key], let both = ThreeWayMerge.merged(key: key, base: b, mine: m, theirs: t) else { return XCTFail(key) }
                XCTAssertEqual(ThreeWayMerge.merged(key: key, base: b, mine: m, theirs: b), JSON(m)?.data)
                XCTAssertEqual(ThreeWayMerge.merged(key: key, base: b, mine: b, theirs: t), JSON(t)?.data)
                XCTAssertEqual(ThreeWayMerge.merged(key: key, base: both, mine: both, theirs: both), both)
                XCTAssertEqual(ThreeWayMerge.merged(key: key, base: b, mine: both, theirs: t), both, "the same copy arriving again")
                // Safety reads the same whichever phone joins.
                if key != "competitions" { XCTAssertEqual(ThreeWayMerge.merged(key: key, base: b, mine: t, theirs: m), both) }
            }
        }
    }
}
