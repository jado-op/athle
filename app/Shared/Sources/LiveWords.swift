import Foundation

/// Every sentence the live workout says about a set (#40, canon 3.3): what to do, when to stop, and why the number is what
/// it is. The engine decides; this file only puts its own fields into plain words, one whole sentence per case, so each can
/// be translated. An engine text without a plain version here is shown as it is (`tools/live-words.test.mjs` finds it).
public enum LiveWords {
    // MARK: What to do (the first three workouts)

    /// "Do it 8 times, then tap Done." / "Do it 8 times, then rest. 3 sets in all."
    public static func doIt(kind: String, sets: Int, reps: Int, distance: String, contacts: Int, perSide: Bool,
                            clock: LiveSet.Clock) -> String {
        switch kind {
        case "time":
            switch clock {
            case .hold: return tr("Hold until the clock shows 0.")
            case .stretch: return tr("Stay in the stretch until 0.")
            case .interval: return tr("Go until the clock shows 0.")
            }
        case "distance": return tr("Go \(distance), then tap Done.")
        case "contacts": return contacts == 1 ? tr("Do 1 jump, then tap Done.") : tr("Do \(contacts) jumps, then tap Done.")
        default:
            if perSide { return tr("First one side, then the other. Then tap Done.") }
            if sets == 2 { return tr("Do it \(reps) times, rest, do it again.") }
            if sets > 2 { return tr("Do it \(reps) times, then rest. \(sets) sets in all.") }
            return reps == 1 ? tr("Do it once, then tap Done.") : tr("Do it \(reps) times, then tap Done.")
        }
    }

    // MARK: When to stop

    static let threeOrFour = "Stop when you could still do 3 or 4 more."
    static let twoOrThree = "Stop when you could still do 2 or 3 more."
    static let two = "Stop when you could still do 2 more."
    static let oneOrTwo = "Stop when you could still do 1 or 2 more."

    /// The engine's own effort texts → the plain line. The keys are `SessionBuilder`'s sentences, word for word.
    static let plain: [String: String] = [
        "Easier today: stop each set with 3–4 reps left.": threeOrFour,
        "First sessions back: stop each set with 3–4 reps left.": threeOrFour,
        "Light enough for perfect form — stop with 3–4 reps left.": threeOrFour,
        // The engine's later wording (`StrengthEffort`): already plain, but the same case, so the number stays a limit.
        "Go light and move well. Stop when you could still do 3 or 4 more.": threeOrFour,
        "Move well. Stop when you could still do 3 or 4 more.": threeOrFour,
        "Stop each set with 2–3 good reps left.": twoOrThree,
        "Stop each set with 2 good reps left.": two,
        "Hard: stop with 1–2 reps left.": oneOrTwo,
        "Moderate weight, as fast as you can — stop the set if the bar slows.": "Lift fast. Stop when it gets slow.",
        "Quick, stiff contacts — off the ground fast.": "Off the ground fast.",
        "All-out with full rest — stop when you start to slow down.": "Run fast. Stop when you get slower.",
        "Stick every landing for two seconds: quiet feet, knees over toes.": "Land softly. Stand still for 2 seconds.",
        "Stick every landing for two seconds.": "Land softly. Stand still for 2 seconds.",
        "Every rep at full intent — quality, not fatigue.": "Do each one fast. Stop when it gets slow.",
        "Lower as slowly as you can; it's fine to fall the last bit.": "Go down slowly. Falling the last bit is fine.",
        "Slow and controlled — small doses, every week.": "Slow and controlled.",
        "Hold the position; stop when it starts to shake or sag.": "Stop when you start to shake or sag.",
    ]
    /// "Game in two days: …" carries the sport's own word for a game.
    static let twoDays = "%@ in two days: stop each set with 3 reps left."

    /// `limit`: at the starting level the planned number is a limit, so number and effort can't contradict each other.
    public static func effort(_ engine: String?, limit reps: Int? = nil) -> String? {
        guard let engine else { return nil }
        if let line = plain[engine] {
            if line == threeOrFour, let reps { return tr("\(reps) at most. Stop when you could still do 3 or 4 more.") }
            return AppLanguage.t(line)
        }
        if let event = value(in: engine, of: twoDays) { return tr("\(event) in two days. Stop when you could still do 3 more.") }
        return AppLanguage.t(engine)
    }

