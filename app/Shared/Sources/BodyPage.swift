import Foundation

/// What the body page says (#40, canon 3.4): the one line on top, the words beside the figure, the page of the first
/// days and the sentences of the reading pages. It decides no training: the day comes from `DayFacts`, the scores from
/// `BodyScores`. Words before numbers; nothing empty. Foundation only (harness: `BodyPageTests`).
public enum BodyPage {

    // MARK: Names

    /// NAME TEST: "Trained today" replaces "Strain". The one line to change if athletes don't read it as "already done".
    public static let trained = "Trained today"
    public static let muscles = "Muscles"
    public static let hurts = "Something hurts"
    public static let changed = "What changed"
    public static let knows = "What ATHLE knows about you"
    public static let howKnown = "How ATHLE knows this"
    public static let tellExample = "\u{201C}Practice was hard, my legs are heavy\u{201D}"
    public static let tellExampleFirstDays = "\u{201C}I have practice on Tuesdays\u{201D}"

    // MARK: The line above the figure

    public struct TopLine: Sendable, Equatable {
        public enum Kind: Sendable, Equatable { case paused, chest, strongPain, pain, sick, easing, flat, reason, lowButNormal }
        public enum Opens: Sendable, Equatable { case headInjury, help, workout, nowhere }
        public var kind: Kind
        public var text: String
        public var opens: Opens
    }

    /// Safety first, and pain never hides pain; then at most one line about the day. Empty: the body leads the page.
    /// - painCameBack: the "worth getting checked" card stands on the page: it is said whole there, and nothing lighter
    ///   may follow it.
    /// - flat: `HeartSignals.flat` said so (the twin's own line).
    /// - feelsNormal: a full check-in today, not one tap, and not clearly under the athlete's usual.
    public static func topLines(_ f: DayFacts, painCameBack: Bool, flat: Bool, feelsNormal: Bool) -> [TopLine] {
        var lines: [TopLine] = []
        if f.isPaused { lines.append(TopLine(kind: .paused, text: tr("Training is paused until a doctor clears you."), opens: .headInjury)) }
        if f.pain.chest { lines.append(TopLine(kind: .chest, text: tr("Chest pain needs checking. Tell an adult now."), opens: .help)) }
        if f.pain.strong, !f.pain.chest {
            lines.append(TopLine(kind: .strongPain, text: tr("No training today. You reported a lot of pain. Tell a coach, athletic trainer or parent."), opens: .help))
        } else if f.pain.any, !f.pain.head, !f.pain.chest {
            let open = f.workout != nil && !f.workoutDone && !f.isHeld
            let names = f.pain.places.map { AppLanguage.t($0.title) }.joined(separator: ", ")
            lines.append(TopLine(kind: .pain, text: open ? tr("Today's workout leaves out what hurts.")
                                    : tr("Still hurts: \(names). If it doesn't go away, get it checked."), opens: .help))
        }
        if f.isResting, !f.isPaused { lines.append(TopLine(kind: .sick, text: tr("You're resting while you're sick."), opens: .help)) }
        if !f.isPaused, !f.isResting {
            for (area, day) in f.pain.easing.sorted(by: { $0.value < $1.value }) {
                lines.append(TopLine(kind: .easing, text: easing(AppLanguage.t(area.title), day: day), opens: .workout))
            }
        }
        guard lines.isEmpty, !painCameBack else { return lines }
        if flat {
            return [TopLine(kind: .flat, text: tr("You've felt flat for a few days, and your body signs agree. If it keeps going, talk to your athletic trainer or a doctor."),
                            opens: .nowhere)]
        }
        // The same sentence as on Home, word for word, and only when Home's first reason is about the body.
        if let workout = f.workout, !f.workoutDone, let first = homeReason(workout, words: f.words) {
            return first.aboutBody ? [TopLine(kind: .reason, text: first.text, opens: .workout)] : []
        }
        if f.recovery == .low, f.checkedIn, feelsNormal {
            return [TopLine(kind: .lowButNormal, text: tr("Your recovery is low, but you said you feel normal. Today stays as planned."), opens: .nowhere)]
        }
        return []
    }

