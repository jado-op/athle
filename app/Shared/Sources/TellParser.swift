import Foundation

/// "Tell ATHLE": the athlete writes in their own words — "tournament on
/// Saturday, my knee hurts a bit, exams next week, I want to get faster" —
/// and this reads it and proposes changes to the app (a competition, a pain
/// report, an exam week, a day status, development goals). Rule-based, on
/// the phone, English and German. Nothing changes until the athlete confirms.
public enum TellParser {
    /// What the text asks the app to change. Ids are plain strings so this
    /// file stays Foundation-only (the app maps them to PainArea, Struggle…).
    public enum Proposal: Hashable, Sendable {
        /// A competition on a day (and time, when given).
        case competition(date: Date, kind: CompetitionWord, note: String?, hasTime: Bool)
        /// Pain in these areas (PainArea raw values) at a level ("little", "some", "lot").
        case pain(areas: [String], level: String)
        /// A knock to the head: training pauses until a doctor clears it.
        case headKnock
        /// The week of this date is an exam week.
        case examWeek(Date)
        /// A day status ("sick", "travel", "holiday") from a day, for some days.
        case dayStatus(String, from: Date, days: Int)
        /// No gym (holiday flat, hotel, gym closed): bodyweight-only workouts on these days.
        case noGym(from: Date, days: Int)
        /// Team practice cancelled (`happening` false) or added (true) on these days.
        case practice(from: Date, days: Int, happening: Bool)
        /// Development goals (Struggle raw values), most important first.
        case goals([String])
        /// The season calendar: "pre" (pre-season training starts), "in" (the
        /// season itself starts) or "end" (the season ends) on this day.
        case season(String, from: Date)
        /// Body regions (ContextRegion raw values) feel tired on a day: 1 a little, 2 tired, 3 very.
        case fatigue(day: Date, regions: [String], level: Int)
        /// What practice (or a game) gave on a day (ContextQuality raw values): 1 light, 2 normal, 3 a lot.
        case training(day: Date, qualities: [String], level: Int)
        /// The athlete's own workout on a day: movement patterns and qualities, the words they used,
        /// how hard (1 easy, 2 solid, 3 hard) and how long when they said it.
        case workout(day: Date, patterns: [String], qualities: [String], names: [String], level: Int, minutes: Int?)
        /// Only this equipment (`equipmentLevelByTag` keys) on these days.
        case equipment(from: Date, days: Int, tags: [String])
        /// Minutes available on a day.
        case time(day: Date, minutes: Int)
        /// How a competition went: outcome ("win", "draw", "loss", "placed"), the score and
        /// placing when said, and how the athlete played (1–5) when they said it.
        case result(day: Date, outcome: String, score: String?, placement: Int?, rating: Int?)
        /// Days the athlete can't train at all (busy, a family day, "rest day tomorrow"): `BusyDays`.
        case busy(from: Date, days: Int)
        /// Push-ups done on a day, for the push-up counter.
        case pushUps(day: Date, count: Int)
        /// A competition on that day is off (cancelled, called off, postponed).
        case competitionOff(date: Date)
        /// Not sick anymore: back to training, eased in (`IllnessReturn`).
        case wellAgain
    }

    public enum CompetitionWord: String, Sendable { case game, tournament, meet }

    public struct Result: Sendable, Equatable {
        public var proposals: [Proposal]
        /// Something worrying was mentioned (head, sharp pain): show the safety line.
        public var safety: String?
        /// Sentences it couldn't turn into anything — shown honestly, never dropped silently.
        public var unread: [String] = []
        /// Questions to learn from ("Why are rest days important?"): never a change (Phase 3.0, §16).
        /// Only pain and a knock to the head are still read out of a question — pain comes first.
        public var questions: [String] = []
        /// The sentences that were statements or requests: what may change the plan.
        public var statements: [String] = []
        /// A competition that changes its day or time. The one it means is looked up in the athlete's own list
        /// (`TellParser.moved`); on its own it changes nothing.
        public var moves: [Move] = []
        /// Sentences left out on purpose, because their meaning could be the reverse. Also in `unread`.
        public var unsure: [String] = []
        /// "Forget the last change", "undo that", with nothing else said before it in the same message.
        public var undo = false
        /// "I meant tomorrow, not today", about what was kept before this message.
        public var redirect: Redirect?
        /// What was understood but needs one more answer before it can change anything.
        public var needs: [Need] = []
        /// Two answers about the same thing on the same day, and no word that says which one counts: neither is used. Also in `unread`.
        public var conflicts: [String] = []
        /// "The game got cancelled" without a day: the next one in the athlete's own list (`TellParser.calledOff`), which the row
        /// names before anything is kept.
        public var off: [CalledOff] = []
    }

    public struct CalledOff: Sendable, Equatable {
        public var kind: CompetitionWord
        public var sentence: String
    }

    public struct Move: Sendable, Equatable {
        /// The day it was on, when said ("the game on Saturday is moved to Sunday").
        public var from: Date?
        public var to: Date
        public var hasTime: Bool
        public var kind: CompetitionWord
        public var sentence: String
    }

    /// The day something was really about.
    public struct Redirect: Sendable, Equatable {
        /// The day it was put on, when said ("not today").
        public var from: Date?
        public var to: Date
    }

    /// Understood, but not enough to change the plan. The answer is asked for, never assumed.
    public struct Need: Sendable, Equatable {
        public enum Kind: String, Sendable, Equatable {
            /// "Tomorrow's game was moved": to which day?
            case newGameDay
            /// "I already trained today": what was it?
            case whatWasTrained
            /// "Practice finished early": how much time is there now?
            case minutesNow
        }
        public var kind: Kind
        /// The athlete's own words.
        public var sentence: String
        /// The day it is about, when said.
        public var day: Date?
        public var competition: CompetitionWord = .game
    }