    /// The one value a filled sentence carries, in the language it was built in or in English.
    static func value(in text: String, of template: String) -> String? {
        for form in [AppLanguage.t(template), template] {
            let parts = form.components(separatedBy: form.contains("%1$@") ? "%1$@" : "%@")
            guard parts.count == 2, text.count > parts[0].count + parts[1].count, text.hasPrefix(parts[0]), text.hasSuffix(parts[1]) else { continue }
            return String(text.dropFirst(parts[0].count).dropLast(parts[1].count))
        }
        return nil
    }

    /// Easing back in after pain: there from set 1, for everyone, and never makes room for another line.
    public static func easingEffort(_ area: PainArea, _ stage: PainReturn.Stage) -> String {
        let place = AppLanguage.t(area.title)
        switch stage {
        case .light: return tr("Easing back in: \(place). Stop when you could still do 4 or more.")
        case .moderate: return tr("Easing back in: \(place). Stop when you could still do 3 or 4 more.")
        case .steady: return tr("Easing back in: \(place). Weights you know, nothing heavier yet.")
        }
    }

    /// Main lift with lighter warm-up sets, before set 1.
    public static func lighterSets(_ count: Int) -> String {
        count == 1 ? tr("Do 1 lighter set first. Don't count it.") : tr("Do \(count) lighter sets first. Don't count them.")
    }

    // MARK: Why the number is what it is (before set 1)

    /// What the engine decided about the next target, for `reason`.
    public struct Target: Sendable, Equatable {
        /// `ProgressionTarget.note`, the engine's own sentence.
        public var note: String?
        public var pain: PainProgression
        /// Last time's weight in the athlete's unit ("40 kg"); nil: no weight.
        public var lastWeight: String?
        /// "2.5 kg", when the target steps up in weight.
        public var step: String?
        /// "60 kg × 8", "0:30", "12".
        public var lastTime: String?

        public init(note: String?, pain: PainProgression = .none, lastWeight: String? = nil, step: String? = nil, lastTime: String? = nil) {
            self.note = note
            self.pain = pain
            self.lastWeight = lastWeight
            self.step = step
            self.lastTime = lastTime
        }
    }

    /// `ProgressionEngine`'s notes that have a plain line of their own.
    static let shortSleepNote = "Short sleep lately: same as last time, clean reps. The step up waits."
    static let deloadNotes = ["Deload week: a bit lighter on purpose.", "Deload week: a few reps fewer.", "Deload week: a bit shorter."]
    static let afterDeloadNote = "Back from the lighter week: your last normal weight."
    static let easierNotes = ["Back after a break: last time's weight at most — go lighter if it feels heavy.",
                              "Lighter day: last time's weight at most — go lighter if it feels heavy."]
    static let steadyUpNote = "Two steady sessions in a row: one step heavier."
    static let pastTargetNote = "Two reps past the target last time: one step heavier."
    static let oneMoreRepNote = "Two steady sessions: one more rep."
    static let longerNote = "Two steady sessions: five seconds longer."

    /// One line, the first that applies. `unrated`: a learner's last workout was left without an effort answer.
    public static func reason(_ target: Target, unrated: Bool = false) -> String? {
        let weight = target.lastWeight
        if target.pain.open { return weight == nil ? tr("You reported pain, so nothing goes up today. Stop if it hurts.")
                                                   : tr("You reported pain, so no more weight today. Stop if it hurts.") }
        if let area = target.pain.easing {
            let place = AppLanguage.t(area.title)
            guard let weight else { return tr("Easing back in: \(place). Stop if it hurts.") }
            return target.pain.stage == .light ? tr("Easing back in: \(place). \(weight) at most. Not sure? Take less.")
                                               : tr("Easing back in: \(place). \(weight) at most.")
        }
        if target.pain.earnedBefore {
            return weight == nil ? tr("Same as before the pain. Stop earlier if it feels hard.")
                                 : tr("Same weight as before the pain. Take less if it feels heavy.")
        }
        if let note = target.note {
            if note == steadyUpNote, let step = target.step { return tr("\(step) more. Your last two workouts were steady.") }
            if note == pastTargetNote, let step = target.step { return tr("\(step) more. Last time you did more than planned.") }
            if note == oneMoreRepNote { return tr("One more than last time. Your last two workouts were steady.") }
            if note == longerNote { return tr("5 seconds more. Your last two workouts were steady.") }
            if note == shortSleepNote { return weight == nil ? tr("Same as last time. You slept little lately.") : tr("Same weight. You slept little lately.") }
            if deloadNotes.contains(note) { return tr("A bit less this week, on purpose.") }
            if note == afterDeloadNote { return tr("Back to your normal weight.") }
            if easierNotes.contains(note), let weight { return tr("\(weight) at most. Take less if it feels heavy.") }
        }
        if unrated, weight != nil { return tr("Same weight. Tell ATHLE how hard it was, then it can go up.") }
        return target.lastTime.map { tr("Last time \($0)") }
    }