    static let bodyReasons: Set<PlanReason> = [
        .twinFlatDays, .twinShortSleep, .lowReadiness, .belowNormalReadiness, .soreLegs, .highLowerBodyFatigue, .lowerBodyFatigue,
        .highUpperBodyFatigue, .hardLegCardio,
    ]

    static func homeReason(_ workout: DayFacts.Workout, words: SportLanguage) -> (text: String, aboutBody: Bool)? {
        for (codes, text) in NowCard.reasons(workout, words: words) {
            guard let hit = codes.first(where: workout.reasons.contains) else { continue }
            return (text, bodyReasons.contains(hit))
        }
        return nil
    }

    /// "Knee: day 2 of 10 back. Light work only." — the three steps of `PainReturn`.
    static func easing(_ place: String, day: Int) -> String {
        switch day {
        case ...3: tr("\(place): day \(day) of 10 back. Light work only.")
        case ...7: tr("\(place): day \(day) of 10 back. One set fewer.")
        default: tr("\(place): day \(day) of 10 back. No new bests yet.")
        }
    }

    // MARK: The words beside the figure

    /// Sleep's state in words, never a stray "usual".
    public static func sleepState(last: Double?, band: TwinBand?) -> String? {
        guard let last, let band else { return nil }
        return band.isLit(last) ? "short for you" : last > band.high ? "longer than usual" : "normal for you"
    }

    /// What Sleep says without a night: when it comes, or that tonight's is missing. Never an older night.
    public static func sleepMissing(nights: Int, need: Int = 14) -> String { nights == 0 ? "After your first check-in" : "No night yet today" }

    /// Where a missing recovery word stands, counted by the engine's own rule.
    public struct RecoveryWait: Sendable, Equatable {
        public var checkedIn: Bool
        /// Full check-ins before today inside the engine's window.
        public var earlier: Int
        /// Today's is a full one (not one tap).
        public var todayFull: Bool
        /// Nights a watch measured, when it is still learning the usual.
        public var watchNights: Int?
        public var need: Int

        public init(checkedIn: Bool, earlier: Int, todayFull: Bool, watchNights: Int?, need: Int = BodyScores.checkInsNeeded) {
            self.checkedIn = checkedIn
            self.earlier = earlier
            self.todayFull = todayFull
            self.watchNights = watchNights
            self.need = need
        }

        public var done: Int { min(need, earlier + (todayFull ? 1 : 0)) }

        /// Beside the figure.
        public var short: String {
            if !checkedIn, earlier >= need { return tr("Check in") }
            if let watchNights, watchNights > 0, watchNights < 14 { return tr("Watch: \(watchNights) of 14 nights") }
            return done == 0 ? tr("After a week of full check-ins") : tr("\(done) of \(need) full check-ins")
        }

        /// On the page. The score needs seven earlier mornings, so the seventh says when it comes.
        public var lines: [String] {
            if !checkedIn, earlier >= need { return [tr("Check in to see how rested you are.")] }
            var lines = [tr("Needs \(need) full check-ins, or a watch you've worn for two weeks.")]
            if done >= need { lines.append(tr("\(need) of \(need) full check-ins. You see it tomorrow morning.")) }
            else if done > 0 { lines.append(tr("\(done) of \(need) full check-ins. One tap doesn't count here.")) }
            if let watchNights, watchNights > 0, watchNights < 14 { lines.append(tr("Your watch: \(watchNights) of 14 nights.")) }
            return lines
        }

        /// A full check-in still helps today.
        public var offersCheckIn: Bool { !checkedIn || (!todayFull && done < need) }
    }

    /// "Legs tired", whole for every part and state, so no language has to glue them.
    public static func sentence(_ muscle: BodyScores.Muscle) -> String {
        switch (muscle.region, muscle.score) {
        case (.lower, 1): "Legs ready"
        case (.lower, 2): "Legs almost ready"
        case (.lower, 3): "Legs tired"
        case (.lower, _): "Legs very tired"
        case (.core, 1): "Core ready"
        case (.core, 2): "Core almost ready"
        case (.core, 3): "Core tired"
        case (.core, _): "Core very tired"
        case (.upper, 1): "Upper body ready"
        case (.upper, 2): "Upper body almost ready"
        case (.upper, 3): "Upper body tired"
        case (.upper, _): "Upper body very tired"
        }
    }