    /// `locale` decides how "11/12" reads: 12 November where the month comes
    /// first (US), 11 December elsewhere.
    public static func parse(_ text: String, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current,
                             questionsChangeNothing: Bool = true) -> Result {
        // Typos, chat spelling, missing umlauts and number words are fixed first (`TellSpelling`).
        let lower = expandGermanDayRanges(TellSpelling.correct(text.lowercased()
            .replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'")))
            .replacingRunOns
        var proposals: [Proposal] = []
        var safety: String?
        // Sentences end at . ! ? ; followed by a space or the end — "24.11." stays one date.
        // A question mark is kept as a marker: a question is read differently (§16).
        let marked = lower.replacingOccurrences(of: #"\?+[.!?;]*(\s+|$)"#, with: " \(questionMark)\n", options: .regularExpression)
            .replacingOccurrences(of: #"[.!?;]+(\s+|$)"#, with: "\n", options: .regularExpression)
        // "Guten Morgen", "good morning": a greeting, never "tomorrow".
        let split = marked.split(separator: "\n").map { String($0) }
        var goals: [String] = []
        var unread: [String] = []
        var questions: [String] = []
        var sentences: [String] = []
        // Which clauses were one sentence: only those share a day ("practice tomorrow is off and I have 25 minutes").
        var sameSentence: [Int] = []
        for raw in split {
            let asked = raw.contains(questionMark)
            let sentence = withoutGreetings(raw.replacingOccurrences(of: questionMark, with: "")
                .trimmingCharacters(in: .whitespaces))
            guard !sentence.isEmpty else { continue }
            guard questionsChangeNothing, isQuestion(tokens(sentence), asked: asked) else {
                let clauses = TellGuard.clauses(sentence)
                sentences += clauses
                sameSentence += Array(repeating: (sameSentence.last ?? 0) + 1, count: clauses.count)
                continue
            }
            // A question changes nothing — but pain or a head knock in it still takes the safety path.
            questions.append(sentence)
            let words = tokens(sentence)
            if TellGuard.mentionsEmergency(sentence), !Set(words).isDisjoint(with: ["i", "i'm", "my", "me", "ich", "mir", "mein", "meine"]) { safety = TellSafety.emergency }
            if TellGuard.mentionsHeadInjury(words, sentence) { safety = safety ?? headLine }
            if mentionsPain(sentence, words), !TellGuard.asksForMeaning(sentence) {
                let inner = parse(sentence + ".", now: now, calendar: calendar, locale: locale, questionsChangeNothing: false)
                proposals += inner.proposals.filter { if case .pain = $0 { true } else { $0 == .headKnock } }
                safety = safety ?? inner.safety
            }
        }
        var lastSeason: String?
        // A workout told over several sentences ("Had a workout today. Chest,
        // upper back and core. A bit of arms. Solid, 1 hour."): one report.
        var session: WorkoutDraft?
        var moves: [Move] = []
        var unsure: [String] = []
        var undo = false
        var redirect: Redirect?
        var needs: [Need] = []
        var off: [CalledOff] = []
        // Which sentence each day change came from, and the ones said to correct an earlier one.
        var origin: [(proposal: Proposal, sentence: String, corrects: Bool)] = []
        var gymOpen: [(day: Date, sentence: String, corrects: Bool)] = []
        // The days the clause before was about, inside one sentence.
        var lastDays: (sentence: Int, days: [Date])?
        // The sentence that said practice is on: a bare length beside it is practice's own.
        var practiceOnIn: Int?
        /// The sentence whose last clause was about a practice that takes place.
        var practiceSaidIn: Int?
        var reported = false

        for (index, sentence) in sentences.enumerated() {
            let words = tokens(sentence)
            // Before anything else, on every phone and in every reading: the head and the emergency signs.
            let aboutOther = TellGuard.isAboutSomeoneElse(words, sentence)
            if TellGuard.mentionsEmergency(sentence) { safety = TellSafety.emergency }
            if TellGuard.mentionsHeadInjury(words, sentence) {
                safety = safety ?? headLine
                if !aboutOther {
                    if TellGuard.deniesHeadInjury(sentence) { unread.append(sentence) } else if !proposals.contains(.headKnock) { proposals.append(.headKnock) }
                    continue
                }
            }
            // Somebody else's news, something taken back, or a maybe: shown as not used, never a change.
            let namesPlan = competitionWord(words, sentence) != nil || containsAny(words, sentence, ["practice", "training", "entrenamiento"])
            if aboutOther || TellGuard.isDenied(sentence) || (namesPlan && TellGuard.isUnsure(words, sentence)) {
                unread.append(sentence)
                unsure.append(sentence)
                continue
            }
            let date = findDate(sentence, words: words, now: now, calendar: calendar, monthFirst: monthFirst(locale))
            // "Friday until Monday", "this weekend", "next week": a span of days.
            let today = calendar.startOfDay(for: now)
            var range = findRange(sentence, words: words, now: now, calendar: calendar, monthFirst: monthFirst(locale))
            if range == nil, date == nil, TellGuard.isUntilThen(sentence) {
                // "Double header Saturday and no gym until then": from today to the day before the one just named.
                let event = proposals.reversed().lazy.compactMap { if case .competition(let day, _, _, _) = $0 { day } else { nil } }.first
                let named = moves.last?.to ?? event ?? lastDays?.days.first
                guard let named, let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: named)).day, (1...14).contains(days) else {
                    unread.append(sentence)
                    unsure.append(sentence)
                    continue
                }
                range = (today, days)
            }
            let before = proposals.count
            let goalsBefore = goals.count
            var understood = false

            // "Forget the last change": what this message said so far, else the last thing kept. Pain and a knock to the head
            // are never taken back by it: they have their own way out.
            if TellGuard.isUndo(sentence) {
                let mine = proposals.filter(isPlanChange)
                if mine.isEmpty && moves.isEmpty { undo = true } else {
                    proposals.removeAll(where: isPlanChange)
                    moves = []
                    origin = []
                }
                continue
            }
            // "I meant tomorrow, not today".
            if let meant = TellGuard.meantDay(sentence),
               let to = findDate(meant.to, words: tokens(meant.to), now: now, calendar: calendar, monthFirst: monthFirst(locale))?.day, to >= today {
                let from = meant.notDay.flatMap { findDate($0, words: tokens($0), now: now, calendar: calendar, monthFirst: monthFirst(locale))?.day }
                let shifted = proposals.map { onDay($0, to: to, from: from, calendar: calendar) }
                if shifted != proposals {
                    proposals = shifted
                    origin = origin.map { (onDay($0.proposal, to: to, from: from, calendar: calendar), $0.sentence, $0.corrects) }
                } else if proposals.isEmpty, moves.isEmpty {
                    redirect = Redirect(from: from, to: to)
                } else {
                    unread.append(sentence)
                }
                continue
            }
            // The day this clause is about: its own, else the one the clause before named in the same sentence.
            let carriedDays = lastDays.flatMap { $0.sentence == sameSentence[index] && date == nil && range == nil ? $0.days : nil } ?? []
            let carried = carriedDays.first
            let dayHere = date?.day ?? carried
            // "No gym today and tomorrow": every day named, not only the first.
            let named = range == nil ? moreDays(sentence, now: now, calendar: calendar, monthFirst: monthFirst(locale)) : []
            let more = named.isEmpty && carriedDays.count > 1 ? carriedDays : named
            let corrects = TellGuard.isCorrection(sentence)
            defer { if isReport(words, sentence) { reported = true } }

            // "The game got moved to Sunday", "practice moved to 7pm": the target is what comes after "to".
            let nowOn = TellGuard.isMove(sentence) ? nil : TellGuard.nowOn(sentence)
            let target = TellGuard.moveTarget(sentence) ?? nowOn
            if TellGuard.isMove(sentence) || nowOn != nil, namesPlan, target != nil || !isReport(words, sentence) || competitionWord(words, sentence) != nil {
                let targetDay = target.flatMap { findDate($0, words: tokens($0), now: now, calendar: calendar, monthFirst: monthFirst(locale))?.day }
                let source = target.map { sentence.replacingOccurrences(of: $0, with: "") } ?? sentence
                let sourceDay = findDate(source, words: tokens(source), now: now, calendar: calendar, monthFirst: monthFirst(locale))?.day
                let time = target.flatMap { findTime("at " + $0) ?? findTime($0) }
                if let kind = competitionWord(words, sentence), let day = targetDay ?? (time == nil ? nil : sourceDay), day >= calendar.startOfDay(for: now) {
                    let timed = time.flatMap { calendar.date(bySettingHour: $0.0, minute: $0.1, second: 0, of: day) }
                    moves.append(Move(from: targetDay == nil ? day : sourceDay, to: timed ?? day, hasTime: timed != nil, kind: kind, sentence: sentence))
                } else if competitionWord(words, sentence) == nil, let day = targetDay, let sourceDay, sourceDay != day {
                    proposals.append(.practice(from: sourceDay, days: 1, happening: false))
                    proposals.append(.practice(from: day, days: 1, happening: true))
                } else if competitionWord(words, sentence) == nil, nowOn != nil, let day = targetDay {
                    // "Practice is now on Thursday" without the old day only says that Thursday is on.
                    proposals.append(.practice(from: day, days: 1, happening: true))
                } else if competitionWord(words, sentence) != nil {
                    // A game that moves without a new day: only the athlete knows it.
                    needs.append(Need(kind: .newGameDay, sentence: sentence, day: sourceDay, competition: competitionWord(words, sentence) ?? .game))
                } else {
                    // A new time for practice, or a day that wasn't said: the app can't store the one or know the other.
                    unread.append(sentence)
                    unsure.append(sentence)
                }
                continue
            }

            // The season calendar: "dryland starts the first week of December",
            // "season starts after the holidays", "Saison endet im März".
            if let part = seasonPart(words, sentence) {
                if let day = date?.day {
                    proposals.append(.season(part, from: day))
                    lastSeason = part
                }
                understood = true
            } else if let day = date?.day, lastSeason == "pre", words.count <= 6,
                      !proposals.contains(where: { if case .season("in", _) = $0 { true } else { false } }) {
                // "Dryland in December. After the holidays." — a bare day right
                // after pre-season reads as the season itself starting.
                proposals.append(.season("in", from: day))
                lastSeason = "in"
                understood = true
            }

            // A report about training that happened ("practice was brutal", "I did squats yesterday").
            let report = isReport(words, sentence)
            let past = pastDay(words, sentence, found: date?.day, now: now, calendar: calendar)
            // A competition on a day — not "the game was brutal" (that's a report).
            // "We won 3-1", "lost in the final", "came 2nd": how a competition went.
            // "I won't make the game" is no win ("won" + "t").
            let outcome = sentence.contains("won't") || words.contains("wont") ? nil : gameOutcome(words, sentence)
            // "The game on Saturday got cancelled", "Spiel fällt aus": a competition taken off, never added.
            let missed = !TellGuard.cancelIsDenied(sentence) && competitionWord(words, sentence) != nil && !report
                && TellGuard.competitionIsMissed(sentence)
            if TellGuard.cancelIsDenied(sentence), competitionWord(words, sentence) != nil {
                // "The game is not cancelled": it is as planned, nothing to add or remove.
                unread.append(sentence)
                unsure.append(sentence)
                continue
            }
            let called = missed || competitionCancelled(words, sentence)
            if called, let day = range?.from ?? date?.day, day >= today {
                proposals.append(.competitionOff(date: day))
                proposals += more.filter { $0 != day }.map { .competitionOff(date: $0) }
                understood = true
            } else if called, date == nil, range == nil, !report || competitionCancelled(words, sentence), let kind = competitionWord(words, sentence),
                      competitionCancelled(words, sentence), !pastPractice(words, sentence), !TellGuard.isCondition(sentence) {
                off.append(CalledOff(kind: kind, sentence: sentence))
                understood = true
            }
            // A "no" nobody could place: a competition is never added from such a sentence.
            let unplaced = !called && outcome == nil && !report && TellGuard.hasNegation(words, sentence)
                && competitionWord(words, sentence) != nil && !mentionsNoGym(sentence)
            if unplaced {
                unread.append(sentence)
                unsure.append(sentence)
                continue
            }
            let competition = called || (report || outcome != nil) && (date == nil || (date?.day ?? today) <= today) ? nil : competitionWord(words, sentence)
            if let outcome {
                let day = past ?? min(date?.day ?? today, today)
                proposals.append(.result(day: day, outcome: outcome.outcome, score: outcome.score, placement: outcome.placement,
                                         rating: playedRating(words, sentence)))
                understood = true
            }
            if let kind = competition, let range, range.days > 1, range.days <= 4 {
                // "Tournament Friday to Sunday": one competition a day, the time on the first.
                for offset in 0..<range.days {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: range.from) else { continue }
                    var when = day
                    var hasTime = false
                    if offset == 0, let (hour, minute) = findTime(sentence),
                       let timed = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) {
                        when = timed
                        hasTime = true
                    }
                    proposals.append(.competition(date: when, kind: kind, note: opponent(sentence), hasTime: hasTime))
                }
            } else if let kind = competition, case let several = daysWithTimes(sentence, now: now, calendar: calendar, monthFirst: monthFirst(locale)), several.count > 1 {
                // "We play Friday at 7 and Saturday at 2": each day with its own time.
                proposals += several.map { .competition(date: $0, kind: kind, note: opponent(sentence), hasTime: true) }
            } else if let kind = competition, let day = date?.day {
                var when = day
                var hasTime = false
                if let (hour, minute) = findTime(sentence),
                   let timed = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) {
                    when = timed
                    hasTime = true
                } else {
                    // Midnight means "time not known": the app uses the usual start time.
                    when = calendar.startOfDay(for: day)
                }
                proposals.append(.competition(date: when, kind: kind, note: opponent(sentence), hasTime: hasTime))
                for other in more where !calendar.isDate(other, inSameDayAs: day) {
                    proposals.append(.competition(date: calendar.startOfDay(for: other), kind: kind, note: opponent(sentence), hasTime: false))
                }
            }

            // Pain, or a knock to the head.
            let headPain = containsAny(words, sentence, head)
            if mentionsPain(sentence, words), headPain || !TellGuard.painIsOver(sentence) {
                if headPain {
                    if !proposals.contains(.headKnock) { proposals.append(.headKnock) }
                    safety = headLine
                } else {
                    let areas = painAreas(words, sentence)
                    // "I got injured", without saying where: nothing to put in the plan, but never an answer without the safety line.
                    if areas.isEmpty, !aboutOther { safety = safety ?? "Sharp pain, swelling, or pain that gets worse: stop and get it checked." }
                    if !areas.isEmpty {
                        let level = painLevel(sentence)
                        proposals.append(.pain(areas: areas, level: level))
                        if level == "lot" || containsAny(words, sentence, ["sharp", "swollen", "swelling", "stechend", "geschwollen"]) {
                            safety = "Sharp pain, swelling, or pain that gets worse: stop and get it checked."
                        }
                    }
                }
            }

            // How the body feels, what training gave, the athlete's own workout,
            // equipment and time (the shared context: AthleteContext).
            for (regions, level) in fatigue(sentence) {
                proposals.append(.fatigue(day: past ?? today, regions: regions, level: level))
            }
            if report, let (qualities, level) = trainingReport(words, sentence) {
                proposals.append(.training(day: past ?? today, qualities: qualities, level: level))
            }
            // "Did 50 push-ups", "3x20 pushups today": straight into the push-up counter.
            let pushUps = pushUpCount(words, sentence)
            if let pushUps {
                proposals.append(.pushUps(day: past ?? min(date?.day ?? today, today), count: pushUps))
                understood = true
            }
            // Push-ups alone aren't also a workout (they would count twice).
            let onlyPushUps = pushUps != nil && workoutParts(sentence).names.allSatisfy { PushUpWords.contains($0) }
            let startsWorkout = !onlyPushUps && !mentionsNoGym(sentence) && startsOwnWorkout(words, sentence)
            if startsWorkout, let open = session, open.day != (past ?? open.day) {
                // Another day's workout: the first one is complete.
                proposals.append(open.proposal)
                session = nil
            }
            if startsWorkout || session != nil {
                let parts = workoutParts(sentence)
                let effort = workoutEffort(words, sentence)
                let lengths = TellGuard.saysTimeLeft(sentence) || minutesAvailable(sentence, words) != nil
                    ? (whole: nil, parts: nil) : sessionLengths(sentence, words)
                if startsWorkout || !parts.names.isEmpty || effort != nil || lengths.whole != nil || lengths.parts != nil {
                    var draft = session ?? WorkoutDraft(day: past ?? today)
                    draft.add(parts)
                    draft.add(lifting: sentence)
                    if let effort { draft.level = max(draft.level ?? effort, effort) }
                    // "30 min bike and 30 min weights" is an hour; "actually 40 min" replaces what was said.
                    if corrects, lengths.whole != nil || lengths.parts != nil { (draft.whole, draft.parts) = (nil, nil) }
                    if let whole = lengths.whole { draft.whole = whole }
                    if let part = lengths.parts { draft.parts = min(240, (draft.parts ?? 0) + part) }
                    session = draft
                    understood = true
                }
            }
            let tags = equipmentTags(words, sentence)
            if !tags.isEmpty, !report, containsAny(words, sentence, availabilityWords) {
                proposals.append(.equipment(from: range?.from ?? dayHere ?? today, days: range?.days ?? forDays(sentence) ?? 1, tags: tags))
                proposals += more.dropFirst().map { .equipment(from: $0, days: 1, tags: tags) }
            }
            // "Practice will be only an hour" is practice's length, not the time for the athlete's own workout.
            // "Practice off 25 min no gym": practice is off, so the length can only be theirs.
            let practiceHere = practiceChange(words, sentence)
            let bare = session == nil && !reported && practiceOnIn != sameSentence[index]
                ? TellGuard.bareDuration(sentence, corrects: corrects).flatMap { minutesAvailable("only " + $0, ["only"] + tokens($0)) } : nil
            // Practice's own length, said with it or right after it ("practice is at 5 today, only 45 minutes").
            let practiceLength = report || practiceHere == false ? nil : TellGuard.practiceLength(sentence, takesPlace: practiceHere == true)
                ?? (practiceSaidIn == sameSentence[index] && TellGuard.isOnlyALength(sentence) ? sentence : nil)
            if let practiceLength {
                // The whole sentence when nothing else in it counts, so the words make sense on their own.
                let line = practiceHere == true ? practiceLength : sentence
                unread.append(line)
                unsure.append(line)
                understood = true
            }
            practiceSaidIn = !report && practiceHere != false && !pastPractice(words, sentence) && !TellGuard.practiceIsOver(sentence)
                && containsAny(words, sentence, ["practice"]) && !TellGuard.isUntilPractice(sentence) ? sameSentence[index] : nil
            let free: Int? = if practiceLength != nil { nil } else if practiceHere == false {
                TellGuard.lengthSaysWhen(sentence) || pastPractice(words, sentence) || TellGuard.isCondition(sentence) ? nil : length(sentence, words)
            } else if !report, practiceHere == nil, !containsAny(words, sentence, ["practice"]) || TellGuard.isUntilPractice(sentence) {
                minutesAvailable(sentence, words) ?? bare
            } else { nil }
            if let minutes = free {
                // "I have 20 minutes, no 40 minutes": about the day of the time said before.
                let earlier: Date? = corrects ? proposals.reversed().lazy.compactMap { if case .time(let day, _) = $0 { day } else { nil } }.first : nil
                let first = range?.from ?? date?.day ?? earlier ?? carried ?? today
                let span = range?.days ?? forDays(sentence) ?? (date == nil && more.count < 2 && TellGuard.isEveryDay(sentence) ? 7 : 1)
                if span > 14 {
                    // A limit for weeks is a setting, not a change of a few days: said honestly instead of cut short.
                    unread.append(sentence)
                    unsure.append(sentence)
                    understood = true
                } else if span > 1 {
                    proposals += (0..<span).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }.map { .time(day: $0, minutes: minutes) }
                } else {
                    proposals.append(.time(day: first, minutes: minutes))
                    if earlier == nil { proposals += more.dropFirst().map { .time(day: $0, minutes: minutes) } }
                }
            }

            // Exams.
            let denied = TellGuard.statusIsDenied(sentence)
            let exams = !denied && containsAny(words, sentence, examWords)
            if exams {
                let day = date?.day ?? now
                proposals.append(.examWeek(day))
            }

            // Sick, travel, holiday — over a span when one was given ("Friday until Monday").
            let spanFrom = range?.from ?? date?.day ?? today
            var hasStatus = false
            let stillUnwell = ["not feeling better", "not better", "not feeling any better", "nicht besser", "noch krank", "still sick"].contains(where: sentence.contains)
            let well = !stillUnwell && containsAny(words, sentence, wellAgainWords) || (denied && containsAny(words, sentence, sickWords))
            if well {
                if !proposals.contains(.wellAgain) { proposals.append(.wellAgain) }
                hasStatus = true
            } else if denied || stillUnwell {
                hasStatus = true
            } else if containsAny(words, sentence, sickWords) {
                proposals.append(.dayStatus("sick", from: spanFrom, days: range?.days ?? forDays(sentence) ?? 2))
                hasStatus = true
            } else if containsAny(words, sentence, travelWords) && competitionWord(words, sentence) == nil {
                proposals.append(.dayStatus("travel", from: spanFrom, days: range?.days ?? forDays(sentence) ?? 1))
                hasStatus = true
            } else if containsAny(words, sentence, holidayWords) && !holidayIsOnlyADate(sentence) && practiceChange(words, sentence) != false
                        && seasonPart(words, sentence) == nil {
                proposals.append(.dayStatus("holiday", from: spanFrom, days: range?.days ?? forDays(sentence) ?? 7))
                hasStatus = true
            }

            // No gym: bodyweight days. Travel and holiday already mean bodyweight.
            let noGym = !hasStatus && mentionsNoGym(sentence) && (equipmentTags(words, sentence).isEmpty || !containsAny(words, sentence, availabilityWords))
            if noGym {
                proposals.append(.noGym(from: range?.from ?? dayHere ?? today, days: range?.days ?? forDays(sentence) ?? 1))
                proposals += more.dropFirst().map { .noGym(from: $0, days: 1) }
            }

            // Team practice off or on, on a day or a span.
            let practiceSaid = practiceChange(words, sentence)
            // "My practice was cancelled" without a day is about today; "practice is on" only when it answers a "cancelled".
            let practiceDay: Date? = range?.from ?? dayHere ?? (practiceSaid == false || TellGuard.practiceIsOnNow(sentence) ? (pastPractice(words, sentence) ? nil : today) : nil)
            if competition == nil, !called, let practiceDay, let happening = practiceSaid, !(happening && report), !TellGuard.isCondition(sentence) {
                proposals.append(.practice(from: practiceDay, days: range?.days ?? forDays(sentence) ?? 1, happening: happening))
                proposals += more.dropFirst().map { .practice(from: $0, days: 1, happening: happening) }
            }

            // Days with no training at all: "can't train Thursday", "rest day tomorrow", "keine Zeit am Freitag".
            if !hasStatus, !exams, practiceSaid == nil, !report, spanFrom >= today, containsAny(words, sentence, busyWords),
               !containsAny(words, sentence, ["yesterday", "last night", "gestern", "vorgestern", "was a rest day", "war ein ruhetag"]) {
                proposals.append(.busy(from: spanFrom, days: range?.days ?? forDays(sentence) ?? 1))
                proposals += more.dropFirst().map { .busy(from: $0, days: 1) }
            }

            var about: [Date] = []
            for proposal in proposals.dropFirst(before) {
                if dayKind(proposal, calendar: calendar) != nil { origin.append((proposal, sentence, corrects)) }
                var on = planDays(proposal, calendar: calendar)
                // "I'm sick and practice is cancelled": the sick days are the app's own guess, so practice is off on the first one only.
                if case .dayStatus = proposal, range == nil, forDays(sentence) == nil { on = Array(on.prefix(1)) }
                for day in on where !about.contains(day) { about.append(day) }
                if case .practice(_, _, true) = proposal { practiceOnIn = sameSentence[index] }
            }
            if !about.isEmpty { lastDays = (sameSentence[index], about.sorted()) }
            // Understood, but one thing is missing: asked for, not guessed.
            if proposals.count == before, session == nil {
                if TellGuard.trainedAlready(sentence) {
                    needs.append(Need(kind: .whatWasTrained, sentence: sentence, day: past ?? today))
                    continue
                }
                if TellGuard.practiceEndedEarly(sentence) {
                    needs.append(Need(kind: .minutesNow, sentence: sentence, day: today))
                    continue
                }
                // "I can train today after all": how long isn't said.
                if (TellGuard.canTrain(sentence) && (dayHere != nil || corrects)) || TellGuard.wantsShorter(sentence), !TellGuard.isCondition(sentence) {
                    needs.append(Need(kind: .minutesNow, sentence: sentence, day: dayHere ?? today))
                    continue
                }
            }

