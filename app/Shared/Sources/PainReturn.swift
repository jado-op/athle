import Foundation

/// Easing a body area back in after reported pain has cleared (roadmap #21).
///
/// While pain is open its area stays out of every workout (`PainFilter`,
/// `PainFollowUp`). The day the athlete says in the check-in that it's gone,
/// the full plan would come straight back; instead the area returns over ten
/// days: days 1–3 light (nothing heavy, all-out, jumping or sprinting on it,
/// two sets at most, 4+ reps left), days 4–7 moderate (its normal exercises
/// one set lighter, nothing all-out), days 8–10 normal work with no new bests
/// for it. Then nothing. It only ever takes load away, never adds any.
///
/// Never a diagnosis and never a clearance: the time since pain says nothing
/// about what is safe, so the ramp starts only from the athlete's own "it's
/// gone", and any new pain in that area goes back to the pain path (stop and
/// get checked). The head is never ramped here — a head knock follows the
/// concussion steps and a doctor; "somewhere else" has no muscles to ease.
public enum PainReturn {
    /// How long the ramp lasts, counting the day the pain was said gone as day 1.
    public static let days = 10

    public enum Stage: String, Sendable, Comparable, CaseIterable {
        /// Days 1–3: light work only for the area.
        case light
        /// Days 4–7: its usual exercises, one set fewer, nothing all-out.
        case moderate
        /// Days 8–10: normal work, no new bests for it yet.
        case steady

        var rank: Int {
            switch self {
            case .light: 0
            case .moderate: 1
            case .steady: 2
            }
        }

        /// Lighter first: `.light < .moderate < .steady`.
        public static func < (lhs: Stage, rhs: Stage) -> Bool { lhs.rank < rhs.rank }
    }

    /// The stage of a ramp day (1…10), nil outside the ramp.
    public static func stage(_ day: Int) -> Stage? {
        switch day {
        case 1...3: .light
        case 4...7: .moderate
        case 8...days: .steady
        default: nil
        }
    }

    /// Whether an area is eased back in here at all.
    public static func ramps(_ area: PainArea) -> Bool { area != .head && area != .other }

    /// One pain report, as the ramp needs it (the app's `PainReport`: its day key and areas). Also an area
    /// the athlete said is gone on a day (`PainFollowUp.markResolved(areas:)`).
    public struct Report: Codable, Sendable, Equatable {
        public var day: String
        public var areas: Set<PainArea>

        public init(day: String, areas: Set<PainArea>) {
            self.day = day
            self.areas = areas
        }
    }

    /// Each area being eased back in today and its ramp day (1…10).
    ///
    /// Pain is said gone two ways: `resolvedDays` — "no pain" in a check-in with nothing else open, which
    /// covers every area — and `resolvedAreas` — one area said gone on a day ("Knee: gone"), which covers only
    /// that area, so a better shoulder never closes the knee. An area of a report is open on a "gone" day for it
    /// when the report is from before that day and no earlier "gone" for that area came after it — however long
    /// ago: time is never clearance, so an old report said gone still eases back in. Every such area starts its
    /// ramp that day (a knee and a later shoulder both). A report of that area on or after the day it was said
    /// gone ends the ramp: the pain path has it again, and the next "gone" starts a new ramp.
    /// `clearedSameDay`: pain said gone on the day it was reported ("It's gone" in the safety card, or "no pain"
    /// in a check-in after a Watch report that morning). Without them that pain would skip the ramp entirely.
    ///
    /// The ramp is a conservative programming restriction, not a return-to-sport protocol: it never says an
    /// injury has healed, and it doesn't replace an assessment by an athletic trainer, physio or doctor.
    public static func days(reports: [Report], resolvedDays: [String], today: Date,
                            calendar: Calendar = .current, clearedSameDay: [Report] = [],
                            resolvedAreas: [Report] = []) -> [PainArea: Int] {
        let todayKey = key(today, calendar)
        let gones = goneEvents(resolvedDays: resolvedDays, resolvedAreas: resolvedAreas, upTo: todayKey)
        var result: [PainArea: Int] = [:]
        for (gone, covers) in gones {
            guard let goneDate = date(gone, calendar),
                  let since = calendar.dateComponents([.day], from: goneDate, to: calendar.startOfDay(for: today)).day else { continue }
            let rampDay = since + 1
            guard rampDay >= 1, rampDay <= days else { continue }
            for report in reports where report.day < gone {
                for area in report.areas.sorted(by: { $0.rawValue < $1.rawValue }) where ramps(area) && covers(area) {
                    // Already said gone between the report and this day: that earlier "gone" started its ramp.
                    if gones.contains(where: { $0.day > report.day && $0.day < gone && $0.covers(area) }) { continue }
                    if reports.contains(where: { $0.day >= gone && $0.day <= todayKey && $0.areas.contains(area) }) { continue }
                    // The latest "gone" counts (the lowest day: the most careful).
                    result[area] = min(result[area] ?? Int.max, rampDay)
                }
            }
            for report in clearedSameDay where report.day == gone {
                for area in report.areas where ramps(area) && covers(area) {
                    if reports.contains(where: { $0.day >= gone && $0.day <= todayKey && $0.areas.contains(area) }) { continue }
                    result[area] = min(result[area] ?? Int.max, rampDay)
                }
            }
        }
        return result
    }

