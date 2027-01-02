import Foundation
#if canImport(FoundationModels) && os(iOS) && !APP_EXTENSION
import FoundationModels
#endif

/// Waits for an answer, but never longer than the limit: then nil. Work that doesn't stop when asked goes on unseen and its
/// late answer is dropped (a task group would wait for it, however long it takes).
enum TimeLimit {
    static func run<T: Sendable>(_ limit: Duration, _ work: @escaping @Sendable () async -> T?) async -> T? {
        let (stream, answer) = AsyncStream.makeStream(of: T?.self)
        let job = Task { answer.yield(await work()); answer.finish() }
        let clock = Task { try? await Task.sleep(for: limit); answer.yield(nil); answer.finish() }
        defer { job.cancel(); clock.cancel() }
        for await first in stream { return first }
        return nil
    }
}

/// "Tell ATHLE" with real language understanding: Apple's on-device
/// language model reads what the athlete wrote and lists the changes. The
/// text never leaves the phone. On phones without Apple Intelligence (or with
/// it switched off) `TellParser`'s rules read it instead.
///
/// The model only proposes; everything it returns is checked here (known
/// kinds, real dates near today, known body areas and goals) and the athlete
/// still confirms each change. The rules always run too, so a knock to the
/// head or sharp pain is never missed.
enum TellModelReader {
    static var isAvailable: Bool {
        #if canImport(FoundationModels) && os(iOS) && !APP_EXTENSION
        if #available(iOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    /// Nil when the model isn't there or couldn't read it (the rules' result stands).
    static func read(_ text: String, now: Date = .now, calendar: Calendar = .current) async -> TellParser.Result? {
        #if canImport(FoundationModels) && os(iOS) && !APP_EXTENSION
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable {
            return await ModelReading.read(text, now: now, calendar: calendar)
        }
        #endif
        return nil
    }

    /// The model's items, checked and turned into proposals. Foundation-only
    /// so the rules for what counts stay in one readable place.
    struct Item {
        var kind: String
        var day: String
        var time: String
        var days: Int
        var areas: [String]
        var level: String
        var goals: [String]
        var opponent: String
        var words: String
        /// What a workout trained, or which body parts feel tired, in the athlete's words.
        var parts: [String] = []
        /// What practice was made of (sprinting, conditioning, jumping, skill, lowRunning).
        var qualities: [String] = []
        /// easy, normal or hard.
        var effort: String = ""
        var minutes: Int = 0
        var equipment: [String] = []
    }

    static let kinds = ["game", "tournament", "race", "pain", "headKnock", "examWeek", "sick", "travel", "holiday", "noGym", "practiceOff", "practiceOn",
                        "preSeasonStart", "seasonStart", "seasonEnd", "goals", "tired", "practiceReport", "ownWorkout", "equipment",
                        "timeAvailable", "notUnderstood"]
    static let areas = ["head", "neck", "shoulder", "chest", "arm", "back", "core", "hip", "leg", "knee", "ankle"]
    static let goals = ["acceleration", "maxSpeed", "agility", "strength", "power", "verticalJump", "conditioning", "aerobicFitness",
                        "mobility", "sportSkill", "recovery", "confidence", "focus"]

    static func proposals(from items: [Item], rules: TellParser.Result, now: Date, calendar: Calendar) -> TellParser.Result {
        let today = calendar.startOfDay(for: now)
        let format = DateFormatter()
        format.calendar = calendar
        format.timeZone = calendar.timeZone
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        func day(_ text: String) -> Date? {
            guard let date = format.date(from: text.trimmingCharacters(in: .whitespaces)) else { return nil }
            let start = calendar.startOfDay(for: date)
            // A real day near now: a week back at most, about a year ahead at most.
            guard let earliest = calendar.date(byAdding: .day, value: -7, to: today),
                  let latest = calendar.date(byAdding: .day, value: 400, to: today),
                  start >= earliest, start <= latest else { return nil }
            return start
        }

        var out: [TellParser.Proposal] = []
        var goals: [String] = []
        var unread: [String] = []
        for item in items {
            let when = day(item.day)
            switch item.kind {
            case "game", "tournament", "race":
                guard let date = when else { unread.append(item.words); continue }
                var at = date
                var hasTime = false
                let parts = item.time.split(separator: ":").compactMap { Int($0) }
                if parts.count == 2, (0...23).contains(parts[0]), (0...59).contains(parts[1]),
                   let timed = calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: date) {
                    at = timed
                    hasTime = true
                }
                let kind: TellParser.CompetitionWord = item.kind == "game" ? .game : item.kind == "tournament" ? .tournament : .meet
                let name = item.opponent.trimmingCharacters(in: .whitespacesAndNewlines)
                out.append(.competition(date: at, kind: kind, note: name.isEmpty ? nil : "vs. \(name)", hasTime: hasTime))
            case "pain":
                let known = item.areas.filter { areas.contains($0) && $0 != "head" }
                guard !known.isEmpty else { unread.append(item.words); continue }
                out.append(.pain(areas: known, level: ["little", "some", "lot"].contains(item.level) ? item.level : "some"))
            case "headKnock":
                out.append(.headKnock)
            case "examWeek":
                out.append(.examWeek(when ?? today))
            case "sick", "travel", "holiday":
                let fallback = item.kind == "sick" ? 2 : item.kind == "travel" ? 1 : 7
                out.append(.dayStatus(item.kind, from: when ?? today, days: (1...30).contains(item.days) ? item.days : fallback))
            case "noGym":
                out.append(.noGym(from: when ?? today, days: (1...30).contains(item.days) ? item.days : 1))
            case "practiceOff", "practiceOn":
                guard let date = when else { unread.append(item.words); continue }
                out.append(.practice(from: date, days: (1...30).contains(item.days) ? item.days : 1, happening: item.kind == "practiceOn"))
            case "preSeasonStart", "seasonStart", "seasonEnd":
                guard let date = when else { unread.append(item.words); continue }
                out.append(.season(item.kind == "preSeasonStart" ? "pre" : item.kind == "seasonStart" ? "in" : "end", from: date))
            case "goals":
                for goal in item.goals where self.goals.contains(goal) && !goals.contains(goal) { goals.append(goal) }
            // The shared context (AthleteContext): checked through the same word lists the rules use.
            case "tired":
                let text = item.parts.joined(separator: ", ").lowercased()
                let regions = TellParser.regionWords.filter { TellParser.containsAny(TellParser.tokens(text), text, $0.0) }.map(\.1)
                guard !regions.isEmpty else { unread.append(item.words); continue }
                let level = item.level == "little" ? 1 : item.level == "lot" ? 3 : 2
                out.append(.fatigue(day: when ?? today, regions: regions, level: level))
            case "practiceReport":
                let qualities = item.qualities.filter { ["sprinting", "conditioning", "jumping", "skill", "lowRunning"].contains($0) }
                let level = item.effort == "hard" ? 3 : item.effort == "easy" ? 1 : 2
                guard !qualities.isEmpty || level != 2 else { unread.append(item.words); continue }
                out.append(.training(day: min(when ?? today, today), qualities: qualities, level: level))
            case "ownWorkout":
                let parts = TellParser.workoutParts(item.parts.joined(separator: ", ").lowercased())
                let level = item.effort == "hard" ? 3 : item.effort == "easy" ? 1 : 2
                out.append(.workout(day: min(when ?? today, today), patterns: parts.patterns, qualities: parts.qualities, names: parts.names,
                                    level: level, minutes: (5...240).contains(item.minutes) ? item.minutes : nil))
            case "equipment":
                let text = item.equipment.joined(separator: ", ").lowercased()
                let tags = TellParser.equipmentTags(TellParser.tokens(text), text)
                guard !tags.isEmpty else { unread.append(item.words); continue }
                out.append(.equipment(from: when ?? today, days: (1...30).contains(item.days) ? item.days : 1, tags: tags))
            case "timeAvailable":
                guard (5...180).contains(item.minutes) else { unread.append(item.words); continue }
                out.append(.time(day: when ?? today, minutes: item.minutes))
            default:
                if !item.words.isEmpty { unread.append(item.words) }
            }
        }
        if !goals.isEmpty { out.append(.goals(Array(goals.prefix(3)))) }
        // Safety never depends on the model: the rules' head knock and pain warnings stay.
        if rules.proposals.contains(.headKnock), !out.contains(.headKnock) { out.append(.headKnock) }
        // A head knock only the model saw: when the rules read "no concussion" or something else about the head, theirs counts.
        if !rules.proposals.contains(.headKnock), rules.asks.contains(.headHit) || rules.notes.contains(.clearedElsewhere) { out.removeAll { $0 == .headKnock } }
        // Pain is merged by place: every area the rules read stays, once, with the higher level; the model may add a place.
        out = mergingPain(out, rules: rules)
        // A sentence the rules left out on purpose could mean the reverse, and a moved game is handled on its own: the
        // model's reading of the plan is then used only where the rules read the same thing on the same day.
        if !rules.unsure.isEmpty || !rules.moves.isEmpty || !rules.off.isEmpty || rules.emergency || rules.support {
            out.removeAll { proposal in planned(proposal) && !rules.proposals.contains { sameThing($0, proposal, calendar) } }
            for proposal in rules.proposals where planned(proposal) && !out.contains(where: { sameThing($0, proposal, calendar) }) { out.append(proposal) }
        }
        // After fainting or chest pain nothing adds training, whoever read it.
        if rules.emergency || rules.support {
            out.removeAll { proposal in
                switch proposal {
                case .training, .workout, .time, .gameReport, .goals: !rules.proposals.contains(proposal)
                default: false
                }
            }
        }
        // No gym and practice changes the rules read are kept when the model missed them.
        let awayDays = out.contains { if case .dayStatus(let kind, _, _) = $0 { kind != "sick" } else { false } }
        let modelNoGym = out.contains { if case .noGym = $0 { true } else { false } }
        let modelPractice = out.contains { if case .practice = $0 { true } else { false } }
        for proposal in rules.proposals {
            switch proposal {
            case .noGym where !modelNoGym && !awayDays: out.append(proposal)
            case .practice where !modelPractice: out.append(proposal)
            // The shared context: the rules' reading where the model read none of that kind.
            case .fatigue where !out.contains(where: { if case .fatigue = $0 { true } else { false } }): out.append(proposal)
            case .training where !out.contains(where: { if case .training = $0 { true } else { false } }): out.append(proposal)
            case .practiceDays where !out.contains(where: { if case .practiceDays = $0 { true } else { false } }): out.append(proposal)
            case .workout where !out.contains(where: { if case .workout = $0 { true } else { false } }): out.append(proposal)
            case .equipment where !out.contains(where: { if case .equipment = $0 { true } else { false } }): out.append(proposal)
            case .time where !out.contains(where: { if case .time = $0 { true } else { false } }): out.append(proposal)
            case .result where !out.contains(where: { if case .result = $0 { true } else { false } }): out.append(proposal)
            // Kinds only the rules read (days off, push-ups, a cancelled competition, well again): always kept.
            case .busy, .focus, .pushUps, .competitionOff, .wellAgain, .backHome, .examsOver, .gameReport, .fatigueOver, .teamLifts, .teamLift, .practiceAhead: if !out.contains(proposal) { out.append(proposal) }
            default: break
            }
        }
        // "Not sick anymore" is never a sick day; a cancelled game is never added again.
        if rules.proposals.contains(.wellAgain) {
            out.removeAll { if case .dayStatus("sick", _, _) = $0 { true } else { false } }
        }
        // "Back from vacation" is never a new one.
        if rules.proposals.contains(.backHome) {
            out.removeAll { if case .dayStatus(let kind, _, _) = $0 { kind != "sick" } else { false } }
        }
        // "Exams are over" is never a new exam week.
        if rules.proposals.contains(where: { if case .examsOver = $0 { true } else { false } }) {
            out.removeAll { if case .examWeek = $0 { true } else { false } }
        }
        let off = rules.proposals.compactMap { if case .competitionOff(let date) = $0 { calendar.startOfDay(for: date) } else { nil } }
        if !off.isEmpty {
            out.removeAll { if case .competition(let date, _, _, _) = $0 { off.contains(calendar.startOfDay(for: date)) } else { false } }
        }
        // What a game was like is never a practice; practice every Tuesday is not only next Tuesday.
        for proposal in rules.proposals {
            if case .gameReport(let day, _, _) = proposal { out.removeAll { if case .training(let other, _, _) = $0 { calendar.isDate(other, inSameDayAs: day) } else { false } } }
            // A team lift is no practice and no workout of the athlete's own.
            switch proposal {
            case .teamLifts, .teamLift: out.removeAll { switch $0 { case .practice(_, _, true), .practiceDays, .workout: true; default: false } }
            case .practiceAhead(let day, _): out.removeAll { if case .practice(let other, 1, true) = $0 { calendar.isDate(other, inSameDayAs: day) } else { false } }
            default: break
            }
            if case .practiceDays = proposal { out.removeAll { if case .practice(_, _, true) = $0 { true } else { false } } }
            // "Not sore anymore" is not tired.
            if case .fatigueOver(let regions) = proposal { out.removeAll { if case .fatigue(_, let tired, _) = $0 { tired.allSatisfy(regions.contains) } else { false } } }
        }
        // Push-ups alone aren't a workout too (the rules leave it out; the model may not).
        if rules.proposals.contains(where: { if case .pushUps = $0 { true } else { false } }),
           !rules.proposals.contains(where: { if case .workout = $0 { true } else { false } }) {
            out.removeAll { if case .workout(_, _, _, let names, _, _) = $0 { names.allSatisfy { TellParser.PushUpWords.contains($0) } } else { false } }
        }
        var seen: [TellParser.Proposal] = []
        for p in out where !seen.contains(p) { seen.append(p) }
        // Questions, moves and everything the rules left out or asked travel with the model's reading; an ask the model
        // answered (it found the place, the day) is gone.
        var result = rules
        result.proposals = seen
        result.guessedEffort = rules.guessedEffort.filter(seen.contains)
        result.safety = rules.safety ?? (seen.contains(.headKnock) ? TellSafety.head : nil)
        var left = unread.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        for line in rules.unsure where !left.contains(where: { $0.lowercased() == line.lowercased() }) { left.append(line) }
        result.unread = rules.support ? [] : left
        result.asks = rules.asks.filter { ask in
            switch ask {
            case .painPlace: !seen.contains { if case .pain = $0 { true } else { false } }
            case .tiredPlace: !seen.contains { if case .fatigue = $0 { true } else { false } }
            // The words leave the day open ("a game next week"): a model that names one has guessed it.
            case .gameDay(_, _, _, _, let among): !among.isEmpty || !seen.contains { if case .competition = $0 { true } else { false } }
            case .seasonDay: !seen.contains { if case .season = $0 { true } else { false } }
            case .headHit, .finals: true
            case .lessToday: !seen.contains { switch $0 { case .time, .busy, .dayStatus, .headKnock, .fatigue, .focus: true; default: false } }
            }
        }
        // School or sport is the athlete's to say: neither is taken from the model.
        for case .finals(let days, _, _, _) in result.asks {
            result.proposals.removeAll {
                switch $0 {
                case .competition(let date, _, _, _): days.contains { calendar.isDate($0, inSameDayAs: date) }
                case .examWeek: true
                default: false
                }
            }
        }
        for case .gameDay(_, _, _, _, let among) in result.asks where !among.isEmpty {
            result.proposals.removeAll { if case .competition(let date, _, _, _) = $0 { among.contains { calendar.isDate($0, inSameDayAs: date) } } else { false } }
        }
        result.needs = rules.needs.filter { need in
            switch need.kind {
            case .whatWasTrained: !seen.contains { if case .workout(_, _, _, let names, _, _) = $0 { !names.isEmpty } else { false } }
            case .minutesNow: !seen.contains { if case .time = $0 { true } else { false } }
            case .newGameDay: true
            }
        }
        // An empty workout is asked about, never saved as nothing.
        result.proposals.removeAll { if case .workout(_, let patterns, let qualities, let names, _, let minutes) = $0 { patterns.isEmpty && qualities.isEmpty && names.isEmpty && minutes == nil } else { false } }
        return result
    }