    /// Only what isn't ready, most tired first; "All ready" only when every part is known.
    public static func muscleLines(_ muscles: [BodyScores.Muscle]) -> [String] {
        let known = muscles.filter(\.known)
        guard !known.isEmpty else { return [muscles.isEmpty ? "After your first workout" : "Nothing logged lately"] }
        let resting = known.enumerated().filter { $0.element.score > 1 }
            .sorted { $0.element.score == $1.element.score ? $0.offset < $1.offset : $0.element.score > $1.element.score }.map(\.element)
        if resting.isEmpty { return known.count == muscles.count ? ["All ready"] : known.map(sentence) }
        return resting.map(sentence)
    }

    /// Full: "Legs 3 · Core 1 · Upper body 1".
    public static func muscleNumbers(_ muscles: [BodyScores.Muscle]) -> String? {
        let known = muscles.filter(\.known)
        return known.isEmpty ? nil : known.map { "\(AppLanguage.t($0.label)) \($0.score)" }.joined(separator: " · ")
    }

    /// The right side of a muscle's row: a day only when the engine names one.
    public static func muscleNote(_ muscle: BodyScores.Muscle, now: Date = .now, calendar: Calendar = .current) -> String? {
        if !muscle.known { return nil }
        if muscle.told, muscle.readyIn == nil { return tr("You said so") }
        if let days = muscle.readyIn, days > 0 {
            guard days > 1, let day = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: now)) else { return tr("Ready tomorrow") }
            return tr("Ready on \(NowCard.weekday(day))")
        }
        return muscle.weekFull ? tr("Enough this week") : nil
    }

    // MARK: The first days

    public enum NextStep: Sendable, Equatable { case firstWorkout, checkIn, questions }

    /// The page of the first days: until something real can be read. By data, never by days since installing.
    public static func isFirstDays(sleepNights: Int, hasRecovery: Bool, hasHistory: Bool) -> Bool { sleepNights == 0 && !hasRecovery && !hasHistory }

    /// The page's one button while readings are missing.
    public static func nextStep(_ f: DayFacts, finishedWorkouts: Int, readingsMissing: Bool, questionsOpen: Bool) -> NextStep? {
        guard readingsMissing || finishedWorkouts == 0 else { return nil }
        // Known pain, an illness or a pause: no button leads into training, and none makes room for a question.
        if f.isHeld { return nil }
        if finishedWorkouts == 0, f.workout != nil, f.open == nil { return .firstWorkout }
        if !f.checkedIn, !f.isFirstDay { return .checkIn }
        return questionsOpen ? .questions : nil
    }

    // MARK: Recovery's page

    /// The sentence of one reading that is off.
    static func sentence(_ sign: BodyScores.Sign) -> String {
        switch sign {
        case .hrv: tr("Your HRV is lower than usual.")
        case .resting: tr("Your resting heart rate is higher than usual.")
        case .sleep: tr("You slept less than usual.")
        case .checkIn: tr("You feel lower than usual.")
        case .breathing: tr("You breathed faster than usual last night.")
        case .temperature: tr("Your wrist was warmer than usual last night.")
        }
    }

    /// Above the chart: the athlete's own answer first when they feel lower, else the strongest reading that is off, and
    /// whether others are. Nothing off is "about as usual", whatever the word says (canon conflict 3).
    public static func recoverySentence(_ recovery: BodyScores.Recovery) -> String {
        let off = recovery.parts.filter(\.isOff).sorted { abs($0.pull) > abs($1.pull) }
        guard let lead = off.first(where: { $0.sign == .checkIn }) ?? off.first, let sign = lead.sign else { return tr("Everything is about as usual.") }
        return off.count > 1 ? NowCard.joined(sentence(sign), tr("Other readings are off too.")) : sentence(sign)
    }

    // MARK: Sleep and HRV, never older than they say

    /// The nights of the last seven days (today's morning and the six before), oldest first.
    public static func lastWeek(_ nights: [TwinPoint], now: Date, calendar: Calendar = .current) -> [TwinPoint] {
        let today = calendar.startOfDay(for: now)
        guard let first = calendar.date(byAdding: .day, value: -6, to: today) else { return [] }
        return nights.filter { $0.date >= first && $0.date <= now }
    }

    /// Whether the newest value is from today or yesterday.
    public static func isFresh(_ points: [TwinPoint], now: Date, calendar: Calendar = .current) -> Bool {
        guard let last = points.map(\.date).max(), let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)) else { return false }
        return last >= yesterday
    }

    // MARK: Trained today

    /// "This week 4 h 10 min. A usual week for you is about 3 h." — only once a usual week is known (three earlier ones).
    /// Never a percent of a four-week average (rule A28).
    public static func weekLine(_ weeks: [TwinPoint]) -> String? {
        guard let this = weeks.last?.value, let usual = TwinBand.of(weeks.dropLast().map(\.value).filter { $0 > 0 }, need: 3)?.usual else { return nil }
        return tr("This week \(TwinReadings.minutes(this)). A usual week for you is about \(TwinReadings.minutes(usual)).")
    }

    /// Effort 0 to 10 in the words athletes tap: 2, 3, 5, 7, 9 (canon conflict 13).
    public static func effortWord(_ rpe: Int) -> String {
        switch rpe {
        case ..<3: "very easy"
        case ..<5: "easy"
        case ..<7: AppLanguage.t("medium")
        case ..<9: "hard"
        default: "as hard as you can"
        }
    }
}

