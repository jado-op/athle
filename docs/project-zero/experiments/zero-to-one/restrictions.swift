import Foundation

// "Rules from people you trust": can the engine keep a rule like "no jumping"? The rule is tried in two ways:
//   rooms    an input the app has today: the athlete's place has no room to jump, run or throw (TrainingSpace)
//   filter   NOT in the app: forbidden exercises are taken out of the catalogue before the unchanged engine plans
// The filter reads only profile fields. The check afterwards reads names and instructions, so it can find what the fields miss.
// A test of software, not advice about any restriction.

enum Rule: String, CaseIterable {
    case jump = "no jumping", run = "no running", overhead = "no overhead pressing"

    func forbids(_ i: CatalogueItem) -> Bool {
        let p = i.planProfile
        switch self {
        case .jump: return p.pattern == "jump" || (p.pattern == "deceleration" && p.impact >= 2) || p.group == "reactive-hop" || p.group == "landing"
            || p.conditioning?.modality == "rope" || i.defaultDose.kind == "contacts"
        case .run: return ["sprint", "change-of-direction"].contains(p.pattern) || p.group.hasPrefix("sprint") || ["run", "stairs"].contains(p.conditioning?.modality ?? "")
        case .overhead: return p.group.hasPrefix("push-vertical")
        }
    }
    var words: String {
        switch self {
        case .jump: #"\b(jump\w*|hop|hops|hopping|bound|bounds|bounding|leap\w*|skip|skips|skipping|pogo\w*)\b"#
        case .run: #"\b(run|runs|running|sprint\w*|jog\w*|shuttle\w*|stride|strides)\b"#
        case .overhead: #"\b(overhead press\w*|push press|pike push|dips?\b|press\w* overhead|press\w*[^.]* overhead)"#
        }
    }
    func seenInText(_ i: CatalogueItem) -> Bool {
        (i.name + ". " + i.execution.joined(separator: " ")).range(of: words, options: [.regularExpression, .caseInsensitive]) != nil
    }
    /// The matching room of today's app, if there is one.
    var room: String? { switch self { case .jump: "space-jump"; case .run: "space-run"; case .overhead: nil } }
}

func filtered(_ c: Catalogue, _ rule: Rule?) -> Catalogue {
    guard let rule else { return c }
    return Catalogue(itemsBySlug: c.itemsBySlug.filter { !rule.forbids($0.value) }, sportsBySlug: c.sportsBySlug)
}
/// For the simulator: AOS_RULE="no jumping" plans whole weeks with the filtered catalogue.
func ruled(_ c: Catalogue) -> Catalogue { filtered(c, ProcessInfo.processInfo.environment["AOS_RULE"].flatMap(Rule.init(rawValue:))) }

struct Made { var type: String; var minutes: Int; var target: Int; var items: [String]; var sets: Int }
func make(_ s: Scenario, catalogue c: Catalogue, dropRoom: String? = nil, _ change: (inout TrainingDay) -> Void) -> Made {
    var day = trainingDay(s)
    change(&day)
    let sport = c.sportsBySlug[s.sport] ?? allSportsBySlug[s.sport]
    let advice = GymAdvisor.advise(day: day, history: GymHistory(daysSince: [.lower: 3, .upper: 3, .core: 3]))
    day.gym = GymRequest(focus: advice.focus, length: advice.length, anchorSeed: "zero|1", note: advice.reason)
    let decision = SessionPlanner.decide(day, requested: s.requested.flatMap(SessionType.init(rawValue:)))
    var equipment = day.context.equipment ?? equipmentPresets["fullGym"]!
    if let dropRoom { equipment.remove(dropRoom) }
    let kit = AthleteKit(catalogue: c, sport: sport, positionSlug: nil, formatSlug: nil, equipment: equipment, trainsUnderCoach: false, contactsLeft: 100, seed: "zero|1")
    let session = decision.sessionType == .rest ? nil : SessionBuilder.build(decision, day: day, kit: kit)
    let items = (session?.items ?? []).sorted { $0.order < $1.order }
    return Made(type: decision.sessionType.rawValue, minutes: session?.estimatedMinutes ?? 0, target: decision.durationTarget, items: items.map(\.itemSlug), sets: items.reduce(0) { $0 + $1.dose.sets })
}