    /// The kinds that change the days of the plan.
    private static func planned(_ proposal: TellParser.Proposal) -> Bool {
        switch proposal {
        case .practice, .competition, .competitionOff, .dayStatus, .examWeek, .examsOver, .busy: true
        default: false
        }
    }

    /// The same kind of change on the same day, whatever the opponent, time or length was read as.
    static func sameThing(_ a: TellParser.Proposal, _ b: TellParser.Proposal, _ calendar: Calendar) -> Bool {
        switch (a, b) {
        case (.practice(let x, _, let on), .practice(let y, _, let other)): on == other && calendar.isDate(x, inSameDayAs: y)
        case (.competition(let x, _, _, _), .competition(let y, _, _, _)): calendar.isDate(x, inSameDayAs: y)
        case (.competitionOff(let x), .competitionOff(let y)): calendar.isDate(x, inSameDayAs: y)
        case (.dayStatus(let kind, let x, _), .dayStatus(let other, let y, _)): kind == other && calendar.isDate(x, inSameDayAs: y)
        case (.examWeek(let x), .examWeek(let y)): calendar.isDate(x, inSameDayAs: y)
        case (.busy(let x, _), .busy(let y, _)): calendar.isDate(x, inSameDayAs: y)
        default: a == b
        }
    }

    private static func mergingPain(_ proposals: [TellParser.Proposal], rules: TellParser.Result) -> [TellParser.Proposal] {
        let order = ["little", "some", "lot"]
        var levels: [(area: String, level: String)] = []
        func add(_ areas: [String], _ level: String) {
            for area in areas {
                if let index = levels.firstIndex(where: { $0.area == area }) {
                    if (order.firstIndex(of: level) ?? 1) > (order.firstIndex(of: levels[index].level) ?? 1) { levels[index].level = level }
                } else { levels.append((area, level)) }
            }
        }
        // The rules' level first: they read the athlete's words, the model only guesses "some" when none was said.
        for case .pain(let areas, let level) in rules.proposals { add(areas, level) }
        let known = levels.map(\.area)
        for case .pain(let areas, let level) in proposals { add(areas.filter { !known.contains($0) }, level) }
        var out: [TellParser.Proposal] = []
        var placed = false
        for proposal in proposals {
            guard case .pain = proposal else { out.append(proposal); continue }
            if !placed { out += grouped(levels); placed = true }
        }
        return placed ? out : out + grouped(levels)
    }