            // "The gym is open": changes nothing by itself, but it answers a "the gym is closed" in the same message.
            if proposals.count == before, containsAny(words, sentence, gymOpenWords), !TellGuard.isCondition(sentence) {
                gymOpen.append((dayHere ?? today, sentence, corrects))
            }

            // Goals: "I want to get faster", "ich will stärker werden".
            if !report || containsAny(words, sentence, ["want", "wanna", "goal", "goals", "möchte", "ziel"]),
               containsAny(words, sentence, ["want", "wanna", "goal", "goals", "improve", "better", "become", "get", "work", "möchte", "will", "ziel", "ziele", "verbessern", "besser", "werden"]) {
                for (keys, goal) in goalWords where containsAny(words, sentence, keys) && !goals.contains(goal) {
                    goals.append(goal)
                }
            }

            // "No gym tomorrow but I can run": the first half counts, the second is shown as not used.
            if proposals.count > before, let instead = TellGuard.insteadPart(sentence), !TellGuard.canTrain(instead),
               !proposals.dropFirst(before).contains(where: { if case .equipment = $0 { true } else { false } }) {
                let alone = parse(instead, now: now, calendar: calendar, locale: locale)
                if alone.proposals.isEmpty, alone.moves.isEmpty, alone.needs.isEmpty, alone.safety == nil { unread.append(instead) }
            }

