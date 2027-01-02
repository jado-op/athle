import Foundation

/// What changes for good: "I joined a gym", "I want to train 3 days a week", "I play lacrosse now", "I hate burpees". Each of these
/// has a page of its own in the app. Tell ATHLE knows which one, and opens it with what was said already picked; the athlete
/// sees it there and saves it there. Nothing is changed from the words alone.
extension TellParser {
    public enum Lasting: Hashable, Sendable {
        /// What they can train with: a whole gym, the things named, or (neither) something that is gone.
        case equipment(gym: Bool, adds: [String])
        /// Gym days: how many, or which (1 = Sunday), as far as it was said.
        case gymDays(count: Int?, weekdays: [Int])
        case sport
        /// The team or school runs strength training, on days not said.
        case teamLift
        /// One exercise, or what is in the workout.
        case exercises
    }
}

enum TellLasting {
    private static let start = #"^(?:hey |so |and |but |ok |okay |also |actually |btw |by the way |good news |yay |hi |und |aber |also |übrigens )*"#
    private static let end = #"(?: now| finally| please| btw| again| instead| for good| from now on| jetzt| endlich| bitte| ab jetzt| ab sofort)*$"#
    private static let asks = #"(?:(?:can|could|may) (?:i|we|you) (?:please |just )*|how (?:do|can) i |i (?:really |just |would |also )*(?:want|need|like|wanna|have) to |i(?:'d| would) like to |i wanna |let's |please |i'm |i am |im |i |we )?"#
    private static let count = #"(?:\d|one|two|three|four|five|six|zwei|drei|vier|fünf|sechs)"#
    private static let weekend = #"(?:the )?weekends?|wochenenden?"#
    private static let sports = #"(?:archery|badminton|baseball|basketball|beach volleyball|bowling|boxing|cheer(?:leading)?|climbing|color guard|competitive cheer|cricket|cross[- ]country(?: skiing)?|xc|curling|cycling|dance|diving|e-?sports|equestrian|fencing|field hockey|figure skating|flag football|football|futsal|golf|gymnastics|handball|hockey|ice hockey|judo|karate|lacrosse|lax|marching band|martial arts|mma|netball|pickleball|powerlifting|racquetball|rowing|crew|rugby|sailing|skateboarding|skiing|snowboarding|soccer|softball|speed skating|squash|surfing|swimming|table tennis|ping pong|taekwondo|tennis|track(?: and field)?|triathlon|ultimate(?: frisbee)?|volleyball|water polo|weightlifting|wrestling|fußball|handball|eishockey|feldhockey|leichtathletik|schwimmen|turnen|radfahren|rudern|ringen|skifahren|klettern|boxen|reiten|segeln|tanzen|fechten|tischtennis|wasserball)"#
    private static let position = #"(?:goalie|goalkeeper|goaltender|keeper|goal|midfield(?:er)?|defen[sc]e|defender|defensem[ae]n|forward|striker|winger|wing|fullback|full back|center ?back|left back|right back|center|centre|point guard|shooting guard|guard|small forward|power forward|setter|libero|outside(?: hitter)?|middle(?: blocker)?|opposite|pitcher|catcher|shortstop|first base|second base|third base|outfield(?:er)?|infield(?:er)?|quarterback|running back|wide receiver|receiver|tight end|linebacker|cornerback|safety|lineman|offensive line|defensive line|kicker|attack(?:er|man)?|sweeper|hooker|prop|fly half|scrum half|torwart|torhüter(?:in)?|torfrau|tor|mittelfeld(?:spieler(?:in)?)?|abwehr|verteidiger(?:in)?|stürmer(?:in)?|sturm|zuspieler(?:in)?|aufbau|kreisläufer(?:in)?)"#
    private static let exercise = #"(?:the |my |these |those |all |die |den |das |meine )?(?:barbell |dumbbell |back |front |goblet |bulgarian |split |walking |jump |box |romanian |nordic |side |wall |overhead |bench )*(?:burpees?|squats?|lunges?|dead ?lifts?|rdls?|push[- ]?ups?|pull[- ]?ups?|chin[- ]?ups?|planks?|sit[- ]?ups?|crunch(?:es)?|bench(?: press)?|press|curls?|rows?|dips?|thrusts?|step[- ]?ups?|jumps|jumping jacks|mountain climbers?|nordics?|calf raises|wall sits?|kniebeugen?|liegestütze?n?|klimmzüge?n?|ausfallschritte?n?|kreuzheben|bankdrücken|sit-ups|one exercise|(?:an|one|some|this|that) exercises?|exercises?|übung(?:en)?)"#