    /// Nothing may be put on top of the ceiling without asking: "Your knee is still easing back in. Last time: 40 kg."
    public static func stillEasing(_ area: PainArea, lastWeight: String) -> String {
        let place = AppLanguage.t(area.title)
        return tr("Still easing back in: \(place). Last time: \(lastWeight).")
    }

    // MARK: The lines under the number

    /// Everything the card may say about the set at hand; `lines` picks at most two.
    public struct SetFacts: Sendable, Equatable {
        public var done: Int
        public var sets: Int
        /// The sentence for somebody new to workouts; nil for everyone else.
        public var doIt: String?
        /// `reason`: why the number is what it is.
        public var reason: String?
        public var effort: String?
        /// `easingEffort`: an area easing back in after pain. Never makes room for another line.
        public var easing: String?
        /// The reason above is about pain or an area easing back in: it stays, whatever else there is to say.
        public var reasonIsPain = false
        /// Lighter sets before the first one, only with a weight that is known.
        public var lighterSets = 0
        public var next: String?

        public init(done: Int, sets: Int, doIt: String? = nil, reason: String? = nil, effort: String? = nil, easing: String? = nil,
                    reasonIsPain: Bool = false, lighterSets: Int = 0, next: String? = nil) {
            self.done = done
            self.sets = sets
            self.doIt = doIt
            self.reason = reason
            self.effort = effort
            self.easing = easing
            self.reasonIsPain = reasonIsPain
            self.lighterSets = lighterSets
            self.next = next
        }
    }

    public static func lines(_ f: SetFacts) -> [String] {
        var out: [String] = []
        if f.done == 0 {
            if f.reasonIsPain, let reason = f.reason { out.append(reason) } else if let easing = f.easing { out.append(easing) }
            if let doIt = f.doIt { out.append(doIt) }
            if out.isEmpty, let reason = f.reason { out.append(reason) }
            if f.lighterSets > 0 { out.append(lighterSets(f.lighterSets)) } else if out.isEmpty, let effort = f.effort { out.append(effort) }
        } else if let line = f.easing ?? f.effort {
            out.append(line)
        }
        // What comes after the last set; a rest is never announced where none comes (N036, N038).
        if f.done + 1 >= f.sets, f.doIt == nil || f.sets > 1 {
            if f.sets > 1 { out.append(f.next.map { tr("Last set. Then: \($0).") } ?? AppLanguage.t("Last set.")) }
            else if let next = f.next { out.append(tr("Then: \(next)")) }
        }
        return Array(out.prefix(2))
    }

    // MARK: Swap or skip

    /// The equipment word for "You need: pulldown machine".
    public static func need(_ names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        return tr("You need: \(names.map { AppLanguage.t($0) }.joined(separator: ", "))")
    }

    /// The things an exercise needs, in words; what everybody has, and a sport's own field or net, isn't listed.
    static let equipment: [String: String] = [
        "band": "band", "mini-band": "mini band", "dumbbell": "dumbbells", "barbell": "barbell", "bench": "bench", "pull-up-bar": "pull-up bar",
        "weight-plate": "weight plate", "med-ball": "medicine ball", "box": "box", "rack": "squat rack", "foam-roller": "foam roller", "step": "step",
        "kettlebell": "kettlebell", "low-bar": "bar at hip height", "slider": "sliders", "hurdle": "hurdles", "sled": "sled", "trap-bar": "trap bar",
        "bumper-plates": "bumper plates", "cable-machine": "cable machine", "landmine": "landmine bar", "leg-curl-machine": "leg curl machine",
        "bike": "bike", "jump-rope": "jump rope", "lat-pulldown": "pulldown machine", "reverse-hyper": "reverse hyper machine",
        "battle-rope": "battle rope", "rowing-machine": "rowing machine", "cones": "cones", "ball": "ball", "stick": "stick", "partner": "a partner",
        "wall": "a wall",
    ]