    /// Areas with the same level on one row.
    private static func grouped(_ levels: [(area: String, level: String)]) -> [TellParser.Proposal] {
        var out: [(level: String, areas: [String])] = []
        for entry in levels {
            if let index = out.firstIndex(where: { $0.level == entry.level }) { out[index].areas.append(entry.area) } else { out.append((entry.level, [entry.area])) }
        }
        return out.map { .pain(areas: $0.areas, level: $0.level) }
    }

    /// Today and the next three weeks written out, so the model never has to count days.
    static func calendarLines(now: Date, calendar: Calendar) -> String {
        let format = DateFormatter()
        format.calendar = calendar
        format.timeZone = calendar.timeZone
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "EEEE yyyy-MM-dd"
        let today = calendar.startOfDay(for: now)
        return (0..<21).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today).map { (offset == 0 ? "Today: " : offset == 1 ? "Tomorrow: " : "") + format.string(from: $0) }
        }.joined(separator: "\n")
    }
}

#if canImport(FoundationModels) && os(iOS) && !APP_EXTENSION
@available(iOS 26.0, *)
@Generable
struct TellReadingOutput {
    @Guide(description: "One entry for each separate thing the athlete told you, in the order they said it. Greetings and filler get no entry.")
    var items: [TellReadingItem]
}

