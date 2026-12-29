import SwiftData
import XCTest

/// EXPERIMENTAL, internal. Not part of the app's own tests: `parity-app.yml` copies it into the test target when it is asked to.
/// The synthetic athletes of `tools/browser-planner/parity/athletes.mjs` go through the app's real stores, week plan and
/// today's workout; what the app decided is written down beside the question the browser planner has to answer the same way.
@MainActor
final class PlannerParityTests: XCTestCase {
    private struct Case: Decodable {
        struct Game: Decodable { var inDays: Int }
        struct Ath: Decodable {
            var sport: String; var position: String?; var age: Int; var experience, place: String; var extras: [String]?; var practiceDays: [Int]
            var games: [Game]?; var phase: String?; var seasonStartsIn, seasonEndsIn, joinedDaysAgo: Int?
        }
        struct Today: Decodable { var minutes: Int?; var noGym: Bool?; var practice: String?; var pain, painOpen: [String]?; var painLevel, illness, status: String?; var busyOn: [Int]? }
        var name: String; var athlete: Ath; var today: Today
    }
    private let calendar = Calendar.current
    private var saved: [String: Any] = [:]
    private static var kept: [ModelContext] = []
    private var tools: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appending(path: "tools/browser-planner/parity")
    }
    private var dist: URL { tools.appending(path: "../../../content/dist").standardizedFileURL }
    private nonisolated static func mine(_ key: String) -> Bool {
        ["schedule.", "calendar", "profile.", "safety.", "progress.", "mindset.", "academyTwin.", "health.", "sleep.", "season.",
         "checkin.", "openWorkout", "dayStatus", "gym.", "day.", "context.", "plan.", "workout."].contains { key.hasPrefix($0) }
    }
    private func forget() { for key in UserDefaults.standard.dictionaryRepresentation().keys where Self.mine(key) { UserDefaults.standard.removeObject(forKey: key) } }
    override func setUp() async throws { saved = UserDefaults.standard.dictionaryRepresentation().filter { Self.mine($0.key) }; forget() }
    override func tearDown() async throws { forget(); for (key, value) in saved { UserDefaults.standard.set(value, forKey: key) } }

    private func day(_ offset: Int) -> Date { calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: .now)!) }

    private func athlete(_ c: Case) throws -> Athlete {
        let a = c.athlete, context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "parity", birthDate: calendar.date(byAdding: DateComponents(year: -a.age, day: -40), to: day(0))!)
        athlete.equipmentAvailable = Array((SetupPlace(rawValue: a.place) ?? .none).kit.union(a.extras ?? [])).sorted()
        athlete.createdAt = calendar.date(byAdding: .day, value: -(a.joinedDaysAgo ?? 0), to: .now)!
        context.insert(athlete)
        context.insert(AthleteSport(sportSlug: a.sport, positionSlug: a.position, seasonStart: day(a.seasonStartsIn ?? 150), seasonEnd: day(a.seasonEndsIn ?? 240), isPrimary: true, athlete: athlete))
        for game in a.games ?? [] { context.insert(Competition(sportSlug: a.sport, date: day(game.inDays), kind: .game, athlete: athlete)) }
        try context.save()
        Self.kept.append(context)
        TrainingExperience.saved = TrainingExperience(rawValue: a.experience)
        PracticeSchedule.weekdays = Set(a.practiceDays)
        if a.phase == nil { SeasonAnswer.markUnknown() }
        let t = c.today
        if t.practice == "off" { PracticeOverride.set(false, on: DayKey.of(.now)) }
        if t.noGym == true { NoGymDays.add(from: day(0), days: 1) }
        for offset in t.busyOn ?? [] { BusyDays.toggle(day(offset)) }
        if let minutes = t.minutes {
            AthleteContextStore.add(AthleteContextEvent(createdAt: .now, from: day(0), until: day(0), kind: .time, source: .tellATHLE, reported: [], minutes: minutes))
        }
        func report(_ areas: [String], _ offset: Int) {
            PainStore.set(PainReport(day: DayKey.of(day(offset)), areas: areas.compactMap(PainArea.init(rawValue:)), level: PainLevel(rawValue: t.painLevel ?? "some") ?? .some), on: day(offset))
        }
        if let pain = t.pain { report(pain, 0) }
        if let open = t.painOpen { report(open, -1) }
        if let said = t.illness { IllnessStore.set(IllnessAnswer(rawValue: said)) }
        switch t.status {
        case "sick": DayStatusStore.set(.sick, days: nil)
        case "paused": DayStatusStore.set(.concussion, days: nil)
        case "travel": DayStatusStore.set(.travel, days: nil)
        case "holiday": DayStatusStore.set(.holiday, days: nil)
        default: break
        }
        return athlete
    }

    private func shown(_ session: GeneratedSession?) -> Any {
        guard let session, let decision = session.decision else { return NSNull() }
        func amount(_ d: Dose) -> String {
            let side = d.perSide == true
            switch d.kind {
            case "time": return side ? tr("\(d.seconds ?? 0) s each side") : tr("\(d.seconds ?? 0) s")
            case "distance": return "\(Int(d.metres ?? 0)) m"
            case "contacts": return "\(d.contacts ?? 0)"
            default: return side ? tr("\(d.reps ?? 0) each side") : "\(d.reps ?? 0)"
            }
        }
        return ["title": AppLanguage.t(session.title), "type": decision.sessionType.rawValue, "minutes": session.estimatedMinutes, "codes": decision.reasons.map(\.rawValue),
                "items": session.items.sorted { $0.order < $1.order }.map { "\($0.itemSlug) \($0.dose.sets)x\(amount($0.dose))" }] as [String: Any]
    }

    func testWriteDownWhatTheAppDecides() throws {
        XCTAssertEqual(TimeZone.current.secondsFromGMT(), 0, "the browser planner counts in UTC; a week's exercise choice starts from that midnight")
        let folder = tools.appending(path: "answers")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: tools.appending(path: "cases.json"))) as! [[String: Any]]
        let library = CatalogueLoader.load(from: dist)
        XCTAssertGreaterThan(library.itemsBySlug.count, 500)
        for (index, entry) in raw.enumerated() {
            let c = try JSONDecoder().decode(Case.self, from: JSONSerialization.data(withJSONObject: entry))
            forget()
            // The app keeps a built workout for two minutes, under everything it depends on except whose it is: every athlete here
            // starts with a new count, or the second one would be handed the first one's workout.
            UserDefaults.standard.set(index + 1, forKey: "health.workoutRevision")
            let athlete = try athlete(c), now = Date.now
            let week = WeeklyPlan.generate(for: athlete, catalogue: library), next = WeeklyPlan.generate(for: athlete, weekOf: day(7), catalogue: library)
            let pick = TodayEngine.todaysPick(athlete: athlete, week: week, catalogue: library)?.session
            let games = Set((c.athlete.games ?? []).map(\.inDays))
            let days: [[String: Any]] = (0..<8).map { n in
                let planned = ((week?.sessions ?? []) + (next?.sessions ?? [])).first { calendar.isDate($0.date, inSameDayAs: day(n)) }
                return ["in": n, "practice": PracticeSchedule.hasPractice(on: day(n)), "game": games.contains(n), "workout": shown(n == 0 ? pick : games.contains(n) ? nil : planned)]
            }
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: now)
            var asked = entry["athlete"] as! [String: Any]
            asked["id"] = athlete.id; asked["finished"] = 0; asked["pro"] = false
            if asked["joinedDaysAgo"] == nil { asked["joinedDaysAgo"] = 0 }
            let request: [String: Any] = ["now": ["y": parts.year!, "m": parts.month!, "d": parts.day!, "h": parts.hour!, "min": parts.minute!],
                                          "week": ["first": calendar.firstWeekday, "minDays": calendar.minimumDaysInFirstWeek], "days": 8, "athlete": asked, "today": entry["today"]!]
            let answer: [String: Any] = ["name": c.name, "request": request, "app": ["today": shown(pick), "days": days]]
            try JSONSerialization.data(withJSONObject: answer, options: [.sortedKeys]).write(to: folder.appending(path: String(format: "%03d.json", index)))
        }
    }
}