    /// What the next exercise needs that this one didn't: "You need: pulldown machine" / "You have everything."
    public static func need(next: [String], now: [String]) -> String {
        let names = next.filter { !now.contains($0) }.compactMap { equipment[$0] }
        return need(names) ?? tr("You have everything.")
    }

    // MARK: The parts

    public static func place(_ place: (part: LiveQueue.Part, number: Int, count: Int)) -> String {
        tr("\(AppLanguage.t(place.part.title)) · \(place.number) of \(place.count)")
    }
}

/// The end of a workout, in whole sentences (#40, canon end 1 and 2).
public enum LiveEnd {
    public enum Title: Sendable, Equatable { case first, done, saved }

    /// "Saved." when it stopped early or because something hurts: no praise there.
    public static func title(finishedBefore: Int, everythingDone: Bool, pain: Bool) -> Title {
        if pain || !everythingDone { return .saved }
        return finishedBefore == 0 ? .first : .done
    }

    public static func text(_ title: Title) -> String {
        switch title {
        case .first: "First workout done."
        case .done: "Workout done."
        case .saved: "Saved."
        }
    }

    /// "15 min · 5 exercises"
    public static func summary(minutes: Int, exercises: Int) -> String {
        exercises == 1 ? tr("\(minutes) min · 1 exercise") : tr("\(minutes) min · \(exercises) exercises")
    }

    /// "3 of 5 exercises done." / "Warm-up done."
    public static func soFar(_ done: (done: Int, count: Int, warmUpOnly: Bool)) -> String {
        done.warmUpOnly ? tr("Warm-up done.") : tr("\(done.done) of \(done.count) exercises done.")
    }

    /// "Next: Thursday, Legs, 25 min"
    public static func next(day: String, title: String?, minutes: Int?) -> String {
        switch (title.map { AppLanguage.t($0) }, minutes) {
        case (let title?, let minutes?): tr("Next: \(day), \(title), \(minutes) min")
        case (let title?, nil): tr("Next: \(day), \(title)")
        case (nil, let minutes?): tr("Next: \(day), \(minutes) min")
        case (nil, nil): tr("Next: \(day)")
        }
    }

    /// A lift in the result: a weight for the first time, or more than last time. Nil: nothing to say about it.
    public static func change(weight: String?, before: String?, wentUp: Bool) -> String? {
        guard let weight else { return nil }
        guard let before else { return tr("\(weight), saved for next time") }
        return wentUp ? tr("\(before) to \(weight)") : nil
    }
}

/// The effort question in five words (#40, canon conflict 13). The values fit the engine's lines: up to 3 light, from 7
/// hard, 9 and 10 alike. Nothing is chosen before the athlete taps; "Pick a number instead" keeps 1 to 10.
public enum EffortWord: Int, CaseIterable, Identifiable, Sendable {
    case veryEasy = 2, easy = 3, medium = 5, hard = 7, max = 9

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .veryEasy: "Very easy"
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        case .max: "As hard as I can"
        }
    }

    /// The small line. After a run, a practice or a game it speaks about breath.
    public func detail(breath: Bool = false) -> String {
        switch self {
        case .veryEasy: breath ? "I could chat all the time" : "I could have done it all again"
        case .easy: breath ? "Breathing a bit faster" : "It was light"
        case .medium: breath ? "Only short sentences" : "Work, but in control"
        case .hard: breath ? "Only a few words" : "The last ones were hard"
        case .max: "Nearly nothing left"
        }
    }

    /// The word for any number from 0 to 10.
    public static func of(_ rating: Int) -> EffortWord {
        switch rating {
        case ...2: .veryEasy
        case 3: .easy
        case 4...6: .medium
        case 7...8: .hard
        default: .max
        }
    }
}