@available(iOS 26.0, *)
@Generable
struct TellReadingItem {
    @Guide(description: "One of: game, tournament, race, pain, headKnock, examWeek, sick, travel, holiday, noGym, practiceOff, practiceOn, preSeasonStart, seasonStart, seasonEnd, goals, tired, practiceReport, ownWorkout, equipment, timeAvailable, notUnderstood")
    var kind: String
    @Guide(description: "The day it starts or happens as yyyy-MM-dd, worked out from the calendar given. Empty when the athlete gave no day.")
    var day: String
    @Guide(description: "Start time as HH:mm in 24-hour time, only for a game, tournament or race when the athlete said a time. Otherwise empty.")
    var time: String
    @Guide(description: "How many days it lasts (sick, travel, holiday, noGym, practiceOff, practiceOn), counting both the first and the last day — Friday until Monday is 4 — or 0 when not said.")
    var days: Int
    @Guide(description: "For pain only: body areas from head, neck, shoulder, chest, arm, back, core, hip, leg, knee, ankle. Otherwise empty.")
    var areas: [String]
    @Guide(description: "For pain or tired: little, some or lot. Otherwise empty.")
    var level: String
    @Guide(description: "For goals only: from acceleration, maxSpeed, agility, strength, power, verticalJump, conditioning, aerobicFitness, mobility, sportSkill, recovery, confidence, focus. Otherwise empty.")
    var goals: [String]
    @Guide(description: "For a game: the opponent's name if said, otherwise empty.")
    var opponent: String
    @Guide(description: "For ownWorkout: what it trained, as body parts or exercises in plain English (chest, upper back, core, arms, squats, bench press). For tired: the body parts that feel tired (legs, calves, hamstrings, quads, hips, upper body, shoulders, arms, chest, back, core, whole body). Otherwise empty.")
    var parts: [String]
    @Guide(description: "For practiceReport only: from sprinting, conditioning, jumping, skill, lowRunning (lowRunning = barely ran). Otherwise empty.")
    var qualities: [String]
    @Guide(description: "For practiceReport or ownWorkout: easy, normal or hard, from how the athlete described it (solid = normal, brutal = hard). Otherwise empty.")
    var effort: String
    @Guide(description: "For ownWorkout: how many minutes it lasted. For timeAvailable: the minutes the athlete has. Otherwise 0.")
    var minutes: Int
    @Guide(description: "For equipment only: the equipment they have, in plain English (dumbbells, bench, cables, bands, kettlebells, barbell, pull-up bar). Otherwise empty.")
    var equipment: [String]
    @Guide(description: "The athlete's own words this entry comes from.")
    var words: String
}