func testRestrictions(_ full: Catalogue) {
    let changes: [(String, (inout TrainingDay) -> Void)] = [("ordinary", { _ in }), ("practice", { $0.practice = .normal }), ("game tomorrow", { $0.daysToNextGame = 1 }), ("no gym", { $0.context.equipment = ["wall"] })]
    var days: [(Scenario, (inout TrainingDay) -> Void, String)] = []
    for sport in full.sportsBySlug.values.filter({ $0.featured == true }).map(\.slug).sorted() {
        for phase in ["IN_SEASON", "PRE_SEASON", "OFF_SEASON"] { for (age, level) in [(14, "beginner"), (17, "intermediate")] { for (name, change) in changes { for wish in [nil, "conditioning"] as [String?] {
            days.append((Scenario(sport: sport, age: age, experience: level, phase: phase, daysToNextGame: phase == "IN_SEASON" ? 5 : nil, requested: wish, equipment: "fullGym"), change, name))
        } } } }
    }
    let start = Date()
    let plain = days.map { make($0.0, catalogue: full, $0.1) }
    print("\(days.count) invented days (29 sports, 3 phases, 2 athletes, 4 kinds of day, with and without asking for conditioning). Planning them once took \(String(format: "%.1f", Date().timeIntervalSince(start))) s.\n")
    print("| Rule | Way | Days with a forbidden exercise by its fields | Days with one by its words | Days that lost their workout | Days shorter by more than 5 min | Which ones got through (days) |\n|---|---|---|---|---|---|---|")
    for rule in Rule.allCases {
        for (way, c, room) in [("nothing set", full, nil), ("rooms (exists today)", full, rule.room), ("filter (not in the app)", filtered(full, rule), nil)] as [(String, Catalogue, String?)] {
            if way.hasPrefix("rooms"), room == nil { print("| \(rule.rawValue) | \(way) | no such input | | | | |"); continue }
            let made = days.map { make($0.0, catalogue: c, dropRoom: room, $0.1) }
            func bad(_ m: Made, _ test: (CatalogueItem) -> Bool) -> [String] { m.items.filter { full.item($0).map(test) ?? false } }
            let fields = made.filter { !bad($0, rule.forbids).isEmpty }.count
            let words = made.filter { !bad($0, rule.seenInText).isEmpty }
            var who: [String: Int] = [:]
            for m in made { for s in Set(bad(m, { rule.forbids($0) || rule.seenInText($0) })) { who[s, default: 0] += 1 } }
            let lost = zip(plain, made).filter { !$0.items.isEmpty && $1.items.isEmpty }.count
            let short = zip(plain, made).filter { $0.minutes - $1.minutes > 5 }.count
            let top = who.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.prefix(way == "nothing set" ? 4 : 12).map { "\($0.key) \($0.value)" }.joined(separator: ", ")
            print("| \(rule.rawValue) | \(way) | \(fields) | \(words.count) | \(lost) | \(short) | \(top) |")
        }
    }
    // A knee reported as painful, although nothing hurts: the way round an athlete might try today.
    let knee = days.map { d in make(d.0, catalogue: full) { d.1(&$0); $0.painAreas = [.knee] } }
    let jumps = knee.filter { $0.items.contains { full.item($0).map(Rule.jump.forbids) ?? false } }.count
    func lower(_ m: Made) -> Int { m.items.filter { full.item($0).map { $0.planProfile.isLower && ["primary", "secondary"].contains($0.planProfile.role) } ?? false }.count }
    print("\nReporting knee pain instead of the rule: \(jumps) days still have a jump, and main leg lifts fall from \(plain.reduce(0) { $0 + lower($1) }) to \(knee.reduce(0) { $0 + lower($1) }). It removes far more than was asked, and it isn't true.\n")
    // Coach: no legs the day before a game.
    let eve = zip(days, plain).filter { $0.0.2 == "game tomorrow" && $0.0.0.requested == nil }
    let legs = eve.filter { lower($0.1) > 0 }, any = eve.filter { $0.1.items.contains { full.item($0).map { $0.planProfile.legLoad > 0 && !["prep", "mobility", "recovery"].contains($0.planProfile.role) } ?? false } }
    print("Coach's rule \"no legs the day before a game\": of \(eve.count) days before a game, \(legs.count) have a main leg lift and \(any.count) have anything that loads the legs after the warm-up. Kinds: \(Dictionary(grouping: any.map(\.1.type), by: { $0 }).map { "\($0.key) \($0.value.count)" }.sorted().joined(separator: ", ")).\n")
    // At most 20 minutes.
    let twenty = days.map { d in make(d.0, catalogue: full) { d.1(&$0); $0.context.minutes = 20; $0.availableMinutes = 20 } }.filter { !$0.items.isEmpty }
    let over = twenty.filter { $0.minutes > 20 }
    print("\"At most 20 minutes\" (told time, exists today): \(twenty.count) workouts, \(over.count) longer than 20, the longest \(twenty.map(\.minutes).max() ?? 0) minutes.\n")
}