            if proposals.count == before && goals.count == goalsBefore && !understood && !isSmallTalk(words) {
                unread.append(sentence.trimmingCharacters(in: .whitespaces))
            }
        }
        if let session { proposals.append(session.proposal) }
        if !goals.isEmpty { proposals.append(.goals(Array(goals.prefix(3)))) }
        // The same thing said twice about one day: a correction wins, two plain statements that disagree cancel each other out.
        var conflicts: [String] = []
        var settled: [(proposal: Proposal, sentence: String, corrects: Bool)] = []
        for said in origin {
            let slot = dayKind(said.proposal, calendar: calendar)
            guard let at = settled.firstIndex(where: { dayKind($0.proposal, calendar: calendar) == slot }), settled[at].proposal != said.proposal else {
                settled.append(said)
                continue
            }
            let old = settled[at]
            if said.corrects {
                proposals.removeAll { $0 == old.proposal }
                settled[at] = said
            } else {
                for line in [old.sentence, said.sentence] where !conflicts.contains(line) { conflicts.append(line) }
                proposals.removeAll { $0 == old.proposal || $0 == said.proposal }
            }
        }
        for open in gymOpen {
            let slot = DaySlot(kind: "gym", day: calendar.startOfDay(for: open.day))
            guard let closed = settled.first(where: { dayKind($0.proposal, calendar: calendar) == slot }) else { continue }
            proposals.removeAll { $0 == closed.proposal }
            unread.removeAll { $0 == open.sentence.trimmingCharacters(in: .whitespaces) }
            if !open.corrects { for line in [closed.sentence, open.sentence] where !conflicts.contains(line) { conflicts.append(line) } }
        }
        // "Can't train" and a time for the same day: in one sentence the time counts ("can't train long, only 20 minutes"),
        // a correction counts, and two plain statements that disagree are asked about.
        let sentenceOf = Dictionary(zip(sentences, sameSentence), uniquingKeysWith: { $1 })
        for busy in settled {
            guard case .busy(let from, 1) = busy.proposal, proposals.contains(busy.proposal),
                  let time = settled.first(where: { dayKind($0.proposal, calendar: calendar) == DaySlot(kind: "time", day: calendar.startOfDay(for: from)) }),
                  proposals.contains(time.proposal) else { continue }
            if sentenceOf[busy.sentence] == sentenceOf[time.sentence] || time.corrects {
                proposals.removeAll { $0 == busy.proposal }
            } else if busy.corrects {
                proposals.removeAll { $0 == time.proposal }
            } else {
                proposals.removeAll { $0 == busy.proposal || $0 == time.proposal }
                for line in [busy.sentence, time.sentence] where !conflicts.contains(line) { conflicts.append(line) }
            }
        }
        // "No gym" and what there is instead: on the days both name, what there is counts, whichever was said first.
        let equipped = Set(proposals.flatMap { if case .equipment = $0 { planDays($0, calendar: calendar) } else { [Date]() } })
        if !equipped.isEmpty {
            let noGym = proposals.filter { if case .noGym = $0 { true } else { false } }
            let left = noGym.filter { !Set(planDays($0, calendar: calendar)).isSubset(of: equipped) }
            if !noGym.isEmpty { proposals = left + proposals.filter { !noGym.contains($0) } }
        }
        for line in conflicts { unread.append(line); unsure.append(line) }
        // The time is known after all: nothing left to ask.
        if proposals.contains(where: { if case .time = $0 { true } else { false } }) { needs.removeAll { $0.kind == .minutesNow } }
        if proposals.contains(where: { if case .workout = $0 { true } else { false } }) { needs.removeAll { $0.kind == .whatWasTrained } }
        return Result(proposals: dedupe(proposals), safety: safety, unread: unread, questions: questions, statements: sentences,
                      moves: moves, unsure: unsure, undo: undo, redirect: redirect, needs: needs, conflicts: conflicts, off: off)
    }

    /// Something a "forget that" takes back: everything but pain and a knock to the head.
    static func isPlanChange(_ proposal: Proposal) -> Bool {
        switch proposal {
        case .pain, .headKnock: false
        default: true
        }
    }

    /// The kind of day change and the one day it is about (nil: not a day change, or over several days).
    static func dayKind(_ proposal: Proposal, calendar: Calendar) -> DaySlot? {
        switch proposal {
        case .practice(let from, let days, _) where days == 1: DaySlot(kind: "practice", day: calendar.startOfDay(for: from))
        case .time(let day, _): DaySlot(kind: "time", day: calendar.startOfDay(for: day))
        case .noGym(let from, let days) where days == 1: DaySlot(kind: "gym", day: calendar.startOfDay(for: from))
        case .busy(let from, let days) where days == 1: DaySlot(kind: "busy", day: calendar.startOfDay(for: from))
        case .equipment(let from, let days, _) where days == 1: DaySlot(kind: "equipment", day: calendar.startOfDay(for: from))
        default: nil
        }
    }
    struct DaySlot: Equatable { var kind: String; var day: Date }

    /// Every day a day change is about, one or several (empty: not a day change).
    static func planDays(_ proposal: Proposal, calendar: Calendar) -> [Date] {
        let (from, days): (Date, Int) = switch proposal {
        case .practice(let from, let days, _), .noGym(let from, let days), .busy(let from, let days), .equipment(let from, let days, _): (from, days)
        case .dayStatus(_, let from, let days): (from, days)
        case .time(let day, _): (day, 1)
        default: (.distantPast, 0)
        }
        let first = calendar.startOfDay(for: from)
        return (0..<max(0, days)).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
    }

    /// The same change on the day that was meant. `from`: only changes on that day move.
    static func onDay(_ proposal: Proposal, to: Date, from: Date?, calendar: Calendar) -> Proposal {
        guard let slot = dayKind(proposal, calendar: calendar), from.map({ calendar.isDate($0, inSameDayAs: slot.day) }) ?? true else { return proposal }
        return switch proposal {
        case .practice(_, _, let happening): .practice(from: to, days: 1, happening: happening)
        case .time(_, let minutes): .time(day: to, minutes: minutes)
        case .noGym: .noGym(from: to, days: 1)
        case .busy: .busy(from: to, days: 1)
        case .equipment(_, _, let tags): .equipment(from: to, days: 1, tags: tags)
        default: proposal
        }
    }

    /// "Today and tomorrow", "Tuesday, Thursday and Friday": all of them, in order. Empty with fewer than two.
    static func moreDays(_ sentence: String, now: Date, calendar: Calendar, monthFirst: Bool) -> [Date] {
        let day = "(?:today|tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday|mon|tue|tues|wed|thu|thurs|fri|sat|sun"
            + "|heute|morgen|übermorgen|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)"
        // "Can't train today, tomorrow or Friday": after a no, "or" means every one of them.
        let denied = sentence.range(of: #"\b(no|not|can't|cannot|won't|nor|kein|keine|keinen|nicht)\b"#, options: .regularExpression) != nil
        let joins = denied ? "and|und|or|nor|oder" : "and|und"
        let list = #"\b"# + day + #"(?:\s*(?:,|&|\+)\s*(?:and |und )?(?:on |am )?"# + day + #"|\s*,?\s+(?:"# + joins + #")\s+(?:also |auch )?(?:on |am )?"# + day + #")+\b(?!\s+(?:off|free|frei|no|kein|i|we|ich|wir)\b)"#
        guard let found = sentence.range(of: list, options: .regularExpression) else { return [] }
        var out: [Date] = []
        for name in tokens(String(sentence[found])) {
            guard let date = findDate(name, words: [name], now: now, calendar: calendar, monthFirst: monthFirst)?.day, !out.contains(date) else { continue }
            out.append(date)
        }
        return out.count > 1 ? out : []
    }

    /// "Friday at 7 and Saturday at 2": every day that has its own time, one per day.
    static func daysWithTimes(_ sentence: String, now: Date, calendar: Calendar, monthFirst: Bool) -> [Date] {
        let shape = "\\b(today|tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday|heute|morgen|übermorgen|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)"
            + "((?: at| um) \\d{1,2}(?::\\d{2})?(?: ?(?:am|pm|uhr))?)\\b"
        guard let regex = try? NSRegularExpression(pattern: shape) else { return [] }
        var out: [Date] = []
        for hit in regex.matches(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)) {
            guard let name = Range(hit.range(at: 1), in: sentence), let clock = Range(hit.range(at: 2), in: sentence),
                  let day = findDate(String(sentence[name]), words: [String(sentence[name])], now: now, calendar: calendar, monthFirst: monthFirst)?.day,
                  let (hour, minute) = findTime(String(sentence[clock])),
                  let when = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day),
                  !out.contains(where: { calendar.isDate($0, inSameDayAs: when) }) else { continue }
            out.append(when)
        }
        return out
    }

    /// "Practice was cancelled yesterday": over, nothing to plan.
    static func pastPractice(_ words: [String], _ sentence: String) -> Bool {
        containsAny(words, sentence, ["yesterday", "last night", "last week", "last month", "gestern", "vorgestern", "letzte woche", "always", "often", "sometimes",
                                      "immer", "oft", "manchmal"])
    }

    static let headLine = TellSafety.head

    /// A moved competition as changes to the athlete's own list: the one on the day named (else the next one to come) goes,
    /// and it is added on its new day. Only a new time: the same day again with the time. `known`: upcoming competitions.
    public static func moved(_ move: Move, known: [Date], now: Date = .now, calendar: Calendar = .current) -> [Proposal] {
        let today = calendar.startOfDay(for: now)
        let upcoming = known.filter { $0 >= today }.sorted()
        let added = Proposal.competition(date: move.to, kind: move.kind, note: nil, hasTime: move.hasTime)
        let old = move.from.map { day in upcoming.first { calendar.isDate($0, inSameDayAs: day) } } ?? upcoming.first
        guard let old, !calendar.isDate(old, inSameDayAs: move.to) else { return [added] }
        return [.competitionOff(date: calendar.startOfDay(for: old)), added]
    }

    /// "The game got cancelled": the next one to come, of the kind said when there is one. nil: nothing in the list to take off.
    public static func calledOff(_ off: CalledOff, known: [(date: Date, kind: CompetitionWord)], now: Date = .now, calendar: Calendar = .current) -> Proposal? {
        let upcoming = known.filter { $0.date >= calendar.startOfDay(for: now) }.sorted { $0.date < $1.date }
        return (upcoming.first { $0.kind == off.kind } ?? upcoming.first).map { .competitionOff(date: calendar.startOfDay(for: $0.date)) }
    }

    /// Marks a sentence that ended in "?" while sentences are split (a character no one types).
    static let questionMark = "\u{2047}"

    /// A question to learn from rather than a change: it ended in "?" or starts with a question
    /// word — "why do I need rest days", "warum sind Ruhetage wichtig". Requests phrased as
    /// questions ("can you add a game Saturday", "kannst du…", "could I move…") stay requests.
    static func isQuestion(_ words: [String], asked: Bool) -> Bool {
        guard let first = words.first else { return false }
        let pair = words.count > 1 ? first + " " + words[1] : first
        let requests = ["can you", "could you", "would you", "will you", "can i", "could i", "may i", "can we", "could we",
                        "please", "kannst du", "könntest du", "kann ich", "könnte ich", "können wir", "bitte", "add", "move", "cancel"]
        if requests.contains(pair) || requests.contains(first) { return false }
        // "What a game", "what an effort": exclamations, not questions.
        if pair == "what a" || pair == "what an" { return asked }
        let starters = ["why", "what", "what's", "whats", "how", "which", "who", "when's", "should", "shall", "isn't", "aren't",
                        "doesn't", "warum", "wieso", "weshalb", "weswegen", "welche", "welcher", "welches", "sollte", "sollten"]
        if starters.contains(first) { return true }
        // "When is my next game?" asks; "when I trained yesterday…" doesn't: only a "?" decides those.
        return asked
    }

    // MARK: Spans, gyms and practice

    static var noGymPhrases: [String] { list("noGym", noGymPhrasesBuiltIn) }
    static let noGymPhrasesBuiltIn = [
        "no gym", "no real gym", "no proper gym", "not a real gym", "don't have a gym", "dont have a gym", "don't have a real gym",
        "dont have a real gym", "do not have a gym", "don't have access to a gym", "no access to a gym", "without a gym", "can't go to the gym",
        "cant go to the gym", "gym is closed", "gym closed", "no equipment", "without equipment", "no weights", "bodyweight only",
        "only bodyweight", "just bodyweight", "body weight only", "only my bodyweight", "own bodyweight", "hotel gym",
        "kein gym", "kein richtiges gym", "kein fitnessstudio", "kein studio", "keine geräte", "ohne geräte", "keine hanteln", "nur eigengewicht",
        "mit eigengewicht", "ohne gym", "fitnessstudio zu", "gym zu", "gym hat zu", "studio hat zu",
    ]

    static func mentionsNoGym(_ sentence: String) -> Bool {
        noGymPhrases.contains(where: sentence.contains) || sentence.range(of: gymIsShut, options: .regularExpression) != nil
    }
    /// Closed, never the German for too full or too far away.
    static let gymIsShut = "(^| )(gym|studio|fitnessstudio|kraftraum) (ist |hat )?(heute |morgen )?(zu|geschlossen|dicht)($|,| und| bis| heute| morgen| am)|(^| )gym (is not|isn't|isnt) open|(^| )gym is shut|\\b(can't|cant|cannot|can not) (do|use|get to|make it to|make) (the )?gym\\b|\\bkann (heute |morgen )?nicht (ins|in das|zum) (gym|studio|fitnessstudio)\\b"

    /// false: practice is off ("no practice Friday"); true: practice is on ("extra practice Saturday"); nil: not about practice.
    static func practiceChange(_ words: [String], _ sentence: String) -> Bool? {
        if TellGuard.practiceIsMissed(sentence) { return false }
        if containsAny(words, sentence, ["practice", "training"]), TellGuard.cancelIsDenied(sentence) { return true }
        let off = list("practiceOff", ["no practice", "no team practice", "practice is cancelled", "practice is canceled", "practice cancelled", "practice canceled",
                   "practice is off", "practice got cancelled", "practice got canceled", "skip practice", "skipping practice", "no training",
                   "kein training", "kein mannschaftstraining", "training fällt aus", "training ist abgesagt", "training abgesagt",
                   "fällt das training aus", "trainingsfrei", "kein vereinstraining", "coach cancelled practice",
                   "coach canceled practice", "practice is cancelled", "no prac", "practice rained out", "kein training mit der mannschaft",
                   "trainer hat abgesagt", "training wurde abgesagt"])
        if off.contains(where: sentence.contains) { return false }
        // "Training fällt morgen aus", "practice tomorrow is cancelled".
        if containsAny(words, sentence, ["training", "practice"]),
           containsAny(words, sentence, ["abgesagt", "cancelled", "canceled", "off"]) || (words.contains("fällt") && words.contains("aus"))
            || containsAny(words, sentence, ["ausgefallen", "entfällt", "gestrichen", "gecancelt"]) { return false }
        let on = list("practiceOn", ["extra practice", "practice moved to", "practice is on", "we have practice", "i have practice", "have practice on",
                  "practice on", "practice at", "practice tomorrow", "practice today", "zusatztraining", "extra training", "training am",
                  "training ist am", "doch training", "doch wieder training", "training verschoben auf", "haben training", "habe training", "training morgen", "training heute",
                  "two-a-days", "two a days", "double practice", "morning practice", "early practice", "zwei einheiten", "doppeleinheit"])
        if on.contains(where: sentence.contains) { return TellGuard.hasNegation(words, sentence) ? nil : true }
        return nil
    }

    /// "Fr bis Mo", "Fr-Mo": two-letter German days only read as days next to "bis" or a dash.
    static func expandGermanDayRanges(_ text: String) -> String {
        let names = ["mo": "montag", "di": "dienstag", "mi": "mittwoch", "do": "donnerstag", "fr": "freitag", "sa": "samstag", "so": "sonntag"]
        let pattern = #"\b(mo|di|mi|do|fr|sa|so)\.?\s*(bis|-|–)\s*(mo|di|mi|do|fr|sa|so)\b\.?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        var out = text
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let whole = Range(match.range, in: out), let a = Range(match.range(at: 1), in: out), let b = Range(match.range(at: 3), in: out),
                  let first = names[String(out[a])], let last = names[String(out[b])] else { continue }
            out.replaceSubrange(whole, with: "\(first) bis \(last)")
        }
        return out
    }

    /// A span of days: "Friday until Monday", "from Fri to Sun", "until Sunday"
    /// (from today), "bis Sonntag", "this weekend", "next week".
    static func findRange(_ sentence: String, words: [String], now: Date, calendar: Calendar, monthFirst: Bool) -> (from: Date, days: Int)? {
        let today = calendar.startOfDay(for: now)
        func span(_ from: Date, _ to: Date) -> (from: Date, days: Int)? {
            guard let days = calendar.dateComponents([.day], from: from, to: to).day.map({ $0 + 1 }), (1...30).contains(days) else { return nil }
            return (from, days)
        }
        // Words that join two days. " to " and dashes need a day on both sides.
        let connectors: [(String, Bool)] = [(" until ", false), (" till ", false), (" til ", false), (" through ", true), (" thru ", true),
                                            (" to ", true), (" bis einschließlich ", false), (" bis zum ", false), (" bis ", false),
                                            (" - ", true), (" – ", true), ("-", true)]
        let skip: Set<String> = ["the", "next", "on", "am", "zum", "zur", "einschließlich", "including", "and", "this", "dem", "den", "kommenden"]
        // "Until Friday no gym": the word that joins may come first.
        let sentence = " " + sentence
        for (connector, needsStart) in connectors {
            guard let hit = sentence.range(of: connector) else { continue }
            let left = String(sentence[..<hit.lowerBound])
            let right = String(sentence[hit.upperBound...])
            var rightWords = tokens(right)
            while let first = rightWords.first, skip.contains(first) { rightWords.removeFirst() }
            guard let head = rightWords.first else { continue }
            let leftDate = findDate(left, words: tokens(left), now: now, calendar: calendar, monthFirst: monthFirst)?.day
            if needsStart && leftDate == nil { continue }
            let start = leftDate ?? today
            var end: Date?
            if let weekday = weekdays.first(where: { $0.names.contains(head) && head.count >= 3 }) {
                end = nextWeekday(weekday.number, after: start, skipThisWeek: false, calendar: calendar)
            } else if head.first?.isNumber == true || months.contains(where: { $0.names.contains(head) })
                        || ["tomorrow", "morgen", "übermorgen", "today", "heute"].contains(head) {
                let rest = rightWords.prefix(4).joined(separator: " ")
                let raw = String(right.trimmingCharacters(in: .whitespaces).prefix(16))
                end = findDate(raw, words: tokens(rest), now: now, calendar: calendar, monthFirst: monthFirst)?.day
            }
            guard let last = end, last >= start, let found = span(start, last) else { continue }
            return found
        }
        let next = containsAny(words, sentence, ["next weekend", "nächstes wochenende", "nächsten wochenende", "kommendes wochenende"])
        if next || containsAny(words, sentence, ["this weekend", "over the weekend", "the weekend", "on the weekend", "at the weekend",
                                                 "übers wochenende", "über das wochenende", "am wochenende", "dieses wochenende", "wochenende"]) {
            let weekday = calendar.component(.weekday, from: today)
            if weekday == 1 && !next { return (today, 1) }
            let saturday = nextWeekday(7, after: today, skipThisWeek: next && weekday != 7, calendar: calendar)
            return (saturday, 2)
        }
        // "This week", "diese Woche": from today to Sunday.
        if containsAny(words, sentence, ["this week", "diese woche", "the rest of the week", "rest of the week", "den rest der woche"]) {
            let end = calendar.dateInterval(of: .weekOfYear, for: today).map { calendar.date(byAdding: .day, value: -1, to: $0.end) ?? today } ?? today
            if let found = span(today, end) { return found }
        }
        if containsAny(words, sentence, ["next week", "nächste woche", "nächsten woche", "kommende woche", "die ganze nächste woche"]) {
            let monday = calendar.dateInterval(of: .weekOfYear, for: calendar.date(byAdding: .day, value: 7, to: today) ?? today)?.start ?? today
            return (monday, 7)
        }
        return nil
    }

    // MARK: Context: body, training, equipment, time

    static var fatigueWords: [String] { list("fatigue", fatigueWordsBuiltIn) }
    static let fatigueWordsBuiltIn = ["cooked", "dead", "destroyed", "tired", "fatigued", "heavy", "sore", "wrecked", "toast", "shot", "exhausted",
                               "smoked", "fried", "gone", "jelly", "spent", "drained", "stiff", "tight", "beat",
                               "gassed", "zonked", "rubbery", "noodles", "jello", "burnt", "burned", "worn", "beat up", "beaten up", "knackered",
                               "shattered", "sluggish", "flat", "dragging", "achy", "doms", "sore af", "run down",
                               "müde", "platt", "kaputt", "fertig", "muskelkater", "schwer", "tot", "durch", "erschöpft", "steif",
                               "erledigt", "ausgelaugt", "schlapp", "k.o.", "groggy", "matt", "lahm"]
    static var strongWords: [String] { list("strong", strongWordsBuiltIn) }
    static let strongWordsBuiltIn = ["cooked", "dead", "destroyed", "wrecked", "toast", "shot", "smoked", "fried", "gone", "jelly", "exhausted",
                              "very", "really", "super", "so", "extremely", "completely", "totally", "absolutely",
                              "platt", "kaputt", "fertig", "tot", "sehr", "total", "komplett", "extrem", "richtig"]
    static var mildWords: [String] { list("mild", mildWordsBuiltIn) }
    static let mildWordsBuiltIn = ["a bit", "a little", "slightly", "kind of", "kinda", "bisschen", "leicht", "etwas", "ein wenig"]

    /// Body regions for fatigue (ContextRegion raw values), most specific first.
    static var regionWords: [([String], String)] { keyed(regionWordsBuiltIn, TellLexiconStore.shared.lexicon.regions) }
    static let regionWordsBuiltIn: [([String], String)] = [
        (["calf", "calves", "wade", "waden"], "calves"),
        (["hamstring", "hamstrings", "hammies", "beinbeuger"], "hamstrings"),
        (["quad", "quads", "oberschenkel"], "quads"),
        (["hip", "hips", "glute", "glutes", "booty", "hüfte", "hüften", "po", "gesäß"], "hips"),
        (["leg", "legs", "beine", "bein"], "legs"),
        (["upper body", "oberkörper"], "upperBody"),
        (["shoulder", "shoulders", "delts", "traps", "schulter", "schultern"], "shoulders"),
        (["arm", "arms", "biceps", "triceps", "forearms", "arme", "unterarme", "bizeps", "trizeps"], "arms"),
        (["chest", "pecs", "brust"], "chest"),
        (["lats", "upper back"], "back"),
        (["my back", "back is", "back feels", "lower back", "upper back", "rücken"], "back"),
        (["abs", "core", "bauch", "rumpf"], "core"),
        (["whole body", "my body", "everything", "ganzer körper", "körper", "alles"], "wholeBody"),
    ]

    /// "My legs are cooked", "calves really tired but upper body fine":
    /// each clause with a fatigue word and a region. Fine clauses add nothing.
    static func fatigue(_ sentence: String) -> [(regions: [String], level: Int)] {
        let clauses = sentence
            .replacingOccurrences(of: #"\b(but|aber|and|und|while|whereas|während)\b|,"#, with: "|", options: .regularExpression)
            .split(separator: "|").map { String($0) }
        var out: [(regions: [String], level: Int)] = []
        for clause in clauses {
            let words = tokens(clause)
            // Pain stays pain (its own safety path), never "tired".
            guard containsAny(words, clause, fatigueWords), !mentionsPain(clause, words),
                  !containsAny(words, clause, ["fine", "good", "great", "fresh", "ok", "okay", "gut", "fit", "frisch"]) else { continue }
            var regions: [String] = []
            for (keys, region) in regionWords where containsAny(words, clause, keys) {
                // "Calves" is enough; "legs" too when it's said on its own.
                if region == "legs", regions.contains(where: { ["calves", "hamstrings", "quads"].contains($0) }) { continue }
                if !regions.contains(region) { regions.append(region) }
            }
            guard !regions.isEmpty else { continue }
            let level = containsAny(words, clause, mildWords) ? 1 : containsAny(words, clause, strongWords) ? 3 : 2
            out.append((regions, level))
        }
        return out
    }

    /// Past-tense talk about a session: "practice was brutal", "we did lots of
    /// sprints", "I trained chest yesterday", "training war hart".
    static func isReport(_ words: [String], _ sentence: String) -> Bool {
        let past = ["was", "were", "did", "had", "ran", "trained", "lifted", "worked", "hit", "went", "got", "barely", "mostly",
                    "war", "waren", "hatten", "hatte", "habe", "haben", "gemacht", "trainiert", "gelaufen", "gesprintet", "yesterday", "gestern"]
        let session = ["practice", "training", "session", "workout", "game", "match", "scrimmage", "scrimmaging", "gym", "lift", "lifting",
                       "sprints", "sprinting", "conditioning", "spiel", "einheit", "leg day", "upper day", "squats", "bench", "deadlifts",
                       "rdls", "rows", "pull-ups", "pullups", "shooting", "drills", "skills", "ran", "running",
                       // A sport's kinds of practice (`SportLanguage.kinds`): "dry land was brutal".
                       "dry land", "dryland", "trockentraining", "athletiktraining", "off-ice", "off ice", "on snow", "on the snow", "schneetraining", "erg", "ergo", "on the water", "on ice"]
        let intent = ["want", "wanna", "will", "going to", "gonna", "plan", "möchte", "werde", "should", "need to", "tomorrow", "morgen"]
        guard !containsAny(words, sentence, intent) else { return false }
        // "Tons of sprints and my legs are cooked": what practice was made of, said without a verb.
        let made = ["sprints", "sprinting", "suicides", "conditioning", "scrimmaging", "plyos", "laps", "shuttles", "sprinten", "läufe",
                    "trockentraining", "schneetraining", "athletiktraining"]
        return (containsAny(words, sentence, past) && containsAny(words, sentence, session)) || containsAny(words, sentence, made)
    }

    /// "Yesterday", "last night", "gestern": the day before; a weekday in a report is the last one, not the next.
    static func pastDay(_ words: [String], _ sentence: String, found: Date?, now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        if containsAny(words, sentence, ["yesterday", "last night", "gestern", "gestern abend"]) {
            return calendar.date(byAdding: .day, value: -1, to: today)
        }
        if containsAny(words, sentence, ["day before yesterday", "vorgestern"]) { return calendar.date(byAdding: .day, value: -2, to: today) }
        guard let found, found > today else { return found }
        // "I did squats on Monday" on a Wednesday: last Monday.
        let back = calendar.date(byAdding: .day, value: -7, to: found) ?? found
        return back <= today ? back : nil
    }

    /// What practice gave: "tons of sprints", "mostly conditioning", "barely ran, mostly shooting", "practice was brutal".
    static func trainingReport(_ words: [String], _ sentence: String) -> (qualities: [String], level: Int)? {
        // The athlete's own gym workout is read by `ownWorkout`.
        guard !containsAny(words, sentence, ["gym", "lifted", "lifting", "leg day", "upper day", "workout"]) || containsAny(words, sentence, ["practice", "training", "game", "match", "spiel"]) else { return nil }
        let lots = ["lots of", "lot of", "tons of", "ton of", "a ton", "a lot", "so much", "loads of", "so many", "a bunch of", "many", "endless", "nonstop", "non-stop",
                    "all practice", "the whole practice", "mostly", "brutal", "insane", "crazy", "killer", "viele", "sehr viel", "nur", "brutal"]
        let hard = ["brutal", "hard", "tough", "killer", "intense", "insane", "crazy", "rough", "heavy", "two hours", "2 hours",
                    "hart", "anstrengend", "heftig", "brutal"]
        let easy = ["easy", "light", "chill", "relaxed", "walkthrough", "walk-through", "locker", "leicht", "entspannt"]
        var qualities: [String] = []
        var level = 2
        if containsAny(words, sentence, ["barely ran", "didn't run", "did not run", "no running", "hardly ran", "not much running",
                                         "kaum gelaufen", "wenig gelaufen", "nicht gelaufen"]) {
            qualities += ["lowRunning", "skill"]
            level = 1
        }
        if containsAny(words, sentence, ["sprint", "sprints", "sprinting", "sprinted", "sprinten", "gesprintet", "suicides", "full-court", "full court",
                                         "scrimmage", "scrimmaging", "shuttles", "accelerations"]) {
            qualities.append("sprinting")
        }
        if containsAny(words, sentence, ["conditioning", "running", "ran a lot", "ran a ton", "ran so much", "laps", "suicides", "fitness", "kondition", "läufe", "ausdauer",
                                         "full-court", "full court", "intervals"]) && !qualities.contains("lowRunning") {
            qualities.append("conditioning")
        }
        if containsAny(words, sentence, ["jumps", "jumping", "plyos", "plyometrics", "box jumps", "sprünge", "springen", "sprungtraining"]) {
            qualities.append("jumping")
        }
        if containsAny(words, sentence, ["shooting", "skills", "technique", "drills", "tactics", "film", "technik", "taktik"]), !qualities.contains("skill") {
            qualities.append("skill")
            if !qualities.contains("sprinting") && !qualities.contains("conditioning") && containsAny(words, sentence, ["mostly", "just", "only", "nur", "hauptsächlich"]) {
                qualities.append("lowRunning")
                level = 1
            }
        }
        let sessionNamed = containsAny(words, sentence, ["practice", "training", "session", "game", "match", "scrimmage", "spiel", "einheit",
                                                         "dry land", "dryland", "trockentraining", "athletiktraining", "off-ice", "off ice", "on snow", "on the snow", "schneetraining", "erg", "ergo", "on the water", "on ice"])
        if containsAny(words, sentence, hard) || (containsAny(words, sentence, lots) && !qualities.isEmpty && !qualities.contains("lowRunning")) {
            level = 3
        } else if containsAny(words, sentence, easy) {
            level = 1
            if !qualities.contains("lowRunning") { qualities.append("lowRunning") }
        }
        guard !qualities.isEmpty || (sessionNamed && level != 2) else { return nil }
        return (qualities, level)
    }

    /// The athlete's own workout: "I did squats and RDLs", "trained chest and back yesterday", "hard leg workout".
    static func ownWorkout(_ words: [String], _ sentence: String) -> (patterns: [String], qualities: [String], names: [String], level: Int)? {
        guard containsAny(words, sentence, ["did", "trained", "lifted", "worked", "hit", "had", "leg day", "upper day", "workout", "session in the gym",
                                            "gemacht", "trainiert", "training gemacht"]),
              // Practice and games are read by `trainingReport`.
              !containsAny(words, sentence, ["practice", "game", "match", "scrimmage", "spiel"]) else { return nil }
        let lexicon: [([String], String, String)] = [
            (["bench", "bench press", "bankdrücken", "push-ups", "pushups", "push ups", "liegestütze", "incline", "dips", "chest", "brust", "flys"], "push", "upperStrength"),
            (["shoulder press", "overhead press", "ohp", "military press", "schulterdrücken", "shoulders", "schultern"], "push", "upperStrength"),
            (["rows", "rudern", "pull-ups", "pullups", "pull ups", "chin-ups", "chinups", "klimmzüge", "lat pulldown", "pulldowns",
              "latzug", "back", "rücken"], "pull", "upperStrength"),
            (["arms", "biceps", "triceps", "curls", "upper body", "oberkörper", "upper day"], "push", "upperStrength"),
            (["squats", "squat", "kniebeuge", "kniebeugen", "leg press", "beinpresse", "lunges", "ausfallschritte", "step-ups", "legs", "leg day",
              "leg workout", "beine", "beintraining"], "squat", "lowerStrength"),
            (["rdl", "rdls", "romanian deadlift", "deadlift", "deadlifts", "kreuzheben", "hip thrust", "hip thrusts", "hamstring curls", "good mornings"], "hinge", "lowerStrength"),
            (["abs", "core", "planks", "plank", "sit-ups", "situps", "crunches", "bauch", "rumpf"], "core", "core"),
        ]
        var patterns: [String] = []
        var qualities: [String] = []
        var names: [String] = []
        for (keys, pattern, quality) in lexicon {
            let hits = keys.filter { key in key.contains(" ") || key.contains("-") ? sentence.contains(key) : words.contains(key) }
            guard !hits.isEmpty else { continue }
            if pattern != "core", !patterns.contains(pattern) { patterns.append(pattern) }
            if !qualities.contains(quality) { qualities.append(quality) }
            for hit in hits where !names.contains(hit) { names.append(hit) }
        }
        guard !qualities.isEmpty else { return nil }
        // Only body parts named ("legs", "chest and back"): a workout only when
        // it says it trained them — not "we did sprints and my legs are cooked".
        let bodyParts: Set<String> = ["back", "rücken", "legs", "beine", "chest", "brust", "shoulders", "schultern", "arms", "upper body",
                                      "oberkörper", "abs", "core", "bauch", "rumpf"]
        if names.allSatisfy({ bodyParts.contains($0) }),
           !containsAny(words, sentence, ["trained", "worked", "hit", "train", "leg day", "upper day", "workout", "trainiert", "gemacht"]) { return nil }
        // "Back" alone is the body more often than the workout ("my back is tired").
        if qualities == ["upperStrength"], patterns == ["pull"], !containsAny(words, sentence, ["rows", "row", "pull-ups", "pullups", "chin-ups", "rudern",
                                                                                                    "klimmzüge", "chest and back", "back and"]),
           containsAny(words, sentence, ["my back", "back is", "back feels"]) { return nil }
        let level = containsAny(words, sentence, ["heavy", "hard", "brutal", "max", "intense", "schwer", "hart"]) ? 3 : 2
        return (patterns, qualities, names, level)
    }

    static let liftingWords = ["weights", "lifting", "krafttraining", "gewichte"]

    /// A workout being told over one or more sentences.
    struct WorkoutDraft {
        var day: Date
        var patterns: [String] = []
        var qualities: [String] = []
        var names: [String] = []
        var level: Int?
        /// The length of the whole workout ("I trained for an hour") and of its named parts together ("30 min bike").
        var whole: Int?
        var parts: Int?
        var minutes: Int? { [whole, parts].compactMap { $0 }.max() }

        /// "Weights" names no body part ATHLE could know, but it was part of the workout: named beside the rest, so the
        /// athlete sees that nothing was dropped.
        var lifting: String?
        mutating func add(lifting sentence: String) {
            let words = tokens(sentence)
            lifting = lifting ?? liftingWords.first(where: words.contains)
        }
        var allNames: [String] {
            guard let lifting, !names.isEmpty, !qualities.contains(where: { ["upperStrength", "lowerStrength"].contains($0) }) else { return names }
            return names + [lifting]
        }

        mutating func add(_ parts: (patterns: [String], qualities: [String], names: [String])) {
            for p in parts.patterns where !patterns.contains(p) { patterns.append(p) }
            for q in parts.qualities where !qualities.contains(q) { qualities.append(q) }
            for n in parts.names where !names.contains(n) { names.append(n) }
        }

        var proposal: Proposal {
            .workout(day: day, patterns: patterns, qualities: qualities, names: allNames, level: level ?? 2, minutes: minutes)
        }
    }

    /// The sentence tells about the athlete's own workout (not team practice, not a plan).
    static func startsOwnWorkout(_ words: [String], _ sentence: String) -> Bool {
        let intent = ["want", "wanna", "will", "going to", "gonna", "plan", "should", "need to", "tomorrow", "möchte", "werde", "morgen", "remind"]
        guard !containsAny(words, sentence, intent),
              !containsAny(words, sentence, ["practice", "game", "match", "spiel", "scrimmage", "no gym", "kein gym", "no real gym"]) else { return false }
        if TellGuard.saysWhatIsPossible(sentence) { return false }
        if ownWorkout(words, sentence) != nil { return true }
        let named = ["workout", "work out", "worked out", "gym session", "went to the gym", "hit the gym", "was at the gym", "at the gym", "in the gym",
                     "lifted", "lifting", "leg day", "upper day", "push day", "pull day", "lift today", "weights", "krafttraining", "im gym",
                     "gym gemacht", "training im gym", "im fitnessstudio", "home workout", "workout at home", "lift", "lifted weights",
                     "pump", "strength session", "s&c", "weight room", "weightroom", "krafteinheit", "kraftraum", "zuhause trainiert",
                     "heimtraining", "pull workout", "push workout", "core workout", "ab workout", "arm day", "back day", "chest day"]
        if containsAny(words, sentence, named) { return true }
        // "Gym today: bench, rows, curls", "gym this morning".
        if TellGuard.saysHowTheGymIs(sentence) { return false }
        if words.first == "gym" || (words.contains("gym") && containsAny(words, sentence, ["today", "yesterday", "this morning", "tonight", "earlier",
                                                                                           "heute", "gestern"])) { return true }
        // "Did 30 minutes on the bike", "went for a run": the athlete's own cardio.
        let did = ["did", "went", "had", "trained", "rode", "ran", "swam", "rowed", "biked", "cycled", "gemacht", "war", "bin"]
        let parts = workoutParts(sentence)
        if containsAny(words, sentence, did), !parts.names.isEmpty, parts.qualities.contains("conditioning") { return true }
        // With its length it is a workout whatever it trained: "I trained for an hour yesterday", "I did 45 min legs".
        guard !TellGuard.saysTimeLeft(sentence), !TellGuard.isCondition(sentence), sessionMinutes(sentence, words) != nil,
              !TellGuard.hasNegation(words, sentence), !containsAny(words, sentence, ["since", "seit", "us"]) else { return false }
        return containsAny(words, sentence, ["trained", "trainiert"])
            || (!parts.names.isEmpty && containsAny(words, sentence, ["did", "ran", "gemacht"]))
    }

    /// Body parts and exercises a workout trained, from the clauses that aren't
    /// about tiredness or pain ("legs are cooked" isn't what was trained).
    static func workoutParts(_ sentence: String) -> (patterns: [String], qualities: [String], names: [String]) {
        let clauses = sentence
            .replacingOccurrences(of: #"\b(but|aber)\b|,"#, with: "|", options: .regularExpression)
            // "I ran 20 min" is a run; "we ran out of time" isn't.
            .replacingOccurrences(of: #"\bran (for )?(?=\d|an hour|half an hour)"#, with: "run ", options: .regularExpression)
            .split(separator: "|").map { String($0) }
        let builtIn: [([String], String?, String)] = [
            (["chest", "pecs", "brust", "bench", "bench press", "bankdrücken", "push-ups", "pushups", "push ups", "liegestütze", "incline", "dips", "flys"], "push", "upperStrength"),
            (["shoulders", "shoulder", "delts", "schultern", "shoulder press", "overhead press", "ohp", "military press", "schulterdrücken"], "push", "upperStrength"),
            (["upper back", "back", "lats", "rücken", "rows", "rudern", "pull-ups", "pullups", "pull ups", "chin-ups", "chinups", "klimmzüge",
              "lat pulldown", "pulldowns", "latzug"], "pull", "upperStrength"),
            (["arms", "biceps", "triceps", "curls", "arme", "bizeps", "trizeps"], nil, "upperStrength"),
            (["upper body", "oberkörper"], "push", "upperStrength"),
            (["legs", "leg", "leg day", "quads", "glutes", "beine", "squats", "squat", "kniebeuge", "kniebeugen", "leg press", "beinpresse", "lunges",
              "ausfallschritte", "step-ups", "calves", "calf raises", "calf raise", "waden"], "squat", "lowerStrength"),
            (["hamstrings", "hamstring", "rdl", "rdls", "romanian deadlift", "deadlift", "deadlifts", "kreuzheben", "hip thrust", "hip thrusts",
              "good mornings", "nordics", "nordic curls", "leg curls", "hang cleans", "power cleans", "cleans", "trap bar", "kettlebell swings",
              "swings"], "hinge", "lowerStrength"),
            (["front squat", "goblet squat", "split squat", "bulgarian split squat", "bulgarians", "lunge", "leg extensions", "sled push",
              "box step-ups", "wall sit"], "squat", "lowerStrength"),
            (["face pulls", "lat pulldowns", "seated rows", "cable rows", "inverted rows", "ring rows"], "pull", "upperStrength"),
            (["push press", "landmine press", "incline bench", "db press", "dumbbell press", "arnold press"], "push", "upperStrength"),
            (["core", "abs", "planks", "plank", "sit-ups", "situps", "crunches", "bauch", "rumpf", "pallof", "dead bugs", "russian twists",
              "hollow hold", "leg raises", "farmer carry", "farmer carries", "carries", "copenhagen", "side plank", "bauchübungen"], nil, "core"),
            (["bike", "cycling", "cycled", "biked", "spinning", "run", "running", "jog", "jogging", "swim", "swam", "swimming",
              "rower", "rowing", "rowed", "elliptical", "treadmill", "stairmaster", "stair climber", "cardio", "intervals", "hiit",
              "radfahren", "laufen", "joggen", "schwimmen", "ergometer", "assault bike", "airdyne", "skierg", "jump rope", "seilspringen",
              "laufband", "fahrrad", "rad", "rudergerät", "rennrad", "gelaufen", "geschwommen", "geradelt", "hill sprints", "tempo run", "sprints",
              "erg", "ergo", "peloton", "zone 2", "long run", "easy run", "mile", "miles", "5k", "10k"], nil, "conditioning"),
        ]
        let server: [([String], String?, String)] = TellLexiconStore.shared.lexicon.workout.sorted { $0.key < $1.key }.compactMap { key, words in
            let parts = key.split(separator: "/").map(String.init)
            guard parts.count == 2 else { return nil }
            let pattern: String? = parts[0] == "-" ? nil : parts[0]
            return (words, pattern, parts[1])
        }
        let lexicon = builtIn + server
        var patterns: [String] = []
        var qualities: [String] = []
        var names: [String] = []
        for clause in clauses {
            let words = tokens(clause)
            if mentionsPain(clause, words) { continue }
            if containsAny(words, clause, fatigueWords) && !containsAny(words, clause, ["workout", "trained", "did", "had"]) { continue }
            for (keys, pattern, quality) in lexicon {
                let found = keys.filter { key in key.contains(" ") || key.contains("-") ? clause.contains(key) : words.contains(key) }
                // "upper back" is one thing, not also "back"; "shoulder press" not also "shoulder".
                let hits = found.filter { hit in !found.contains { $0 != hit && $0.contains(hit) } }
                guard !hits.isEmpty else { continue }
                if let pattern, !patterns.contains(pattern) { patterns.append(pattern) }
                if !qualities.contains(quality) { qualities.append(quality) }
                for hit in hits where !names.contains(hit) && !names.contains(where: { $0.contains(hit) }) { names.append(hit) }
            }
        }
        return (patterns, qualities, names)
    }

    /// How hard the athlete said a workout was: 1 easy, 2 solid, 3 hard.
    static func workoutEffort(_ words: [String], _ sentence: String) -> Int? {
        if containsAny(words, sentence, ["brutal", "hard", "tough", "heavy", "intense", "killer", "insane", "max", "maxed", "crushed",
                                         "hart", "schwer", "anstrengend", "heftig"]) { return 3 }
        if containsAny(words, sentence, ["solid", "good", "decent", "normal", "moderate", "okay", "ok", "fine", "gut", "ordentlich", "normal"]) { return 2 }
        if containsAny(words, sentence, ["easy", "light", "chill", "relaxed", "short", "locker", "leicht", "kurz"]) { return 1 }
        return nil
    }

    /// How long a session was: "1 hour long", "45 minutes", "an hour and a half".
    /// The length of the whole workout, or of the parts it names, in one sentence.
    static func sessionLengths(_ sentence: String, _ words: [String]) -> (whole: Int?, parts: Int?) {
        let said = sentence.replacingOccurrences(of: #",|\b(and|then|plus|und|dann)\b"#, with: "|", options: .regularExpression)
            .split(separator: "|").map(String.init)
        var named: [Int] = [], unnamed: [Int] = []
        var opensWithTheWhole = false
        for (index, piece) in said.enumerated() {
            let own = tokens(piece)
            guard let minutes = sessionMinutes(piece, own) else { continue }
            if !workoutParts(piece).names.isEmpty || containsAny(own, piece, liftingWords) {
                named.append(minutes)
            } else {
                unnamed.append(minutes)
                // "I trained for an hour, 30 min bike": the hour is the whole. "1 hour, 30 min bike" stays an hour and a half.
                if index == 0, sentence.contains(","), containsAny(own, piece, ["trained", "worked", "workout", "session", "trainiert", "training"]) {
                    opensWithTheWhole = true
                }
            }
        }
        if named.count > 1 || (opensWithTheWhole && !named.isEmpty) { return (unnamed.max(), min(240, named.reduce(0, +))) }
        guard let minutes = sessionMinutes(sentence, words) else { return (nil, nil) }
        return named.isEmpty ? (minutes, nil) : (nil, minutes)
    }

    static func sessionMinutes(_ sentence: String, _ words: [String]) -> Int? {
        if let both = TellGuard.hoursAndMinutes(sentence), both <= 240 { return both }
        if containsAny(words, sentence, ["an hour and a half", "one and a half hours", "1.5 hours", "eineinhalb stunden", "anderthalb stunden"]) { return 90 }
        if containsAny(words, sentence, ["half an hour", "half hour", "halbe stunde"]) { return 30 }
        if let match = sentence.range(of: #"(\d{1,3})\s*(minutes|minute|mins|min|minuten)\b"#, options: .regularExpression),
           let value = Int(sentence[match].prefix { $0.isNumber }), (5...240).contains(value) {
            return value
        }
        if let match = sentence.range(of: #"(\d)\s*(hours|hour|hrs|hr|stunden|stunde|h)\b"#, options: .regularExpression),
           let value = Int(sentence[match].prefix { $0.isNumber }), (1...4).contains(value) {
            return value * 60
        }
        if containsAny(words, sentence, ["an hour", "one hour", "eine stunde"]) { return 60 }
        return nil
    }

    static let gymOpenWords = ["gym is open", "gym's open", "gym open again", "gym is back open", "gym hat offen", "gym ist offen", "gym hat wieder offen",
                               "gym ist wieder offen", "gym hat doch offen", "gym ist doch offen", "gym hat geöffnet"]
    static let availabilityWords = ["only", "just", "has", "have", "got", "there's", "there is", "with", "nur", "hat", "haben", "habe", "gibt"]

    /// Equipment named in a sentence, as catalogue equipment tags.
    static func equipmentTags(_ said: [String], _ whole: String) -> [String] {
        // What the athlete says they don't have never counts as equipment ("keine Geräte", "no bench or barbell").
        let sentence = TellGuard.withoutMissingThings(whole), words = sentence == whole ? said : tokens(sentence)
        let builtIn: [([String], [String])] = [
            (["dumbbell", "dumbbells", "db", "dbs", "dumbells", "dumbell", "free weights", "kurzhantel", "kurzhanteln", "hanteln", "hantel"], ["dumbbell"]),
            (["barbell", "barbells", "langhantel", "squat rack", "rack", "power rack", "trap bar", "hex bar", "smith machine", "plates"], ["barbell", "rack", "weight-plate"]),
            (["bench", "bank", "hantelbank"], ["bench"]),
            (["cable", "cables", "cable machine", "kabelzug"], ["cable-machine"]),
            (["machines", "geräte"], ["cable-machine", "lat-pulldown", "leg-curl-machine"]),
            (["band", "bands", "resistance band", "resistance bands", "mini band", "mini bands", "loop band", "theraband", "bänder", "widerstandsband",
              "widerstandsbänder", "fitnessband"], ["band", "mini-band"]),
            (["kettlebell", "kettlebells", "kb"], ["kettlebell"]),
            (["pull-up bar", "pull-ups bar", "pullup bar", "pull up bar", "chin-up bar", "door bar", "klimmzugstange"], ["pull-up-bar"]),
            (["box", "plyo box"], ["box"]),
            (["med ball", "medicine ball", "medizinball"], ["med-ball"]),
        ]
        let server: [([String], [String])] = TellLexiconStore.shared.lexicon.equipment.sorted { $0.key < $1.key }.map { ($0.value, [$0.key]) }
        let lexicon = builtIn + server
        var tags: [String] = []
        for (keys, add) in lexicon where containsAny(words, sentence, keys) {
            for tag in add where !tags.contains(tag) { tags.append(tag) }
        }
        return tags
    }

    /// "Only 30 minutes today", "I have an hour", "nur eine halbe Stunde", "plenty of time Saturday".
    static func minutesAvailable(_ sentence: String, _ words: [String]) -> Int? {
        guard containsAny(words, sentence, ["only", "just", "have", "got", "i've", "nur", "habe", "hab", "zeit", "time", "max", "maximum"]) || TellGuard.saysTimeLimit(sentence) else { return nil }
        if TellGuard.isTimeSpent(sentence) { return nil }
        // "Practice in 2 hours", "practice for 2 hours": when, or how long practice is — not free time.
        if sentence.range(of: #"\bin\s+\d"#, options: .regularExpression) != nil
            || ["practice for", "training for", "game for", "match for", "practice is", "training ist"].contains(where: sentence.contains) { return nil }
        if containsAny(words, sentence, ["plenty of time", "lots of time", "all the time", "viel zeit", "genug zeit"]), !TellGuard.hasNegation(words, sentence) { return 90 }
        return length(sentence, words)
    }

    /// A length named in the sentence, in minutes (5 minutes to 3 hours).
    static func length(_ sentence: String, _ words: [String]) -> Int? {
        if let both = TellGuard.hoursAndMinutes(sentence), both <= 180 { return both }
        if containsAny(words, sentence, ["half an hour", "halbe stunde", "half hour"]) { return 30 }
        if containsAny(words, sentence, ["an hour and a half", "eineinhalb stunden", "anderthalb stunden", "1.5 hours"]) { return 90 }
        if let match = sentence.range(of: #"(\d{1,3})\s*(minutes|minute|mins|min|minuten)\b"#, options: .regularExpression),
           let value = Int(sentence[match].prefix { $0.isNumber }), (5...180).contains(value) {
            return value
        }
        if let match = sentence.range(of: #"(\d)\s*(hours|hour|stunden|stunde|h)\b"#, options: .regularExpression),
           let value = Int(sentence[match].prefix { $0.isNumber }), (1...3).contains(value) {
            return value * 60
        }
        if containsAny(words, sentence, ["an hour", "one hour", "eine stunde", "1 hour"]) { return 60 }
        return nil
    }

    // MARK: Season

    /// "pre", "in" or "end" when the sentence is about the season calendar.
    static func seasonPart(_ words: [String], _ sentence: String) -> String? {
        let pre = ["preseason", "pre-season", "pre season", "vorbereitung", "saisonvorbereitung", "vorbereitungsphase",
                   "training camp", "trainingslager"]
        if containsAny(words, sentence, pre) { return "pre" }
        // Dry land is also a kind of practice ("dry land was brutal"): it starts the pre-season only when the sentence
        // is about the season starting ("the ski season starts with dryland").
        let dryland = ["dryland", "dry land", "trockentraining", "athletiktraining"]
        let starting = ["season", "saison", "start", "starts", "starting", "begin", "begins", "beginnt", "startet", "losgeht", "geht los"]
        if containsAny(words, sentence, dryland), containsAny(words, sentence, starting) { return "pre" }
        let off = ["off-season", "offseason", "off season", "season ends", "season is over", "season will end", "season finishes", "end of the season",
                   "end of season", "last game of the season", "saisonende", "saison endet", "saison ist vorbei", "saison vorbei", "ende der saison"]
        if containsAny(words, sentence, off) { return "end" }
        if containsAny(words, sentence, ["season", "saison", "saisonstart", "saisonbeginn"]) { return "in" }
        return nil
    }

    /// "After the holidays", "nach den Ferien": a time, not a holiday that starts now.
    static func holidayIsOnlyADate(_ sentence: String) -> Bool {
        let markers = ["after the", "before the", "until the", "till the", "nach den", "vor den", "bis zu den", "bis zu", "bis den"]
        let nouns = ["holiday", "holidays", "vacation", "break", "christmas holidays", "ferien", "weihnachtsferien", "urlaub"]
        return markers.contains { marker in nouns.contains { sentence.contains("\(marker) \($0)") } }
    }

    /// Greetings taken out before reading: "guten morgen" has "morgen"
    /// (tomorrow) in it, and none of them says anything about a day.
    static func withoutGreetings(_ sentence: String) -> String {
        let greetings = ["guten morgen", "good morning", "guten tag", "guten abend", "good afternoon", "good evening"]
        guard greetings.contains(where: sentence.contains) else { return sentence }
        var out = sentence
        for greeting in greetings { out = out.replacingOccurrences(of: greeting, with: " ") }
        return out.trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
    }

    /// Whether the locale writes the month before the day ("11/24" in the US).
    static func monthFirst(_ locale: Locale) -> Bool {
        guard let format = DateFormatter.dateFormat(fromTemplate: "dM", options: 0, locale: locale),
              let month = format.firstIndex(of: "M"), let day = format.firstIndex(of: "d") else { return false }
        return month < day
    }

    /// "Hi", "thanks", "ok" — nothing to read, nothing to report as not understood.
    static func isSmallTalk(_ words: [String]) -> Bool {
        let builtIn: Set<String> = ["hi", "hey", "hello", "hallo", "servus", "moin", "yo", "ok", "okay", "thanks", "thank", "you", "danke", "so", "also",
                                   "and", "und", "bye", "tschüss", "lol", "haha", "hahaha", "please", "bitte", "yes", "yeah", "yep", "no", "nope", "ja",
                                   "nein", "sure", "cool", "nice", "thx", "ty", "ciao", "sup", "hiya", "na", "jo", "gut", "good"]
        let filler = builtIn.union(list("smallTalk", []))
        return words.isEmpty || words.allSatisfy { filler.contains($0) }
    }


    // MARK: More words (owner, 2026-12-08: "way way way more known vocabulary and functions")

    static var examWords: [String] { list("exam", examWordsBuiltIn) }
    static let examWordsBuiltIn = ["exam", "exams", "midterm", "midterms", "finals week", "final exam", "final exams", "quiz", "quizzes", "test at school",
        "tests at school", "school test", "big test", "math test", "chem test", "bio test", "history test", "english test", "ap exam", "ap exams",
        "sat test", "the sat", "the act", "standardized test", "dead week", "study week", "studying", "busy with school", "school is busy",
        "school is crazy", "lots of homework", "busy week at school", "project due", "essay due", "study for", "studying for", "history final",
        "math final", "english final", "science final", "chem final", "bio final",
        "prüfung", "prüfungen", "prüfungswoche", "prüfungsphase", "klausur", "klausuren", "klausurenphase", "schularbeit", "schularbeiten",
        "klassenarbeit", "klassenarbeiten", "abitur", "abi", "abiprüfung", "lernphase", "test in der schule", "viel schule", "viel zu lernen",
        "lernen muss", "stressige woche"]
    static var sickWords: [String] { list("sick", sickWordsBuiltIn) }
    static let sickWordsBuiltIn = ["sick", "ill", "flu", "fever", "a cold", "got a cold", "have a cold", "caught a cold", "covid", "corona", "stomach bug",
        "stomach flu", "throwing up", "threw up", "vomiting", "puking", "food poisoning", "strep", "sore throat", "migraine", "under the weather",
        "not feeling well", "don't feel well", "feel sick", "feeling sick", "feel awful", "infection", "bronchitis", "mono", "chills", "runny nose",
        "krank", "erkältet", "erkältung", "fieber", "grippe", "magen-darm", "magen darm", "übelkeit", "halsschmerzen", "infekt", "grippaler infekt",
        "angeschlagen", "kränklich", "migräne", "mir ist schlecht", "mir geht es nicht gut", "mir gehts nicht gut", "fühle mich nicht gut"]
    static var wellAgainWords: [String] { list("wellAgain", wellAgainWordsBuiltIn) }
    static let wellAgainWordsBuiltIn = ["feeling better", "feel better now", "i feel better", "i'm better", "i am better", "not sick anymore",
        "not sick any more", "no longer sick", "healthy again", "recovered from", "over the flu", "over my cold", "over the cold", "cold is gone",
        "fever is gone", "back to health", "all better", "wieder gesund", "nicht mehr krank", "geht mir besser", "gehts mir besser",
        "geht's mir besser", "geht es mir besser", "bin gesund", "bin wieder fit", "wieder fit"]
    static var travelWords: [String] { list("travel", travelWordsBuiltIn) }
    static let travelWordsBuiltIn = ["travel", "travelling", "traveling", "flight", "flying", "trip", "road trip", "i'm away", "i am away", "be away",
        "going away", "out of town", "visiting", "family trip", "school trip", "field trip", "reise", "reisen", "flug", "fliege",
        "unterwegs", "verreist", "nicht da", "klassenfahrt", "schullandheim", "ausflug", "verreisen", "auf reisen"]
    static var holidayWords: [String] { list("holiday", holidayWordsBuiltIn) }
    static let holidayWordsBuiltIn = ["vacation", "holiday", "holidays", "spring break", "winter break", "summer break", "fall break",
        "thanksgiving break", "christmas break", "urlaub", "ferien", "osterferien", "sommerferien", "herbstferien", "winterferien",
        "pfingstferien", "weihnachtsferien", "faschingsferien"]
    static var busyWords: [String] { list("busy", busyWordsBuiltIn) }
    static let busyWordsBuiltIn = ["can't train", "cannot train", "can not train", "won't be able to train", "not able to train", "unable to train",
        "can't work out", "can't make it to the gym", "no time to train", "no time for training", "no time for the gym", "no time for a workout",
        "no time at all", "no time today", "no time tomorrow", "have no time", "too busy", "i'm busy", "i am busy", "busy all day", "busy day", "rest day", "day off", "off day", "take the day off",
        "taking the day off", "need a break", "full rest", "want to rest", "rest today", "rest tomorrow", "family day", "family event", "wedding", "funeral", "no training for me",
        "kann nicht trainieren", "keine zeit", "keine zeit zum trainieren", "ruhetag", "pausentag", "pause machen", "frei nehmen",
        "freien tag", "bin beschäftigt", "viel zu tun", "familienfeier", "hochzeit", "beerdigung"]
    static var cancelWords: [String] { list("cancel", cancelWordsBuiltIn) }
    static let cancelWordsBuiltIn = ["cancelled", "canceled", "cancel", "called off", "postponed", "rained out", "snowed out", "is off", "got moved",
        "won't happen", "not happening", "abgesagt", "fällt aus", "verschoben", "findet nicht statt", "ausgefallen"]
    /// Workout names that are only push-ups (`workoutParts` names).
    static let PushUpWords: Set<String> = ["push-ups", "pushups", "push ups", "liegestütze"]

    /// "The game Saturday got cancelled", "Spiel am Samstag fällt aus".
    static func competitionCancelled(_ words: [String], _ sentence: String) -> Bool {
        guard competitionWord(words, sentence) != nil, !containsAny(words, sentence, ["practice", "training"]) || containsAny(words, sentence, ["game", "match", "spiel", "meet", "race", "tournament", "turnier"]) else { return false }
        return containsAny(words, sentence, cancelWords) || (words.contains("fällt") && words.contains("aus"))
    }

    /// "Did 50 push-ups", "3x20 pushups", "3 sets of 15 push-ups", "100 Liegestütze": how many (1–2000).
    static func pushUpCount(_ words: [String], _ sentence: String) -> Int? {
        guard !containsAny(words, sentence, ["want", "wanna", "going to", "gonna", "plan", "should", "will", "goal", "möchte", "will", "werde", "challenge"]) else { return nil }
        let noun = #"(?:push[- ]?ups?|press[- ]?ups?|liegestütze[n]?)"#
        if let match = sentence.range(of: #"(\d{1,2})\s*(?:x|×|sets of|sätze à|mal)\s*(\d{1,3})\s*"# + noun, options: .regularExpression) {
            let numbers = sentence[match].components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
            if numbers.count >= 2, (1...2000).contains(numbers[0] * numbers[1]) { return numbers[0] * numbers[1] }
        }
        if let match = sentence.range(of: #"(\d{1,4})\s*"# + noun, options: .regularExpression),
           let value = Int(sentence[match].prefix { $0.isNumber }), (1...2000).contains(value) {
            return value
        }
        return nil
    }

    /// Every list the parser reads, for `TellSpelling`'s vocabulary.
    static var vocabularySources: [[String]] {
        [noGymPhrases, fatigueWords, strongWords, mildWords, availabilityWords, head, examWords, sickWords, wellAgainWords, travelWords,
         holidayWords, busyWords, cancelWords, painWords, competitionWords, moreWorkoutWords, Array(PushUpWords)]
    }

    static var painWords: [String] { list("pain", painWordsBuiltIn) }
    static let painWordsBuiltIn = ["hurt", "hurts", "hurting", "pain", "painful", "injured", "injury", "sprained", "sprain", "twisted", "pulled",
        "strained", "strain", "aches", "aching", "ache", "achy", "throbbing", "tweaked", "tweak", "rolled", "rolled my", "jammed", "bruised",
        "bruise", "torn", "tore", "dislocated", "shin splints", "tendinitis", "tendonitis", "cramp", "cramps", "cramping", "stinging",
        "sharp pain", "dull pain", "swollen", "swelling", "popped", "clicking",
        "killing me", "killin me", "kills", "hurts like hell",
        "tut weh", "tut mir weh", "tun weh", "weh", "schmerz", "schmerzen", "schmerzt", "schmerzhaft", "verletzt", "verletzung", "zwickt",
        "verstaucht", "gezerrt", "zerrung", "umgeknickt", "prellung", "geprellt", "bänderriss", "verdreht", "entzündet", "entzündung",
        "krampf", "krämpfe", "sticht", "stechen", "geschwollen", "hit my head", "kopf gestoßen"]
    static let competitionWords = ["tournament", "tourney", "turnier", "cup", "championship", "championships", "meisterschaft", "meisterschaften",
        "invitational", "regionals", "sectionals", "districts", "state finals", "state meet", "state championship", "nationals", "conference",
        "jamboree", "showcase", "combine", "pokal", "race", "regatta", "rennen", "wettkampf", "competition", "contest", "wettbewerb", "horse show",
        "time trial", "heats", "qualifier", "qualifiers", "marathon", "half marathon", "triathlon", "game", "match", "bout", "final", "finals",
        "playoff", "playoffs", "semifinal", "semifinals", "semis", "quarterfinal", "quarterfinals", "derby", "double header", "doubleheader", "double-header", "doppelspieltag", "spiel", "finale", "halbfinale",
        "viertelfinale", "tryout", "tryouts", "probetraining", "friendly", "home game", "away game", "league game", "testspiel",
        "freundschaftsspiel", "ligaspiel", "punktspiel", "pokalspiel", "heimspiel", "auswärtsspiel", "dual meet", "duals", "recital"]
    static let moreWorkoutWords = ["front squat", "goblet squat", "split squat", "bulgarian split squat", "bulgarians", "lunge", "nordics",
        "nordic curls", "copenhagen", "face pulls", "leg curls", "leg extensions", "hang cleans", "power cleans", "cleans", "push press",
        "landmine", "farmer carry", "farmer carries", "carries", "pallof", "dead bugs", "russian twists", "hollow hold", "assault bike", "airdyne",
        "skierg", "jump rope", "skipping", "seilspringen", "laufband", "fahrrad", "rudergerät", "rennrad", "geschwommen", "geradelt", "hill sprints",
        "tempo run", "sled", "sled push", "trap bar", "hex bar", "smith machine", "incline bench", "db press", "chin-ups", "pull-ups", "sit-ups"]

    // MARK: Words

    static var head: [String] { list("head", headBuiltIn) }
    static let headBuiltIn = ["head", "concussion", "concussed", "skull", "hit my head", "bumped my head", "banged my head", "head knock",
                       "head injury", "kopf", "gehirnerschütterung", "kopfverletzung", "schädel"]

    static var goalWords: [([String], String)] { keyed(goalWordsBuiltIn, TellLexiconStore.shared.lexicon.goals) }
    static let goalWordsBuiltIn: [([String], String)] = [
        (["faster", "speed", "quicker", "sprint", "first step", "acceleration", "accelerate", "40 time", "40-yard", "forty",
          "schneller", "tempo", "antritt", "beschleunigung", "spritzig"], "acceleration"),
        (["top speed", "max speed", "maximum speed", "endgeschwindigkeit", "höchstgeschwindigkeit"], "maxSpeed"),
        (["stronger", "strength", "strong", "bench more", "squat more", "lift more", "deadlift more", "stärker", "kraft", "kräftiger"], "strength"),
        (["jump", "jumping", "vertical", "dunk", "jump higher", "springen", "sprungkraft", "höher springen"], "verticalJump"),
        (["explosive", "power", "powerful", "explosiv", "schnellkraft"], "power"),
        (["agility", "agile", "change direction", "change of direction", "cutting", "footwork", "wendig", "wendigkeit", "beinarbeit"], "agility"),
        (["repeat sprints", "last the whole game", "not get tired", "conditioning", "gas tank", "in shape", "get in shape", "in better shape",
          "spritzigkeit über das ganze spiel"], "conditioning"),
        (["endurance", "stamina", "fitter", "fitness", "mile time", "run longer", "cardio", "ausdauer", "kondition", "länger laufen"], "aerobicFitness"),
        (["flexible", "flexibility", "mobility", "touch my toes", "beweglich", "beweglichkeit", "dehnen", "gelenkig"], "mobility"),
        (["confidence", "confident", "nervous", "nerves", "pressure", "anxiety", "anxious", "choke", "selbstvertrauen", "selbstbewusst",
          "nervös", "druck", "aufregung"], "confidence"),
        (["focus", "focused", "concentrate", "concentration", "mental", "mentally", "mindset", "konzentration", "konzentrieren", "fokus",
          "kopf frei"], "focus"),
        (["recover", "recovery", "sleep better", "less sore", "erholung", "regeneration", "besser schlafen"], "recovery"),
        (["technique", "skill", "skills", "shooting", "passing", "dribbling", "form", "technik", "schuss", "passen"], "sportSkill"),
    ]

    static var areaWords: [([String], String)] { keyed(areaWordsBuiltIn, TellLexiconStore.shared.lexicon.areas) }
    static let areaWordsBuiltIn: [([String], String)] = [
        (["knee", "knees", "kneecap", "patella", "patellar", "acl", "mcl", "meniscus", "knie", "kniescheibe", "kreuzband", "meniskus"], "knee"),
        (["ankle", "ankles", "foot", "feet", "heel", "heels", "achilles", "toe", "toes", "arch", "plantar", "knöchel", "sprunggelenk", "fuß", "füße",
          "ferse", "achillessehne", "zeh", "zehen", "fußsohle"], "ankle"),
        (["shoulder", "shoulders", "rotator cuff", "collarbone", "labrum", "schulter", "schultern", "schlüsselbein"], "shoulder"),
        // "back" alone is too often "since I got back".
        (["lower back", "upper back", "my back", "the back", "back hurts", "back pain", "back is", "spine", "lumbar", "tailbone",
          "rücken", "kreuz", "wirbelsäule", "lendenwirbel", "steißbein", "bandscheibe"], "back"),
        (["hip", "hips", "groin", "glute", "glutes", "hip flexor", "hip flexors", "adductor", "adductors", "hüfte", "leiste", "gesäß",
          "hüftbeuger", "adduktoren"], "hip"),
        (["neck", "nacken", "hals", "halswirbel"], "neck"),
        (["wrist", "wrists", "elbow", "elbows", "arm", "arms", "hand", "hands", "finger", "fingers", "thumb", "forearm", "forearms", "bicep",
          "biceps", "tricep", "triceps", "handgelenk", "ellbogen", "ellenbogen", "unterarm", "oberarm", "daumen", "hände"], "arm"),
        (["thigh", "hamstring", "hamstrings", "quad", "quads", "calf", "calves", "shin", "shins", "leg", "legs", "it band", "shin splints", "oberschenkel", "wade", "waden", "schienbein", "bein", "beine",
          "beinbeuger", "muskelfaserriss"], "leg"),
        (["stomach", "side", "ribs", "rib", "abs", "oblique", "obliques", "bauch", "rippen", "rippe"], "core"),
        (["chest", "pec", "pecs", "sternum", "brust", "brustbein"], "chest"),
    ]

    static func tokens(_ sentence: String) -> [String] {
        sentence.components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "äöüß")).inverted).filter { !$0.isEmpty }
    }

    /// A word list matches whole words; a phrase with a space matches as text.
    static func containsAny(_ words: [String], _ sentence: String, _ keys: [String]) -> Bool {
        keys.contains { key in key.contains(" ") ? sentence.contains(key) : words.contains(key) }
    }

    /// How a competition went, when the sentence says it: "we won 3-1", "lost
    /// 2:0", "it was a draw", "came 2nd", "wir haben 3:1 gewonnen". A plain "won"
    /// needs a score, a competition word or a team ("we") — "I won a bet" isn't a game.
    static func gameOutcome(_ words: [String], _ sentence: String) -> (outcome: String, score: String?, placement: Int?)? {
        guard !containsAny(words, sentence, ["want", "hope", "will", "gonna", "need", "should", "möchte", "will", "wollen", "if", "wenn"])
        else { return nil }
        var score: String?
        if let match = sentence.range(of: #"\b\d{1,3}\s*[-–:]\s*\d{1,3}\b"#, options: .regularExpression) {
            score = sentence[match].replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ":", with: "–").replacingOccurrences(of: "-", with: "–")
        }
        var placement: Int?
        // "Got 2nd", "took 3rd place" — but "got 30 minutes" is time, not a place: got/took need the ordinal.
        if let match = sentence.range(of: #"\b(came|finished|placed|wurde|wurden|platz)\s+(\d{1,2})(st|nd|rd|th|\.)?(?!\s*(min|minutes|hours|push|reps|sets|points|km|miles))"#, options: .regularExpression)
            ?? sentence.range(of: #"\b(got|took)\s+(\d{1,2})(st|nd|rd|th)\b"#, options: .regularExpression),
           let number = sentence[match].split(separator: " ").last.map({ String($0).filter(\.isNumber) }).flatMap({ Int($0) }), number > 0 {
            placement = number
        } else if let match = sentence.range(of: #"\b(\d{1,2})(st|nd|rd|th)\s+place\b"#, options: .regularExpression),
                  let number = Int(sentence[match].prefix { $0.isNumber }), number > 0 {
            placement = number
        }
        let team = containsAny(words, sentence, ["we", "wir", "team", "us"]) || competitionWord(words, sentence) != nil || score != nil
        if let placement { return (placement == 1 && containsAny(words, sentence, ["won"]) ? "win" : "placed", score, placement) }
        if containsAny(words, sentence, ["draw", "tied", "tie", "unentschieden", "remis"]) && (team || containsAny(words, sentence, ["it", "was"])) {
            return ("draw", score, nil)
        }
        if sentence.contains("beat us") || sentence.contains("they beat") || sentence.contains("they won") { return ("loss", score, nil) }
        if containsAny(words, sentence, ["won", "gewonnen", "beat", "geschlagen", "siegten"]) && team { return ("win", score, nil) }
        if containsAny(words, sentence, ["lost", "verloren", "losing", "defeated"]) && team
            && !containsAny(words, sentence, ["weight", "kilos", "kg", "pounds", "lbs", "phone", "keys", "shoes", "focus", "track", "gewicht"]) {
            return ("loss", score, nil)
        }
        return nil
    }

    /// How the athlete said they played: 5 great … 2 poorly; nil when they didn't say.
    static func playedRating(_ words: [String], _ sentence: String) -> Int? {
        if containsAny(words, sentence, ["best game", "played great", "played amazing", "played really well", "career high", "man of the match",
                                         "mvp", "hat trick", "hattrick", "super gespielt", "richtig gut gespielt"]) { return 5 }
        if containsAny(words, sentence, ["played well", "played good", "played solid", "scored", "i scored", "assist", "assists", "gut gespielt", "tor geschossen"]) { return 4 }
        if containsAny(words, sentence, ["played bad", "played badly", "played poorly", "played terrible", "played awful", "worst game",
                                         "schlecht gespielt", "mies gespielt"]) { return 2 }
        if containsAny(words, sentence, ["played okay", "played ok", "played alright", "played fine", "okay gespielt"]) { return 3 }
        return nil
    }

    static func competitionWord(_ words: [String], _ sentence: String) -> CompetitionWord? {
        if containsAny(words, sentence, list("tournament", ["tournament", "tourney", "turnier", "cup", "championship", "championships", "meisterschaft", "meisterschaften",
                                         "invitational", "regionals", "sectionals", "districts", "state finals", "state championship", "nationals",
                                         "jamboree", "showcase", "pokal", "pokalspiel", "conference championship"])) { return .tournament }
        // "meet with my coach", "meet up": not a competition.
        let socialMeet = sentence.contains("meet with") || sentence.contains("meet up") || sentence.contains("meet my") || sentence.contains("to meet")
        if containsAny(words, sentence, list("meet", ["race", "regatta", "rennen", "wettkampf", "competition", "lauf", "contest", "wettbewerb", "horse show",
                                         "time trial", "heats", "qualifier", "qualifiers", "marathon", "half marathon", "triathlon", "state meet",
                                         "dual meet", "duals", "recital", "combine"]))
            || (!socialMeet && containsAny(words, sentence, ["meet"])) { return .meet }
        // "Finals" at school are exams, not a final.
        let schoolFinals = containsAny(words, sentence, ["finals", "final"]) && containsAny(words, sentence, ["exam", "exams", "school", "week", "study", "studying",
            "class", "classes", "history", "math", "english", "science", "chemistry", "biology", "physics", "spanish", "french", "test"])
        if schoolFinals { return nil }
        if containsAny(words, sentence, list("game", ["game", "match", "bout", "final", "finals", "playoff", "playoffs", "semifinal", "semifinals", "semis",
                                         "quarterfinal", "quarterfinals", "derby", "double header", "doubleheader", "double-header", "doppelspieltag", "spiel", "finale", "halbfinale", "viertelfinale", "tryout", "tryouts",
                                         "probetraining", "friendly", "home game", "away game", "league game", "testspiel", "freundschaftsspiel",
                                         "ligaspiel", "punktspiel", "heimspiel", "auswärtsspiel", "two games", "2 games", "3 games", "three games", "zwei spiele", "2 spiele"]))
            || TellGuard.saysWePlay(sentence) { return .game }
        return nil
    }

    static func mentionsPain(_ sentence: String, _ words: [String]) -> Bool {
        // "a pain in the neck" for school, "no pain": not pain.
        guard !containsAny(words, sentence, ["no pain", "pain free", "pain-free", "keine schmerzen", "schmerzfrei", "doesn't hurt", "don't hurt",
                                             "tut nicht weh", "nicht mehr weh"]) else { return false }
        return containsAny(words, sentence, painWords)
    }

    static func painAreas(_ words: [String], _ sentence: String) -> [String] {
        areaWords.filter { containsAny(words, sentence, $0.0) }.map(\.1)
    }

    static func painLevel(_ sentence: String) -> String {
        let little = ["a bit", "a little", "slightly", "slight", "bit sore", "kinda", "kind of", "minor", "barely", "mild", "a tiny bit",
                      "leicht", "etwas", "bisschen", "ein wenig", "zwickt", "kaum"]
        let lot = ["really", "a lot", "very", "badly", "so much", "super", "extremely", "terrible", "awful", "unbearable", "killing me", "can't walk",
                   "cannot walk", "can't move", "can't put weight", "limping", "torn", "tore", "dislocated", "swollen", "sharp",
                   "stark", "sehr", "extrem", "kann nicht laufen", "humple", "höllisch", "richtig"]
        if lot.contains(where: sentence.contains) { return "lot" }
        if little.contains(where: sentence.contains) { return "little" }
        return "some"
    }

    /// "vs Central", "against the Hawks", "gegen Bayern" → "vs. Central".
    static func opponent(_ sentence: String) -> String? {
        for marker in ["against ", "vs. ", "vs ", "versus ", "gegen "] {
            guard let range = sentence.range(of: marker) else { continue }
            let rest = sentence[range.upperBound...]
            let stop = ["on", "at", "this", "next", "tomorrow", "today", "am", "um", "morgen", "heute", "nächsten", "nächste", "and", "und"]
            var name: [String] = []
            for word in rest.split(separator: " ").map(String.init) {
                let clean = word.trimmingCharacters(in: .punctuationCharacters)
                if clean.isEmpty || stop.contains(clean) || clean.first?.isNumber == true || name.count == 3 { break }
                name.append(clean)
            }
            if !name.isEmpty { return "vs. " + name.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ") }
        }
        return nil
    }

    static func forDays(_ sentence: String) -> Int? {
        let patterns = [#"for (\d+) days?"#, #"(\d+) days?"#, #"für (\d+) tage?"#, #"(\d+) tage?"#]
        for pattern in patterns {
            if let match = sentence.range(of: pattern, options: .regularExpression) {
                let digits = sentence[match].filter(\.isNumber)
                if let days = Int(digits), (1...30).contains(days) { return days }
            }
        }
        if sentence.contains("for a week") || sentence.contains("eine woche") { return 7 }
        return nil
    }

    // MARK: Dates and times

    struct FoundDate { let day: Date }

    static let weekdays: [(names: [String], number: Int)] = [
        (["sunday", "sun", "sonntag", "so"], 1), (["monday", "mon", "montag", "mo"], 2), (["tuesday", "tue", "tues", "dienstag", "di"], 3),
        (["wednesday", "wed", "mittwoch", "mi"], 4), (["thursday", "thu", "thurs", "donnerstag", "do"], 5),
        (["friday", "fri", "freitag", "fr"], 6), (["saturday", "sat", "samstag", "sa", "sonnabend"], 7),
    ]

    static let months: [(names: [String], number: Int)] = [
        (["jan", "january", "januar", "jänner"], 1), (["feb", "february", "februar"], 2), (["mar", "march", "märz"], 3),
        (["apr", "april"], 4), (["may", "mai"], 5), (["jun", "june", "juni"], 6), (["jul", "july", "juli"], 7),
        (["aug", "august"], 8), (["sep", "sept", "september"], 9), (["oct", "october", "okt", "oktober"], 10),
        (["nov", "november"], 11), (["dec", "december", "dez", "dezember"], 12),
    ]

    static func findDate(_ sentence: String, words: [String], now: Date, calendar: Calendar, monthFirst: Bool = false) -> FoundDate? {
        let today = calendar.startOfDay(for: now)
        func add(_ days: Int) -> Date { calendar.date(byAdding: .day, value: days, to: today) ?? today }
        if containsAny(words, sentence, ["day after tomorrow", "übermorgen"]) { return FoundDate(day: add(2)) }
        // "heute morgen" is this morning; "morgen" alone is tomorrow.
        if containsAny(words, sentence, ["today", "tonight", "heute", "this morning", "this afternoon", "this evening", "later today",
                                         "right now", "heute früh", "heute abend", "heute nachmittag"]) { return FoundDate(day: today) }
        if containsAny(words, sentence, ["tomorrow", "morgen"]) { return FoundDate(day: add(1)) }
        if let match = sentence.range(of: #"in (\d+) (days?|tagen)"#, options: .regularExpression),
           let days = Int(sentence[match].filter(\.isNumber)), days <= 120 {
            return FoundDate(day: add(days))
        }
        // "In 2 weeks", "in zwei Wochen" (number words are digits by now), "in a week".
        if let match = sentence.range(of: #"in (\d+) (weeks?|wochen)"#, options: .regularExpression),
           let weeks = Int(sentence[match].filter(\.isNumber)), weeks <= 16 {
            return FoundDate(day: add(7 * weeks))
        }
        if containsAny(words, sentence, ["in a week", "in einer woche", "a week from now"]) { return FoundDate(day: add(7)) }
        // 24.11. / 24/11 / 24.11.2026 — and 11/24 where the month comes first.
        if let match = sentence.range(of: #"\b(\d{1,2})[./](\d{1,2})(?:[./](\d{2,4}))?"#, options: .regularExpression) {
            let text = sentence[match]
            let parts = text.split(whereSeparator: { $0 == "." || $0 == "/" }).compactMap { Int($0) }
            if parts.count >= 2 {
                // Dots are always day first (24.11.); a slash follows the locale,
                // unless one of the numbers can only be the day (11/24, 24/11).
                var swap = monthFirst && text.contains("/")
                if parts[0] > 12 { swap = false } else if parts[1] > 12 { swap = true }
                let (d, m) = swap ? (parts[1], parts[0]) : (parts[0], parts[1])
                if let date = upcoming(day: d, month: m, year: parts.count > 2 ? parts[2] : nil, now: today, calendar: calendar) {
                    return FoundDate(day: date)
                }
            }
        }
        // "24 nov", "nov 24", "24th of november", "am 24. november"
        for (names, month) in months {
            for name in names where words.contains(name) {
                guard let index = words.firstIndex(of: name) else { continue }
                let neighbours = [index - 1, index + 1, index - 2].filter { words.indices.contains($0) }
                for n in neighbours {
                    let digits = words[n].filter(\.isNumber)
                    if let day = Int(digits), (1...31).contains(day),
                       let date = upcoming(day: day, month: month, year: nil, now: today, calendar: calendar) {
                        return FoundDate(day: date)
                    }
                }
            }
        }
        // "first week of December", "Anfang Dezember", "mid January", "Ende März", "in December".
        if let date = monthPhrase(sentence, words: words, today: today, calendar: calendar) { return FoundDate(day: date) }
        // "After the holidays / Christmas / New Year", "nach den Ferien": the first school week of January.
        let afterWinter = ["after the holidays", "after the christmas", "after christmas", "after new year", "after the new year", "after the winter break",
                           "nach den ferien", "nach den weihnachtsferien", "nach weihnachten", "nach neujahr", "nach silvester"]
        if afterWinter.contains(where: sentence.contains) {
            let month = calendar.component(.month, from: today)
            if month >= 10 || month == 1, let date = upcoming(day: 7, month: 1, year: nil, now: today, calendar: calendar) {
                return FoundDate(day: date)
            }
        }
        if containsAny(words, sentence, ["christmas", "weihnachten"]),
           let date = upcoming(day: 24, month: 12, year: nil, now: today, calendar: calendar) {
            return FoundDate(day: date)
        }
        // "next week" (exams): the Monday of next week.
        if containsAny(words, sentence, ["next week", "nächste woche", "nächsten woche", "kommende woche"]) {
            let start = calendar.dateInterval(of: .weekOfYear, for: add(7))?.start ?? add(7)
            return FoundDate(day: start)
        }
        if containsAny(words, sentence, ["this week", "diese woche"]) { return FoundDate(day: today) }
        if containsAny(words, sentence, ["weekend", "wochenende"]) {
            return FoundDate(day: nextWeekday(7, after: today, skipThisWeek: containsAny(words, sentence, ["next weekend", "nächstes wochenende", "nächsten wochenende"]), calendar: calendar))
        }
        // Weekday names ("on saturday", "next friday", "am samstag").
        let skip = containsAny(words, sentence, ["next", "nächsten", "nächste", "nächstes", "kommenden"])
        for (names, number) in weekdays {
            // Two-letter German abbreviations are too ambiguous unless followed by a dot ("Sa.").
            // "sat" and "sun" are words too ("I sat out", "in the sun"): only after
            // on / this / next / until, or with a dot ("Sat.").
            let usable = names.filter { name in
                if name.count <= 2 { return sentence.contains("\(name).") }
                if name == "sat" || name == "sun" {
                    return sentence.contains("\(name).") || ["on", "this", "next", "until", "till", "by"].contains { sentence.contains("\($0) \(name)") }
                }
                return true
            }
            if usable.contains(where: { words.contains($0) }) {
                return FoundDate(day: nextWeekday(number, after: today, skipThisWeek: skip, calendar: calendar))
            }
        }
        return nil
    }

    /// A month with a "which part" word: "first week of december" → 1 Dec,
    /// "mid january" → 15 Jan, "end of march" / "ende märz" → last week,
    /// "in december" / "im dezember" → 1 Dec. Only full month names
    /// ("may" alone is too often the verb).
    static func monthPhrase(_ sentence: String, words: [String], today: Date, calendar: Calendar) -> Date? {
        for (names, month) in months {
            for name in names where name.count >= 4 || name == "mai" {
                guard words.contains(name) else { continue }
                let parts: [([String], Int)] = [
                    (["first week of", "1st week of", "beginning of", "start of", "early", "anfang", "erste woche im", "ersten woche im", "erste \(name)woche", "ersten \(name)woche", "anfang des"], 1),
                    (["second week of", "2nd week of", "zweite woche im", "zweiten woche im"], 8),
                    (["mid", "mid-", "middle of", "mitte", "third week of", "3rd week of", "dritte woche im", "dritten woche im"], 15),
                    (["last week of", "fourth week of", "end of", "late", "ende", "letzte woche im", "letzten woche im"], 22),
                ]
                var day: Int?
                for (markers, value) in parts where markers.contains(where: { sentence.contains("\($0) \(name)") || sentence.contains("\($0)\(name)") }) {
                    day = value
                    break
                }
                if day == nil && name != "mai" && ["in \(name)", "im \(name)", "from \(name)", "ab \(name)", "starting \(name)", "until \(name)", "bis \(name)"].contains(where: sentence.contains) { day = 1 }
                if day == nil && name == "mai" && sentence.contains("im mai") { day = 1 }
                guard let start = day else { continue }
                // A month already under way ("end of November" in November) is this year's.
                let thisYear = calendar.component(.year, from: today)
                if let date = calendar.date(from: DateComponents(year: thisYear, month: month, day: start)),
                   calendar.component(.month, from: today) == month, date >= today || start > 1 { return max(date, today) }
                return upcoming(day: start, month: month, year: nil, now: today, calendar: calendar)
            }
        }
        return nil
    }

    /// The next such weekday from today (today counts); "next Friday" means the one after this week's.
    static func nextWeekday(_ weekday: Int, after today: Date, skipThisWeek: Bool, calendar: Calendar) -> Date {
        let current = calendar.component(.weekday, from: today)
        var ahead = (weekday - current + 7) % 7
        // "Next Friday" on a Wednesday is the one after this week's. "Next Tuesday" on a Wednesday is simply the coming one:
        // this week's is over (it used to land a week late).
        if skipThisWeek {
            let inThisWeek = calendar.date(byAdding: .day, value: ahead, to: today).map { calendar.isDate($0, equalTo: today, toGranularity: .weekOfYear) } ?? true
            if inThisWeek { ahead += 7 }
        }
        return calendar.date(byAdding: .day, value: ahead, to: today) ?? today
    }

    static func upcoming(day: Int, month: Int, year: Int?, now: Date, calendar: Calendar) -> Date? {
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        let thisYear = calendar.component(.year, from: now)
        var full = year.map { $0 < 100 ? 2000 + $0 : $0 } ?? thisYear
        guard var date = calendar.date(from: DateComponents(year: full, month: month, day: day)) else { return nil }
        if year == nil && date < now {
            full += 1
            date = calendar.date(from: DateComponents(year: full, month: month, day: day)) ?? date
        }
        return date
    }

    /// "at 4pm", "at 16:30", "um 16 uhr", "um 9:30" → (hour, minute).
    static func findTime(_ sentence: String) -> (Int, Int)? {
        if let match = sentence.range(of: #"(\bat\b|\bum\b|@)\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm|uhr)?\b"#, options: .regularExpression) {
            let text = String(sentence[match])
            let numbers = text.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
            guard var hour = numbers.first, hour <= 23 else { return nil }
            let minute = numbers.count > 1 ? numbers[1] : 0
            if text.hasSuffix("pm"), hour < 12 { hour += 12 }
            if text.hasSuffix("am"), hour == 12 { hour = 0 }
            // "at 4" with no am/pm in the afternoon range of sport: 1–7 means pm.
            if !text.hasSuffix("am") && !text.hasSuffix("pm") && !text.hasSuffix("uhr") && (1...7).contains(hour) { hour += 12 }
            guard minute < 60 else { return nil }
            return (hour, minute)
        }
        // "Match Saturday 4pm": the am/pm says it is a time without an "at".
        if let match = sentence.range(of: #"\b\d{1,2}(:\d{2})?\s*(am|pm)\b"#, options: .regularExpression) { return findTime("at " + sentence[match]) }
        return nil
    }

    static func dedupe(_ proposals: [Proposal]) -> [Proposal] {
        var out: [Proposal] = []
        for p in proposals where !out.contains(p) {
            // "Practice was brutal. Tons of sprints…": one report for the day.
            if case .training(let day, let qualities, let level) = p,
               let index = out.firstIndex(where: { if case .training(let d, _, _) = $0 { d == day } else { false } }),
               case .training(_, let earlier, let earlierLevel) = out[index] {
                var merged = earlier
                for q in qualities where !merged.contains(q) { merged.append(q) }
                if max(level, earlierLevel) >= 2 { merged.removeAll { $0 == "lowRunning" } }
                out[index] = .training(day: day, qualities: merged, level: max(level, earlierLevel))
                continue
            }
            // Fatigue for the same day and regions: the stronger word.
            if case .fatigue(let day, let regions, let level) = p,
               let index = out.firstIndex(where: { if case .fatigue(let d, let r, _) = $0 { d == day && r == regions } else { false } }),
               case .fatigue(_, _, let earlier) = out[index] {
                out[index] = .fatigue(day: day, regions: regions, level: max(level, earlier))
                continue
            }
            out.append(p)
        }
        return out
    }
}