@available(iOS 26.0, *)
enum ModelReading {
    static let instructions = """
    You read short notes a young athlete (13 to 19) writes to their training app, in English or German, \
    and list what the app should change. Only list what the athlete really said; never guess a day they didn't give. \
    Kinds: game, tournament or race = a competition on a day. pain = something hurts (not the head). \
    headKnock = they hit their head or may have a concussion. examWeek = exams or tests at school. \
    sick, travel, holiday = days away from normal training (only when the athlete themselves is sick, travelling or on holiday; \
    "after the holidays" is a time, not a holiday). noGym = no gym or equipment on those days (gym closed, hotel, \
    only bodyweight) while not travelling or on holiday. practiceOff = team practice is cancelled; practiceOn = extra or moved \
    team practice. For a span ("Friday until Monday") give the first day and the number of days. preSeasonStart = preparation training for the season begins \
    (pre-season, dryland, training camp, Vorbereitung). seasonStart = the competition season itself begins. \
    seasonEnd = the season ends or the off-season begins. goals = what they want to get better at. \
    tired = body parts that feel tired, sore, heavy or cooked (not pain). practiceReport = what team practice or a game was like \
    (sprints, conditioning, jumps, mostly skills, barely ran; easy or hard). ownWorkout = a workout they did themselves (gym, weights, \
    a home workout), even when told over several sentences: one entry with every body part or exercise, how hard and how long. \
    equipment = the only equipment they have for some days (hotel gym, dumbbells only). timeAvailable = minutes they have to train. \
    notUnderstood = anything else they said that the app can't act on; copy their words. \
    Christmas holidays end around 7 January. "First week of" a month starts on its 1st, "mid" on the 15th, "end of" on the 22nd.
    """

    static func read(_ text: String, now: Date, calendar: Calendar) async -> TellParser.Result? {
        let rules = TellParser.parse(text, now: now, calendar: calendar)
        // Questions change nothing (§16): the model only reads the statements; with none, the rules stand.
        let said = rules.questions.isEmpty ? text : rules.statements.joined(separator: ". ")
        guard !said.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let session = LanguageModelSession(instructions: instructions)
        let prompt = """
        Calendar:
        \(TellModelReader.calendarLines(now: now, calendar: calendar))

        The athlete wrote:
        \(said)
        """
        do {
            let response = try await session.respond(to: prompt, generating: TellReadingOutput.self)
            let items = response.content.items.map {
                TellModelReader.Item(kind: $0.kind, day: $0.day, time: $0.time, days: $0.days, areas: $0.areas, level: $0.level,
                                     goals: $0.goals, opponent: $0.opponent, words: $0.words, parts: $0.parts, qualities: $0.qualities,
                                     effort: $0.effort, minutes: $0.minutes, equipment: $0.equipment)
            }
            return TellModelReader.proposals(from: items, rules: rules, now: now, calendar: calendar)
        } catch {
            return nil
        }
    }
}
#endif
