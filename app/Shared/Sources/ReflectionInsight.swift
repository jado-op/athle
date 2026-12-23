import Foundation

/// After the evening reflection, sometimes one small thing back (docs/
/// VERSION-6.md §19): what changed in the plan because of the answers, or a
/// pattern worth noticing. Only when it's true — never filler, never praise
/// for its own sake.
public enum ReflectionInsight {
    /// `today` was just saved; `recent` are the days before it (any order).
    /// `lighter`: the saved plan for tomorrow really got shorter tonight; only then does a line say so.
    public static func make(today: Reflection, recent: [Reflection], practiceToday: Bool, lighter: Bool = false, lastShown: String? = nil) -> (key: String, text: String)? {
        let earlier = recent.filter { $0.day < today.day }.sorted { $0.day > $1.day }
        // "This week" and "the last four evenings" are calendar days, not the last answers however old they are.
        func daysAgo(_ days: Int) -> String { dayKey(days, before: today.day) }
        let week = earlier.filter { $0.day >= daysAgo(6) }
        var candidates: [(String, String)] = []

        if today.body == 4 {
            candidates.append(("hurt", "You said something hurt. Tomorrow's plan stays gentle until you say it's gone — and if it's sharp, swelling or getting worse, tell an adult tonight."))
        }
        if today.hardness == 4 {
            // A comparison needs a usual: five earlier evenings, their middle (F036).
            let usual = earlier.compactMap(\.hardness).prefix(28).sorted()
            let harder = usual.count >= 5 && usual[usual.count / 2] < 4
            candidates.append(("hard", harder ? "Harder than your usual. Tomorrow is planned with that in mind." : "Hard day. We'll keep tomorrow in mind."))
        }
        let tiredEvenings = ([today] + week.filter { $0.day >= daysAgo(3) }).filter { ($0.body ?? 0) == 3 }.count
        if tiredEvenings >= 3, lighter {
            candidates.append(("tired", "You've been very tired for days. Tomorrow is lighter."))
        }
        let greatPractices = ([today] + week).filter { $0.practice == 4 }.count
        if greatPractices >= 3, today.practice == 4 {
            candidates.append(("great", tr("You rated practice great \(greatPractices) times this week. What did you do differently? Worth writing down.")))
        }
        for area in today.wentWell ?? [] where EveningOptions.areas.contains(area) {
            let times = ([today] + week).filter { $0.wentWell?.contains(area) == true }.count
            if times >= 3 {
                candidates.append(("well-\(area)", tr("\(EveningNote.title(area, team: false)): went well \(times) times this week.")))
                break
            }
        }
        for area in today.needsWork ?? [] where EveningOptions.areas.contains(area) {
            let times = ([today] + week).filter { $0.needsWork?.contains(area) == true }.count
            if times >= 3 {
                candidates.append(("work-\(area)", tr("\(EveningNote.title(area, team: false)): on your list \(times) times this week. Try one small thing next time.")))
                break
            }
        }
        // The first one that wasn't just shown.
        return candidates.first { $0.0 != lastShown }.map { (key: $0.0, text: $0.1) }
    }

    /// The day key `days` calendar days before `day` (a key that can't be read keeps only that day).
    static func dayKey(_ days: Int, before day: String) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        guard let date = PainReturn.date(day, calendar), let earlier = calendar.date(byAdding: .day, value: -days, to: date) else { return day }
        return PainReturn.key(earlier, calendar)
    }
}