    static func read(_ sentence: String) -> TellParser.Lasting? {
        let s = sentence.trimmingCharacters(in: .whitespaces)
        func has(_ pattern: String) -> Bool { TellGuard.matches(s, start + pattern + end) }

        // What they can train with.
        if has(#"(?:i|we)(?:'ve| have)?(?: just| finally| now| recently)* (?:joined|signed up (?:for|at|to)|became a member (?:of|at)) (?:a|the|my|our|this)(?: \w+){0,2} (?:gym|fitness (?:club|center|studio))"#)
            || has(#"(?:i|we)(?:'ve| have)?(?: just| finally| now)* (?:have|got|get|bought|own|built|set up)(?: now| finally)? (?:a |my |our |the )?(?:new )?(?:gym membership|membership (?:at|for|to) (?:a|the) gym|home gym|gym at home)"#)
            || has(#"(?:i|we)(?: now| finally)* (?:have|got) (?:access to )?(?:a|the|our own|my own)(?: \w+)? gym (?:now|at home)"#)
            || has(#"(?:ich )?(?:habe? |bin |gehe )?(?:mich )?(?:jetzt |nun |endlich )*(?:im|in einem|bei einem) (?:fitnessstudio|gym|studio)(?: angemeldet| mitglied)"#)
            || has(#"(?:ich |wir )?(?:habe?n? )(?:jetzt |nun |endlich )+(?:ein |eine |einen )?(?:eigenes )?(?:gym|fitnessstudio|kraftraum|studio|fitnessstudio-mitgliedschaft)(?: zuhause| zu hause)?"#) {
            return .equipment(gym: true, adds: [])
        }
        if has(#"(?:i|we)(?:'ve| have)?(?: just)* (?:cancell?ed|quit|ended|lost|left) (?:my |the |our )?(?:gym(?: membership)?|membership)"#)
            || has(#"(?:i|we) (?:(?:don't|dont|do not) have (?:a |the |my |access to (?:a|the) )?(?:gym|gym membership|weights|equipment) (?:any ?more|any longer)|no longer have (?:a |the |my |access to (?:a|the) )?(?:gym|gym membership|weights|equipment))"#)
            || has(#"(?:my|our|the) gym (?:closed|shut) (?:down|for good)"#)
            || has(#"(?:ich |wir )?(?:habe?n? )?(?:mein |das |kein |keinen )?(?:fitnessstudio|gym|kraftraum|studio) (?:gekündigt|mehr)"#) {
            return .equipment(gym: false, adds: [])
        }
        if has(#"(?:i|we)(?:'ve| have)?(?: just| finally)* (?:bought|ordered|own|purchased|got myself|got ourselves) (?:a |an |some |my own |new |own |two |a pair of |a set of )*[\w -]{3,40}?(?: for (?:home|my room|christmas|my birthday)| at home)?"#)
            || has(#"(?:i|we) got (?:a |an |some |new )*[\w -]{3,40}? for (?:christmas|my birthday|home)"#)
            || has(#"(?:ich |wir )?(?:habe?n? )(?:mir |uns )?(?:jetzt )?(?:ein |eine |einen |neue )*[\wäöü -]{3,40}? (?:gekauft|bestellt)"#) {
            let adds = TellParser.equipmentTags(TellParser.tokens(s), s)
            if !adds.isEmpty { return .equipment(gym: false, adds: adds) }
        }

        // Gym days. Team practice is never ATHLE's to plan, so "we practice 3 times a week" stays out.
        let train = #"(?:train|work ?out|lift|go to the gym|hit the gym|do (?:gym|strength)|have (?:a )?(?:gym|workout)s?)"#
        let wish = #"(?:i|we)(?:'d| would)?(?: really| just| only)* (?:want to|wanna|would like to|like to|need to|can|could|will|plan to|have time to|am going to|should)(?: really| just| only)* "#
        if let n = number(in: s), has(wish + train + "(?: only| just)? (?:only |just )?" + count + #"(?: days?| times|x)? (?:a|per|each|every) week"#)
            || has(#"(?:ich )?(?:will|möchte|kann|würde gern|würde gerne) (?:nur |gern |gerne )*"# + count + #" ?(?:mal|x|tage) (?:pro|die|in der|in einer) woche(?: nur)? (?:trainieren|ins gym|ins fitnessstudio|krafttraining machen)(?: gehen)?"#)
            || has(#"(?:only |just |nur )?"# + count + #" (?:gym days?|workouts?|gymtage|trainingstage) (?:a|per|each|every|pro|die) (?:week|woche)"#) {
            return .gymDays(count: (1...6).contains(n) ? n : nil, weekdays: [])
        }
        if has(wish + train + " (?:twice|once) (?:a|per|each|every) week") { return .gymDays(count: s.contains("twice") ? 2 : 1, weekdays: []) }
        // Plural or "every": "I can only train on Saturday" may be this week.
        let plural = "(?:(?:every |jeden )?" + TellGuard.weekday + "s|(?:every |jeden )" + TellGuard.weekday + "|" + weekend + ")"
        if has(#"(?:i|we)(?:'d| would)? (?:can |want to |will |would like to |like to )?(?:only |just )?(?:can |want to )?"# + train + "(?: only)? (?:only )?(?:on |at |am )?" + plural + "(?:(?: |, ?)(?:and |or |on |, )*" + plural + ")*")
            || has(#"(?:ich )?(?:kann|will|möchte) (?:nur |immer )?(?:am |an |jeden )?"# + plural + "(?:(?: |, ?)(?:und )?" + plural + ")* (?:trainieren|ins gym)(?: gehen)?") {
            return .gymDays(count: nil, weekdays: weekdays(in: s))
        }
        if has(asks + #"(?:want|need|have|like|get)? ?(?:more|fewer|less|too many|too few|not enough) (?:gym days|rest days|workouts)(?: (?:a|per|each) week)?"#)
            || has(#"(?:my |the |these |all )?workouts (?:are|take|always take|should be) (?:always |way |just |a bit |a little |much )*(?:too )?(?:long|short|longer|shorter)"#)
            || has(asks + #"(?:want|need|like|get|have|make)? ?(?:my |the )?(?:shorter workouts|longer workouts|workouts (?:shorter|longer))"#)
            || has(asks + #"(?:change|edit|adjust|changing) (?:my |the )?(?:gym days|training days|workout days|workout schedule|gym schedule|training plan|plan|weekly plan)"#)
            || has(#"(?:ich )?(?:will|möchte|kann ich|wie kann ich|würde gern|würde gerne) (?:meinen |den |meine |die )?(?:trainingsplan|plan|gymtage|trainingstage) (?:ändern|anpassen)"#)
            || has(#"(?:meine |die )?(?:workouts|trainings|einheiten) (?:sind|dauern) (?:immer |viel )?zu (?:lang|kurz|lange)"#) {
            return .gymDays(count: nil, weekdays: [])
        }

        // Their sport.
        if has(asks + "(?:switch(?:ed|ing)?|chang(?:e|ed|ing)|mov(?:ed|ing)) (?:from " + sports + " )?to " + sports)
            || has(asks + #"(?:switch(?:ed|ing)?|chang(?:e|ed|ing)|add(?:ed|ing)?) (?:my |a |another |the |to another |to a new |to a different )?(?:sports?|positions?)"#)
            || has(#"(?:i|we)(?:'ve| have)?(?: just| recently| also| now)* (?:quit|dropped|gave up|stopped(?: playing| doing)?|don't play|dont play|don't do|no longer play|no longer do|started(?: playing| doing)?|took up|picked up|made the|joined the) "# + sports + "(?: team)?(?: any ?more| too| as well| also)*")
            || has(#"(?:i|we)(?:'m| am)? (?:also |now )(?:play|do|playing|doing) "# + sports + "(?: too| as well)*")
            || has(#"(?:i|we)(?:'m| am)? (?:play|do|playing|doing) "# + sports + "(?: now| too| as well| also| instead| this (?:year|season))+")
            || has(#"i (?:have|play|got) (?:a )?(?:new|different|another) (?:position|sport)"#)
            || has(#"(?:ich )?(?:spiele|mache) (?:ich )?(?:jetzt |auch |nun |noch )+"# + sports) || has(#"(?:ich )?(?:habe |hab )?(?:mit |die |meine )?(?:"# + sports + " aufgehört|sportart gewechselt|position gewechselt)")
            || has(#"(?:ich )?(?:will|möchte|kann ich|wie kann ich) (?:meine |die )?(?:sportart|position) (?:ändern|wechseln)"#)
            // A new position: only with a word that it changed ("I play goalie tomorrow" is one day).
            || TellGuard.matches(s, start + "(?:i(?:'m| am|'ve been|'ve| have| was| got)?|coach|my coach) (?:just |recently |also |has |have )*(?:switch(?:ed|ing)?|mov(?:ed|ing)|chang(?:ed|ing))(?: me)? (?:from " + position + " )?to (?:the |a )?" + position + end)
            || TellGuard.matches(s, start + "(?:now i(?:'m| am)?|i(?:'m| am)?)(?: play| playing)? (?:now |the |a |our |our new |the new |at )*" + position + " now$")
            || TellGuard.matches(s, start + "(?:now i(?:'m| am)?|i(?:'m| am)?)(?: play| playing)? now (?:the |a |our |at )*" + position + "$")
            || TellGuard.matches(s, start + "(?:ich (?:bin|spiele) (?:jetzt|nun|ab jetzt|neuerdings)|jetzt (?:bin|spiele) ich) (?:der |die |ein |eine |im |in der )?" + position + "$") {
            return .sport
        }

        // What is in the workout. "I can't do squats" stays out: that may be pain.
        let day = "(?: today| heute| in my workouts?| in the workout| anymore| any more)*"
        if has(asks + #"(?:swap|replace|switch|change|substitute|take out|remove|trade|skip|exchange)(?: out)? "# + exercise + #"(?: (?:for|with|to|by) [\w -]{3,40})?"# + day)
            || has(#"(?:i )?(?:really |just |absolutely |honestly )*(?:hate|dislike|don't like|dont like|do not like|can't stand|don't want|dont want|don't want to do|dont want to do|don't wanna do|am bored of|am sick of|am tired of|'m bored of|'m sick of) (?:doing )?"# + exercise + day)
            || has(#"(?:no|no more) "# + exercise + day)
            || has(asks + #"(?:do |have |get |want |need )*(?:something|anything|an exercise|another exercise|a different exercise)(?: else| different)? instead of "# + exercise + day)
            || has(asks + #"(?:want |need |get |have |do )*(?:new|different|other) (?:exercises|workouts)"# + day)
            || has(asks + #"(?:change|edit|adjust|customi[sz]e|modify) (?:my |the |today's |this )?(?:workouts?|gym workout|training)"# + day)
            || has(#"(?:i'm |i am |im )?(?:so |really |getting )*(?:bored|tired|sick) (?:of|with) (?:my |the |these |this )?(?:workouts?|exercises)"#)
            || has(#"(?:ich )?(?:hasse|mag keine|will keine|möchte keine|keine lust auf) "# + exercise + day) || has(#"(?:bitte )?keine "# + exercise + day)
            || has(#"(?:ich )?(?:will|möchte|kann ich|wie kann ich) (?:mein |das |die |eine |meine )?(?:workout|training|übung|übungen|"# + exercise + ") (?:heute )?(?:ändern|tauschen|austauschen|ersetzen)") {
            return .exercises
        }
        return nil
    }

    private static func number(in s: String) -> Int? {
        let words = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "zwei": 2, "drei": 3, "vier": 4, "fünf": 5, "sechs": 6]
        return TellParser.tokens(s).lazy.compactMap { word in words[word] ?? Int(word.hasSuffix("x") ? String(word.dropLast()) : word) }.first
    }

    /// Every weekday named, and both days of a weekend.
    private static func weekdays(in s: String) -> [Int] {
        var days = Set<Int>()
        if TellGuard.matches(s, "\\b(?:" + weekend + ")\\b") { days = [7, 1] }
        for (names, number) in TellParser.weekdays where names.contains(where: { $0.count > 3 && TellGuard.matches(s, "\\b\($0)s?\\b") }) { days.insert(number) }
        return days.sorted()
    }
}