    /// Every "gone" up to today, oldest first: the day and which areas it covers (a "no pain" day covers all).
    static func goneEvents(resolvedDays: [String], resolvedAreas: [Report], upTo todayKey: String)
        -> [(day: String, covers: (PainArea) -> Bool)] {
        let all = Set(resolvedDays.filter { $0 <= todayKey })
        var byDay: [String: Set<PainArea>] = [:]
        for gone in resolvedAreas where gone.day <= todayKey { byDay[gone.day, default: []].formUnion(gone.areas) }
        return Set(all).union(byDay.keys).sorted().map { day in
            if all.contains(day) { return (day, { _ in true }) }
            let areas = byDay[day] ?? []
            return (day, { areas.contains($0) })
        }
    }

    // MARK: What it changes in a session

    /// The most careful stage among the eased areas this item loads, and that area.
    public static func stage(for item: CatalogueItem, ramp: [PainArea: Int]) -> (area: PainArea, day: Int, stage: Stage)? {
        var best: (area: PainArea, day: Int, stage: Stage)?
        for (area, day) in ramp.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            guard ramps(area), let stage = stage(day), PainFilter.loads(item, areas: [area]) else { continue }
            if best == nil || day < (best?.day ?? Int.max) { best = (area, day, stage) }
        }
        return best
    }

    /// Too much for an area at this stage of easing back in: days 1–3 nothing
    /// heavy, all-out, jumping or sprinting; days 4–7 nothing all-out (max
    /// sprints, the hardest jumps, a maximal lift); days 8–10 no max sprints.
    public static func tooHard(_ item: CatalogueItem, stage: Stage) -> Bool {
        let p = item.planProfile
        let allOut = p.group == "sprint-maxv" || p.trains == .maxVelocity
        switch stage {
        case .light:
            return allOut || p.fatigue >= 4 || p.impact >= 2 || item.defaultDose.kind == plyometricDoseKind
                || p.group.hasPrefix("sprint") || p.group.hasPrefix("jump") || p.pattern == "jump" || p.pattern == "sprint"
                || [.maxStrength, .strengthSpeed, .reactive, .acceleration, .changeOfDirection].contains(p.trains)
        case .moderate:
            return allOut || p.impact >= 3 || p.fatigue >= 5
        case .steady:
            return allOut
        }
    }

    /// The set cap and how the sets should feel, for an item loading an eased area.
    public static func dose(sets: Int, stage: Stage) -> Int {
        switch stage {
        case .light: min(sets, 2)
        case .moderate: max(1, sets - 1)
        case .steady: sets
        }
    }

    /// The exercise's line from set 1 on. The place stands after a colon, never inside the sentence: "Knee" has a translation of
    /// its own in every language, "your knee" pasted into a sentence stays English.
    public static func effort(area: PainArea, stage: Stage) -> String {
        switch stage {
        case .light: tr("Easing back in: \(area.title). Stop when you could still do 4 or more.")
        case .moderate: tr("Easing back in: \(area.title). Stop when you could still do 3 or 4 more.")
        case .steady: tr("Easing back in: \(area.title). Weights you know, nothing heavier yet.")
        }
    }

    /// One line above the exercises (F252): "Knee: day 2 of 10 back. Light work only." A tap opens `line`. Never on the Lock Screen.
    public static func shortLine(area: PainArea, day: Int) -> String? {
        guard let stage = stage(day) else { return nil }
        return switch stage {
        case .light: tr("\(area.title): day \(day) of \(days) back. Light work only.")
        case .moderate: tr("\(area.title): day \(day) of \(days) back. One set fewer, nothing at full effort.")
        case .steady: tr("\(area.title): day \(day) of \(days) back. Normal work, no more weight yet.")
        }
    }

    /// The whole sentence per eased area, for "Why this one?". Never a diagnosis.
    public static func line(area: PainArea, day: Int) -> String? {
        guard let stage = stage(day) else { return nil }
        return switch stage {
        case .light: tr("\(area.title): day \(day) of \(days) back. Light work only: nothing heavy, no jumps, no sprints. If it hurts again, stop and say so in the check-in.")
        case .moderate: tr("\(area.title): day \(day) of \(days) back. Your usual exercises with one set fewer, nothing at full effort. If it hurts again, stop and say so in the check-in.")
        case .steady: tr("\(area.title): day \(day) of \(days) back. Normal work, but no more weight yet. If it hurts again, stop and say so in the check-in.")
        }
    }

    /// The first of these areas on its light days (1–3), for the gym advisor: that half of
    /// the body isn't the session's focus yet.
    public static func firstLight(_ day: TrainingDay, among areas: [PainArea]) -> PainArea? {
        let light = day.easing(.light)
        return areas.first { light.contains($0) }
    }

    /// Pain not yet said gone before `today`, without the head (the concussion steps' — but a head report never
    /// hides a knee said with it or before it). Per area: an area stays open from every report of it until a later
    /// "gone" covers it — a "no pain" day (`resolvedDays`) or that area said gone (`resolvedAreas`); a better
    /// shoulder never closes the knee. The open areas are joined into one (every area, the higher level, the
    /// newest day), however long ago: time is never clearance, and a newer report never hides an older one.
    /// `PainFollowUp.pending` in the app and the simulator both read this.
    public static func stillOpen(reports: [PainReport], resolvedDays: [String], today: Date, calendar: Calendar = .current,
                                 resolvedAreas: [Report] = []) -> PainReport? {
        let todayKey = key(today, calendar)
        let gones = goneEvents(resolvedDays: resolvedDays, resolvedAreas: resolvedAreas, upTo: todayKey)
        // Gone means said so on a day after the report.
        let open = reports.filter { $0.day < todayKey }.compactMap { report -> PainReport? in
            var report = report
            report.areas.removeAll { area in area == .head || gones.contains { $0.day > report.day && $0.covers(area) } }
            return report.areas.isEmpty ? nil : report
        }.sorted { $0.day < $1.day }
        guard let last = open.last else { return nil }
        if open.count == 1 { return last }
        let areas = Set(open.flatMap(\.areas))
        let rank: (PainLevel) -> Int = { PainLevel.allCases.firstIndex(of: $0) ?? 0 }
        let level = open.map(\.level).max { rank($0) < rank($1) } ?? last.level
        return PainReport(day: last.day, areas: PainArea.allCases.filter { areas.contains($0) }, level: level)
    }

    // MARK: Day keys (YYYY-MM-DD, the app's `DayKey`)

    static func key(_ date: Date, _ calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(_ key: String, _ calendar: Calendar) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

public extension TrainingDay {
    /// The areas being eased back in today, without any that hurt today (those
    /// stay out entirely), with their ramp day.
    var easing: [PainArea: Int] {
        painReturn.filter { !painAreas.contains($0.key) && PainReturn.ramps($0.key) && PainReturn.stage($0.value) != nil }
    }

    /// Eased areas at this stage.
    func easing(_ stage: PainReturn.Stage) -> Set<PainArea> {
        Set(easing.filter { PainReturn.stage($0.value) == stage }.keys)
    }
}