/// "What changed": one page with four parts instead of three lists and three more pages.
public enum WhatChanged {
    public enum Part: String, CaseIterable, Sendable, Hashable {
        case strength, training, body, mind

        public var title: String {
            switch self {
            case .strength: "Strength"
            case .training: "Training"
            case .body: "Sleep & heart"
            case .mind: "Mind"
            }
        }
    }

    public static func part(of change: TwinChange) -> Part {
        switch change.area {
        case .performing: .strength
        case .mind: .mind
        case .changing: change.id.hasPrefix("training") ? .training : .body
        }
    }

    public static func changes(_ all: [TwinChange], _ part: Part) -> [TwinChange] { all.filter { self.part(of: $0) == part } }

    /// The lift that moved most, for the Strength tile: the same change, the same number as its row (N086).
    public static func lift(_ all: [TwinChange]) -> TwinChange? {
        let lifts = all.filter { $0.id.hasPrefix("perf.lift.") }
        return lifts.filter { $0.better == true }.max { $0.size < $1.size } ?? lifts.max { $0.size < $1.size }
    }

    /// The one change the row on the body page names: the biggest that got better, else the biggest; never the lift the
    /// Strength tile beside it already shows.
    public static func headline(_ all: [TwinChange], shownLift: String?) -> TwinChange? {
        let rest = all.filter { $0.id != shownLift }
        return rest.filter { $0.better == true }.max { $0.size < $1.size } ?? rest.max { $0.size < $1.size }
    }

    /// Kilometres run a week, oldest first, this week last: only runs with a distance.
    public static func weeklyRunning(_ cardio: [KnowledgeInput.Cardio], now: Date, weeks: Int = 12, calendar: Calendar = .current) -> [TwinPoint] {
        guard let this = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        let runs = cardio.filter { $0.activity == "Run" && ($0.km ?? 0) > 0 && $0.date <= now }
        let all = (0..<weeks).reversed().compactMap { back -> TwinPoint? in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: this), let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            return TwinPoint(date: start, value: runs.filter { $0.date >= start && $0.date < end }.reduce(0) { $0 + ($1.km ?? 0) })
        }
        // The weeks before the first run aren't zeros.
        return Array(all.drop { $0.value == 0 })
    }

    public static func weeks(_ change: TwinChange, calendar: Calendar = .current) -> Int {
        guard let first = change.points.first?.date, let last = change.points.last?.date else { return 0 }
        return max(1, Int((last.timeIntervalSince(first) / (7 * 86_400)).rounded()))
    }
}
