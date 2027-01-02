// Does a session fit the minutes an athlete says they have? The app's real planner over made-up athletes, told the time the way
// `TodayEngine` passes it on. Appended to the simulator's helpers (`run.sh`). One line per day and time.
let sports = ["basketball", "soccer", "ice-hockey", "swimming", "wrestling", "rowing", "volleyball", "track-and-field"]
    .filter { catalogue.sportsBySlug[$0] != nil }
let times = [5, 10, 15, 20, 25, 30, 45, 60, 90]
for sport in sports { for exp in ["BEGINNER", "INTERMEDIATE", "EXPERIENCED"] { for phase in ["OFF_SEASON", "IN_SEASON"] {
    for practice in [nil, "normal"] as [String?] { for kit in ["fullGym", "home", "bodyweight"] { for pain in [[], ["knee"], ["shoulder"]] as [[String]] {
        // The engine's own choice, the day before a game, and every other kind of day an athlete can land on.
        for kind in ["-", "eve", "MOBILITY", "CONDITIONING", "RECOVERY", "TRAVEL"] { for told in times {
            let eve = kind == "eve", asked = SessionType.allCases.first { $0.rawValue.uppercased() == kind }
            if eve ? phase == "OFF_SEASON" : asked != nil && (phase == "IN_SEASON" || practice != nil) { continue }
            var s = Scenario(sport: sport)
            s.age = exp == "BEGINNER" ? 14 : 17
            s.experience = TrainingExperience.allCases.first { $0.rawValue.uppercased().hasPrefix(exp.prefix(5)) }?.rawValue ?? s.experience
            s.phase = phase; s.practice = practice; s.equipment = kit; s.painAreas = pain
            s.daysToNextGame = eve ? 1 : phase == "IN_SEASON" ? 4 : nil
            s.lowerDaysAgo = 5; s.upperDaysAgo = 4; s.coreDaysAgo = 3
            s.availableMinutes = told
            s.gymLength = told >= 90 ? 90 : told >= 60 ? 60 : 30
            s.requested = asked?.rawValue
            s.seed = "time-\(sport)"
            let p = plan(s)
            let blocks = Dictionary(grouping: p.items) { $0.block ?? "-" }.mapValues(\.count)
            let d = p.duration
            print([sport, exp, phase, practice ?? "none", kit, pain.joined(), kind, "\(told)", p.decision.sessionType.rawValue, "\(p.decision.durationTarget)",
                   "\(d?.totalSeconds ?? 0)", "\(p.minutes ?? 0)", "\(p.items.count)",
                   blocks.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ","),
                   "\(d?.prepSeconds ?? 0)/\(d?.workSeconds ?? 0)/\(d?.restSeconds ?? 0)/\(d?.rampSeconds ?? 0)/\(d?.transitionSeconds ?? 0)/\(d?.conditioningSeconds ?? 0)",
                   p.items.map { "\($0.name)~\($0.dose)" }.joined(separator: "|")].joined(separator: "\t"))
        } }
    } } }
} } }
