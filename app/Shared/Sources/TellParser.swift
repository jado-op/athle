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
        /// What today's workout should train instead ("no legs today", "can I do upper body").
        case focus(day: Date, GymFocus)
        /// Push-ups done on a day, for the push-up counter.
        case pushUps(day: Date, count: Int)
        /// A competition on that day is off (cancelled, called off, postponed).
        case competitionOff(date: Date)
        /// Not sick anymore: back to training, eased in (`IllnessReturn`).
        case wellAgain
        /// No exams (any more) in the week of this day: it is a usual one.
        case examsOver(Date)
        /// Home again from a holiday or a trip: the days away end now.
        case backHome
        /// What a game (race, match…) was like on a day: the same as `training`, but never saved as a practice.
        case gameReport(day: Date, qualities: [String], level: Int)
        /// Body regions that aren't tired anymore ("my legs aren't sore anymore").
        case fatigueOver(regions: [String])
        /// Practice on the same weekdays every week (Calendar weekdays, 1 = Sunday): "I have practice on Tuesdays".
        case practiceDays([Int])
        /// The team lifts on these weekdays every week ("we have team lifting on Tuesday and Thursday").
        case teamLifts([Int])
        /// A team lift on one day ("team lift tomorrow").
        case teamLift(day: Date)
        /// How hard a practice will be ("hard practice tomorrow", "just a walkthrough on Friday"): the plan works around it.
        case practiceAhead(day: Date, hard: Bool)
    }

    /// One thing missing: the app asks for it instead of saying it can't (the page shows the answers as buttons).
    public enum Ask: Hashable, Sendable {
        /// "It hurts": where?
        case painPlace(level: String)
        /// "I'm so tired": where, and how much?
        case tiredPlace(day: Date, level: Int)
        /// "We have a game": which day? The time and opponent already said are kept.
        /// `among`: the days the words leave open ("a game next week"), empty when they named no time at all.
        case gameDay(kind: CompetitionWord, note: String?, hour: Int?, minute: Int?, among: [Date] = [])
        /// "I have finals on Friday": exams at school or a final in their sport? One makes the week lighter, the other is a game.
        case finals(days: [Date], kind: CompetitionWord, hour: Int?, minute: Int?)
        /// "Season is over", "pre-season starts soon": when?
        case seasonDay(String)
        /// A headache, or "I don't know if I have a concussion": was there a hit to the head?
        case headHit
        /// "I don't feel like training": shorter, a day off, or as planned? Never decided for them, never argued with.
        case lessToday(day: Date)
    }

    /// Something understood that changes nothing, said in one quiet line.
    public enum Note: Hashable, Sendable {
        /// "I was sick yesterday": over.
        case sickBefore
        /// "I'm cleared after my concussion": only the Safety Center ends that pause.
        case clearedElsewhere
        /// "The game Saturday is still on."
        case asPlanned
        /// "My knee doesn't hurt anymore": the check-in's "Gone" brings training back step by step.
        case painOver
        /// "I barely slept", "I slept 4 hours": last night belongs to the morning check-in, which already knows what sleep changes.
        case slept(hours: Double?)
        /// "No legs tomorrow": what a later workout trains is picked that day, after what happens until then.
        case focusLater(day: Date)
        /// "I didn't go to the gym yesterday": nothing to make up for.
        case missedBefore
        /// "I had a game on Saturday": it was played. How it went is added to the results, never a new one a week later.
        case competitionBefore(days: [Date])
        /// "I was on vacation last week", "I had an exam yesterday": over.
        case over
        /// "I did yoga this morning", "I went for a walk": easy movement, nothing to change for.
        case easyMovement
        /// "I'm so nervous", "I got benched": a feeling, not a change. Answered calmly, never stored, and the plan stays as it is.
        case feeling(Feeling)
        /// "I joined a gym", "I want to train 3 days a week": for good, so it has its own page. Changes nothing from here.
        case lasting(Lasting)
    }

    /// What kind of moment it is: it only picks which page that is already in the app fits.
    public enum Feeling: String, Hashable, Sendable {
        /// Before something big.
        case nervous
        /// "So much stress at school".
        case stressed
        /// "I played terrible."
        case badGame
        /// "Coach yelled at me."
        case coach
        /// "I got benched", "rough day".
        case setback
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
        /// The whole message asks about the athlete's own plan ("What's my workout today?"): it is answered from the plan, and changes nothing.
        public var plan: PlanQuestion?
        /// Sentences left out on purpose, because their meaning could be the reverse. Also in `unread`.
        public var unsure: [String] = []
        /// What a "maybe" would mean if it came true ("practice might be cancelled today"). Changes nothing: the day can be looked at.
        public var maybes: [Proposal] = []
        /// What to ask, at most one of each kind.
        public var asks: [Ask] = []
        public var notes: [Note] = []
        /// Fainting, chest pain, no breath: the emergency line stands above everything, training for today is offered off.
        public var emergency = false
        /// Words about self-harm: "Need to talk to someone?" is shown, and nothing in the plan changes from that sentence.
        public var support = false
        /// How an own workout or practice was said to be ("solid"), so the page can offer Easy / Normal / Hard where it wasn't.
        public var guessedEffort: Set<Proposal> = []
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

    public enum PlanQuestion: Hashable, Sendable {
        case day(Date), next(TrainingCalendar.Item.Kind), week
        /// "Why is my workout so short?"
        case why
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
        /// Days it lasts on its new day ("to next weekend" = 2).
        public var days = 1
        /// Days it was on ("Tournament Friday to Sunday moved to…" = 3).
        public var fromDays = 1
        /// The opponent, when said again.
        public var note: String?
    }

    // MARK: Before reading

    /// Dots and short days that would cut a sentence or a date in half, put right on the text as written (capital letters
    /// still say where a new sentence starts): "24. November", "vs. Central", "4 p.m.", "Sa. 15 Uhr", "24.11. um 15 Uhr".
    static func prepare(_ text: String) -> String {
        var s = text.replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'").replacingOccurrences(of: "\u{00A0}", with: " ")
        func change(_ pattern: String, _ new: String) { s = TellGuard.replacing(s, pattern, with: new) }
        change(#"(?i)\bvs\.\s*"#, "vs ")
        change(#"(?i)\b(gave|gives|giving) us the (?:whole |entire )?week off\b"#, "$1 us this week off")
        // The SAT and the ACT are exams; "I sat on Saturday" is not.
        change(#"\b(?:SATs|PSATs?)\b"#, "exams")
        change(#"\b(the|my) ACTs?\b"#, "$1 exams")
        // "Change my workout to 20 minutes": today's length, not a workout that was done.
        change(#"(?i)\b(?:change|make|cut|shorten|keep|set|limit|get) (?:my |the |today's |this )?(?:workout|session)(?: today)?(?: down)?(?: to| at| under| only| just)* (?=(?:\d{1,3} ?(?:min|mins|minutes)\b|half an hour|an hour))"#, "only ")
        change(#"(?i)\b(?:kürze?|ändere?|stell|stelle|mach) (?:mein |das |mir das )?(?:workout|training)(?: heute)? (?:auf |nur )+(?=\d{1,3} ?(?:min|minuten)\b)"#, "nur ")
        // A team lift that was missed is a workout that didn't happen.
        change(#"(?i)\b(missed|skipped) (?:the |our |my |a )?(?:team|school) (?:lifts?|lifting|weights|weight training|strength training)\b"#, "$1 my workout")
        // "Skipping practice and the gym", "not going to the gym or practice": one sentence about both, cut at no "and".
        let leaving = #"(?i)\b(not going to|not gonna go to|won't go to|can't go to|cannot go to|can't make it to|skip|skipping|skipped) "#
        change(leaving + #"(the |my )?practice (?:and|or|nor) (?:to )?(?:the |my )?(gym|workout)\b"#, "$1 practice or the $3")
        change(leaving + #"(the |my )?(gym|workout) (?:and|or|nor) (?:to )?(?:the |my )?practice\b"#, "$1 practice or the $3")
        // "I forgot to log practice yesterday": there was practice, only the app doesn't know.
        change(#"(?i)\b(i )?forgot to (?:log|track|add|enter|save|put in|write down) (?:my |the |our )?(practice|training)\b"#, "i had $2")
        change("(?i)\\b(?:i )?forgot to (?:log|track|add|enter|save|put in|write down) (?:my |the |our )?(\(TellGuard.event))\\b", "i had a $1")
        // "I missed the game and practice yesterday", "we had no practice and no game yesterday": both, on that day.
        change("(?i)\\b(missed|skipped|had no) (?:the |our |my )?(\(TellGuard.event)) and (?:the |our |my |no )?(?:practice|training)\\b", "$1 practice or the $2")
        change("(?i)\\b(missed|skipped|had no) (?:the |our |my )?(?:practice|training) and (?:the |our |my |no )?(\(TellGuard.event))\\b", "$1 practice or the $2")
        // "16時半", "16時" and "alle 16" (never "alle 2 Tage").
        change(#"(\d{1,2})時半"#, " at $1:30 ")
        change(#"(\d{1,2})時(\d{1,2})分"#, " at $1:$2 ")
        change(#"(\d{1,2})時"#, " at $1 ")
        change(#"(?i)\balle (?=\d{1,2}([:.]\d{2})?\b)(?!\d+ (tage|wochen|stunden|minuten|jahre|monate))"#, "at ")
        change(#"(?i)\b([ap])\.\s?m\.(?=\s+[A-ZÄÖÜ])"#, "$1m.")
        change(#"(?i)\b([ap])\.\s?m\b\.?"#, "$1m")
        change(#"(?i)\b(\d{1,2})\.\s+(?=(jan|feb|mär|mar|apr|mai|may|jun|jul|aug|sep|okt|oct|nov|dez|dec)[a-zä]*\b)"#, "$1 ")
        change(#"(?i)\bam (\d{1,2})\.(?=\s+[a-zA-ZÄÖÜäöü])"#, "am $1ten")
        change(#"(?i)\b(wurden?|platz|bin|sind) (\d{1,2})\.(?=\s)"#, "$1 $2te")
        change(#"\b(\d{1,2})\.\s+(?=(bis|und|-|–)\b)"#, "$1 ")
        change(#"\b([Ss]t)\.\s+(?=[A-Z])"#, "$1 ")
        change(#"\b(\d{1,2}\.\d{1,2})\.(?=\s+[a-zäöü0-9])"#, "$1")
        change(#"^(\s*(?:[Aa]m |[Oo]n )?\d{1,2}\.\d{1,2})\.(?=\s+\S)"#, "$1")
        s = s.lowercased()
        let short = [("mon", "monday"), ("tues", "tuesday"), ("tue", "tuesday"), ("wed", "wednesday"), ("thurs", "thursday"), ("thur", "thursday"), ("thu", "thursday"), ("fri", "friday"), ("sat", "saturday"), ("sun", "sunday")]
        for (from, to) in short where s.contains(from) {
            change("\\b\(from)\\.(?=\\s+(at|vs|against|and|in|morning|afternoon|evening|night|game|match|practice|we|i|\\d))", to)
            change("\\b(game|match|practice|meet|race|tournament|and|or) \(from)\\b(?!\\s+(out|on the|down|there))", "$1 \(to)")
            change("\\b\(from)\\b(?=\\s+(at \\d|\\d{1,2}([:.]\\d{2})?\\s*(am|pm)|vs |against |and (mon|tue|wed|thu|fri|sat|sun)))", to)
        }
        let german = [("mo", "montag"), ("di", "dienstag"), ("mi", "mittwoch"), ("do", "donnerstag"), ("fr", "freitag"), ("sa", "samstag"), ("so", "sonntag")]
        for (from, to) in german where s.contains(from) {
            change("\\b(?<!i )(am|nächsten|kommenden|diesen|jeden) \(from)\\b\\.?", "$1 \(to)")
            change("\\b\(from)\\b\\.?(?=\\s+(um \\d|\\d{1,2}([:.]\\d{2})?\\s*uhr|gegen ))", to)
            if from != "do", from != "so" { change("\\b\(from)\\.(?=\\s+(und|spiel|training|turnier|kein|habe|haben|nicht|\\d))", to) }
        }
        // "My knee doesn't hurt anymore but my ankle does": the ankle hurts.
        change(#"\b((?:doesn't|don't|does not|do not|doesnt|dont) (?:\w+ )?hurt[^.;!?]*?)\bbut (my |the )?(\w+(?: \w+)?) (?:still )?(?:does|do)\b"#, "$1but $2$3 hurts")
        change(#"\b(tut (?:mir )?nicht (?:mehr )?weh[^.;!?]*?)\b(?:aber|dafür) ((?:mein\w* |der |die |das )?\w+) (?:schon|noch|dafür|leider schon)\b"#, "$1aber $2 tut weh")
        // "Samstag Morgen", "gestern Morgen", "jeden Morgen": the morning of that day, never tomorrow.
        change("\\b(\(TellGuard.weekday)|gestern|vorgestern|übermorgen|jeden|am|diesen|every) morgen\\b", "$1 früh")
        // "Flying on Friday, back Tuesday": until Tuesday.
        change("\\b(flying|fly|travel|travell?ing|away|going|gone|leaving|fliege|fliegen|fahre|fahren|weg|verreist)\\b([^.;!?]*?),? (?:and |und )?(?:i'm |we're |i'll be |bin |sind )?(?:back|zurück|home again)(?: on| am| by)? (\(TellGuard.weekday))\\b", "$1$2 until $3")
        // "I'm on vacation, home on Sunday", "bin im Urlaub, komme Sonntag zurück": the same, never a holiday that starts on Sunday.
        // "Away from home on Sunday" and "travelling home on Friday" aren't a return, so "home" needs a pause or "be", "come" before it.
        let gone = #"(?<!not )(?<!nicht )\b(on vacation|on holiday|on a trip|away|travell?ing|im urlaub|in den ferien|verreist|unterwegs|(?<=bin |sind )weg)\b((?:(?!\b(?:until|till|til|bis)\b)[^.;!?])*?)"#
        let link = #"(?:and|und|i'm|i am|i'll|we'll|we're|we|i|be|will|come|coming|get|getting|wieder|erst|ich|wir|komme|kommen|bin|sind)"#
        let home = "(tomorrow|morgen|\(TellGuard.weekday))"
        change(gone + "(?:,? (?:\(link) )*(?:back|zurück)|(?:, (?:\(link) )*| (?:\(link) )+)(?:back home|home|wieder da))(?: again)?(?: on| am| by)? \(home)\\b", "$1$2 until $3")
        change(gone + ",? (?:\(link) )*(?:am )?\(home) (?:wieder )?(?:zurück|da|zuhause|daheim)\\b", "$1$2 until $3")
        change("\\bheute morgen\\b(?!\\s*(,|und|bis))", "heute früh")
        return s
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
        /// How hard a workout was, when only that was said ("brutal workout today").
        public var level: Int?
    }

    /// `locale` decides how "11/12" reads: 12 November where the month comes
    /// first (US), 11 December elsewhere.
    public static func parse(_ text: String, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current,
                             questionsChangeNothing: Bool = true, asksPlan: Bool = true) -> Result {
        let prepared = prepare(text)
        // Typos, chat spelling, missing umlauts and number words are fixed next (`TellSpelling`).
        let lower = prepareAgain(expandGermanDayRanges(TellSpelling.correct(prepared))).replacingRunOns
        var result = Result(proposals: [], safety: nil)
        // Said in any language and spelling: read from the words as written too.
        result.support = TellGuard.needsSomeoneToTalkTo(prepared) || TellGuard.needsSomeoneToTalkTo(lower)
        if TellGuard.mentionsEmergency(prepared) { result.emergency = true }
        if questionsChangeNothing, asksPlan, !result.support, !result.emergency, let plan = TellGuard.planQuestion(lower, now: now, calendar: calendar) {
            result.plan = plan
            return result
        }
        // Sentences end at . ! ? ; followed by a space or the end — "24.11." stays one date.
        // A question mark is kept as a marker: a question is read differently (§16).
        let marked = TellGuard.replacing(TellGuard.replacing(lower, #"\?+[.!?;]*(\s+|$)"#, with: " \(questionMark)\n"), #"[.!?;]+(\s+|$)"#, with: "\n")
        var sentences: [String] = []
        // Which clauses were one sentence: only those share a day ("practice tomorrow is off and I have 25 minutes").
        var sameSentence: [Int] = []
        for raw in marked.split(separator: "\n").map(String.init) {
            let asked = raw.contains(questionMark)
            // "Guten Morgen", "good morning": a greeting, never "tomorrow".
            let sentence = withoutGreetings(raw.replacingOccurrences(of: questionMark, with: "").trimmingCharacters(in: .whitespaces))
            guard !sentence.isEmpty else { continue }
            guard questionsChangeNothing, isQuestion(tokens(sentence), asked: asked), !TellGuard.asksForFocus(sentence), !TellGuard.asksForLess(sentence), TellLasting.read(sentence) == nil else {
                let clauses = TellGuard.clauses(sentence)
                sentences += clauses
                sameSentence += Array(repeating: (sameSentence.last ?? 0) + 1, count: clauses.count)
                continue
            }
            // A question changes nothing — but pain or a head knock in it still takes the safety path.
            result.questions.append(sentence)
            let words = tokens(sentence)
            let own = !Set(words).isDisjoint(with: ["i", "i'm", "my", "me", "ich", "mir", "mein", "meine", "meinem", "meiner"])
            if TellGuard.mentionsEmergency(sentence) || TellGuard.isDizzy(sentence), own { result.emergency = true }
            if TellGuard.mentionsHeadInjury(sentence) { result.safety = headLine }
            if own, mentionsPain(sentence, words) || TellGuard.mentionsHeadInjury(sentence), !TellGuard.asksForMeaning(sentence) {
                let inner = parse(sentence + ".", now: now, calendar: calendar, locale: locale, questionsChangeNothing: false)
                result.proposals += inner.proposals.filter { if case .pain = $0 { true } else { $0 == .headKnock } }
                result.asks += inner.asks.filter { switch $0 { case .painPlace, .headHit: true; default: false } }
                result.safety = result.safety ?? inner.safety
            }
        }
        result.statements = sentences
        var reading = Reading(now: now, calendar: calendar, locale: locale, result: result)
        for (sentence, whole) in zip(sentences, sameSentence) { reading.read(sentence, in: whole) }
        reading.finish()
        result = reading.result
        if !result.emergency, !result.support {
            result.maybes = result.unsure.flatMap { sentence -> [Proposal] in
                guard let certain = TellGuard.supposed(sentence) else { return [] }
                // One plain fact about one day, or nothing is offered.
                let read = parse(certain + ".", now: now, calendar: calendar, locale: locale, asksPlan: false)
                return read.proposals.count == 1 && read.unread.isEmpty && read.asks.isEmpty && read.safety == nil ? read.proposals : []
            }
        }
        return result
    }

    /// Short days again once spelling is right ("satuday morgn" → "saturday morgen").
    private static func prepareAgain(_ text: String) -> String {
        // "Bauchschmerzen", "Knieschmerzen": the place and the pain. Head, chest and throat have their own words.
        TellGuard.replacing(TellGuard.replacing(text, #"\b(bauch|magen|rücken|knie|schulter|nacken|fuß|bein|arm|hüft|leisten|waden|ellbogen|handgelenk|fersen|kreuz|rippen)(schmerz(?:en)?)\b"#, with: "$1 $2"), "\\b(\(TellGuard.weekday)|gestern|vorgestern|übermorgen|jeden|am|diesen|every) morgen\\b", with: "$1 früh")
    }


    /// Reads one sentence after the other into a result.
    private struct Reading {
        let now: Date
        let calendar: Calendar
        let locale: Locale
        let monthFirst: Bool
        var result: Result
        var goals: [String] = []
        var lastSeason: String?
        /// A workout told over several sentences ("Had a workout today. Chest,
        /// upper back and core. A bit of arms. Solid, 1 hour."): one report.
        var session: WorkoutDraft?
        /// The words the workout was told in, for the question what it was.
        var sessionSaid = ""

        /// One day change with the sentence it came from, and whether it was said to correct an earlier one.
        struct Said { var proposal: Proposal; var sentence: String; var corrects: Bool; var whole: Int }
        var origin: [Said] = []
        var gymOpen: [(day: Date, sentence: String, corrects: Bool)] = []
        /// The days the clause before was about, inside one sentence.
        var lastDays: (sentence: Int, days: [Date])?
        /// The one place on the body the clause before named, inside one sentence ("my neck is stiff and hurts after the game").
        var placeBefore: (sentence: Int, areas: [String])?
        /// The sentence that said practice is on: a bare length beside it is practice's own.
        var practiceOnIn: Int?
        /// The sentence whose last clause was about a practice that takes place.
        var practiceSaidIn: Int?
        /// Something that happened was told: a bare length after it belongs to that.
        var reported = false

        var today: Date { calendar.startOfDay(for: now) }

        init(now: Date, calendar: Calendar, locale: Locale, result: Result) {
            self.now = now; self.calendar = calendar; self.locale = locale; self.monthFirst = TellParser.monthFirst(locale); self.result = result
        }

        func date(in text: String) -> Date? { TellParser.findDate(text, words: TellParser.tokens(text), now: now, calendar: calendar, monthFirst: monthFirst)?.day }
        func at(_ day: Date, _ time: (Int, Int)?) -> Date {
            time.flatMap { calendar.date(bySettingHour: $0.0, minute: $0.1, second: 0, of: day) } ?? calendar.startOfDay(for: day)
        }
        mutating func leave(_ sentence: String, unsure: Bool = true) {
            // An emergency is answered by its own line, never by "not used".
            guard !TellGuard.mentionsEmergency(sentence), !TellGuard.isDizzy(sentence) else { return }
            result.unread.append(sentence.trimmingCharacters(in: .whitespaces))
            if unsure { result.unsure.append(sentence) }
        }
        mutating func ask(_ ask: Ask) { if !result.asks.contains(ask) { result.asks.append(ask) } }
        /// How last night was, kept apart until the end: it never stops another question about the same sentence.
        var nightSaid: [Note] = []
        var feelingSaid: Feeling?
        /// The competition the clause before said was over, inside one sentence ("we had a game on Saturday and won 3-1").
        var competitionBefore: (sentence: Int, day: Date)?
        mutating func note(_ note: Note) { if !result.notes.contains(note) { result.notes.append(note) } }
        mutating func need(_ need: Need) { if !result.needs.contains(need) { result.needs.append(need) } }

        /// `whole`: which sentence as written this part belongs to. Parts of one sentence share a day.
        mutating func read(_ said: String, in whole: Int) {
            // Nothing about the plan is read out of words like these; the page shows who to talk to.
            if TellGuard.needsSomeoneToTalkTo(said) { result.support = true; return }
            let allWords = tokens(said)
            // Before anything else, on every phone and in every reading: the emergency signs and the head.
            let aboutOther = TellGuard.isAboutSomeoneElse(allWords, said)
            let head = TellGuard.headReading(said)
            // Dizzy without a hit is on the Safety Center's stop list too; with one it is the head's own path.
            let emergency = TellGuard.mentionsEmergency(said) || head == .none && TellGuard.isDizzy(said)
            if emergency { result.emergency = true }
            // "Brustschmerzen" is one word: the place is in it.
            if emergency, !TellGuard.isAboutSomeoneElse(allWords, said), TellGuard.matches(said, #"\bbrust(schmerz\w*|enge)\b"#) { result.proposals.append(.pain(areas: ["chest"], level: "lot")) }
            let before = (result.proposals.count, goals.count, result.asks.count, result.notes.count, result.moves.count, result.needs.count, result.off.count)
            func changed(_ r: Reading) -> Bool {
                r.result.proposals.count != before.0 || r.goals.count != before.1 || r.result.asks.count != before.2 || r.result.notes.count != before.3 || r.result.moves.count != before.4
                    || r.result.needs.count != before.5 || r.result.off.count != before.6
            }
            if head != .none {
                if TellGuard.isCleared(said) {
                    note(.clearedElsewhere)
                    return
                }
                result.safety = result.safety ?? headLine
                if !aboutOther {
                    switch head {
                    case .pause: if !result.proposals.contains(.headKnock) { result.proposals.append(.headKnock) }
                    case .unclear: ask(.headHit)
                    case .denied: leave(said, unsure: false); return
                    case .none: break
                    }
                }
            }
            // Somebody else's news, or something taken back: shown as not used, never a change.
            if aboutOther || TellGuard.isDenied(said) { leave(said); return }

            // What the "not" in "can't wait" or "don't forget" would turn around is out from here on.
            let sentence = TellGuard.plain(said)
            let words = tokens(sentence)
            guard !words.isEmpty else { if !isSmallTalk(allWords) { leave(said, unsure: false) }; return }

            if TellGuard.isUndo(sentence) { takeBackWhatWasSaid(); return }
            // The whole clause says it, so there is nothing else to read in it.
            if !emergency, head == .none, let lasting = TellLasting.read(sentence) { note(.lasting(lasting)); return }
            if !emergency, head == .none, TellGuard.isOutOfTheCompetition(sentence) { feelingSaid = feelingSaid ?? .setback; return }
            if !emergency, head == .none, TellGuard.wasEasyMovement(sentence) { note(.easyMovement); return }
            if !emergency, head == .none, session == nil, let sport = TellGuard.playedForFun(sentence) {
                let day = TellParser.pastDay(words, sentence, found: date(in: sentence), now: now, calendar: calendar) ?? today
                if day <= today {
                    result.proposals.append(.workout(day: day, patterns: [], qualities: ["conditioning"], names: [sport], level: 2, minutes: TellParser.length(sentence, words)))
                    return
                }
            }
            if TellGuard.saysTeamLift(sentence) {
                let weekdays = TellParser.weeklyDays(sentence).isEmpty ? TellParser.weekdayNumbers(in: sentence).sorted() : TellParser.weeklyDays(sentence)
                let once = TellParser.weeklyDays(sentence).isEmpty && weekdays.count < 2
                if !once { result.proposals.append(.teamLifts(weekdays)) }
                else if let day = date(in: sentence), day >= today { result.proposals.append(.teamLift(day: calendar.startOfDay(for: day))) }
                else { note(.lasting(.teamLift)) }
                return
            }
            if !emergency, head == .none, let hard = TellGuard.practiceAhead(sentence), let day = date(in: sentence), day >= today {
                result.proposals.append(.practiceAhead(day: calendar.startOfDay(for: day), hard: hard))
                return
            }
            // "I meant tomorrow, not today".
            if let meant = TellGuard.meantDay(sentence), let to = date(in: meant.to), to >= today {
                shift(to: to, from: meant.notDay.flatMap { date(in: $0) }, said: said)
                return
            }

            // The place the part before named is known here; the place this part names is known to the next.
            if placeBefore?.sentence != whole { placeBefore = nil }
            let places = painAreas(words, sentence)
            defer {
                let mine = places.count == 1 && TellGuard.matches(sentence, #"\b(my|mein|meine|meinen|meinem|meiner)\b"#)
                    && !TellGuard.matches(sentence, #"\b(fine|good|great|ok|okay|better|strong|gut|besser|super)\b"#)
                placeBefore = mine ? (whole, places) : nil
            }

            // "Games on Friday and Saturday": the plural only beside a day ("I love my games" is none).
            let practiceNamed = containsAny(words, sentence, ["practice", "training", "teamtraining", "mannschaftstraining", "entrenamiento"])
            // "Ich spiele Tennis, Training Dienstag und Freitag": here "spiele" is what they do, not two games.
            let iPlay = TellGuard.matches(sentence, #"\bich( (auch|aber|immer|meistens|normalerweise|gerne?))? spiele\b|\bspiele ich\b"#)
                && (practiceNamed || !TellGuard.matches(sentence, #"\bspiele( ich)? (am|gegen|um|heute|morgen|übermorgen|(mon|diens|donners|frei|sams|sonn)tag|mittwoch)\b"#))
            let several = !iPlay && TellGuard.matches(sentence, #"\b(games|matches|races|meets|bouts|spiele)\b"#) && TellGuard.saysADay(sentence)
            let kindNamed = competitionWord(words, sentence) ?? (several ? (TellGuard.matches(sentence, #"\b(races|meets)\b"#) ? .meet : .game) : nil)
            // "We play Central on Saturday", "kickoff is at 5 on Saturday", "scrimmage against varsity tomorrow": a game without the word.
            let playsSomething = TellGuard.matches(sentence, #"\b(we|wir) (\w+ )?(play|race|compete|spielen)\b|\bwe('re| are) (playing|racing)\b|^(play|playing|vs|against|gegen) |\b(kick-?off|kick off|tip-?off|anpfiff|anstoß|double ?-?header|doubleheader)\b|\bscrimmage\b.*\b(against|vs)\b"#)
                && TellGuard.saysADay(sentence) && !TellGuard.matches(sentence, #"\b(cards|video|fortnite|minecraft|karten|was|were|yesterday|gestern)\b|n't\b|\bnot\b|\bnicht\b"#)
            let playing = kindNamed ?? (playsSomething ? .game : nil)
            if playing != nil || practiceNamed || TellGuard.mayMissTheGym(sentence) || TellGuard.maybeAboutTraining(sentence), TellGuard.isUnsure(words, sentence) {
                guard head == .none else { return }
                // "I might have hurt my knee at practice": the practice is the maybe, the body is never set aside.
                setAside(said, sentence, words, emergency: emergency)
                return
            }
            // "Practice moved to 7, my knee hurts": whatever ends the reading early, the body in the sentence is still read.
            var bodyRead = false
            defer { if !bodyRead, head == .none { readPain(sentence, words, emergency: emergency, headSaid: false) } }
            let found = findDate(sentence, words: words, now: now, calendar: calendar, monthFirst: monthFirst)?.day
            // "Friday until Monday", "this weekend", "next week": a span of days. "Tuesday and Thursday": each of them.
            var range = findRange(sentence, words: words, now: now, calendar: calendar, monthFirst: monthFirst)
            if range == nil, found == nil, TellGuard.isUntilThen(sentence) {
                // "Double header Saturday and no gym until then": from today to the day before the one just named.
                guard let days = untilThen() else { leave(said); return }
                range = (today, days)
            }
            if range == nil, let found, found > today, TellGuard.matches(sentence, #"\b(until|till|til) after\b|\bbis nach\b"#) {
                // "Off until after Christmas" ends the day before school starts again; "until after Friday" takes Friday with it.
                let between = calendar.dateComponents([.day], from: today, to: found).day ?? 0
                let days = TellGuard.matches(sentence, #"\b(after|nach) (the |den |dem )?(holidays|christmas|new year|winter break|ferien|weihnachts\w*|neujahr|silvester)"#) ? between : between + 1
                if (1...30).contains(days) { range = (today, days) }
            }
            let listed = range == nil ? listedDays(sentence, now: now, calendar: calendar, monthFirst: monthFirst) : []
            // The day this part is about: its own, else the one the part before named in the same sentence.
            let carried = lastDays.flatMap { $0.sentence == whole && found == nil && range == nil && listed.isEmpty ? $0.days : nil } ?? []
            let dayHere = found ?? carried.first
            if let leaving = TellGuard.workoutLeaves(sentence), let day = date(in: leaving), day >= today {
                result.proposals.append(.busy(from: day, days: 1))
                return
            }
            let time = findTime(sentence)
            let corrects = TellGuard.isCorrection(sentence)
            var understood = emergency || (head != .none)
            // A report about training that happened ("practice was brutal", "I did squats yesterday").
            let report = isReport(words, sentence)
            defer { if report { reported = true } }

            // "I have practice on Tuesdays", "jeden Montag Training": the practice days, not one day.
            let weekly = weeklyDays(sentence)
            if practiceNamed, !weekly.isEmpty {
                // "No practice on Mondays anymore": the schedule page takes a day away, not one Monday.
                if TellGuard.negates(sentence, "(practice|training|teamtraining|mannschaftstraining)") { leave(said) } else { result.proposals.append(.practiceDays(weekly)) }
                return
            }

            // "The game is now Sunday instead of Saturday", "Friday, not Saturday", "tomorrow's practice is on Friday instead".
            if playing != nil || practiceNamed, let swap = swappedDays(sentence) { readSwap(sentence, said: said, to: swap.to, from: swap.from, kind: playing); return }

            // "The game got moved to Sunday", "practice moved to 7pm": the target is what comes after "to". "The game Saturday is
            // now on Sunday" moves it without the word.
            let moves = TellGuard.isMove(sentence)
            let nowOn = moves ? nil : TellGuard.nowOn(sentence)
            if moves || nowOn != nil, !TellGuard.cancelIsDenied(sentence), playing != nil || practiceNamed {
                let target = moves ? TellGuard.moveTarget(sentence) : nowOn
                if target != nil || !report || playing != nil { readMove(sentence, said: said, target: target, kind: playing, nowOn: nowOn != nil); return }
            }

            // The season calendar: "dryland starts the first week of December",
            // "season starts after the holidays", "Saison endet im März".
            let part = seasonPart(words, sentence)
            if let part, let day = range?.from ?? found {
                if part != "in" || kindNamed == nil || TellGuard.matches(sentence, #"\b(first|opener|opening|starts?|begins?|erstes?|beginnt|startet)\b"#) {
                    result.proposals.append(.season(part, from: day))
                    lastSeason = part
                    understood = true
                }
            } else if let part {
                if part != "in" || TellGuard.matches(sentence, #"\b(starts?|starting|started|begins?|beginnt|startet|geht los|losgeht|saisonstart|saisonbeginn)\b"#) {
                    // "Season is over": when?
                    ask(.seasonDay(part))
                    lastSeason = part
                    understood = true
                }
            } else if let day = found, lastSeason == "pre", words.count <= 6,
                      !result.proposals.contains(where: { if case .season("in", _) = $0 { true } else { false } }) {
                // "Dryland in December. After the holidays." — a bare day right
                // after pre-season reads as the season itself starting.
                result.proposals.append(.season("in", from: day))
                lastSeason = "in"
                understood = true
            }

            let past = pastDay(words, sentence, found: found, now: now, calendar: calendar)
            let start = today
            let saidPast = TellGuard.matches(sentence, "\\b(yesterday|last night|gestern|vorgestern|(last|letzten|letzter|vergangenen) \(TellGuard.weekday))\\b")
            // "If practice is cancelled …": not a fact.
            let condition = TellGuard.isCondition(sentence)
            // Days a plan change is for: today or later, each one said.
            let days: [Date] = listed.count > 1 ? listed : found.map { [$0] } ?? []
            func spans(_ fallback: Int, carrying: Bool = true) -> [(from: Date, days: Int)] {
                if let range { return [(range.from, range.days)] }
                if listed.count > 1 { return listed.map { ($0, 1) } }
                if carrying, carried.count > 1, forDays(sentence) == nil { return carried.map { ($0, 1) } }
                return [((carrying ? dayHere : found) ?? start, forDays(sentence) ?? fallback)]
            }

            // "We won 3-1", "lost in the final", "came 2nd": how a competition went.
            let told = competitionBefore.flatMap { $0.sentence == whole ? $0.day : nil }
            // "I had a race yesterday and won": won what was said before it.
            let outcome = gameOutcome(words, sentence) ?? (told == nil ? nil : gameOutcome(["we"] + words, "we " + sentence))
            // "I missed the game on Saturday", "the game yesterday was cancelled": that day's, never the one a week later.
            let notThere = outcome == nil && !condition && TellGuard.missedCompetition(sentence)
            let rainedOut = TellGuard.matches(sentence, #"\b(rained|snowed|washed) out\b"#)
            if notThere || outcome == nil && !condition && (saidPast || rainedOut) && competitionCancelled(words, sentence) && !TellGuard.cancelIsDenied(sentence) {
                guard !TellGuard.isAboutSomeoneElse(words, sentence), (range?.days ?? 1) == 1, let past, past <= today else { leave(said); return }
                let those = listed.count > 1 ? listed.compactMap { $0 > today ? calendar.date(byAdding: .day, value: -7, to: $0) : $0 } : [past]
                for day in Set(those).sorted() {
                    result.proposals.append(.competitionOff(date: day))
                    if TellGuard.missedBoth(sentence) { result.proposals.append(.practice(from: day, days: 1, happening: false)) }
                }
                understood = true
                return
            }
            let denied = outcome == nil && TellGuard.resultIsDenied(sentence)
            if denied, found == nil || (found ?? today) <= today, !practiceNamed {
                bodyRead = true
                if head == .none { setAside(said, sentence, words, emergency: emergency) } else { leave(said) }
                return
            }

            // "The game on Saturday got cancelled", "Spiel fällt aus": a competition taken off, never added.
            if kindNamed != nil, TellGuard.cancelIsDenied(sentence) {
                // "The game is not cancelled": it is as planned, nothing to add or remove.
                note(.asPlanned)
                return
            }
            let missed = kindNamed != nil && !report && TellGuard.competitionIsMissed(sentence)
                || kindNamed == nil && found != nil && TellGuard.matches(sentence, #"\b(not|won't be) (playing|racing|competing)\b|\bspiele (\w+ ){0,2}nicht\b|\b(can't|cannot|won't) play\b|\b(kann|darf)\b[^,;]*\bnicht spielen\b"#)
            let called = missed || competitionCancelled(words, sentence)
            if called, outcome == nil, !condition {
                if let range {
                    for offset in 0..<range.days { if let day = calendar.date(byAdding: .day, value: offset, to: range.from) { result.proposals.append(.competitionOff(date: day)) } }
                } else if !days.isEmpty {
                    for day in days where day >= today { result.proposals.append(.competitionOff(date: day)) }
                } else if past == nil, !pastPractice(words, sentence) {
                    // Without a day: the next one in the athlete's own list, which the row names.
                    result.off.append(CalledOff(kind: kindNamed ?? .game, sentence: said))
                }
                understood = understood || changed(self)
            }
            // A "no" nobody could place: a competition is never added from such a sentence.
            if !called, outcome == nil, !report, kindNamed != nil, !mentionsNoGym(sentence), TellGuard.negates(sentence, TellGuard.event) {
                // "I can't put weight on my foot after the game": the "no" is about the foot.
                bodyRead = true
                if !changed(self) { if head == .none { setAside(said, sentence, words, emergency: emergency) } else { leave(said) } }
                return
            }
            let ahead = days.filter { $0 >= today }
            // "I missed the bus to the game on Saturday": whatever was missed, that game isn't one to come.
            let missing = TellGuard.matches(sentence, #"\b(i|we) (just |totally |completely )?(missed|skipped)\b"#)
            // "We had a game on Saturday and a tournament on Sunday": both are over.
            let behind = TellGuard.competitionIsBehind(sentence) || told != nil && TellGuard.matches(sentence, "^(a|an|the|ein|eine|einen) (\\w+ )?" + TellGuard.event + "\\b(?!.*\\b(tomorrow|next|coming)\\b)")
            let competition: CompetitionWord? = called || emergency || condition || outcome != nil || report && (found == nil || (found ?? today) <= today) || saidPast || missing || behind ? nil : playing
            if let outcome {
                let day = past ?? (found == nil ? told : nil) ?? TellGuard.lastDays(sentence, today: today, calendar: calendar).last ?? min(found ?? today, today)
                result.proposals.append(.result(day: day, outcome: outcome.outcome, score: outcome.score, placement: outcome.placement,
                                                rating: playedRating(words, sentence)))
                understood = true
            }
            let finals = competition == nil || !TellGuard.mayBeSchoolFinals(sentence) ? []
                : range.map { range in (0..<range.days).compactMap { calendar.date(byAdding: .day, value: $0, to: range.from) } } ?? ahead
            if let kind = competition, !finals.isEmpty, (time?.0 ?? 0) < 17, !finals.contains(where: calendar.isDateInWeekend) {
                // No school has its finals on a weekend or in the evening.
                ask(.finals(days: finals, kind: kind, hour: time?.0, minute: time?.1))
            } else if let kind = competition, let range, case let open = openDays(range, kind: kind, sentence, words), open.count > 1 {
                // "A game next week", "this weekend": one game, and the words don't say on which day.
                ask(.gameDay(kind: kind, note: opponent(sentence), hour: time?.0, minute: time?.1, among: open))
            } else if let kind = competition, let range, range.days > 1, range.days <= 4 {
                // "Tournament Friday to Sunday": one competition a day, the time on the first.
                for offset in 0..<range.days {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: range.from) else { continue }
                    result.proposals.append(.competition(date: at(day, offset == 0 ? time : nil), kind: kind, note: opponent(sentence), hasTime: offset == 0 && time != nil))
                }
            } else if let kind = competition, case let timed = daysWithTimes(sentence, now: now, calendar: calendar, monthFirst: monthFirst), timed.count > 1 {
                // "We play Friday at 7 and Saturday at 2": each day with its own time.
                result.proposals += timed.map { .competition(date: $0, kind: kind, note: opponent(sentence), hasTime: true) }
            } else if let kind = competition, !ahead.isEmpty {
                // Midnight means "time not known": the app uses the usual start time.
                for day in ahead { result.proposals.append(.competition(date: at(day, time), kind: kind, note: opponent(sentence), hasTime: time != nil)) }
            } else if let kind = competition, kindNamed != nil, found == nil, range == nil, !report, !understood, TellGuard.feeling(sentence) != .nervous,
                      TellGuard.matches(sentence, #"\b(have|having|got|has|there's|there is|haben|habe|hab|gibt|next|nächstes|nächste|nächster|upcoming|big|play|spielen|vs|against|gegen|add|coming up|steht an)\b"#) {
                ask(.gameDay(kind: kind, note: opponent(sentence), hour: time?.0, minute: time?.1))
            }

            // Pain: a place, or the question where. A sore or tired muscle isn't pain.
            bodyRead = true
            readPain(sentence, words, emergency: emergency, headSaid: head != .none)

            // How the body feels, what training gave, the athlete's own workout,
            // equipment and time (the shared context: AthleteContext).
            let recovered = fatigueIsOver(sentence)
            if !recovered.isEmpty { result.proposals.append(.fatigueOver(regions: recovered)) }
            // Tired now, even when a coming day is named too; only "yesterday" moves it back.
            let tiredDay = TellGuard.matches(sentence, #"\b(yesterday|last night|gestern|vorgestern)\b"#) ? past ?? today : today
            let tired = fatigue(sentence)
            for (regions, level) in tired { result.proposals.append(.fatigue(day: tiredDay, regions: regions, level: level)) }
            if tired.isEmpty, recovered.isEmpty, let level = tiredAllOver(words, sentence) { ask(.tiredPlace(day: tiredDay, level: level)) }

            let practiceHere = practiceChange(words, sentence)
            // "No legs today", "can I do upper body": another workout, never one already done and never the whole day off.
            // "No legs on Friday" on a Wednesday is the coming one: a wish is never about last Friday.
            let focus = !saidPast && (found ?? today) >= today && !emergency && !condition ? TellGuard.focusWanted(sentence) : nil
            let startsOwn = focus == nil && startsOwnWorkout(words, sentence)
            // The athlete's own run or lift is a workout, not what practice was like.
            if report, !emergency, !startsOwn || practiceNamed || kindNamed != nil, practiceHere != false, let (qualities, level) = trainingReport(words, sentence) {
                let day = past ?? today
                let game = kindNamed != nil && !practiceNamed && !containsAny(words, sentence, ["scrimmage", "scrimmaging"])
                let proposal: Proposal = game ? .gameReport(day: day, qualities: qualities, level: level) : .training(day: day, qualities: qualities, level: level)
                result.proposals.append(proposal)
                if level == 2, qualities.isEmpty { result.guessedEffort.insert(proposal) }
            }
            // "Did 50 push-ups", "3x20 pushups today": straight into the push-up counter.
            let pushUps = pushUpCount(words, sentence)
            if let pushUps {
                result.proposals.append(.pushUps(day: past ?? min(found ?? today, today), count: pushUps))
                understood = true
            }
            let missedOwn = TellGuard.missedWorkout(sentence)
            // Push-ups alone aren't also a workout (they would count twice).
            let onlyPushUps = pushUps != nil && workoutParts(sentence).names.allSatisfy { PushUpWords.contains($0) }
            let startsWorkout = !emergency && !onlyPushUps && !mentionsNoGym(sentence) && startsOwn && !missedOwn && !TellGuard.wantsLess(sentence)
            if startsWorkout, let open = session, open.day != (past ?? open.day) {
                // Another day's workout: the first one is complete.
                close(open)
                session = nil
            }
            if startsWorkout || (session != nil && competition == nil && outcome == nil) {
                let parts = workoutParts(sentence)
                let effort = workoutEffort(words, sentence)
                let lengths = TellGuard.saysTimeLeft(sentence) || minutesAvailable(sentence, words) != nil
                    ? (whole: nil, parts: nil) : sessionLengths(sentence, words)
                if startsWorkout || !parts.names.isEmpty || effort != nil || lengths.whole != nil || lengths.parts != nil {
                    if session == nil { sessionSaid = said }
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
            let hasWhat = containsAny(words, sentence, availabilityWords)
            if !tags.isEmpty, !report, !startsWorkout, !condition, hasWhat {
                for span in spans(1) { result.proposals.append(.equipment(from: span.from, days: span.days, tags: tags)) }
            }

            // "Practice will be only an hour" is practice's length, not the time for the athlete's own workout.
            // "Practice off 25 min no gym": practice is off, so the length can only be theirs.
            let bare = session == nil && !reported && practiceOnIn != whole
                ? TellGuard.bareDuration(sentence, corrects: corrects).flatMap { minutesAvailable("only " + $0, ["only"] + tokens($0)) } : nil
            // Practice's own length, said with it or right after it ("practice is at 5 today, only 45 minutes").
            let practiceLength = report || practiceHere == false ? nil : TellGuard.practiceLength(sentence, takesPlace: practiceHere == true)
                ?? (practiceSaidIn == whole && TellGuard.isOnlyALength(sentence) ? sentence : nil)
            if let practiceLength {
                // The whole sentence when nothing else in it counts, so the words make sense on their own.
                leave(practiceHere == true || practiceLength.hasPrefix("only") ? practiceLength : said)
                understood = true
            }
            practiceSaidIn = !report && practiceHere != false && !pastPractice(words, sentence) && !TellGuard.practiceIsOver(sentence)
                && containsAny(words, sentence, ["practice"]) && !TellGuard.isUntilPractice(sentence) ? whole : nil
            let free: Int? = if practiceLength != nil || startsWorkout || competition != nil || condition || emergency { nil } else if practiceHere == false {
                TellGuard.lengthSaysWhen(sentence) || pastPractice(words, sentence) ? nil : length(sentence, words)
            } else if !report, practiceHere == nil, !containsAny(words, sentence, ["practice"]) || TellGuard.isUntilPractice(sentence) {
                minutesAvailable(sentence, words) ?? bare
            } else { nil }
            if let minutes = free {
                // "I have 20 minutes, no 40 minutes": about the day of the time said before.
                let earlier: Date? = corrects && found == nil ? result.proposals.reversed().lazy.compactMap { if case .time(let day, _) = $0 { day } else { nil } }.first : nil
                let first = range?.from ?? found ?? earlier ?? carried.first ?? today
                let span = range?.days ?? forDays(sentence) ?? (found == nil && carried.count < 2 && TellGuard.isEveryDay(sentence) ? 7 : 1)
                if span > 14 {
                    // A limit for weeks is a setting, not a change of a few days: said honestly instead of cut short.
                    leave(said)
                    understood = true
                } else if span > 1 {
                    result.proposals += (0..<span).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }.map { .time(day: $0, minutes: minutes) }
                } else {
                    let each = earlier != nil ? [first] : listed.count > 1 ? listed : carried.count > 1 ? carried : [first]
                    for day in each where day >= today { result.proposals.append(.time(day: day, minutes: minutes)) }
                }
            }

            // Exams.
            let deniedStatus = TellGuard.statusIsDenied(sentence)
            let schoolTest = TellGuard.matches(sentence, #"\b(have|got|and|big|math|chem) (a |my |the |another )?(\w+ )?tests?\b|^(a|my|the) (\w+ )?test\b"#) && !TellGuard.matches(sentence, #"\b(jump|sprint|fitness|strength|speed|beep|cooper|field|yo-?yo|max|drug|covid|blood|conditioning|concussion|agility|bench) tests?\b"#)
            let examDone = TellGuard.matches(sentence, #"\b(was|were|done|finished|over|passed|failed|behind me|war|waren|vorbei|geschafft|hinter mir|geschrieben)\b"#)
            let examsOver = TellGuard.examsAreOver(sentence), noExams = TellGuard.noExamsThatWeek(sentence)
            let timeBehind = TellGuard.timeIsBehind(sentence)
            let exams = !examsOver && !noExams && !deniedStatus && !examDone && !timeBehind && (containsAny(words, sentence, examWords) || schoolTest || TellGuard.saysSchoolFinals(sentence))
            if exams { result.proposals.append(.examWeek(found ?? today)) }
            if examsOver || noExams { result.proposals.append(.examsOver(noExams ? found ?? today : today)) }

            readStatus(sentence, words, denied: deniedStatus, spans: { spans($0, carrying: false) }, practiceDenied: practiceHere == false, seasonSaid: part != nil,
                       competitionSaid: kindNamed != nil)
            let hasStatus = self.statusRead

            // No gym: bodyweight days. Travel and holiday already mean bodyweight.
            if !hasStatus, !condition, mentionsNoGym(sentence), tags.isEmpty || !hasWhat {
                for span in spans(1) { result.proposals.append(.noGym(from: span.from, days: span.days)) }
            }

            // Team practice off or on, on a day, a span, or each day said.
            // "On Friday practice and a game": both on that day.
            let both = competition != nil && practiceHere == true && TellGuard.matches(sentence, "\\b(practice|training)\\b.*\\b(and|und)\\b.*" + TellGuard.event + "|" + TellGuard.event + "\\b.*\\b(and|und)\\b.*\\b(practice|training)\\b")
            if competition == nil || both, !called, !emergency, !condition, let happening = practiceHere, !(happening && report), !TellGuard.wantsNoPractice(sentence) {
                // "No practice until Monday": Monday's is on again.
                let backThatDay = !happening && range?.from == today && TellGuard.matches(sentence, #"\b(until|till|til) (?!after\b)"#) && !words.contains("from")
                let lasts = !happening && TellGuard.matches(sentence, #"\b(for|für|next|nächsten) (the )?\d+ (days?|weeks?|tage|wochen)\b"#)
                let missed = !happening && TellGuard.missedPractice(sentence)
                // "I missed practice this week": which days isn't said, and the days still ahead aren't meant. "My friend missed practice": theirs.
                if missed, (range?.days ?? 1) > 1 || TellGuard.isAboutSomeoneElse(words, sentence) {
                    leave(said)
                    return
                }
                if !happening, range == nil, !lasts, let past, past < today, saidPast || missed {
                    // "I missed practice on Monday", "practice was cancelled yesterday": the day that is over, never next Monday's.
                    var days = missed && listed.count > 1 ? listed.compactMap { $0 > today ? calendar.date(byAdding: .day, value: -7, to: $0) : $0 } : [past]
                    if missed, containsAny(words, sentence, ["today", "heute"]) { days.append(today) }
                    for day in Set(days).sorted() { result.proposals.append(.practice(from: day, days: 1, happening: false)) }
                    understood = true
                } else if range != nil || dayHere != nil || lasts {
                    for span in spans(1) where span.from >= today || span.days > 1 {
                        result.proposals.append(.practice(from: span.from, days: backThatDay ? max(1, span.days - 1) : span.days, happening: happening))
                    }
                    understood = true
                } else if !happening, TellGuard.matches(sentence, #"\b(during|over|in|during the|over the|in den|während der|über die) (the |our |my )?(\w+ )?(holidays?|break|vacation|\w*ferien)\b"#) {
                    // "No practice over winter break": nobody said when that is, so it isn't today's practice that goes.
                    leave(said)
                    return
                } else if past == nil, !pastPractice(words, sentence),
                          happening ? TellGuard.practiceIsOnNow(sentence) || !report : !report || words.contains("off") || containsAny(words, sentence, cancelWords) {
                    // "Practice is cancelled": today's, shown with its date.
                    result.proposals.append(.practice(from: today, days: 1, happening: happening))
                }
            }

            // Days with no training at all: "can't train Thursday", "rest day tomorrow", "keine Zeit am Freitag".
            let cannotTrain = containsAny(words, sentence, busyWords) && !TellGuard.restsSomethingElse(sentence) || TellGuard.matches(sentence, #"\b(can't|cannot|kann|können)\b[^,;]{0,40}\b(train|work out|nicht trainieren)\b"#) && !TellGuard.matches(sentence, #"\bkann\b[^,;]*(?<!nicht )\btrainieren\b"#)
            let alsoNoWorkout = practiceHere == false && TellGuard.wontTrain(sentence)
            if !hasStatus, !exams, alsoNoWorkout || (practiceHere == nil && !report), !condition, focus == nil, cannotTrain || TellGuard.wontTrain(sentence) || TellGuard.wantsDaysOff(sentence), !TellGuard.isOffSchool(sentence), !TellGuard.dayOffIsBehind(sentence), !timeBehind, !TellGuard.matches(sentence, #"\bnot training (that |very |as |so )?(enough|hard|much|well|properly|right|legs|upper|core|my )"#),
               !containsAny(words, sentence, ["yesterday", "last night", "gestern", "vorgestern", "was a rest day", "war ein ruhetag"]) {
                for span in spans(1) where span.from >= today { result.proposals.append(.busy(from: span.from, days: span.days)) }
            }

            if let focus {
                // Only today: a later day's workout is still made from what happens until then, and the answer says so.
                if range == nil, dayHere.map({ calendar.isDate($0, inSameDayAs: today) }) ?? true {
                    result.proposals.removeAll { if case .focus = $0 { true } else { false } }
                    result.proposals.append(.focus(day: today, focus))
                    understood = true
                } else if range == nil, let day = dayHere, day > today {
                    note(.focusLater(day: day))
                    understood = true
                } else {
                    leave(said)
                    return
                }
            }

            remember(from: before.0, said: said, corrects: corrects, whole: whole, guessedDays: range == nil && forDays(sentence) == nil)

            if !emergency, dayHere.map({ $0 <= today && $0 >= (calendar.date(byAdding: .day, value: -1, to: today) ?? today) }) ?? true, TellGuard.saysHowTheNightWas(sentence), !TellGuard.isAboutSomeoneElse(words, sentence) {
                nightSaid.append(.slept(hours: TellGuard.hoursSlept(sentence)))
            }
            // Nerves stand beside the game they are about ("nervous about tomorrow's game"); everything else only where the
            // sentence says nothing more.
            let feeling = emergency || TellGuard.isAboutSomeoneElse(words, sentence) ? nil : TellGuard.feeling(sentence)
            if feeling == .nervous { feelingSaid = .nervous }
            if missedOwn, !changed(self), !emergency, !condition, let past, past < today {
                note(.missedBefore)
                understood = true
            }
            if !changed(self), !emergency, !condition, head == .none {
                // Over: said so, and nothing ahead is touched.
                let day = past ?? found.flatMap { $0 <= today ? $0 : calendar.date(byAdding: .day, value: -7, to: $0) }
                let lately = TellGuard.lastDays(sentence, today: today, calendar: calendar)
                if behind, outcome == nil, !TellGuard.mayBeSchoolFinals(sentence), let first = lately.first ?? day, first <= today {
                    note(.competitionBefore(days: lately.isEmpty ? [first] : lately))
                    competitionBefore = (whole, lately.last ?? first)
                    understood = true
                } else if TellGuard.dayOffIsBehind(sentence) {
                    note(.missedBefore)
                    understood = true
                } else if timeBehind, kindNamed == nil || TellGuard.mayBeSchoolFinals(sentence), containsAny(words, sentence, examWords + busyWords) || TellGuard.matches(sentence, #"\b(had|took|wrote) (a |my |an |two )?(\w+ )?tests?\b|\b(was|were) away\b"#) || schoolTest || TellGuard.saysSchoolFinals(sentence)
                            || containsAny(words, sentence, travelWords) || containsAny(words, sentence, holidayWords) {
                    note(.over)
                    understood = true
                }
            } else if behind, let past, past <= today { competitionBefore = (whole, past) }
            // Understood, but one thing is missing: asked for, not guessed.
            // "I don't feel like training", "kein Bock heute": asked what would help. Never a day off by itself.
            if !changed(self), session == nil, !emergency, !condition, (past ?? today) >= today, (dayHere ?? today) >= today, TellGuard.wantsLess(sentence) || TellGuard.wantsNoPractice(sentence) || TellGuard.dayIsFull(sentence) || missedOwn {
                ask(.lessToday(day: dayHere ?? today))
                return
            }

            if !changed(self), session == nil, !emergency, !condition {
                if TellGuard.trainedAlready(sentence) {
                    need(Need(kind: .whatWasTrained, sentence: said, day: past ?? today))
                    return
                }
                // "I can train today after all": how long isn't said.
                let ended = TellGuard.practiceEndedEarly(sentence)
                if ended || TellGuard.gymClosesLater(sentence) || (TellGuard.canTrain(sentence) && (dayHere != nil || corrects)) || TellGuard.wantsShorter(sentence) {
                    need(Need(kind: .minutesNow, sentence: said, day: ended ? today : dayHere ?? today))
                    return
                }
            }

            // "The gym is open": changes nothing by itself, but it answers a "the gym is closed" in the same message.
            if result.proposals.count == before.0, containsAny(words, sentence, gymOpenWords), !condition {
                gymOpen.append((dayHere ?? today, said, corrects))
            }

            // Goals: "I want to get faster", "ich will stärker werden".
            if !report || containsAny(words, sentence, ["want", "wanna", "goal", "goals", "möchte", "ziel"]),
               containsAny(words, sentence, ["want", "wanna", "goal", "goals", "improve", "better", "become", "get", "work", "möchte", "will", "ziel", "ziele", "verbessern", "besser", "werden"]) {
                for (keys, goal) in goalWords where containsAny(words, sentence, keys) && !goals.contains(goal) {
                    goals.append(goal)
                }
            }

            // "No gym tomorrow but I can run": the first half counts, the second is shown as not used.
            let added = result.proposals.dropFirst(before.0)
            if !added.isEmpty, let instead = TellGuard.insteadPart(sentence), !TellGuard.canTrain(instead),
               !added.contains(where: { if case .equipment = $0 { true } else { false } }) {
                let alone = TellParser.parse(instead, now: now, calendar: calendar, locale: locale, asksPlan: false)
                if alone.proposals.isEmpty, alone.moves.isEmpty, alone.needs.isEmpty, alone.off.isEmpty, alone.asks.isEmpty, alone.safety == nil { result.unread.append(instead) }
            }

            if !changed(self), !understood, TellGuard.matches(sentence, #"\b(fine|better|good|ok|okay|gut|besser) (now|again)\b|\bwieder (gut|besser|ok|okay|in ordnung)\b"#), !painAreas(words, sentence).isEmpty { note(.painOver) }
            if !changed(self), !understood, !isSmallTalk(words), !feelsFine(words, sentence), !TellGuard.saysCalm(said), !(TellGuard.saysHowTheNightWas(sentence) && !nightSaid.isEmpty) {
                if let feeling { feelingSaid = feelingSaid ?? feeling } else { leave(said, unsure: false) }
            }
        }

        /// "Forget the last change": what this message said so far, else the last thing kept. Pain and a knock to the head
        /// are never taken back by it: they have their own way out.
        private mutating func takeBackWhatWasSaid() {
            guard result.proposals.contains(where: isPlanChange) || !result.moves.isEmpty || !result.off.isEmpty || !result.needs.isEmpty || !goals.isEmpty || session != nil else {
                result.undo = true
                return
            }
            result.proposals.removeAll(where: isPlanChange)
            (result.moves, result.off, result.needs) = ([], [], [])
            (goals, session, origin, gymOpen, lastDays, lastSeason) = ([], nil, [], [], nil, nil)
            result.asks.removeAll { switch $0 { case .painPlace, .headHit: false; default: true } }
        }

        /// "I meant tomorrow, not today": what was just said goes to that day, else what was kept before this message.
        private mutating func shift(to: Date, from: Date?, said: String) {
            let shifted = result.proposals.map { onDay($0, to: to, from: from, calendar: calendar) }
            if shifted != result.proposals {
                result.proposals = shifted
                for index in origin.indices { origin[index].proposal = onDay(origin[index].proposal, to: to, from: from, calendar: calendar) }
            } else if result.proposals.isEmpty, result.moves.isEmpty {
                result.redirect = Redirect(from: from, to: to)
            } else {
                leave(said, unsure: false)
            }
        }

        /// "Until then": how many days from today to the day before the one just named.
        private func untilThen() -> Int? {
            let event = result.proposals.reversed().lazy.compactMap { if case .competition(let day, _, _, _) = $0 { day } else { nil } }.first
            guard let named = result.moves.last?.to ?? event ?? lastDays?.days.first,
                  let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: named)).day, (1...14).contains(days) else { return nil }
            return days
        }

        /// Where the new day changes came from, and which days the next part of the sentence is about.
        private mutating func remember(from first: Int, said: String, corrects: Bool, whole: Int, guessedDays: Bool) {
            var about: [Date] = []
            for proposal in result.proposals.dropFirst(first) {
                if dayKind(proposal, calendar: calendar) != nil { origin.append(Said(proposal: proposal, sentence: said, corrects: corrects, whole: whole)) }
                var on = planDays(proposal, calendar: calendar)
                // "I'm sick and practice is cancelled": the sick days are the app's own guess, so practice is off on the first one only.
                if case .dayStatus = proposal, guessedDays { on = Array(on.prefix(1)) }
                for day in on where !about.contains(day) { about.append(day) }
                if case .practice(_, _, true) = proposal { practiceOnIn = whole }
            }
            if !about.isEmpty { lastDays = (whole, about.sorted()) }
        }

        /// The day it is and the day it isn't.
        func swappedDays(_ sentence: String) -> (to: Date, from: Date)? {
            let day = "(" + TellGuard.weekday + "|today|tomorrow|heute|morgen)"
            for (pattern, toFirst) in [("\\b" + day + "\\b[^;]*?\\b(?:instead of|not|rather than|statt|anstatt|nicht)(?: on| am| the)? " + day + "\\b(?!.*\\binstead\\b)", true), ("\\b" + day + "(?:'s)?\\b[^;]*?\\b(?:is|ist)(?: now| jetzt)?(?: on| am)? " + day + "\\b(?: instead| stattdessen)", false)] {
                guard let match = TellGuard.pattern(pattern)?.firstMatch(in: sentence, range: NSRange(location: 0, length: (sentence as NSString).length)), match.numberOfRanges > 2,
                      let a = date(in: (sentence as NSString).substring(with: match.range(at: 1))), let b = date(in: (sentence as NSString).substring(with: match.range(at: 2))), a != b else { continue }
                return toFirst ? (a, b) : (b, a)
            }
            return nil
        }

        private mutating func readSwap(_ sentence: String, said: String, to: Date, from: Date, kind: CompetitionWord?) {
            if let kind {
                let time = findTime(sentence)
                result.moves.append(Move(from: from, to: at(to, time), hasTime: time != nil, kind: kind, sentence: said, note: opponent(sentence)))
            } else {
                result.proposals.append(.practice(from: from, days: 1, happening: false))
                result.proposals.append(.practice(from: to, days: 1, happening: true))
            }
        }

        /// The game, race or practice that changes its day or time.
        private mutating func readMove(_ sentence: String, said: String, target: String?, kind: CompetitionWord?, nowOn: Bool) {
            let source = TellGuard.moveSource(sentence) ?? target.map { sentence.replacingOccurrences(of: $0, with: "") } ?? sentence
            let span = target.flatMap { findRange($0, words: tokens($0), now: now, calendar: calendar, monthFirst: monthFirst) }
            var targetDay = span?.from ?? target.flatMap { date(in: $0) }
            let was = findRange(source, words: tokens(source), now: now, calendar: calendar, monthFirst: monthFirst)
            let sourceDay = was?.from ?? date(in: source)
            // "From Tuesday to Thursday" on a Wednesday: the Thursday after that Tuesday.
            if let day = targetDay, let sourceDay, day < sourceDay, TellGuard.moveSource(sentence) != nil { targetDay = calendar.date(byAdding: .day, value: 7, to: day) }
            let time = target.flatMap { findTime("at " + $0) ?? findTime($0) }
            if let kind, let day = targetDay ?? (time == nil ? nil : sourceDay), day >= today {
                let onlyTime = TellGuard.moveSource(sentence).map { findTime("at " + $0) != nil && date(in: $0) == nil } ?? false
                let newTime = time != nil && sourceDay == nil && TellGuard.matches(sentence, #"\b(time|start|starts|kick-?off|uhrzeit|anstoß)\b"#)
                result.moves.append(Move(from: targetDay == nil || onlyTime || newTime ? day : sourceDay, to: at(day, time), hasTime: time != nil, kind: kind, sentence: said,
                                         days: max(1, min(span?.days ?? 1, 4)), fromDays: max(1, min(was?.days ?? 1, 4)), note: opponent(sentence)))
            } else if let kind {
                // A game that moves without a new day: only the athlete knows it.
                need(Need(kind: .newGameDay, sentence: said, day: sourceDay, competition: kind))
            } else if let day = targetDay, let sourceDay, sourceDay != day {
                result.proposals.append(.practice(from: sourceDay, days: 1, happening: false))
                result.proposals.append(.practice(from: day, days: 1, happening: true))
            } else if nowOn, let day = targetDay {
                // "Practice is now on Thursday" without the old day only says that Thursday is on.
                result.proposals.append(.practice(from: day, days: 1, happening: true))
            } else {
                // A new time for practice, or a day that wasn't said: the app can't store the one or know the other.
                leave(said)
            }
        }

        /// A sentence about practice or a game that changes nothing: not used, unless it says how the body is.
        private mutating func setAside(_ said: String, _ sentence: String, _ words: [String], emergency: Bool) {
            let before = (result.proposals.count, result.asks.count)
            readPain(sentence, words, emergency: emergency, headSaid: false)
            let tired = fatigue(sentence)
            for (regions, level) in tired { result.proposals.append(.fatigue(day: today, regions: regions, level: level)) }
            if tired.isEmpty, let level = tiredAllOver(words, sentence) { ask(.tiredPlace(day: today, level: level)) }
            if TellGuard.mayBeSick(sentence) { result.proposals.append(.dayStatus("sick", from: today, days: 2)) }
            if before == (result.proposals.count, result.asks.count) { leave(said) }
        }

        /// The days a competition could be on when only a week or a weekend was said. Empty where the words settle it: a tournament
        /// fills its weekend, and "games this weekend" are more than one.
        func openDays(_ range: (from: Date, days: Int), kind: CompetitionWord, _ sentence: String, _ words: [String]) -> [Date] {
            guard let loose = TellParser.looseRange(sentence, words: words, now: now, calendar: calendar), loose == range, range.days > 1 else { return [] }
            if range.days == 2, TellGuard.matches(sentence, #"\b(weekend|wochenende)\b"#),
               kind == .tournament || TellGuard.matches(sentence, #"\b(games|matches|races|meets|both|two|2|beide|zwei|spiele|rennen|wettkämpfe)\b"#) { return [] }
            return (0..<range.days).compactMap { calendar.date(byAdding: .day, value: $0, to: range.from) }
        }

        private mutating func readPain(_ sentence: String, _ words: [String], emergency: Bool, headSaid: Bool) {
            if TellGuard.painIsOver(sentence), !headSaid { note(.painOver) }
            guard mentionsPain(sentence, words) else { return }
            var areas = painAreas(words, sentence)
            // "My neck is stiff and hurts after the game": already said where, so it isn't asked again.
            if areas.isEmpty, !headSaid, let before = placeBefore?.areas, before != ["head"], !TellGuard.matches(sentence, #"\b(my|mein\w*|something|etwas|else)\b"#) { areas = before }
            // The head has its own path; other places in the same sentence are kept.
            if headSaid, areas.isEmpty { return }
            if !headSaid, containsAny(words, TellGuard.withoutHeadIdioms(sentence), head) {
                // "My head hurts": a pause when it comes with training or a game, else one question.
                if TellGuard.matches(sentence, #"\b(game|match|practice|training|hit|fall|fell|tackle|crash|collision|spiel|sturz|gestürzt|gefallen|zusammenstoß|zusammengestoßen)\b"#) || painLevel(sentence) == "lot" {
                    if !result.proposals.contains(.headKnock) { result.proposals.append(.headKnock) }
                } else { ask(.headHit) }
                result.safety = headLine
                areas.removeAll { $0 == "head" }
                guard !areas.isEmpty else { return }
            }
            let level = painLevel(sentence)
            if areas.isEmpty {
                // Not body words ("that loss hurts", "we got pulled over") are only asked about when they say pain.
                guard containsAny(words, sentence, ["hurt", "hurts", "hurting", "pain", "painful", "injured", "injury", "sprained", "strained", "torn", "tore", "dislocated", "ache", "aches", "aching",
                                                    "cramp", "cramps", "cramping", "swollen", "swelling", "weh", "schmerz", "schmerzen", "schmerzt", "verletzt", "verletzung", "gezerrt", "zerrung", "geprellt",
                                                    "prellung", "verstaucht", "umgeknickt", "krampf", "krämpfe", "geschwollen"]) || TellGuard.barelyWalks(sentence),
                      !TellGuard.matches(sentence, #"\b(loss|losing|niederlage|feelings|progress|gains|performance|chances|pride|our team|the team|gefühle)\b"#), !emergency else { return }
                ask(.painPlace(level: level))
                result.safety = result.safety ?? TellSafety.pain
                return
            }
            result.proposals.append(.pain(areas: areas, level: level))
            if level == "lot" || containsAny(words, sentence, ["sharp", "swollen", "swelling", "stechend", "geschwollen"]) {
                result.safety = result.safety ?? TellSafety.pain
            }
        }

        private(set) var statusRead = false

        /// Sick, travel, holiday — over a span when one was given ("Friday until Monday").
        private mutating func readStatus(_ sentence: String, _ words: [String], denied: Bool, spans: (Int) -> [(from: Date, days: Int)], practiceDenied: Bool, seasonSaid: Bool,
                                         competitionSaid: Bool) {
            statusRead = false
            // "Kopf angeschlagen" is the head's own path, not under the weather.
            let bumped = TellGuard.replacing(sentence, #"\bkopf\b[^,;]{0,20}\bangeschlagen\b"#, with: " ")
            // "Sick game", "sick goal": praise.
            let ill = TellGuard.replacing(bumped, #"\bsick (game|play|goal|shot|workout|practice|win|moves?|save|dunk|catch|pass|session|race|jump)\b"#, with: " ")
            let sick = containsAny(tokens(ill), ill, sickWords)
            let stillUnwell = ["not feeling better", "not better", "not feeling any better", "don't feel better", "don't feel any better", "nicht besser", "noch krank", "still sick", "still ill", "still feel sick", "immer noch krank", "not over my cold"].contains(where: sentence.contains)
            let well = !stillUnwell && (containsAny(words, sentence, wellAgainWords) || TellGuard.isBackFromIllness(sentence) || (denied && sick) || (sick && TellGuard.isFineNow(sentence)))
            func add(_ status: String, _ fallback: Int) { for span in spans(fallback) { result.proposals.append(.dayStatus(status, from: max(span.from, status == "sick" ? min(today, span.from) : span.from), days: span.days)) } }
            statusRead = true
            if well {
                if !result.proposals.contains(.wellAgain) { result.proposals.append(.wellAgain) }
            } else if stillUnwell {
                add("sick", 2)
            } else if sick, TellGuard.sicknessIsPast(sentence) {
                note(.sickBefore)
            } else if !sick, TellGuard.saysTheReturn(sentence) {
                // "Back from vacation" is never a new week of it. A return still to come changes nothing and is shown as not read.
                if TellGuard.isBackNow(sentence) { if !result.proposals.contains(.backHome) { result.proposals.append(.backHome) } } else { statusRead = false }
            } else if denied || !sick && (containsAny(words, sentence, travelWords) || containsAny(words, sentence, holidayWords)) && TellGuard.timeIsBehind(sentence) {
                // "The trip got cancelled": nothing to add. "I was on vacation last week": nothing ahead to add.
            } else if sick {
                // "Sick since Monday" starts today for the plan; days already over stay as they were.
                let since = TellGuard.matches(sentence, #"\b(since|seit)\b"#)
                if since { result.proposals.append(.dayStatus("sick", from: today, days: 2)) } else { add("sick", 2) }
            } else if containsAny(words, sentence, travelWords) || TellGuard.matches(sentence, #"\b(fahren?|fliegen?|bin|sind)\b[^,;]*\bweg\b"#), !competitionSaid, !TellGuard.painIsOver(sentence), !TellGuard.matches(sentence, #"\b(not|nicht|no longer)\b"#) {
                add("travel", 1)
            } else if containsAny(words, sentence, holidayWords) && !holidayIsOnlyADate(sentence) && !practiceDenied && !seasonSaid {
                add("holiday", 7)
            } else {
                statusRead = false
            }
        }
        /// "Did a workout" with nothing in it is asked about, never saved as nothing. With its length it is a workout, whatever it trained.
        private mutating func close(_ draft: WorkoutDraft) {
            if draft.names.isEmpty && draft.qualities.isEmpty && draft.minutes == nil {
                need(Need(kind: .whatWasTrained, sentence: sessionSaid, day: draft.day, level: draft.level))
            } else {
                result.proposals.append(draft.proposal)
                if draft.level == nil { result.guessedEffort.insert(draft.proposal) }
            }
        }

        /// The same thing said twice about one day: a correction wins, two plain statements that disagree cancel each other out.
        private mutating func settle() {
            let calendar = calendar
            func slot(_ said: Said) -> DaySlot? { dayKind(said.proposal, calendar: calendar) }
            var conflicts: [String] = []
            func disagree(_ lines: [String]) { for line in lines where !conflicts.contains(line) { conflicts.append(line) } }
            var settled: [Said] = []
            for said in origin {
                guard let at = settled.firstIndex(where: { slot($0) == slot(said) }), settled[at].proposal != said.proposal else {
                    settled.append(said)
                    continue
                }
                let old = settled[at]
                if said.corrects {
                    result.proposals.removeAll { $0 == old.proposal }
                    settled[at] = said
                } else {
                    disagree([old.sentence, said.sentence])
                    result.proposals.removeAll { $0 == old.proposal || $0 == said.proposal }
                }
            }
            for open in gymOpen {
                let gym = DaySlot(kind: "gym", day: calendar.startOfDay(for: open.day))
                guard let closed = settled.first(where: { slot($0) == gym }) else { continue }
                result.proposals.removeAll { $0 == closed.proposal }
                result.unread.removeAll { $0 == open.sentence.trimmingCharacters(in: .whitespaces) }
                if !open.corrects { disagree([closed.sentence, open.sentence]) }
            }
            // "Can't train" and a time for the same day: in one sentence the time counts ("can't train long, only 20 minutes"),
            // a correction counts, and two plain statements that disagree are asked about.
            for busy in settled {
                guard case .busy(let from, 1) = busy.proposal, result.proposals.contains(busy.proposal),
                      let time = settled.first(where: { slot($0) == DaySlot(kind: "time", day: calendar.startOfDay(for: from)) }),
                      result.proposals.contains(time.proposal) else { continue }
                if busy.whole == time.whole || time.corrects {
                    result.proposals.removeAll { $0 == busy.proposal }
                } else if busy.corrects {
                    result.proposals.removeAll { $0 == time.proposal }
                } else {
                    result.proposals.removeAll { $0 == busy.proposal || $0 == time.proposal }
                    disagree([busy.sentence, time.sentence])
                }
            }
            // "No gym" and what there is instead: on the days both name, what there is counts, whichever was said first.
            let equipped = Set(result.proposals.flatMap { if case .equipment = $0 { planDays($0, calendar: calendar) } else { [Date]() } })
            if !equipped.isEmpty {
                let noGym = result.proposals.filter { if case .noGym = $0 { true } else { false } }
                let left = noGym.filter { !Set(planDays($0, calendar: calendar)).isSubset(of: equipped) }
                if !noGym.isEmpty { result.proposals = left + result.proposals.filter { !noGym.contains($0) } }
            }
            result.conflicts = conflicts
            result.unread += conflicts
            result.unsure += conflicts
        }

        mutating func finish() {
            settle()
            if let session { close(session) }
            if !goals.isEmpty { result.proposals.append(.goals(Array(goals.prefix(3)))) }
            result.proposals = dedupe(result.proposals)
            // "Can't train because I'm sick": the sick days already say it.
            let sick = result.proposals.contains { if case .dayStatus("sick", _, _) = $0 { true } else { false } }
            let today = today, calendar = calendar
            if sick { result.proposals.removeAll { if case .busy(let from, _) = $0 { calendar.isDate(from, inSameDayAs: today) } else { false } } }
            // "Game on Sunday but I can't play": it isn't added first.
            let offDays = result.proposals.compactMap { if case .competitionOff(let date) = $0 { date } else { nil } }
            result.proposals.removeAll { if case .competition(let date, _, _, _) = $0 { offDays.contains { calendar.isDate($0, inSameDayAs: date) } } else { false } }
            // Raw words in another language read as "Need to talk to someone?": the rest isn't called "not used".
            if result.proposals.contains(where: { if case .result = $0 { true } else { false } }) {
                result.notes.removeAll { if case .competitionBefore = $0 { true } else { false } }
            }
            if result.support { result.unread = [] } else if !result.emergency, let night = nightSaid.last(where: { $0 != .slept(hours: nil) }) ?? nightSaid.last { note(night) }
            // "I want to be less nervous" is a goal, and saved as one.
            if !result.support, !result.emergency, !goals.contains("confidence"), let feelingSaid { note(.feeling(feelingSaid)) }
            // The place was said in another sentence ("It hurts a lot. My knee."): no need to ask.
            if result.proposals.contains(where: { if case .pain = $0 { true } else { false } }) { result.asks.removeAll { if case .painPlace = $0 { true } else { false } } }
            if result.proposals.contains(.headKnock) { result.asks.removeAll { $0 == .headHit } }
            if result.proposals.contains(where: { if case .fatigue = $0 { true } else { false } }) { result.asks.removeAll { if case .tiredPlace = $0 { true } else { false } } }
            // No training today: nothing to train instead.
            if result.proposals.contains(where: { switch $0 { case .headKnock, .dayStatus("sick", _, _): true; default: false } }) {
                result.proposals.removeAll { if case .focus = $0 { true } else { false } }
            }
            // The answer is known after all: nothing left to ask.
            let settled = result.proposals.contains { switch $0 { case .time, .busy, .dayStatus, .headKnock, .fatigue, .focus: true; default: false } }
            if settled || result.support || result.emergency || result.asks.contains(where: { switch $0 { case .headHit, .tiredPlace: true; default: false } }) { result.asks.removeAll { if case .lessToday = $0 { true } else { false } } }
            if result.proposals.contains(where: { if case .time = $0 { true } else { false } }) { result.needs.removeAll { $0.kind == .minutesNow } }
            if result.proposals.contains(where: { if case .workout = $0 { true } else { false } }) { result.needs.removeAll { $0.kind == .whatWasTrained } }
            if result.emergency {
                result.safety = TellSafety.emergency
                // Chest pain is saved at the strictest level, as on the pain page.
                result.proposals = result.proposals.flatMap { proposal -> [Proposal] in
                    guard case .pain(let areas, let level) = proposal, areas.contains("chest"), level != "lot" else { return [proposal] }
                    let rest = areas.filter { $0 != "chest" }
                    return [.pain(areas: ["chest"], level: "lot")] + (rest.isEmpty ? [] : [.pain(areas: rest, level: level)])
                }
                // After fainting or chest pain nothing here adds training to today; the day is offered off.
                result.proposals.removeAll { proposal in
                    switch proposal {
                    case .practice(let from, _, true): calendar.isDate(from, inSameDayAs: today)
                    case .training, .workout, .time, .gameReport, .focus: true
                    case .competition(let date, _, _, _): calendar.isDate(date, inSameDayAs: today)
                    default: false
                    }
                }
                let off = result.proposals.contains { proposal in
                    switch proposal {
                    case .headKnock: true
                    case .busy(let from, _): calendar.isDate(from, inSameDayAs: today)
                    case .dayStatus("sick", let from, _): calendar.isDate(from, inSameDayAs: today)
                    default: false
                    }
                }
                if !off, result.questions.isEmpty || !result.statements.isEmpty { result.proposals.insert(.busy(from: today, days: 1), at: 0) }
                result.asks.removeAll { if case .tiredPlace = $0 { true } else { false } }
                result.needs.removeAll { $0.kind != .newGameDay }
            }
        }
    }


    /// "My legs feel fresh", "all good": read, and nothing to change.
    static func feelsFine(_ words: [String], _ sentence: String) -> Bool {
        if words.count <= 7, TellGuard.matches(sentence, #"(\b(not|no|nicht|kein\w*)\b|n't\b)( \w+){0,2} (tired|sore|soreness|exhausted|stiff|müde|kaputt|muskelkater|platt)\b"#) { return true }
        let fine = containsAny(words, sentence, ["fine", "fresh", "good", "great", "ok", "okay", "gut", "fit", "frisch", "super", "no pain", "keine schmerzen", "schmerzfrei"])
        // "My knee is not good" isn't fine.
        guard fine, words.count <= 8, !TellGuard.matches(sentence, #"(\b(not|never|nicht)\b|n't\b)( \w+){0,2} (fine|fresh|good|great|ok|okay|gut|fit|frisch|super)\b"#) else { return false }
        return regionWords.contains { containsAny(words, sentence, $0.0) } || areaWords.contains { containsAny(words, sentence, $0.0) }
            || TellGuard.matches(sentence, #"\b(i'm|i am|i feel|feeling|all|alles|mir geht|bin|no pain|keine schmerzen|schmerzfrei)\b"#)
    }

    /// "I'm so tired", "bin kaputt" without a body part: how much (1–3), or nil. "Tired of losing" isn't it.
    static func tiredAllOver(_ words: [String], _ sentence: String) -> Int? {
        let all = ["tired", "exhausted", "cooked", "dead", "drained", "gassed", "wrecked", "destroyed", "fried", "sore", "smoked", "worn out", "run down", "knackered", "beat up", "no energy", "sluggish", "fatigued", "achy", "stiff",
                   "müde", "kaputt", "platt", "erschöpft", "fertig", "groggy", "schlapp", "ausgelaugt", "erledigt", "muskelkater", "keine energie"]
        guard containsAny(words, sentence, all), !TellGuard.matches(sentence, #"\b(tired|sick) of\b|\bfertig mit\b|\b(phone|battery|car|field|pitch)\b"#),
              !TellGuard.matches(sentence, #"(\b(not|never|nicht|keine?n?)\b|n't\b)( (really|so|that|very|too|even|mehr|sehr|total|wirklich|feeling|feel))* (tired|exhausted|sore|cooked|drained|müde|kaputt|platt|erschöpft|muskelkater)\b|\b(anymore|any more|nicht mehr|no longer)\b"#),
              words.count <= 3 || TellGuard.matches(sentence, #"\b(i'm|i am|i feel|im|we're|feel|feeling|felt|bin|fühle|fühl|habe|hab|have|got|so|really|super|total|was|war)\b"#) else { return nil }
        return containsAny(words, sentence, mildWords) ? 1 : containsAny(words, sentence, strongWords) ? 3 : 2
    }

    /// "My legs aren't sore anymore", "Beine nicht mehr müde": the regions that are back to normal.
    static func fatigueIsOver(_ sentence: String) -> [String] {
        let words = tokens(sentence)
        guard containsAny(words, sentence, fatigueWords),
              TellGuard.matches(sentence, #"\b(no longer|not|aren't|isn't|don't feel|nicht|kein\w*)\b[^,;]*\b(anymore|any more|mehr)\b|\bno longer\b|\b(soreness|muskelkater|tiredness) (is |ist )?(gone|weg|over|vorbei)\b"#) else { return [] }
        var out: [String] = []
        for (keys, region) in regionWords where containsAny(words, sentence, keys) && !out.contains(region) { out.append(region) }
        return out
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
        case .time(let day, _), .focus(let day, _): (day, 1)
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

    /// Each day of a list, also after a "no" with "or" ("can't train today, tomorrow or Friday"). Not when the last day belongs to
    /// what follows ("25 minutes today and tomorrow no practice").
    static func listedDays(_ sentence: String, now: Date, calendar: Calendar, monthFirst: Bool) -> [Date] {
        let listed = moreDays(sentence, now: now, calendar: calendar, monthFirst: monthFirst)
        if !listed.isEmpty { return listed.sorted() }
        let day = "(?:" + TellGuard.weekday + "|today|tomorrow|heute|morgen|übermorgen)"
        if TellGuard.matches(sentence, "\\b" + day + "\\s*,?\\s+(?:and|und)\\s+(?:on |am )?" + day + "\\s+(?:off|free|frei|no|kein|i|we|ich|wir)\\b") { return [] }
        return findDays(sentence, now: now, calendar: calendar, monthFirst: monthFirst)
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

    /// A moved competition as changes to the athlete's own list: the one on the day named (else the next one to come, of the same
    /// kind when there is one) goes, and it is added on its new day with the opponent it had. Only a new time: the same day again
    /// with the time. `known`: upcoming competitions.
    public static func moved(_ move: Move, known: [Known], now: Date = .now, calendar: Calendar = .current) -> [Proposal] {
        let today = calendar.startOfDay(for: now)
        let upcoming = known.filter { $0.date >= today }.sorted { $0.date < $1.date }
        let next = upcoming.first { $0.kind == move.kind } ?? upcoming.first
        // A day was named and nothing is saved there: only the new day, never another competition gone.
        let old: Known? = if let day = move.from { upcoming.first { calendar.isDate($0.date, inSameDayAs: day) } } else { next }
        let note = move.note ?? old?.note
        let added: [Proposal] = (0..<max(1, move.days)).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: move.to).map {
                .competition(date: offset == 0 ? $0 : calendar.startOfDay(for: $0), kind: move.from == nil ? move.kind : old?.kind ?? move.kind, note: note, hasTime: move.hasTime && offset == 0)
            }
        }
        guard let old, !calendar.isDate(old.date, inSameDayAs: move.to) else { return added }
        let gone = move.fromDays < 2 ? [old.date] : upcoming.map(\.date).filter { date in
            guard let from = move.from, let end = calendar.date(byAdding: .day, value: move.fromDays, to: from) else { return date == old.date }
            return date >= from && date < end
        }
        return gone.map { .competitionOff(date: calendar.startOfDay(for: $0)) } + added
    }

    /// A competition the athlete already has.
    public struct Known: Sendable, Equatable {
        public var date: Date
        public var kind: CompetitionWord?
        public var note: String?
        public init(date: Date, kind: CompetitionWord? = nil, note: String? = nil) { self.date = date; self.kind = kind; self.note = note }
    }

    public static func moved(_ move: Move, known: [Date], now: Date = .now, calendar: Calendar = .current) -> [Proposal] {
        moved(move, known: known.map { Known(date: $0) }, now: now, calendar: calendar)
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
        // "Can you play with a concussion" asks about anybody; "can you add a game" asks the app.
        if ["can you", "can i", "kann ich", "can we"].contains(pair), words.count > 2, ["play", "train", "run", "practice", "sleep", "eat", "get", "still", "lift", "work", "trainieren", "spielen"].contains(words[2]), asked || pair == "can you" { return true }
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
        "cant go to the gym", "gym is closed", "gym closed", "no equipment", "without equipment", "without any equipment", "don't have any equipment", "don't have equipment", "dont have equipment", "no weights", "bodyweight only",
        "only bodyweight", "just bodyweight", "body weight only", "only my bodyweight", "own bodyweight", "hotel gym",
        "kein gym", "kein richtiges gym", "kein fitnessstudio", "kein studio", "keine geräte", "ohne geräte", "keine hanteln", "nur eigengewicht",
        "mit eigengewicht", "ohne gym", "fitnessstudio zu", "gym zu", "gym hat zu", "studio hat zu",
    ]

    static func mentionsNoGym(_ sentence: String) -> Bool {
        noGymPhrases.contains(where: sentence.contains) || sentence.range(of: gymIsShut, options: .regularExpression) != nil
            || TellGuard.matches(sentence, #"\b(no access to|can't (go|get|make it) to|can't use|cannot (go|get) to|not at|kann nicht (ins|zum)|nicht ins|komme nicht (ins|zum)) (the |my |our )?(gym|weight ?room|fitnessstudio|studio|kraftraum)\b"#)
    }
    /// Closed, never the German for too full or too far away.
    static let gymIsShut = "(^| )(gym|studio|fitnessstudio|kraftraum) (ist |hat )?(heute |morgen )?(zu|geschlossen|dicht)($|,| und| bis| heute| morgen| am)|(^| )gym (is not|isn't|isnt) open|(^| )gym is shut|\\b(can't|cant|cannot|can not) (do|use|get to|make it to|make) (the )?gym\\b|\\bkann (heute |morgen )?nicht (ins|in das|zum) (gym|studio|fitnessstudio)\\b"

    /// false: practice is off ("no practice Friday"); true: practice is on ("extra practice Saturday"); nil: not about practice.
    static func practiceChange(_ words: [String], _ sentence: String) -> Bool? {
        if containsAny(words, sentence, ["practice", "training", "teamtraining", "mannschaftstraining"]), TellGuard.cancelIsDenied(sentence) { return true }
        if TellGuard.practiceIsMissed(sentence) || TellGuard.missedPractice(sentence) { return false }
        // "Coach gave us the week off": practice, not the athlete's own workouts.
        if TellGuard.matches(sentence, #"\b(gave|gives|giving) us (this|next) week off\b"#) { return false }
        // "Coach gave us tomorrow off".
        if TellGuard.matches(sentence, "\\b(gave|gives|giving) us (the |" + TellGuard.weekday + "|today|tomorrow)( day)? ?off\\b") { return false }
        let off = list("practiceOff", ["no practice", "no team practice", "practice is cancelled", "practice is canceled", "practice cancelled", "practice canceled",
                   "practice is off", "practice got cancelled", "practice got canceled", "skip practice", "skipping practice", "no training",
                   "kein training", "kein mannschaftstraining", "training fällt aus", "training ist abgesagt", "training abgesagt",
                   "fällt das training aus", "trainingsfrei", "kein vereinstraining", "coach cancelled practice",
                   "coach canceled practice", "practice is cancelled", "no prac", "practice rained out", "kein training mit der mannschaft",
                   "trainer hat abgesagt", "training fiel aus", "training fiel heute aus", "training wurde abgesagt"])
        if containsAny(words, sentence, off) { return false }
        // "Training fällt morgen aus", "practice tomorrow is cancelled".
        if containsAny(words, sentence, ["training", "practice"]),
           containsAny(words, sentence, ["abgesagt", "cancelled", "canceled", "called off", "postponed", "off", "rained out", "ausgefallen", "entfällt", "gestrichen", "gecancelt"])
            || (words.contains("fällt") && words.contains("aus")), !TellGuard.matches(sentence, #"\boff[- ]ice\b"#) { return false }
        let on = list("practiceOn", ["extra practice", "practice every day", "practice daily", "training jeden tag", "jeden tag training", "practice moved to", "practice is on", "we have practice", "i have practice", "have practice on",
                  "practice on", "practice at", "practice tomorrow", "practice today", "zusatztraining", "extra training", "training am",
                  "training ist am", "doch training", "doch wieder training", "training verschoben auf", "haben training", "habe training", "training morgen", "training heute",
                  "two-a-days", "two a days", "double practice", "morning practice", "early practice", "zwei einheiten", "doppeleinheit"])
        let named = #"(practice|training|teamtraining|mannschaftstraining)"#
        // "Practice Monday", "Dienstag Training", "practice tomorrow at 5": a practice on the day that is said.
        let onDay = TellGuard.matches(sentence, "\\b" + named + "( is| ist| am| on| at \\d+| um \\d+| uhr| this| next| nächsten| kommenden)* (" + TellGuard.weekday + "|today|tomorrow|tonight|heute|morgen|übermorgen)\\b")
            || TellGuard.matches(sentence, "\\b(" + TellGuard.weekday + "|today|tomorrow|tonight|heute|morgen|übermorgen)( we have| i have| haben wir| habe ich| ist| is)?( team| extra)? " + named + "\\b")
        if onDay || containsAny(words, sentence, on) { return TellGuard.negates(sentence, named) ? (saysNotThatDay(sentence) ? false : nil) : true }
        return nil
    }

    /// "Practice but not on Friday": the day it isn't.
    static func saysNotThatDay(_ sentence: String) -> Bool {
        TellGuard.matches(sentence, "\\b(not|nicht)( on| am)? (" + TellGuard.weekday + "|today|tomorrow|heute|morgen)\\b")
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
        // "December 28-30", "28 bis 30 Dezember", "Dec 28 to 30": one month for both.
        let names = months.flatMap(\.names).filter { $0.count >= 3 }.joined(separator: "|")
        for pattern in ["\\b(\(names)) (\\d{1,2})(?:st|nd|rd|th)? ?(?:-|–|to|until|through|thru|bis) ?(\\d{1,2})\\b(?! *[:.]\\d)", "\\b(\\d{1,2})\\.? ?(?:-|–|to|until|bis|bis zum) ?(\\d{1,2})(?:st|nd|rd|th)?\\.? (\(names))\\b"] {
            guard let match = TellGuard.pattern(pattern)?.firstMatch(in: sentence, range: NSRange(location: 0, length: (sentence as NSString).length)) else { continue }
            let parts = (1...3).map { (sentence as NSString).substring(with: match.range(at: $0)) }
            let numbers = parts.compactMap { Int($0) }
            guard numbers.count == 2, let month = months.first(where: { parts.contains(where: $0.names.contains) })?.number,
                  let first = upcoming(day: numbers[0], month: month, year: nil, now: today, calendar: calendar), let last = calendar.date(byAdding: .day, value: numbers[1] - numbers[0], to: first),
                  let found = span(first, last) else { continue }
            return found
        }
        // Words that join two days. " to " and dashes need a day on both sides.
        let connectors: [(String, Bool)] = [(" until ", false), (" till ", false), (" til ", false), (" through ", true), (" thru ", true),
                                            (" to ", true), (" bis einschließlich ", false), (" bis zum ", false), (" bis ", false),
                                            (" - ", true), (" – ", true), ("-", true)]
        let skip: Set<String> = ["the", "next", "on", "am", "zum", "zur", "einschließlich", "including", "and", "this", "dem", "den", "kommenden"]
        // "Until Friday no gym": the word that joins may come first.
        let sentence = " " + sentence
        for (connector, needsStart) in connectors {
            var from = sentence.startIndex
            // "Traveling to Spain Friday to Tuesday": the first "to" joins no days, the second does.
            for _ in 0..<4 {
                guard let hit = sentence.range(of: connector, range: from..<sentence.endIndex) else { break }
                from = hit.upperBound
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
                            || ["tomorrow", "morgen", "übermorgen", "today", "heute", "new", "neujahr", "silvester", "christmas", "weihnachten"].contains(head) {
                    let rest = rightWords.prefix(4).joined(separator: " ")
                    let raw = String(right.trimmingCharacters(in: .whitespaces).prefix(16))
                    end = findDate(raw, words: tokens(rest), now: now, calendar: calendar, monthFirst: monthFirst)?.day
                }
                guard let last = end, last >= start, let found = span(start, last) else { continue }
                return found
            }
        }
        return looseRange(sentence, words: words, now: now, calendar: calendar)
    }

    /// "This weekend", "this week", "next week": days without one of them being named.
    static func looseRange(_ sentence: String, words: [String], now: Date, calendar: Calendar) -> (from: Date, days: Int)? {
        let today = calendar.startOfDay(for: now)
        let next = containsAny(words, sentence, ["next weekend", "nächstes wochenende", "nächsten wochenende"])
        if next || containsAny(words, sentence, ["this weekend", "over the weekend", "the weekend", "on the weekend", "at the weekend",
                                                 "übers wochenende", "über das wochenende", "am wochenende", "dieses wochenende", "kommendes wochenende", "wochenende", "weekend"]), weekdayNumbers(in: sentence).isEmpty {
            let weekday = calendar.component(.weekday, from: today)
            if weekday == 1 && !next { return (today, 1) }
            let saturday = nextWeekday(7, after: today, skipThisWeek: next && weekday != 7, calendar: calendar)
            return (saturday, 2)
        }
        // "This week", "diese Woche": from today to Sunday.
        if containsAny(words, sentence, ["this week", "diese woche", "the rest of the week", "rest of the week", "den rest der woche"]), weekdayNumbers(in: sentence).isEmpty {
            let end = calendar.dateInterval(of: .weekOfYear, for: today).map { calendar.date(byAdding: .day, value: -1, to: $0.end) ?? today } ?? today
            return (today, max(1, (calendar.dateComponents([.day], from: today, to: end).day ?? 0) + 1))
        }
        if containsAny(words, sentence, ["next week", "nächste woche", "nächsten woche", "nächster woche", "kommende woche", "die ganze nächste woche"]), weekdayNumbers(in: sentence).isEmpty {
            return (nextWeekStart(today, calendar), 7)
        }
        return nil
    }

    /// "Next week". Said on a Sunday it starts tomorrow, also where the calendar's week begins on Sunday (the US).
    static func nextWeekStart(_ today: Date, _ calendar: Calendar) -> Date {
        func add(_ days: Int) -> Date { calendar.date(byAdding: .day, value: days, to: today) ?? today }
        if calendar.component(.weekday, from: today) == 1 { return add(1) }
        return calendar.dateInterval(of: .weekOfYear, for: add(7))?.start ?? add(7)
    }

    // MARK: Context: body, training, equipment, time

    static var fatigueWords: [String] { list("fatigue", fatigueWordsBuiltIn) }
    static let fatigueWordsBuiltIn = ["cooked", "dead", "destroyed", "tired", "fatigued", "heavy", "sore", "wrecked", "toast", "shot", "exhausted",
                               "smoked", "fried", "gone", "jelly", "spent", "drained", "stiff", "tight", "beat",
                               "gassed", "zonked", "rubbery", "noodles", "jello", "im arsch", "am arsch", "burnt", "burned", "worn", "beat up", "beaten up", "knackered",
                               "shattered", "sluggish", "flat", "dragging", "achy", "doms", "sore af", "run down",
                               "müde", "platt", "kaputt", "fertig", "muskelkater", "schwer", "tot", "durch", "erschöpft", "steif",
                               "erledigt", "ausgelaugt", "schlapp", "k.o.", "groggy", "matt", "lahm"]
    static var strongWords: [String] { list("strong", strongWordsBuiltIn) }
    static let strongWordsBuiltIn = ["cooked", "dead", "destroyed", "wrecked", "toast", "shot", "smoked", "fried", "gone", "jelly", "exhausted",
                              "very", "really", "super", "so", "extremely", "completely", "totally", "absolutely",
                              "platt", "kaputt", "fertig", "tot", "im arsch", "am arsch", "sehr", "total", "komplett", "extrem", "richtig"]
    static var mildWords: [String] { list("mild", mildWordsBuiltIn) }
    static let mildWordsBuiltIn = ["a bit", "a little", "slightly", "kind of", "kinda", "bisschen", "leicht", "etwas", "ein wenig"]

    /// Body regions for fatigue (ContextRegion raw values), most specific first.
    static var regionWords: [([String], String)] { keyed(regionWordsBuiltIn, TellLexiconStore.shared.lexicon.regions) }
    static let regionWordsBuiltIn: [([String], String)] = [
        (["calf", "calves", "wade", "waden"], "calves"),
        (["hamstring", "hamstrings", "hammies", "beinbeuger"], "hamstrings"),
        (["quad", "quads", "oberschenkel"], "quads"),
        (["hip", "hips", "groin", "leiste", "glute", "glutes", "booty", "hüfte", "hüften", "po", "gesäß"], "hips"),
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
            // "Not sore", "aren't tired anymore": nothing tired here. "Heavy leg day" is the workout, not how the legs feel.
            if TellGuard.matches(clause, #"\b(not|no|never|nicht|kein\w*|without|ohne|no longer)\b|n't\b|\b(anymore|any more|nicht mehr)\b"#) { continue }
            let said = fatigueWords.filter { containsAny(words, clause, [$0]) }
            if !said.isEmpty, said.allSatisfy({ ["heavy", "schwer", "tight", "flat", "gone", "shot", "beat", "fertig", "durch"].contains($0) }),
               TellGuard.matches(clause, #"\b(day|workout|session|squats?|deadlifts?|lifted|lift|lifting|did|trained|training|einheit|gemacht|trainiert|weights?|bench)\b"#) { continue }
            // Pain stays pain (its own safety path), never "tired".
            guard containsAny(words, clause, fatigueWords), !mentionsPain(clause, words),
                  !containsAny(words, clause, ["fine", "good", "great", "fresh", "ok", "okay", "gut", "fit", "frisch"]) || TellGuard.matches(clause, #"\b(but|though)\b"#) else { continue }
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
        let past = ["was", "were", "did", "had", "ran", "trained", "lifted", "worked", "hit", "went", "got", "barely", "mostly", "pushed", "killed", "crushed", "destroyed",
                    "war", "waren", "hatten", "hatte", "gespielt", "gehabt", "gemacht", "trainiert", "gelaufen", "gesprintet", "yesterday", "gestern"]
        let session = ["practice", "training", "teamtraining", "mannschaftstraining", "session", "race", "meet", "tournament", "turnier", "rennen", "wettkampf", "workout", "game", "match", "scrimmage", "scrimmaging", "gym", "lift", "lifting",
                       "sprints", "sprinting", "conditioning", "spiel", "einheit", "leg day", "upper day", "squats", "bench", "deadlifts",
                       "rdls", "rows", "pull-ups", "pullups", "shooting", "drills", "skills", "ran", "running",
                       // A sport's kinds of practice (`SportLanguage.kinds`): "dry land was brutal".
                       "dry land", "dryland", "trockentraining", "athletiktraining", "off-ice", "off ice", "on snow", "on the snow", "schneetraining", "erg", "ergo", "on the water", "on ice"]
        let intent = ["want", "wanna", "will", "going to", "gonna", "plan", "möchte", "werde", "should", "need to", "tomorrow", "morgen"]
        guard !containsAny(words, sentence, intent), !TellGuard.matches(sentence, #"\b(have|has|haben|habe|hat)\b[^,;]{0,20}\b(\#(TellGuard.weekday)|today|tonight|heute)\b(?!.*\b(gemacht|trainiert|gelaufen|done)\b)"#)
                || containsAny(words, sentence, ["was", "were", "had", "did", "war", "waren", "hatte", "hatten", "yesterday", "gestern"]) else { return false }
        // "Tons of sprints and my legs are cooked": what practice was made of, said without a verb.
        let made = ["sprints", "sprinting", "suicides", "conditioning", "scrimmaging", "plyos", "laps", "shuttles", "sprinten", "läufe",
                    "trockentraining", "schneetraining", "athletiktraining"]
        return (containsAny(words, sentence, past) && containsAny(words, sentence, session)) || containsAny(words, sentence, made)
    }

    /// "Yesterday", "last night", "gestern": the day before; a weekday in a report is the last one, not the next.
    static func pastDay(_ words: [String], _ sentence: String, found: Date?, now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        if containsAny(words, sentence, ["day before yesterday", "vorgestern"]) { return calendar.date(byAdding: .day, value: -2, to: today) }
        if containsAny(words, sentence, ["yesterday", "last night", "gestern", "gestern abend"]) {
            return calendar.date(byAdding: .day, value: -1, to: today)
        }
        guard let found, found > today else { return found }
        // A coming day named beside a report ("…, only 30 minutes tomorrow") is not when it happened.
        guard TellGuard.matches(sentence, "\\b\(TellGuard.weekday)\\b") else { return nil }
        // "I did squats on Monday" on a Wednesday: last Monday.
        let back = calendar.date(byAdding: .day, value: -7, to: found) ?? found
        return back <= today ? back : nil
    }

    /// What practice gave: "tons of sprints", "mostly conditioning", "barely ran, mostly shooting", "practice was brutal".
    static func trainingReport(_ words: [String], _ sentence: String) -> (qualities: [String], level: Int)? {
        // The athlete's own gym workout is read by `ownWorkout`.
        guard !containsAny(words, sentence, ["gym", "lifted", "lifting", "leg day", "upper day", "workout"]) || containsAny(words, sentence, ["practice", "training", "teamtraining", "game", "match", "spiel"]) else { return nil }
        let lots = ["lots of", "lot of", "tons of", "ton of", "a ton", "a lot", "so much", "loads of", "so many", "a bunch of", "many", "endless", "nonstop", "non-stop",
                    "all practice", "the whole practice", "mostly", "brutal", "insane", "crazy", "killer", "viele", "sehr viel", "nur", "brutal"]
        let hard = ["brutal", "hard", "tough", "killer", "intense", "insane", "crazy", "rough", "heavy", "two hours", "2 hours",
                    "hart", "anstrengend", "heftig", "brutal"]
        let normal = ["good", "fine", "okay", "ok", "normal", "solid", "alright", "decent", "nice", "great", "fun", "gut", "ganz gut", "in ordnung", "super"]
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
        let sessionNamed = containsAny(words, sentence, ["practice", "training", "teamtraining", "mannschaftstraining", "session", "game", "match", "race", "meet", "tournament", "turnier", "rennen", "wettkampf", "scrimmage", "spiel", "einheit",
                                                         "dry land", "dryland", "trockentraining", "athletiktraining", "off-ice", "off ice", "on snow", "on the snow", "schneetraining", "erg", "ergo", "on the water", "on ice"])
        if containsAny(words, sentence, hard) || (containsAny(words, sentence, lots) && !qualities.isEmpty && !qualities.contains("lowRunning")) {
            level = 3
        } else if containsAny(words, sentence, easy) {
            level = 1
            if !qualities.contains("lowRunning") { qualities.append("lowRunning") }
        }
        // "Practice was good", "we had practice": a normal practice (the page lets them say easy or hard). A game only with how hard.
        let practice = containsAny(words, sentence, ["practice", "training", "teamtraining", "mannschaftstraining", "dry land", "dryland", "trockentraining"])
        let plainly = practice && !mentionsPain(sentence, words) && !TellGuard.hasNegation(words, sentence) && TellGuard.headReading(sentence) == .none
            && (containsAny(words, sentence, normal) || TellGuard.matches(sentence, #"\b(had|hatte|hatten|did)\b[^,;]{0,14}\b(practice|training|teamtraining)\b|\bpractice (was|today was)\b"#))
        guard !qualities.isEmpty || (sessionNamed && level != 2) || plainly else { return nil }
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
           !TellGuard.matches(sentence, #"\b(did|do) (some |my |a )?(legs|arms|chest|back|core|abs|upper body|shoulders)\b"#),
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
        let intent = ["want", "wanna", "will", "going to", "gonna", "plan", "should", "need to", "tomorrow", "möchte", "werde", "morgen", "remind", "can you", "could you", "kannst du", "move", "next", "need a"]
        guard !containsAny(words, sentence, intent),
              !containsAny(words, sentence, ["practice", "teamtraining", "mannschaftstraining", "game", "match", "spiel", "scrimmage", "no gym", "kein gym", "no real gym"]) else { return false }
        if TellGuard.saysWhatIsPossible(sentence) || TellGuard.refusesWorkout(sentence) || TellGuard.wontTrain(sentence) || TellGuard.workoutIsToCome(sentence) { return false }
        if ownWorkout(words, sentence) != nil { return true }
        let named = ["workout", "work out", "worked out", "gym session", "went to the gym", "hit the gym", "was at the gym", "at the gym", "in the gym",
                     "lifted", "lifting", "leg day", "upper day", "push day", "pull day", "lift today", "weights", "krafttraining", "im gym",
                     "gym gemacht", "training im gym", "im fitnessstudio", "home workout", "workout at home", "lift", "lifted weights",
                     "pump", "strength session", "s&c", "weight room", "weightroom", "krafteinheit", "kraftraum", "zuhause trainiert",
                     "heimtraining", "pull workout", "push workout", "core workout", "ab workout", "arm day", "back day", "chest day"]
        if containsAny(words, sentence, named) { return true }
        // "I trained today", "heute trainiert": a workout, only not what (the page asks).
        if TellGuard.matches(sentence, #"\b(i|ich habe|ich hab|heute|gestern|habe) (\w+ )?(trained|exercised|trainiert)\b|\bi (did|got) (a |my )?(training|workout|session)\b|\b(did|trained|hit) (legs|arms|chest|back|core|abs|upper body|lower body|shoulders|glutes|full body)\b|\b(beine|arme|brust|rücken|oberkörper|core|bauch) (trainiert|gemacht)\b"#) { return true }
        // "Bench 60 kg 3x8": sets of a lift.
        if TellGuard.matches(sentence, #"\b\d{1,2}\s*(x|×|sets of)\s*\d{1,3}\b"#), !workoutParts(sentence).names.isEmpty { return true }
        // "Gym today: bench, rows, curls", "gym this morning".
        if TellGuard.saysHowTheGymIs(sentence) { return false }
        if words.first == "gym" || (words.contains("gym") && containsAny(words, sentence, ["today", "yesterday", "this morning", "tonight", "earlier",
                                                                                           "heute", "gestern"])) { return true }
        // "Did 30 minutes on the bike", "went for a run": the athlete's own cardio.
        let did = ["did", "went", "had", "trained", "rode", "ran", "swam", "rowed", "biked", "cycled", "gemacht", "war", "bin"]
        // "We did a ton of sprints" is practice.
        if containsAny(words, sentence, ["we", "wir"]), !words.contains("i"), !words.contains("ich") { return false }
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
        let clauses = TellGuard.withoutComingBack(TellGuard.withoutLeftOut(sentence))
            .replacingOccurrences(of: #"\b(but|aber)\b|,"#, with: "|", options: .regularExpression)
            // "I ran 20 min" is a run; "we ran out of time" isn't.
            .replacingOccurrences(of: #"\bran (for )?(?=\d|an hour|half an hour)(?!\d+([.,]\d+)? miles?\b)"#, with: "run ", options: .regularExpression)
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
            if !fatigue(clause).isEmpty && !containsAny(words, clause, ["workout", "trained", "did", "had"]) { continue }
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
        if containsAny(words, sentence, ["plenty of time", "lots of time", "all the time in the world", "have all the time", "got all the time", "viel zeit", "genug zeit"]), !TellGuard.hasNegation(words, sentence) { return 90 }
        return length(sentence, words)
    }

    /// A length named in the sentence, in minutes (5 minutes to 3 hours).
    static func length(_ sentence: String, _ words: [String]) -> Int? {
        if let both = TellGuard.hoursAndMinutes(sentence), both <= 180 { return both }
        if containsAny(words, sentence, ["half an hour", "halbe stunde", "half hour"]) { return 30 }
        if containsAny(words, sentence, ["an hour and a half", "eineinhalb stunden", "anderthalb stunden", "1.5 hours"]) { return 90 }
        if let match = sentence.range(of: #"\b(\d)[.,](\d)\s*(hours|hour|stunden|stunde|h)\b"#, options: .regularExpression) {
            let parts = sentence[match].components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
            if parts.count >= 2, parts[0] <= 3 { return parts[0] * 60 + parts[1] * 6 }
        }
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
        "school is crazy", "school stress", "schulstress", "stress in der schule", "lots of homework", "busy week at school", "project due", "essay due", "study for", "studying for", "history final",
        "so much homework", "tons of homework", "presentation at school", "school presentation", "math final", "english final", "science final", "chem final", "bio final",
        "prüfung", "prüfungen", "prüfungswoche", "prüfungsphase", "klausur", "klausuren", "klausurenphase", "schularbeit", "schularbeiten",
        "klassenarbeit", "klassenarbeiten", "abitur", "abi", "abiprüfung", "lernphase", "test in der schule", "viel schule", "viel zu lernen",
        "lernen muss", "stressige woche"]
    static var sickWords: [String] { list("sick", sickWordsBuiltIn) }
    static let sickWordsBuiltIn = ["sick", "ill", "flu", "fever", "a cold", "got a cold", "have a cold", "caught a cold", "covid", "corona", "stomach bug",
        "stomach flu", "throwing up", "threw up", "vomiting", "puking", "food poisoning", "strep", "sore throat", "migraine", "under the weather",
        "not feeling well", "don't feel well", "feel sick", "feeling sick", "feel awful", "infection", "bronchitis", "puked", "vomited", "vomit", "gekotzt", "mono", "chills", "runny nose", "throat hurts", "caught something", "hals tut weh", "halsweh",
        "krank", "erkältet", "erkältung", "fieber", "grippe", "magen-darm", "magen darm", "übelkeit", "halsschmerzen", "infekt", "grippaler infekt",
        "angeschlagen", "kränklich", "migräne", "mir ist schlecht", "don't feel good", "not feeling good", "feel horrible", "fühle mich krank", "mir geht es nicht gut", "mir gehts nicht gut", "fühle mich nicht gut",
        "fühl mich nicht gut", "fühle mich nicht wohl", "fühl mich nicht wohl", "fühle mich heute nicht gut", "fühl mich heute nicht gut", "fühle mich heute nicht wohl",
        "fühl mich heute nicht wohl", "fühle mich gerade nicht gut", "fühle mich gar nicht gut", "mir geht es heute nicht gut", "mir gehts heute nicht gut", "mir geht's nicht gut", "mir geht's heute nicht gut"]
    static var wellAgainWords: [String] { list("wellAgain", wellAgainWordsBuiltIn) }
    static let wellAgainWordsBuiltIn = ["feeling better", "feel better now", "i feel better", "i'm better", "i am better", "not sick anymore",
        "not sick any more", "no longer sick", "healthy again", "recovered from", "over the flu", "over my cold", "over the cold", "cold is gone",
        "fever is gone", "back to health", "all better", "wieder gesund", "nicht mehr krank", "not ill anymore", "geht mir besser", "gehts mir besser",
        "geht's mir besser", "geht es mir besser", "bin gesund", "bin wieder fit", "wieder fit"]
    static var travelWords: [String] { list("travel", travelWordsBuiltIn) }
    static let travelWordsBuiltIn = ["travel", "travelling", "traveling", "flight", "flying", "trip", "road trip", "i'm away", "i am away", "be away",
        "going away", "out of town", "visiting", "family trip", "school trip", "field trip", "reise", "reisen", "flug", "fliege",
        "unterwegs", "verreist", "nicht da", "klassenfahrt", "schullandheim", "ausflug", "verreisen", "auf reisen", "wegfahren", "fahren weg", "fahre weg"]
    static var holidayWords: [String] { list("holiday", holidayWordsBuiltIn) }
    static let holidayWordsBuiltIn = ["vacation", "holiday", "holidays", "spring break", "winter break", "summer break", "fall break",
        "thanksgiving break", "christmas break", "urlaub", "ferien", "osterferien", "sommerferien", "herbstferien", "winterferien",
        "pfingstferien", "weihnachtsferien", "faschingsferien"]
    static var busyWords: [String] { list("busy", busyWordsBuiltIn) }
    static let busyWordsBuiltIn = ["can't train", "cannot train", "can not train", "won't be able to train", "not able to train", "unable to train",
        "can't work out", "can't make it to the gym", "no time to train", "no time for training", "no time for the gym", "no time for a workout",
        "no time at all", "no time today", "no time tomorrow", "have no time", "too busy", "i'm busy", "i am busy", "busy all day", "busy day", "not training", "trainiere nicht", "trainiere heute nicht", "trainiere morgen nicht", "rest day", "day off", "off day", "take the day off",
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
        "strained", "strain", "tear", "aches", "aching", "ache", "achy", "throbbing", "tweaked", "tweak", "rolled", "rolled my", "jammed", "bruised",
        "bruise", "torn", "tore", "dislocated", "shin splints", "tendinitis", "tendonitis", "cramp", "cramps", "cramping", "stinging",
        "broke", "broken", "fracture", "fractured", "numb", "numbness", "tingling", "gave out", "giving out", "locked up", "unstable", "taub", "kribbelt", "gebrochen", "instabil", "knackt", "sharp pain", "dull pain", "swollen", "swelling", "popped", "a pop in", "clicking",
        "killing me", "killin me", "kills", "hurts like hell",
        "tut weh", "tut mir weh", "tun weh", "weh", "schmerz", "schmerzen", "schmerzt", "schmerzhaft", "verletzt", "verletzung", "zwickt",
        "verstaucht", "gezerrt", "zerrung", "umgeknickt", "prellung", "geprellt", "bänderriss", "verdreht", "entzündet", "entzündung",
        "krampf", "krämpfe", "wadenkrampf", "sticht", "stechen", "geschwollen", "hit my head", "kopf gestoßen"]
    static let competitionWords = ["tournament", "tourney", "turnier", "cup", "championship", "championships", "meisterschaft", "meisterschaften",
        "invitational", "regionals", "sectionals", "districts", "state finals", "state meet", "state championship", "nationals", "conference",
        "jamboree", "showcase", "combine", "pokal", "race", "regatta", "rennen", "wettkampf", "competition", "contest", "wettbewerb", "horse show",
        "time trial", "heats", "prelims", "preliminaries", "qualifier", "qualifiers", "marathon", "half marathon", "triathlon", "game", "match", "bout", "final", "finals",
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
        (["thigh", "hamstring", "hamstrings", "quad", "quads", "calf", "calves", "shin", "shins", "leg", "legs", "it band", "shin splints", "oberschenkel", "wade", "waden", "wadenkrampf", "schienbein", "bein", "beine",
          "beinbeuger", "muskelfaserriss"], "leg"),
        (["stomach", "magen", "belly", "side", "ribs", "rib", "abs", "oblique", "obliques", "bauch", "rippen", "rippe"], "core"),
        (["chest", "pec", "pecs", "sternum", "brust", "brustbein"], "chest"),
    ]

    static func tokens(_ sentence: String) -> [String] {
        sentence.components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "äöüß")).inverted).filter { !$0.isEmpty }
    }

    /// A word list matches whole words; a phrase with a space matches as text.
    static func containsAny(_ words: [String], _ sentence: String, _ keys: [String]) -> Bool {
        // "Pre-season", "push-ups": text too, `tokens` takes them apart. Whole words only ("is off" is not in "is offensive").
        keys.contains { key in key.contains(" ") || key.contains("-") || key.contains("'") || key.contains(".") || key.contains("&") ? hasPhrase(sentence, key) : words.contains(key) }
    }

    static func hasPhrase(_ sentence: String, _ phrase: String) -> Bool {
        var from = sentence.startIndex
        for _ in 0..<20 {
            guard let hit = sentence.range(of: phrase, range: from..<sentence.endIndex) else { return false }
            let before = hit.lowerBound == sentence.startIndex ? nil : sentence[sentence.index(before: hit.lowerBound)]
            let after = hit.upperBound == sentence.endIndex ? nil : sentence[hit.upperBound]
            if !(before.map { $0.isLetter || $0.isNumber } ?? false && phrase.first?.isLetter == true), !(after.map { $0.isLetter || $0.isNumber } ?? false) { return true }
            from = hit.upperBound
        }
        return false
    }

    /// How a competition went, when the sentence says it: "we won 3-1", "lost
    /// 2:0", "it was a draw", "came 2nd", "wir haben 3:1 gewonnen". A plain "won"
    /// needs a score, a competition word or a team ("we") — "I won a bet" isn't a game.
    static func gameOutcome(_ words: [String], _ sentence: String) -> (outcome: String, score: String?, placement: Int?)? {
        guard !containsAny(words, sentence, ["want", "hope", "will", "gonna", "need", "should", "möchte", "will", "wollen", "if", "wenn"])
        else { return nil }
        // "Won't" holds a "won".
        if sentence.contains("won't") {
            let clear = sentence.replacingOccurrences(of: "won't", with: "will not")
            return gameOutcome(tokens(clear), clear)
        }
        // "We haven't won yet", "we almost won", "nicht gewonnen": no result either way.
        guard !TellGuard.resultIsDenied(sentence), !TellGuard.matches(sentence, #"\b(won|win|lost) (a|the|my) (bet|raffle|lottery|prize|award)\b"#) else { return nil }
        var score: String?
        if let match = sentence.range(of: #"\b\d{1,3}\s*[-–:]\s*\d{1,3}\b"#, options: .regularExpression) {
            score = sentence[match].replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ":", with: "–").replacingOccurrences(of: "-", with: "–")
        }
        // "We were beaten 3-1", "wir wurden 3:1 geschlagen": before "wurden 3" could read as third place.
        if TellGuard.matches(sentence, #"\b(were|was|got|been) (badly )?(beaten|destroyed by|crushed by)\b|\bwurden?\b[^,;]{0,20}\bgeschlagen\b|\bhaben (uns|mich) geschlagen\b"#) { return ("loss", score, nil) }
        var placement: Int?
        // "Got 2nd", "took 3rd place" — but "got 30 minutes" is time, not a place: got/took need the ordinal.
        if let match = sentence.range(of: #"\b(came|finished|placed|platz|(?:wurden?|bin|sind)(?=\s+\d{1,2}(\.|ter|te)))\s+(\d{1,2})(st|nd|rd|th|\.|ter|te)?(?!\s*([-–:]|min|minutes|hours|push|reps|sets|points|km|miles))"#, options: .regularExpression)
            ?? sentence.range(of: #"\b(got|took)\s+(\d{1,2})(st|nd|rd|th)\b"#, options: .regularExpression),
           let number = sentence[match].split(separator: " ").last.map({ String($0).filter(\.isNumber) }).flatMap({ Int($0) }), number > 0 {
            placement = number
        } else if let match = sentence.range(of: #"\b(\d{1,2})(st|nd|rd|th)\s+place\b"#, options: .regularExpression),
                  let number = Int(sentence[match].prefix { $0.isNumber }), number > 0 {
            placement = number
        } else if let match = sentence.range(of: #"\b(won|got|took|earned) (the |a )?(gold|silver|bronze)\b(?! (star|shoes|chain))"#, options: .regularExpression) {
            placement = ["gold": 1, "silver": 2, "bronze": 3][sentence[match].split(separator: " ").last.map(String.init) ?? ""]
        } else if let match = sentence.range(of: #"(?<=\b(came|were|wurde) )(in )?(first|second|third|fourth|fifth|erster|erste|zweiter|zweite|dritter|dritte|vierter|vierte)(?= (on|in|at|out|yesterday|today|overall|again|last)\b|$)|(?<=\b(finished|placed) )(first|second|third|fourth|fifth)(?= (on|in|at|out|yesterday|today|overall|again|last)\b|$)|(?<=\b(wurde|wurden) ((am )?\w{5,10}|gestern|heute) )(erster|erste|zweiter|zweite|dritter|dritte|vierter|vierte)$|(?<=\b(bin|sind) )(.{1,16} )?(erster|erste|zweiter|zweite|dritter|dritte|vierter|vierte)(?= geworden\b)"#, options: .regularExpression) {
            let word = sentence[match].split(separator: " ").last.map(String.init) ?? ""
            placement = ["first": 1, "second": 2, "third": 3, "fourth": 4, "fifth": 5, "erster": 1, "erste": 1, "zweiter": 2, "zweite": 2, "dritter": 3, "dritte": 3, "vierter": 4, "vierte": 4][word]
        } else if let match = sentence.range(of: #"\b(first|second|third|erster|erste|zweiter|zweite|dritter|dritte) (place|platz)\b"#, options: .regularExpression) {
            placement = ["f": 1, "e": 1, "s": 2, "z": 2, "t": 3, "d": 3][String(sentence[match].prefix(1))]
        }
        // "I won", "ich habe gestern verloren": the whole sentence, so a runner or wrestler needs no "we". "I lost my phone" isn't one.
        let alone = TellGuard.matches(sentence, #"^(and |so |yes |yay |und )?(i (just |actually |finally )?(won|lost)( my (heat|fight|event|division)| again| easily| in the \w+ round| today| yesterday| tonight| this morning| last night| last weekend| (on |last )?"# + TellGuard.weekday + #")*|ich (habe|hab) ((am |letzten )?"# + TellGuard.weekday + #" |gestern |heute |wieder )*(gewonnen|verloren))$"#)
            || TellGuard.matches(sentence, #"\bi (won|lost) (both|all|my|the|\d+)( \w+)? (matches|races|bouts|games|heats|fights|events|meets|rounds)\b"#)
        let team = alone || containsAny(words, sentence, ["we", "wir", "team", "us"]) || competitionWord(words, sentence) != nil || score != nil
        if let placement { return (placement == 1 && containsAny(words, sentence, ["won"]) ? "win" : "placed", score, placement) }
        if containsAny(words, sentence, ["draw", "tied", "tie", "unentschieden", "remis"]) && (team || containsAny(words, sentence, ["it", "was"])) {
            return ("draw", score, nil)
        }
        if sentence.contains("beat us") || sentence.contains("they beat") || sentence.contains("they won") { return ("loss", score, nil) }
        // "My legs are beat after the game" is tired, "we beat them" is a win.
        let beaten = TellGuard.matches(sentence, #"\b(am|i'm|is|are|was|were|feel|feels|feeling|so|really|super|dead) beat\b"#)
        if containsAny(words, sentence, ["won", "gewonnen", "geschlagen", "siegten"]) && team || containsAny(words, sentence, ["beat"]) && team && !beaten { return ("win", score, nil) }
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
        if TellGuard.watchesIt(sentence) { return nil }
        if containsAny(words, sentence, list("tournament", ["tournament", "tourney", "turnier", "cup", "championship", "championships", "meisterschaft", "meisterschaften",
                                         "invitational", "regionals", "sectionals", "districts", "state finals", "state championship", "nationals",
                                         "jamboree", "showcase", "pokal", "pokalspiel", "conference championship"])) { return .tournament }
        // "meet with my coach", "meet up": not a competition.
        let socialMeet = sentence.contains("meet with") || sentence.contains("meet up") || sentence.contains("meet my") || sentence.contains("to meet")
        if containsAny(words, sentence, list("meet", ["race", "regatta", "rennen", "wettkampf", "competition", "lauf", "contest", "wettbewerb", "horse show",
                                         "time trial", "heats", "prelims", "preliminaries", "qualifier", "qualifiers", "marathon", "half marathon", "triathlon", "state meet",
                                         "dual meet", "duals", "recital", "combine"]))
            || (!socialMeet && containsAny(words, sentence, ["meet"])) { return .meet }
        // "Finals" at school are exams, not a final.
        let schoolFinals = containsAny(words, sentence, ["finals", "final"]) && containsAny(words, sentence, ["exam", "exams", "school", "week", "study", "studying",
            "class", "classes", "history", "math", "english", "science", "chemistry", "biology", "physics", "spanish", "french", "test"])
        if schoolFinals || TellGuard.saysSchoolFinals(sentence) || TellGuard.examsAreOver(sentence) { return nil }
        if containsAny(words, sentence, list("game", ["game", "match", "bout", "final", "finals", "playoff", "playoffs", "semifinal", "semifinals", "semis",
                                         "quarterfinal", "quarterfinals", "derby", "double header", "doubleheader", "double-header", "doppelspieltag", "spiel", "finale", "halbfinale", "viertelfinale", "tryout", "tryouts",
                                         "probetraining", "friendly", "home game", "away game", "league game", "testspiel", "freundschaftsspiel",
                                         "ligaspiel", "punktspiel", "heimspiel", "auswärtsspiel", "two games", "2 games", "3 games", "three games", "zwei spiele", "2 spiele"]))
            || TellGuard.saysWePlay(sentence) { return .game }
        return nil
    }

    static func mentionsPain(_ sentence: String, _ words: [String]) -> Bool {
        if TellGuard.painDespiteWords(sentence) { return true }
        // "No pain", "doesn't hurt": not pain — unless something else in the same part does hurt.
        guard !TellGuard.painIsOver(sentence) else { return false }
        if containsAny(words, sentence, painWords) { return true }
        // "I can barely walk after practice" names no place and no pain: it is asked about. "So sore I could barely walk" is tired.
        if TellGuard.barelyWalks(sentence), !containsAny(words, sentence, fatigueWords) { return true }
        // "I can barely lift my arm": a place that doesn't work, said without a pain word. Dead legs after practice are tired.
        return TellGuard.matches(sentence, #"\b(can't|cannot|can barely|can hardly|kann kaum|kann nicht)\b[^,;]{0,16}\b(lift|bend|straighten|move|feel|turn|put weight on|step on|heben|beugen|bewegen|strecken|auftreten)\b"#)
            && !painAreas(words, sentence).isEmpty && !containsAny(words, sentence, fatigueWords)
            || TellGuard.matches(sentence, #"\b(couldn't|could barely|could hardly|can't even|can't really)\b[^,;]{0,16}\b(lift|bend|straighten|move|feel|turn|put weight on|step on) my\b|\b(kann|konnte)\b[^,;]{0,24}\b(kaum|nicht( mehr| richtig)?) (heben|beugen|bewegen|strecken|belasten|spüren)\b"#)
            && !painAreas(words, sentence).isEmpty && !containsAny(words, sentence, fatigueWords)
            // "I'm not feeling my left foot" is numb like "I can't feel my hand". Not glutes or abs: that is about how an exercise feels.
            || TellGuard.matches(sentence, #"\b(not feeling|don't feel|do not feel) my (left |right |whole )*(foot|feet|toes?|hands?|fingers?|arms?|legs?)\b|\b(spüre?|fühle?) (mein|meine|meinen) (\w+ )?(fuß|füße|zehen|hand|hände|finger|arme?|beine?)\b[^,;]{0,16}\bnicht\b"#)
            // "My knee is sore": a joint isn't a tired muscle, so it is asked about on the pain page. Sore legs and shoulders stay tired.
            || TellGuard.matches(sentence, #"\b(knees?|kneecap|ankles?|achilles|heels?|foot|feet|toes?|shins?|elbows?|wrists?|fingers?|thumb|ribs?)\b( \w+){0,3} (sore|tender)\b|\b(sore|tender) (\w+ )?(knees?|kneecap|ankles?|achilles|heels?|foot|feet|toes?|shins?|elbows?|wrists?|fingers?|thumb|ribs?)\b"#)
            // "My knee is bothering me", "my calf cramped up", "mein Oberschenkel zieht".
            || TellGuard.matches(sentence, #"\b(bothering|bugging) me\b|\b(acting|playing|acted) up\b|\bcramped\b|\bzieht\b|\bmacht( mir)?( \w+)? probleme\b"#) && !painAreas(words, sentence).isEmpty
            // "Got elbowed in the ribs", "hit my knee on the door", "my ankle feels weird" — but "hit legs yesterday" is a workout.
            || TellGuard.matches(sentence, #"\b(elbowed|kicked|kick|kneed|banged|bumped|smashed|slammed|stubbed|crushed|fell on|landed on|hit|got hit|knock)\b[^,;]{0,12}\b(my|the|in my|on my)\b\s+(\w+\s+)?(knee|knees|ankle|elbow|shin|shins|hand|wrist|finger|thumb|shoulder|foot|toe|hip|rib|ribs|neck|tailbone|kneecap|forearm|thigh|calf|groin|spine)\b"#)
            || TellGuard.matches(sentence, #"\bmy (\w+ )?(knee|ankle|elbow|shin|hand|wrist|finger|thumb|arm|leg|shoulder|foot|toe|hip|neck|back) (hit|slammed|banged|smashed) (the|into|a|on)\b"#)
            || TellGuard.matches(sentence, #"\b(feels?|fühlt sich)\b[^,;]{0,10}\b(weird|off|wrong|funny|strange|komisch|seltsam)\b"#) && !painAreas(words, sentence).isEmpty
            || TellGuard.matches(sentence, #"\b(because of|wegen) (my|meine[mrs]?|dem|der) (\w+)\b"#) && !painAreas(words, sentence).isEmpty && TellGuard.matches(sentence, #"\b(can't|cannot|nicht|not|won't)\b"#)
    }

    static func painAreas(_ words: [String], _ sentence: String) -> [String] {
        areaWords.filter { containsAny(words, sentence, $0.0) }.map(\.1)
    }

    static func painLevel(_ sentence: String) -> String {
        let words = tokens(sentence)
        let little = ["a bit", "a little", "slightly", "slight", "bit sore", "kinda", "kind of", "minor", "barely", "mild", "a tiny bit", "little",
                      "leicht", "leichte", "etwas", "bisschen", "ein wenig", "zwickt", "kaum"]
        let lot = ["really", "a lot", "very", "badly", "so much", "super", "extremely", "terrible", "awful", "unbearable", "broke", "broken", "fractured", "gebrochen", "gave out", "numb", "taub", "locked up", "killing me", "can't walk",
                   "cannot walk", "can't move", "can't put weight", "limping", "torn", "tore", "dislocated", "swollen", "sharp", "so bad",
                   "stark", "starke", "sehr", "extrem", "kann nicht laufen", "humple", "höllisch", "richtig"]
        // "Not too bad", "nicht so schlimm": little, whatever the strong word next to it.
        if TellGuard.matches(sentence, #"\b(not|isn't|nicht)\s+(too |that |so |very |really |sehr |ganz so )?(bad|badly|much|painful|schlimm|stark|viel)\b"#) { return "little" }
        // Whole words: "every time I run" is not "very".
        if containsAny(words, sentence, lot) || TellGuard.barelyWalks(sentence) { return "lot" }
        // "I can barely lift my arm" says how little works, not how little it hurts.
        let hurts = TellGuard.replacing(sentence, #"\b(can|could|kann|konnte)\b[^,;]{0,24}\b(barely|hardly|kaum)\b"#, with: " ")
        if containsAny(tokens(hurts), hurts, little) { return "little" }
        return "some"
    }

    /// "vs Central", "against the Hawks", "gegen Bayern" → "vs. Central".
    static func opponent(_ sentence: String) -> String? {
        for marker in ["against ", "vs. ", "vs ", "versus ", "gegen "] {
            guard let range = sentence.range(of: marker) else { continue }
            let rest = sentence[range.upperBound...]
            var stop: Set<String> = ["on", "at", "this", "next", "tomorrow", "today", "tonight", "in", "for", "from", "with", "without", "but", "because", "away", "home", "kickoff", "starts", "is", "was", "got", "am", "um",
                                     "morgen", "heute", "nächsten", "nächste", "kommenden", "and", "und", "aber", "bei", "ab", "im", "mit", "ohne", "ist", "war", "yesterday", "gestern", "last", "früh", "zuhause", "auswärts"]
            stop.formUnion(weekdays.flatMap(\.names).filter { $0.count >= 3 })
            stop.formUnion(months.flatMap(\.names).filter { $0.count >= 3 })
            var name: [String] = []
            for word in rest.split(separator: " ").map(String.init) {
                let clean = word.trimmingCharacters(in: .punctuationCharacters)
                // "The Hawks": the name is "Hawks", like "against the Hawks" always read.
                if clean.isEmpty || stop.contains(clean) || clean.first?.isNumber == true || name.count == 3 { break }
                if name.isEmpty, clean == "the" { continue }
                name.append(clean)
                // A comma ends the name.
                if word.last == "," { break }
            }
            if !name.isEmpty { return "vs. " + name.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ") }
        }
        // "We play Central on Saturday", "playing the Hawks tomorrow" (a sport's name is no opponent).
        if let match = sentence.range(of: #"\b(we play|we're playing|we are playing|^play|^playing) (the )?"#, options: .regularExpression) {
            let sports = ["soccer", "football", "basketball", "volleyball", "tennis", "hockey", "baseball", "softball", "rugby", "lacrosse", "golf", "handball", "a", "our", "again", "twice", "two", "it", "them",
                          "final", "finals", "semis", "semifinal", "semifinals", "playoffs", "prelims", "quarterfinals"]
            let rest = String(sentence[match.upperBound...])
            if let first = tokens(rest).first, !sports.contains(first), !first.isEmpty, !weekdays.contains(where: { $0.names.contains(first) }) { return opponent("vs " + rest) }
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
        // "I've been sick for two weeks" looks back: those weeks are over.
        if !TellGuard.matches(sentence, #"\b(been|haven't|hasn't|have not|had|was|were|since|seit|already|schon)\b"#),
           let match = sentence.range(of: #"\b(for|für|next|nächsten) (the )?\d+ (weeks?|wochen)\b|\b\d+ (weeks|wochen) off\b"#, options: .regularExpression),
           let weeks = Int(sentence[match].filter(\.isNumber)), (1...4).contains(weeks) { return weeks * 7 }
        if sentence.contains("for a week") || sentence.contains("a week off") || sentence.contains("eine woche") { return 7 }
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
        if TellGuard.matches(sentence, #"^(it's |its |it is |heute ist )?(game|race|match|meet) ?day\b|^(heute )?(ist )?spieltag\b"#) { return FoundDate(day: today) }
        // "In 2 weeks", "in zwei Wochen" (number words are digits by now), "in a week".
        if let match = sentence.range(of: #"in (\d+) (weeks?|wochen)"#, options: .regularExpression),
           let weeks = Int(sentence[match].filter(\.isNumber)), weeks <= 16 {
            return FoundDate(day: add(7 * weeks))
        }
        if containsAny(words, sentence, ["in a week", "in einer woche", "a week from now"]) { return FoundDate(day: add(7)) }
        // 24.11. / 24/11 / 24.11.2026 — and 11/24 where the month comes first. Every number pair is looked at: "at 4.30pm",
        // "10.30 Uhr" and "1.5 hours" are times and lengths, not days.
        for match in numberPairs(in: sentence) {
            let text = match.text
            let parts = text.split(whereSeparator: { $0 == "." || $0 == "/" }).compactMap { Int($0) }
            guard parts.count >= 2 else { continue }
            // Dots are always day first (24.11.); a slash follows the locale,
            // unless one of the numbers can only be the day (11/24, 24/11).
            var swap = monthFirst && text.contains("/")
            if text.contains("/") { if parts[0] > 12 { swap = false } else if parts[1] > 12 { swap = true } }
            let (d, m) = swap ? (parts[1], parts[0]) : (parts[0], parts[1])
            if let date = upcoming(day: d, month: m, year: parts.count > 2 ? parts[2] : nil, now: today, calendar: calendar) {
                return FoundDate(day: date)
            }
        }
        // "On the 24th", "am 24." (`prepare` wrote it as "am 24ten"): the next such day.
        if let match = sentence.range(of: #"\b(?:on the|the|am) (\d{1,2})(?:st|nd|rd|th|ten)\b(?!\s+(place|of|grade|round|period|quarter|inning|set|january|february|march|april|may|june|july|august|september|october|november|december|januar|februar|märz|april|mai|juni|juli|august|september|oktober|november|dezember))"#, options: .regularExpression),
           let number = Int(sentence[match].filter(\.isNumber)), (1...31).contains(number) {
            for ahead in 0..<3 {
                guard let month = calendar.date(byAdding: .month, value: ahead, to: calendar.date(from: calendar.dateComponents([.year, .month], from: today)) ?? today),
                      let length = calendar.range(of: .day, in: .month, for: month)?.count, number <= length,
                      let date = calendar.date(byAdding: .day, value: number - 1, to: month), date >= today else { continue }
                return FoundDate(day: date)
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
        if TellGuard.matches(sentence, #"\b(new year's eve|silvester)\b"#), let date = upcoming(day: 31, month: 12, year: nil, now: today, calendar: calendar) { return FoundDate(day: date) }
        if TellGuard.matches(sentence, #"\b(new year'?s?( day)?|neujahr)\b"#), !sentence.contains("christmas"), let date = upcoming(day: 1, month: 1, year: nil, now: today, calendar: calendar) { return FoundDate(day: date) }
        if containsAny(words, sentence, ["christmas", "weihnachten"]),
           let date = upcoming(day: 24, month: 12, year: nil, now: today, calendar: calendar) {
            return FoundDate(day: date)
        }
        // "next week" (exams): the Monday of next week.
        if containsAny(words, sentence, ["next week", "nächste woche", "nächsten woche", "nächster woche", "kommende woche"]) {
            // "Friday next week", "nächste Woche Freitag": that day of it.
            if let number = weekdayNumbers(in: sentence).first { return FoundDate(day: add((number + 5) % 7 + 7 - mondayIndex(today, calendar))) }
            return FoundDate(day: nextWeekStart(today, calendar))
        }
        if containsAny(words, sentence, ["this week", "diese woche"]), weekdayNumbers(in: sentence).isEmpty { return FoundDate(day: today) }
        if containsAny(words, sentence, ["weekend", "wochenende"]) {
            return FoundDate(day: nextWeekday(7, after: today, skipThisWeek: containsAny(words, sentence, ["next weekend", "nächstes wochenende", "nächsten wochenende"]), calendar: calendar))
        }
        // Weekday names ("on saturday", "next friday", "am samstag").
        // "A week from Saturday", "Samstag in einer Woche": the one after the coming.
        let weekLater = TellGuard.matches(sentence, "\\ba week (from|after) (next )?\(TellGuard.weekday)\\b|\\b\(TellGuard.weekday) in (einer|1) woche\\b")
        // "Next" counts only right in front of the day: "my next game is on Saturday" is this Saturday. "Kommenden" is the coming one.
        let skip = TellGuard.matches(sentence, "\\b(next|nächsten|nächster|nächste|nächstes) \(TellGuard.weekday)\\b") || TellGuard.matches(sentence, #"\bnext (mon|tue|wed|thu|fri|sat|sun)\b"#)
        let last = TellGuard.matches(sentence, "\\b(last|letzten|letzter|vergangenen|past) \(TellGuard.weekday)\\b")
        var first: (at: Int, number: Int)?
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
            // The one said first ("Friday to Sunday" is Friday).
            if let at = usable.compactMap({ words.firstIndex(of: $0) }).min(), at < first?.at ?? Int.max { first = (at, number) }
        }
        if let number = first?.number {
            if last {
                let back = (calendar.component(.weekday, from: today) - number + 7) % 7
                return FoundDate(day: add(back == 0 ? -7 : -back))
            }
            let day = nextWeekday(number, after: today, skipThisWeek: skip, calendar: calendar)
            return FoundDate(day: weekLater ? calendar.date(byAdding: .day, value: 7, to: day) ?? day : day)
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
        // "Next Friday" on a Wednesday (or on a Friday) is the one after this week's. "Next Tuesday" on a Wednesday is simply
        // the coming one: this week's is over. A week runs Monday to Sunday, wherever the phone is.
        if skipThisWeek, mondayIndex(today, calendar) + ahead <= 6 { ahead += 7 }
        return calendar.date(byAdding: .day, value: ahead, to: today) ?? today
    }

    /// 0 Monday … 6 Sunday.
    static func mondayIndex(_ day: Date, _ calendar: Calendar) -> Int { (calendar.component(.weekday, from: day) + 5) % 7 }

    /// The weekdays written out in a sentence, in order (Calendar numbers).
    static func weekdayNumbers(in sentence: String) -> [Int] {
        guard let regex = TellGuard.pattern("\\b" + TellGuard.weekday + "s?\\b") else { return [] }
        let text = sentence as NSString
        var out: [Int] = []
        for match in regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)) {
            let word = text.substring(with: match.range)
            if let number = weekdays.first(where: { $0.names.contains(word) || $0.names.contains(String(word.dropLast())) })?.number, !out.contains(number) { out.append(number) }
        }
        return out
    }

    /// "Tuesday and Thursday", "today, tomorrow and Friday": every day of the list, in order. Empty unless there is a list.
    static func findDays(_ sentence: String, now: Date, calendar: Calendar, monthFirst: Bool = false) -> [Date] {
        // "24.12. und 31.12."
        let pairs = numberPairs(in: sentence)
        if pairs.count > 1, TellGuard.matches(sentence, #"\d{1,2}[./]\d{1,2}(?:[./]\d{2,4})?\.?\s*(,|and|und|&|\+)\s*(on |am )?\d{1,2}[./]\d{1,2}"#) {
            let dates = pairs.compactMap { findDate($0.text, words: tokens($0.text), now: now, calendar: calendar, monthFirst: monthFirst)?.day }
            if dates.count == pairs.count { return Array(Set(dates)).sorted() }
        }
        let day = "(" + TellGuard.weekday + "|today|tomorrow|heute|morgen|übermorgen)"
        let list = "\\b" + day + #"((\s*,\s*|\s+)((and|und|also|plus|&|\+)\s+)?((on|am|the|next|this|also)\s+)*"# + day + "\\b)+"
        guard let hit = sentence.range(of: list, options: .regularExpression) else { return [] }
        let text = String(sentence[hit])
        let today = calendar.startOfDay(for: now)
        var out: [Date] = []
        // "Next Tuesday and Thursday", "nächste Woche Dienstag und Donnerstag": next holds for the whole list.
        let nextWeek = containsAny(tokens(sentence), sentence, ["next week", "nächste woche", "nächsten woche", "kommende woche"])
        let skip = TellGuard.matches(sentence, "\\b(next|nächsten) \(TellGuard.weekday)\\b")
        for word in tokens(text) {
            var date: Date?
            switch word {
            case "today", "heute": date = today
            case "tomorrow", "morgen": date = calendar.date(byAdding: .day, value: 1, to: today)
            case "übermorgen": date = calendar.date(byAdding: .day, value: 2, to: today)
            default:
                guard word.count >= 3, let number = weekdays.first(where: { $0.names.contains(word) })?.number else { continue }
                date = nextWeek ? calendar.date(byAdding: .day, value: (number + 5) % 7 + 7 - mondayIndex(today, calendar), to: today)
                    : nextWeekday(number, after: today, skipThisWeek: skip, calendar: calendar)
            }
            if let date, !out.contains(date) { out.append(date) }
        }
        return out.count > 1 ? out.sorted() : []
    }

    /// "On Tuesdays", "every Monday and Thursday", "jeden Dienstag", "dienstags": weekdays that come back each week.
    static func weeklyDays(_ sentence: String) -> [Int] {
        let plural = TellGuard.matches(sentence, #"\b(mondays|tuesdays|wednesdays|thursdays|fridays|saturdays|sundays|montags|dienstags|mittwochs|donnerstags|freitags|samstags|sonntags)\b"#)
        let every = TellGuard.matches(sentence, "\\b(every|each|jeden|immer|always|usually|normally)( week)?( on| am)? " + TellGuard.weekday) || TellGuard.matches(sentence, "\\b" + TellGuard.weekday + "[^,;]{0,30}\\b(every week|each week|jede woche)\\b")
        guard plural || every, !TellGuard.matches(sentence, #"\b(was|were|cancelled|war|abgesagt|used to|every other|jeden zweiten)\b"#) else { return [] }
        return weekdayNumbers(in: sentence).sorted()
    }

    /// Number pairs with a dot or slash that can be a day: not after "at"/"um", not before a unit ("4.30pm", "1.5 hours").
    static func numberPairs(in sentence: String) -> [(text: String, location: Int)] {
        guard let regex = TellGuard.pattern(#"(?<!\d)(?<!\d[.:/])(?<!\bat )(?<!\bum )(?<!\bab )(?<!@)(?<!@ )(\d{1,2}[./]\d{1,2}(?:[./]\d{2,4})?)(?!\d)(?!\s*(am|pm|uhr|h|hours?|hrs?|stunden?|km|k|miles?|mi|kg|lbs?|kilos?|min|minutes?|minuten|m|meters?|seconds?|sec|%)\b)"#) else { return [] }
        let text = sentence as NSString
        return regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)).map { (text.substring(with: $0.range(at: 1)), $0.range.location) }
    }

    static func upcoming(day: Int, month: Int, year: Int?, now: Date, calendar: Calendar) -> Date? {
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        let thisYear = calendar.component(.year, from: now)
        var full = year.map { $0 < 100 ? 2000 + $0 : $0 } ?? thisYear
        // 31 June is no day (it would become 1 July).
        guard var date = calendar.date(from: DateComponents(year: full, month: month, day: day)), calendar.component(.month, from: date) == month || (month == 2 && day == 29) else { return nil }
        if year == nil && date < now {
            full += 1
            date = calendar.date(from: DateComponents(year: full, month: month, day: day)) ?? date
        }
        return date
    }

    /// "at 4pm", "at 16:30", "4.30pm", "um 16 uhr", "15 Uhr", "um 9:30", "halb vier", "at noon" → (hour, minute).
    static func findTime(_ sentence: String) -> (Int, Int)? {
        let evening = TellGuard.matches(sentence, #"\b(tonight|evening|abends?|heute abend|nachmittags?|afternoon)\b"#)
        let morning = TellGuard.matches(sentence, #"\b(morning|morgens?|früh|vormittags?|this morning)\b"#)
        func make(_ hour: Int, _ minute: Int, _ unit: String) -> (Int, Int)? {
            guard (0...24).contains(hour), (0..<60).contains(minute) else { return nil }
            var h = hour % 24
            if unit == "pm" { if h < 12 { h += 12 } } else if unit == "am" { if h == 12 { h = 0 } }
            // No am or pm: games are in the afternoon, 1 to 7 means pm unless the morning is said; "8 at night" too.
            else if h < 12, !morning, evening || (1...(unit == "uhr" ? 6 : 7)).contains(h) { if h > 0 { h += 12 } }
            return (h, minute)
        }
        let numbers = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "eins": 1, "ein": 1, "zwei": 2, "drei": 3,
                       "vier": 4, "fünf": 5, "sechs": 6, "sieben": 7, "acht": 8, "neun": 9, "zehn": 10, "elf": 11, "zwölf": 12]
        let written = numbers.keys.sorted().joined(separator: "|")
        // "Halb vier" is half an hour before four; "half past three" after three.
        if let match = sentence.range(of: "\\bhalb (\\d{1,2}|\(written))\\b", options: .regularExpression), let word = sentence[match].split(separator: " ").last.map(String.init),
           let hour = Int(word) ?? numbers[word], (1...12).contains(hour) { return make(hour == 1 ? 12 : hour - 1, 30, hour == 1 ? "pm" : "") }
        if let match = sentence.range(of: "\\bhalf past (\\d{1,2}|\(written))\\b", options: .regularExpression), let word = sentence[match].split(separator: " ").last.map(String.init),
           let hour = Int(word) ?? numbers[word], (1...12).contains(hour) { return make(hour, 30, "") }
        if TellGuard.matches(sentence, #"\bat noon\b"#) { return (12, 0) }
        // With "at", "um" or "@" the number alone is enough; without, it needs "pm", "Uhr" or minutes ("Saturday 4.30").
        for pattern in [#"(?:\bat\b|\bum\b|\bab\b|@)\s*(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm|uhr|h)?\b(?!\s*(st|nd|rd|th|minutes?|mins?|hours?|games?|sets?|reps?|%|/))(?:\s*(\d{2})\b)?"#,
                        #"\b(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm|uhr)\b(?:\s*()(\d{2})\b)?"#] {
            guard let regex = TellGuard.pattern(pattern) else { continue }
            let text = sentence as NSString
            for match in regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)) {
                func part(_ index: Int) -> String { index < match.numberOfRanges && match.range(at: index).location != NSNotFound ? text.substring(with: match.range(at: index)) : "" }
                guard let hour = Int(part(1)) else { continue }
                let unit = part(3)
                // "15 Uhr 30".
                let minute = Int(part(2)) ?? (unit == "uhr" ? Int(part(match.numberOfRanges - 1)) : nil) ?? 0
                if let time = make(hour, minute, unit) { return time }
            }
        }
        if let match = sentence.range(of: "\\b(at|um) (\(written))\\b(?!\\s+(o'clock )?(minutes|hours|games|sets))", options: .regularExpression), let word = sentence[match].split(separator: " ").last.map(String.init),
           let hour = numbers[word] { return make(hour, 0, TellGuard.matches(sentence, "\(word) uhr") ? "uhr" : "") }
        // "Game Saturday 4:30", "Saturday 4.30": minutes said, and it is no score.
        if TellGuard.saysADay(sentence), !TellGuard.matches(sentence, #"\b(won|lost|win|loss|draw|tied|score|gewonnen|verloren|beat|beaten|geschlagen|unentschieden)\b"#),
           let regex = TellGuard.pattern(#"(?<![\d.:/])(\d{1,2})([:.])(\d{2})(?![\d.:/])(?!\s*(hours?|h|stunden?|km|kg|miles?|min|m)\b)"#) {
            let text = sentence as NSString
            for match in regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)) {
                guard let hour = Int(text.substring(with: match.range(at: 1))), let minute = Int(text.substring(with: match.range(at: 3))), hour <= 23 else { continue }
                // With a dot only when it can't be a date (4.30, not 5.12).
                if text.substring(with: match.range(at: 2)) == ".", (1...12).contains(minute) { continue }
                if let time = make(hour, minute, "") { return time }
            }
        }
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
