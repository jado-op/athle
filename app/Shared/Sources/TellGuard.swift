import Foundation

/// What has to be settled about a sentence before any word of it may become a change (Project Zero A5): is it an emergency,
/// is it about the athlete, does it say "not", does it move something. The word lists of `TellParser` see "practice" and
/// "today" and propose a practice; "I can't make practice today" needs this first. When it can't be sure, nothing is
/// proposed and the sentence is shown as not used, which is honest and harmless; the opposite of what was said is neither.
public enum TellGuard {
    // MARK: Patterns

    /// Compiled once: every sentence is read by a few dozen patterns, and Tell reads while the athlete types.
    static func pattern(_ text: String) -> NSRegularExpression? {
        lock.lock(); defer { lock.unlock() }
        if let known = compiled[text] { return known }
        let made = try? NSRegularExpression(pattern: text)
        compiled[text] = made
        return made
    }
    nonisolated(unsafe) private static var compiled: [String: NSRegularExpression] = [:]
    private static let lock = NSLock()

    static func matches(_ sentence: String, _ text: String) -> Bool {
        pattern(text)?.firstMatch(in: sentence, range: NSRange(location: 0, length: (sentence as NSString).length)) != nil
    }
    static func replacing(_ sentence: String, _ text: String, with new: String) -> String {
        pattern(text)?.stringByReplacingMatches(in: sentence, range: NSRange(location: 0, length: (sentence as NSString).length), withTemplate: new) ?? sentence
    }

    static let event = #"(?:game|match|meet|race|tournament|competition|event|final|finals|semifinals?|playoffs?|regatta|spiel|turnier|rennen|wettkampf|finale|heimspiel|auswärtsspiel|testspiel|ligaspiel|pokalspiel|partido|torneo|carrera)"#
    static let weekday = #"(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonnabend|sonntag)"#

    // MARK: The head

    /// A knock or an injury to the head, said without any pain word.
    static let headPhrases = [
        "concussion", "concussed", "hit in the head", "hit on the head", "hit my head", "hit the head", "knock to the head", "knocked my head",
        "blow to the head", "banged my head", "bumped my head", "head injury", "knocked out cold", "got knocked out", "was knocked out", "knocked unconscious", "head to head collision", "heads collided",
        "gehirnerschütterung", "kopfverletzung", "kopf gestoßen", "kopf angeschlagen", "am kopf getroffen", "kopfstoß abbekommen",
        "conmoción", "golpe en la cabeza", "commotion cérébrale", "coup à la tête", "concussão", "pancada na cabeça", "commozione cerebrale", "colpo alla testa", "脳震盪", "頭を打",
    ]

    public enum Head: Sendable, Equatable {
        case none
        /// Said plainly: training pauses.
        case pause
        /// Could be one ("no concussion, just a headache", "I don't know if…"): the safety line, and one question.
        case unclear
        /// "I don't have a concussion": no pause, the safety line still shows.
        case denied
    }

    /// Words with "head" in them that say nothing about an injury ("my head coach", "Kopf frei", "head to practice").
    static func withoutHeadIdioms(_ sentence: String) -> String {
        var s = sentence
        for idiom in [#"\b(head coach|head of|head start|head up|heads up|head home|head over to|headed|heading|cheftrainer)\b"#, #"\bhead (to|out|back|into)\b(?! head)"#,
                      #"\b(clear|cleared|clearing|get|keep|kept) (my|your|our) head( straight| up| clear| in the game| down)?\b"#, #"\bin over (my|our) heads?\b"#, #"\bover (my|our|his) head\b"#,
                      #"\bkopf (frei|hoch|aus)\b"#, #"\b(den |einen |meinen )?(klaren|freien) kopf\b"#, #"\bim kopf\b"#, #"\büber den kopf\b"#,
                      #"\b(ball|header|goal|scored?)\b[^,;]{0,16}\bwith (my|the) head\b"#, #"\b(baseline|yearly|annual|school) (concussion|head) (test|screening)\b"#, #"\bconcussion (baseline|training|course|class|lesson)\b"#,
                      #"\bknocked out\b(?= (of|in|by|from|during) (the |our |a )?(\w+ )?(tournament|cup|playoffs?|round|semis?|semifinals?|quarters?|quarterfinals?|finals?|league|championships?|bracket|competition|regionals|sectionals|states?)\b)"#] {
            s = replacing(s, idiom, with: " ")
        }
        return s
    }

    static func headReading(_ original: String) -> Head {
        let sentence = withoutHeadIdioms(original)
        let words = Set(TellParser.tokens(sentence))
        let named = matches(sentence, #"\b(concussions?|concussed|gehirnerschütterung|head injury|kopfverletzung)\b"#)
        if named {
            // Only a plain "I don't have one" is a denial; anything unsure or not over yet is not.
            let plain = matches(sentence, #"\b(don't|do not|didn't|did not|doesn't|never) (have|get|got|had) (a |any |another )?(concussion|head injury)\b|\b(not|isn't|wasn't|no) (a |any )?(concussion|concussed|head injury)\b|\bkeine? (gehirnerschütterung|kopfverletzung)\b"#)
            let doubt = matches(sentence, #"\b(over|cleared|pass|passed|test|protocol|know|sure|if|whether|yet|think|maybe|might|could|weiß|ob|vielleicht|noch|sicher|glaube)\b"#)
            let sign = matches(sentence, #"\b(headaches?|dizzy|nauseous|vomit\w*|threw up|confused|blurry|foggy|sick|kopfschmerzen|kopfweh|schwindelig|schwindlig|übel|verwirrt)\b"#)
            if plain && !doubt { return sign ? .unclear : .denied }
            return .pause
        }
        if headPhrases.contains(where: sentence.contains) { return matches(sentence, #"\b(didn't|did not|never|nicht|kein)\b"#) ? .unclear : .pause }
        // "Got elbowed in the head", "ball to the face and head", "my head hit the post", "Ball an den Kopf bekommen".
        let hit = #"\b(hit|hits|elbow|elbowed|kick|kicked|kneed|knee|bumped|banged|smashed|smacked|slammed|knocked|punched|struck|clocked|whacked|cracked|landed|fell|tackled|collided|took|got|caught|blow|knock|ball|puck|stick|shot)\b[^,;]{0,30}\b(in|on|to|against|into|off|my|the|his|her|back of my|side of my|with my)\s+(the\s+|my\s+)?(back of my\s+|side of my\s+)?head\b"#
        let hitBy = #"\bhead\b[^,;]{0,18}\b(hit|got hit|collided|smacked|bounced|slammed|banged|struck)\b"#
        let kopf = #"\b(gegen|an|auf|am)\s+(den|meinen|dem|meinem)?\s*(hinter)?kopf\b[^,;]{0,24}\b(bekommen|gekriegt|getroffen|geknallt|gestoßen|geschlagen|gefallen|geschossen|gehauen|gelandet|gestürzt)\b|\bauf den (hinter)?kopf\b|\bkopf\b[^,;]{0,30}\b(gestoßen|angestoßen|angeschlagen|angehauen|geknallt|gehauen|aufgeschlagen|getroffen)\b|\b(gefallen|getroffen|geknallt|gestürzt)\b[^,;]{0,16}\bkopf\b"#
        if matches(sentence, hit) || matches(sentence, hitBy) || matches(sentence, kopf) { return matches(sentence, #"\b(didn't|did not|never|nicht)\b"#) ? .unclear : .pause }
        // The words other languages arrive with, and signs next to the head.
        if !words.isDisjoint(with: ["cabeza", "tête", "cabeça", "testa", "head", "kopf"]),
           !words.isDisjoint(with: ["golpe", "golpeé", "mareado", "mareada", "dizzy", "nauseous", "vomited", "schwindelig", "schwindlig", "übel", "blurry", "foggy"]) { return .pause }
        // Out for a moment after a hit: the head too.
        if matches(sentence, #"\b(blacked out|passed out|unconscious|lost consciousness|bewusstlos|ohnmächtig|schwarz vor augen)\b"#), matches(sentence, #"\b(tackle|tackled|hit|fall|fell|collision|crash|crashed|header|sturz|gestürzt|gefallen|zusammenstoß|kopfball)\b"#) { return .pause }
        let ache = !words.isDisjoint(with: ["headache", "headaches", "kopfschmerzen", "kopfweh"])
        let after = #"\b(game|match|practice|training|tackle|tackled|hit|fall|fell|crash|crashed|collision|spiel|sturz|gestürzt|gefallen|zusammenstoß|dizzy|schwindelig|schwindlig|blurry)\b"#
        // "Hit in the face", "elbow to the jaw": could be the head too, so it is asked.
        if matches(sentence, #"\b(hit|hits|elbow|elbowed|kick|kicked|knee|kneed|smacked|punch|punched|struck|clocked|whacked|ball|puck|stick)\b[^,;]{0,24}\b(in|to|on|against) (the |my )?(face|jaw|chin|temple|nose|eye)\b|\b(ins gesicht|am kinn|an die schläfe|auf die nase) (bekommen|gekriegt|getroffen|geschlagen)\b"#) {
            return matches(sentence, #"\b(dizzy|headache|nauseous|blurry|foggy|schwindelig|schwindlig|kopfschmerzen|kopfweh|übel)\b"#) ? .pause : .unclear
        }
        if ache { return matches(sentence, #"\b(no|not|don't|without|keine|ohne)\b"#) ? .none : matches(sentence, after) ? .pause : .unclear }
        if !words.isDisjoint(with: ["dizzy", "schwindelig", "schwindlig"]), matches(sentence, #"\b(hit|fall|fell|tackle|tackled|crash|crashed|collision|sturz|gestürzt|gefallen|zusammenstoß)\b"#) { return .pause }
        return .none
    }

    /// "The doctor cleared me": only when nothing new is said with it ("…but I hit my head again").
    static func isCleared(_ sentence: String) -> Bool {
        matches(sentence, #"\b(cleared|freigegeben|erlaubnis)\b"#) && !matches(sentence, #"\b(not|never|n't|nicht|yet|noch)\b|n't\b"#)
            && !matches(sentence, #"\banother (concussion|hit|knock|blow)\b|\b(hit|banged|bumped|knocked|smacked|concussed|concussion|gestoßen|angeschlagen|gehirnerschütterung)\b[^.]*\b(again|nochmal|wieder|erneut)\b"#)
            && !matches(sentence, #"\b(but|aber)\b[^.]*\b(hit|banged|bumped|knocked|headaches?|dizzy|nauseous|blurry|foggy|kopfschmerzen|kopfweh|schwindelig|schwindlig|übel|gestoßen|angeschlagen)\b"#)
    }
    static func mentionsHeadInjury(_ sentence: String) -> Bool { headReading(sentence) != .none }

    // MARK: Emergencies and somebody to talk to

    /// Signs that never wait for a plan: said plainly, on every phone, whatever else the sentence holds.
    static let emergencyPhrases = [
        "passed out", "pass out", "passing out", "blacked out", "black out", "blackout", "fainted", "fainting", "lost consciousness", "unconscious", "seizure", "convulsion",
        "chest pain", "pain in my chest", "pains in my chest", "tight chest", "short of breath at rest", "coughing up blood", "asthma attack", "asthmaanfall", "can't feel my legs", "can't move my legs",
        "ohnmächtig", "ohnmacht", "bewusstlos", "umgekippt", "zusammengebrochen", "krampfanfall", "schwarz vor augen", "schwarz vor den augen", "brustschmerz", "brustenge", "atemnot", "luftnot",
        "me desmayé", "desmayo", "dolor en el pecho", "no puedo respirar", "évanoui", "mal à la poitrine", "douleur à la poitrine", "n'arrive pas à respirer", "peux pas respirer",
        "desmaiei", "dor no peito", "não consigo respirar", "svenut", "dolore al petto", "non riesco a respirare", "気を失", "失神", "倒れた", "胸が痛", "息ができ",
    ]
    static func mentionsEmergency(_ sentence: String) -> Bool {
        // "No chest pain", "I didn't pass out": said not to be there.
        let s = replacing(sentence, #"\b(no|not|without|never had|didn't|did not|don't have|keine?n?|ohne|nicht)\s+(any\s+|really\s+|have\s+)?(chest pains?|trouble breathing|pass out|black out|faint|seizure|brustschmerz\w*|atemnot|ohnmächtig)\b"#, with: " ")
        if emergencyPhrases.contains(where: s.contains) { return true }
        return [
            // Chest or Brust close to pain, tightness or pressure (sore from training is not on this list).
            #"\b(chest|heart)\b[^,;.]{0,22}\b(hurts?|hurting|pains?|painful|tight|tightness|pressure|burns|burning|stabbing)\b"#, #"\b(pain|hurts?|pressure|tightness|stabbing)\b[^,;.]{0,14}\b(chest|heart)\b"#,
            #"\b(brust|herz|brustkorb)\b[^,;.]{0,26}\b(weh|schmerz\w*|eng|enge|druck|drückt|sticht|stechen|brennt)\b"#, #"\b(druck|stechen|schmerz\w*|enge)\b[^,;.]{0,14}\b(brust|herz|herzen|brustkorb)\b"#,
            // Breath that doesn't come. "Out of breath after sprints" is training.
            #"\b(can't|cannot|can not|couldn't|could not|trouble|hard to|struggl\w+ to|struggled to|difficulty|hardly|barely)\b[^,;.]{0,18}\b(breathe?|breathing|breath)\b"#,
            #"\b(kann|konnte|krieg\w*|bekomm\w*|bekam|kaum)\b[^,;.]{0,24}\b(nicht|keine|kaum|schlecht|schwer)\b[^,;.]{0,14}\b(atmen|luft)\b"#, #"\bkaum (noch )?(luft|atmen)\b"#,
            #"\b(i|he|she|they|just|almost|nearly|teammate|friend)\s+(just |almost |nearly )?collapsed\b(?! on (the )?(couch|sofa|bed))"#,
            #"\bheart\b[^,;.]{0,24}\b(skip\w*|flutter\w*|irregular\w*)\b"#, #"\bheart\b[^,;.]{0,24}\b(racing|pounding)\b[^.]{0,40}\b(dizzy|faint|lightheaded|chest|rest|resting|lying|sitting)\b"#,
            #"\bherz\b[^,;.]{0,24}\b(stolpert|setzt aus|rast)\b"#, #"\b(almost|nearly|feel like i'm going to|fast|beinahe) (faint|pass out|ohnmächtig)\b"#, #"\bfeel\w* faint\b"#,
        ].contains { matches(s, $0) }
    }

    static func isDizzy(_ sentence: String) -> Bool {
        matches(sentence, #"\b(dizzy|dizziness|light-?headed|woozy|schwindelig|schwindlig|schwindel)\b|\b(head|room|everything) (is |'s |was |keeps )?spinning\b|\bdreht sich alles\b|\balles dreht sich\b"#) && !matches(sentence, #"\b(not|no|never|nicht|kein\w*|n't)\b( \w+)? (dizzy|dizziness|schwindel\w*|schwindlig)\b"#)
    }

    /// Words about hurting oneself or not wanting to live: the app shows who to talk to and changes nothing from that sentence.
    /// An injury ("I hurt myself at practice", "my legs are killing me") is not this.
    /// Low for a long time ("I'm depressed", "I hate myself") gets the same offer.
    static func needsSomeoneToTalkTo(_ text: String) -> Bool {
        let s = text.replacingOccurrences(of: "’", with: "'")
        return [
            #"\b(kill|killing|hang|hanging|shoot|shooting) (myself|himself|herself|themselves)\b"#, #"\b(suicide|suicidal|selbstmord|suizid|suizidgedanken|selbstmordgedanken|self[- ]?harm\w*|kms)\b"#,
            #"\b(want|wanna|wants|ready|going|wish i could|rather) (to )?(just )?die\b"#, #"\b(end|ending|take|taking) (my|his|her) (own )?life\b"#, #"\bend it all\b"#,
            #"\b(don't|do not|dont|doesn't|no longer|not) (want|wanna)( to)? (live|be alive|be here|exist|wake up)( anymore| any more)?\b"#, #"\bwish i (was|were) (dead|never born)\b"#,
            #"\bbetter off (dead|without me)\b"#, #"\bno (reason|point) (to live|in living|to be alive)\b"#,
            #"\b(cut|cutting|cuts|hurt|hurting|harm|harming|burn|burning) (myself|himself|herself)\b[^.]{0,20}\b(on purpose|deliberately|again to feel)\b"#,
            #"\b(want|wanna|wants|urge|thinking|think|thoughts|started|keep|kept|feel like)\b[^.]{0,16}\b(cut|cutting|hurt|hurting|harm|harming) (myself|himself|herself)\b"#, #"\b(i've been|i'm|been) (cutting|harming) myself\b"#,
            #"\b(will|möchte|wollte|würde)\b[^.]{0,20}\b(sterben|tot sein|nicht mehr leben|nicht mehr da sein|mich umbringen|mir was antun|mir etwas antun|mein leben beenden)\b"#, #"\b(bringe? mich um|(mich|sich) (selbst )?umbringen|umbringen will)\b"#,
            #"\b(i'm|i am|feel|feeling|been|bin|fühle mich) (\w+ )?(depressed|hopeless|worthless|depressiv|hoffnungslos|wertlos)\b"#, #"\b(i hate myself|hasse mich( selbst)?|panic attacks?|panikattacken?)\b"#,
            #"\b(ritze|ritzen|ritz) (mich|mir)\b|\bmich (zu )?ritzen\b|\bmich ritze\b"#, #"\b(verletze|verletzen) (ich )?mich selbst\b|\bmich selbst (zu )?(verletzen|verletze)\b"#, #"\b(nicht mehr leben|keinen sinn mehr (im leben|zu leben)|lieber tot|wäre ich (nur )?tot|will nicht mehr da sein)\b"#,
            #"\b(suicidarme|quitarme la vida|quiero morir|me quiero morir|no quiero vivir|hacerme daño|suicidio)\b"#, #"\b(me suicider|me tuer|envie de mourir|veux mourir|plus envie de vivre|me faire du mal)\b"#,
            #"\b(me matar|quero morrer|não quero (mais )?viver|me machucar de propósito|suicídio)\b"#, #"\b(uccidermi|voglio morire|non voglio (più )?vivere|farmi del male|suicidarmi)\b"#,
        ].contains { matches(s, $0) } || ["死にたい", "自殺", "消えたい", "リスカ", "リストカット", "自傷"].contains(where: s.contains)
    }

    // MARK: What a sentence means before its words count

    /// The sentence without the turns of phrase whose "not" says nothing about the plan: "can't wait for the game", "don't
    /// forget", "I don't want to miss practice", "no school". The athlete still sees their own words.
    static func plain(_ sentence: String) -> String {
        var s = sentence
        for (idiom, new) in [
            (#"\b(so |i |we )?(can't|cannot|can not) wait (for|to|until|till)\b"#, " "), (#"\b(don't|do not|please don't|never) forget( that| about)?\b"#, " "), (#"\b(nicht vergessen|vergiss nicht|nicht zu vergessen)\b:?"#, " "),
            (#"\b(don't|do not|didn't|doesn't) (want|wanna|like)( to)? (miss|skip)(ing)?\b"#, " "), (#"\b(won't|will not|can't|cannot|never|not gonna|not going to|wouldn't|haven't|don't let me|didn't) (miss|missed|skip|skipped)\b"#, " "),
            (#"\b(will|möchte|darf|werde) (das |das nächste )?(\w+ )?(nicht verpassen|nicht schwänzen)\b"#, " "), (#"\b(won't|not going to|not gonna|can't) lose\b"#, " "),
            (#"\b(not|don't|no) (sure|know|idea|clue)( yet)? (what|which|when|who|where|how)( time)?\b"#, " "), (#"\b(weiß|weiss) (noch )?nicht,? (wann|wer|wo|wie|gegen wen)\b"#, " "), (#"\bkeine ahnung,? (wann|wer|wo|wie|gegen wen)\b"#, " "),
            (#"\b(don't have|do not have|have no|got no|no|without|there's no|there is no|habe keine|haben keine|keine|ohne) (school|schule|unterricht|homework|hausaufgaben)\b"#, " "),
            (#"\b(keine angst vor|keine sorge wegen)\b"#, " "), (#"\b(not|isn't|nicht) (really |so |at all )?(nervous|scared|worried|afraid|stressed|excited|easy|nervös|aufgeregt)\b"#, " "), (#"\b(not at all|no problem|no worries|no matter|no big deal|kein problem|not bad)\b"#, " "),
        ] { s = replacing(s, idiom, with: new) }
        return replacing(s, #"\s{2,}"#, with: " ").trimmingCharacters(in: .whitespaces)
    }

    /// "What does knee pain mean?": a word asked about, nobody hurt.
    static func asksForMeaning(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(what does .* mean|what do .* mean|meaning of|was bedeutet|was heißt|qué significa|que significa)\b"#, options: .regularExpression) != nil
    }

    /// A "no" somewhere in the sentence. When the rules can't say what it denies, a change that adds something isn't offered.
    static func hasNegation(_ words: [String], _ sentence: String) -> Bool {
        !Set(words).isDisjoint(with: ["no", "not", "never", "without", "instead", "cannot", "cant", "dont", "wont", "isnt", "nicht", "kein", "keine", "keinen", "nie", "ohne", "non", "não", "pas", "nunca", "sin"])
            || sentence.contains("n't")
    }
    /// A "no" that stands before the game or practice in the same part of the sentence ("no idea… , game Saturday" is not one).
    static func negates(_ sentence: String, _ what: String) -> Bool {
        matches(sentence, #"(\b(no|not|never|without|instead|cannot|nicht|kein|keine|keinen|nie|ohne|non|não|pas|nunca|sin)\b|n't\b)[^,;]*\b"# + what)
            || matches(sentence, what + #"\b[^,;]{0,30}(\b(not|never|nicht|isn't|won't|doesn't)\b)"#)
    }

    /// "My sister is sick", "mein Bruder ist verletzt", "my sister has a game": somebody else's body or day. Not when the
    /// athlete is in it too ("my teammate hit my knee"), and never what a coach decides ("my coach cancelled practice").
    static func isAboutSomeoneElse(_ words: [String], _ sentence: String) -> Bool {
        let people = ["sister", "brother", "mom", "mum", "mother", "dad", "father", "friend", "friends", "teammate", "teammates", "cousin", "girlfriend", "boyfriend",
                      "coach", "roommate", "grandma", "grandpa", "dog", "schwester", "bruder", "mutter", "mama", "vater", "papa", "freund", "freundin", "mitspieler",
                      "mitspielerin", "trainer", "oma", "opa", "hermana", "hermano", "madre", "padre", "amigo", "amiga"]
        let mine = ["my", "our", "a", "one", "the", "mein", "meine", "unser", "unsere", "ein", "eine", "der", "mi", "nuestro", "nuestra"]
        guard words.count >= 2, let at = words.prefix(5).firstIndex(where: people.contains),
              at > 0 ? mine.contains(words[at - 1]) : ["coach", "trainer", "mom", "mum", "dad", "mama", "papa"].contains(words[0]) else { return false }
        // The athlete turns up later: read it as usual.
        let own: Set<String> = ["i", "im", "me", "my", "we", "us", "our", "ich", "mir", "mich", "mein", "meine", "wir", "uns", "yo", "mi"]
        guard !words.suffix(from: at + 1).contains(where: own.contains) else { return false }
        let state = #"\b(sick|ill|flu|fever|cold|hurt|hurts|injured|injury|pain|tired|sore|exhausted|concussion|concussed|broke|broken|tore|torn|sprained|hit|elbowed|fainted|collapsed|passed out|away|travell?ing|holiday|vacation|exam|exams|test|krank|erkältet|fieber|verletzt|schmerzen|müde|gehirnerschütterung|gebrochen|gestoßen|verreist|urlaub|prüfung|klausur|enfermo|enferma)\b"#
        let owns = #"\b(has|have|had|got|hat|hatte|plays?|played|spielt|spielte|is playing|is racing|läuft|tiene)\b[^,;]{0,16}\b"#
        // "Coach says…", "has cancelled": news about the athlete's own plan.
        if matches(sentence, #"\b(says?|said|told|texted|wrote|meint|sagt|sagte|hat gesagt|schreibt|cancell?ed|canceled|called off|moved|abgesagt|verschoben|verlegt)\b"#) { return matches(sentence, state) && !matches(sentence, event + "|practice|training") }
        return matches(sentence, state) || matches(sentence, owns + "(" + event + #"|practice|training)\b"#)
    }

    /// Whether the sentence takes back or denies what its words name.
    static func isDenied(_ sentence: String) -> Bool {
        ["didn't say", "didnt say", "did not say", "never said", "i was asking", "i was just asking", "was only asking", "habe nicht gesagt", "hab nicht gesagt",
         "wollte nur wissen", "nur gefragt", "no dije"].contains(where: sentence.contains)
    }

    /// "I can't run without pain in my knee", "my ankle does not hurt less": there is pain, whatever the "without" and "not".
    static func painDespiteWords(_ sentence: String) -> Bool {
        matches(sentence, #"\b(can't|cannot|can not|couldn't|hardly|barely|kann|konnte|kaum)\b[^,;]*\b(without|ohne)\b[^,;]{0,14}\b(pain|hurting|schmerz\w*)\b"#)
            || matches(sentence, #"\b(doesn't|does not|don't|isn't|tut nicht)\b[^,;]{0,12}\b(hurt|hurting|weh)?\s*(less|any less|weniger|better|besser)\b"#)
            || matches(sentence, #"\b(pain|schmerz\w*)\b[^,;]{0,16}\b(isn't|not|nicht|won't go|doesn't go|geht nicht)\b[^,;]{0,10}\b(gone|away|weg|over|vorbei|better|besser)\b"#)
    }

    /// "Knee pain is gone", "my knee doesn't hurt anymore": not a new pain. Never for the head. Judged part by part
    /// (`clauses`), so "my knee is fine but my ankle hurts" keeps the ankle.
    static func painIsOver(_ sentence: String) -> Bool {
        guard !painDespiteWords(sentence) else { return false }
        let over = #"\b(no more( \w+)? pain|no( \w+)? pain|pain( is|'s| has| went| all)* (gone|away|over)|stopped hurting|no longer hurts?|(not|isn't|aren't|wasn't) (hurting|hurt|injured|in pain)|nicht verletzt|(doesn't|does not|don't|didn't|did not) hurt|hurts? any ?more|pain[- ]free|without( any)? pain|schmerz(en)?( \w+){0,3} (weg|vorbei)|(sind|ist) die schmerzen (weg|vorbei)|tut( mir)? nicht( mehr)? weh|nicht mehr weh|keine? schmerz(en)?( mehr)?|schmerzfrei|ohne schmerzen|ya no (me duele|hurts?)|no me duele)\b"#
        guard matches(sentence, over) else { return false }
        // Something else in the same breath still hurts: keep it.
        let rest = replacing(sentence, over, with: " ")
        return !matches(rest, #"\b(hurts?|hurting|pain|painful|sore|swollen|weh|schmerz\w*|geschwollen|verletzt)\b"#) && !matches(rest, #"\b(still|now my|noch|immer noch)\b"#)
    }

    /// The athlete can't be there, or it doesn't happen: off, whatever the verb. Reads the `plain` sentence, so
    /// "I don't want to miss practice" isn't here.
    static func practiceIsMissed(_ sentence: String) -> Bool {
        // "There won't be any training Thursday", "Training ist morgen nicht".
        if matches(sentence, #"\b(there won't be|there will not be|won't be) (any |a )?(practice|training)\b|\btraining\b[^,;]{0,20}\bnicht$"#) { return true }
        let p = #"(practice|training|the practice|team practice|teamtraining|mannschaftstraining)"#
        return [
            #"\b(can't|cant|cannot|can not|won't|wont|not|couldn't|unable to)( be able to| able to)? (make( it)?( to)?|go( to)?|going( to)?|come( to)?|coming( to)?|attend(ing)?|be at|at|do|doing|have|having|train at)( the| our| my)? \#(p)\b"#,
            #"\b(don't|dont|do not|didn't|won't|wont|not) (have|got|having)( any| a| the| our)? (\w+ )?\#(p)\b"#, #"\b(miss|missing|skip|skipping|missed|skipped)( the| our| my| tomorrow's| today's| team)* \#(p)\b"#,
            #"\b(there's|there is|we have|we got|got)? ?no (more )?(team )?\#(p)\b"#, #"\b(isn't|is not|there isn't) (any )?\#(p)\b"#, #"\b\#(p)\b[^,;]{0,24}\b(isn't|is not|not) (happening|on|taking place)\b"#,
            #"\bnicht (zum|ins|beim|im|am) \#(p)\b"#, #"\bkein\w* \#(p)\b"#, #"\bverpasse\b[^,;]{0,16}\b\#(p)\b"#, #"\b\#(p)\b[^,;]{0,20}\b(findet nicht statt|ist nicht|nicht statt)\b"#,
            #"\b(no (tengo|hay|puedo ir al)|sin) entrenamiento\b|\bentrenamiento cancelado\b"#, #"pas d'entraînement|sem treino|não tenho treino|niente allenamento|練習はない|練習がない|練習休み"#,
        ].contains { matches(sentence, $0) }
    }

    /// "Practice is not cancelled", "is still on", "Training fällt nicht aus": it happens.
    static func cancelIsDenied(_ sentence: String) -> Bool {
        matches(sentence, #"\b(not|isn't|isnt|wasn't|hasn't been|never|nicht|no)\s+(been\s+)?(actually\s+|getting\s+)?(cancell?ed|called off|off|postponed|abgesagt|verschoben|ausgefallen|cancelad[oa])\b"#)
            || matches(sentence, #"\bfällt\b[^,;]{0,24}\b(nicht|doch nicht) aus\b"#)
            || matches(sentence, #"\b(still on|still happening|back on|(findet|finden) (doch |trotzdem |aber )?(\w+ )?statt)\b"#)
    }

    /// "No game Saturday", "we're not going to the tournament", "I won't make the game", "I can't play in the match": the athlete
    /// isn't there, or there is none. Any other "not" ("can't eat before the game", "not nervous about the match") is no answer
    /// to that and the sentence is shown as not used.
    static func competitionIsMissed(_ sentence: String) -> Bool {
        let e = event
        return [
            #"\b(no|kein|keinen|keine|sin)\s+(\w+\s+)?\#(e)\b"#,
            #"\b(not|won't|wont|can't|cant|cannot|couldn't|unable to)\s+(be able to\s+)?(be\s+at|be\s+in|go(ing)?\s+to|make(\s+it)?(\s+to)?|play(ing)?(\s+in)?|attend(ing)?|com(e|ing)\s+to|rac(e|ing)(\s+in|\s+at)?|compet(e|ing)\s+(in|at)|run(ning)?|swim(ming)?|do(ing)?|having|have|at)\s+(\w+\s+){0,2}\#(e)\b"#,
            #"\b(don't|dont|do not|won't|doesn't)\s+(have|got)\s+(\w+\s+){0,2}\#(e)\b"#, #"\b(there's not|there isn't|there is not|isn't|is not)\s+(a|an|any)\s+(\w+\s+)?\#(e)\b"#,
            #"\b(miss|missing|skip|skipping|sitting out|sit out|out for|suspended for|there won't be|there will not be)\s+(\w+\s+){0,2}\#(e)\b"#,
            #"\#(e)\b[^;]{0,40}\b(can't|cannot|won't|not able to|unable to|not going to) (play|race|compete|run)\b"#, #"\#(e)\b[^;]{0,40}\b(kann|darf|werde)\b[^;]{0,20}\bnicht (mit)?spielen\b"#,
            #"\#(e)\b[^,;]{0,24}\b(isn't happening|not happening|won't happen|isn't on|is not on|findet nicht statt|findet \w+ nicht statt)"#,
            #"\bnicht\s+(zum|beim|am|auf dem|mit zum)\s+(\w+\s+)?\#(e)\b"#, #"\b(kann|darf|werde)\b[^,;]{0,20}\b\#(e)\b[^,;]{0,20}\bnicht\s+(mit)?(spielen|dabei sein|laufen|mitmachen|starten)\b"#,
        ].contains { matches(sentence, $0) }
    }

    /// Something changes its day or time instead of appearing or going away. "Coach pushed us hard" and "we moved house" don't.
    static func isMove(_ sentence: String) -> Bool {
        matches(sentence, #"\b(moved|moves|rescheduled|reschedule|postponed|pushed (back|to|forward)|pushed (our|the|my) (\w+ )?to|bumped (to|back)|shifted|brought forward|changed to|verschoben|verlegt|vorverlegt|aplazado|movido|cambiado)\b"#)
            && !matches(sentence, #"\bmoved (into|in|out|house|home|here|away|schools?|teams?|up|down|well|great|better|the ball)\b"#)
    }

    /// The part after "to" / "auf": where it moves. nil when the sentence doesn't say.
    static func moveTarget(_ sentence: String) -> String? {
        // "Moved from Friday to Saturday", "moved from 4pm to 6pm on Saturday": what follows the last "to".
        if let both = sentence.range(of: #"\b(from|von|vom)\s+[^,;]+?\s+(to|auf|al)\s+"#, options: .regularExpression) { return String(sentence[both.upperBound...]) }
        guard let found = sentence.range(of: #"\b(moved|moves|rescheduled|reschedule|pushed back|pushed forward|pushed|bumped|shifted|postponed|brought forward|changed|verschoben|verlegt|vorverlegt|aplazado|movido|cambiado)\b"#,
                                         options: .regularExpression) else { return nil }
        let after = String(sentence[found.upperBound...])
        if let to = after.range(of: #"\b(to|until|till|for|auf|al|para el)\s+"#, options: .regularExpression) { return String(after[to.upperBound...]) }
        // German: "ist auf Sonntag verschoben", "auf nächstes Wochenende verlegt".
        let before = String(sentence[..<found.lowerBound])
        if let auf = before.range(of: #"\b(auf|al)\s+(den\s+|das\s+)?[^,;]+$"#, options: .regularExpression) {
            return String(before[auf]).replacingOccurrences(of: #"^(auf|al)\s+(den\s+|das\s+)?"#, with: "", options: .regularExpression)
        }
        return nil
    }

    /// "Moved from Friday": the day or time it was on, when "from … to" says it.
    static func moveSource(_ sentence: String) -> String? {
        guard let both = sentence.range(of: #"\b(from|von|vom)\s+[^,;]+?\s+(to|auf|al)\s+"#, options: .regularExpression) else { return nil }
        return String(sentence[both]).replacingOccurrences(of: #"^(from|von|vom)\s+|\s+(to|auf|al)\s+$"#, with: "", options: .regularExpression)
    }

    /// "Trip got cancelled", "I'm not travelling anymore", "I'm not sick", "exam cancelled": the thing named does not happen.
    /// The "not" has to stand on the word itself: "I'm not going because I'm sick" is sick.
    static func statusIsDenied(_ sentence: String) -> Bool {
        matches(sentence, #"\b(not|no|isn't|aren't|wasn't|no longer|nicht|kein|keine|keinen)\s+((really|actually|even|mehr|wirklich|so|any|a|the|school|going|on|im|in den|auf)\s+){0,2}(sick|ill|travell?ing|traveling|away|on holiday|holiday|on vacation|vacation|trip|exam|exams|tests?|krank|erkältet|verreist|unterwegs|urlaub|klausur|klausuren|prüfung|prüfungen|reise|fieber|fever)\b"#)
            // What other languages leave of "je ne suis pas malade", "non sono malato".
            || matches(sentence, #"\b(pas|plus) sick\b|\b(não|nao|non) i'm sick\b"#)
            || matches(sentence, #"\b(don't|do not|doesn't|won't|will not|didn't)\s+(have|be|feel|get)\s+((really|actually|any|a|an|the|school)\s+){0,2}(sick|ill|travell?ing|traveling|away|trip|exam|exams|tests?|fever|flu|cold|holiday|vacation)\b"#)
            || matches(sentence, #"\b(trip|travel|flight|holiday|vacation|exam|exams|test|midterm|reise|urlaub|klausur|prüfung|viaje|examen)\b[^,;]{0,40}\b(cancell?ed|called off|postponed|moved|abgesagt|verschoben|fällt aus|cancelad[oa])\b"#)
    }

    /// "I was sick yesterday", "war letzte Woche krank": over, nothing to change today.
    static func sicknessIsPast(_ sentence: String) -> Bool {
        matches(sentence, #"\b(was|were|had been|had|war|hatte|got)\b[^,;]{0,24}\b(sick|ill|flu|fever|cold|bug|krank|erkältet|fieber|grippe)\b|\b(krank|erkältet) war\b"#)
            && !matches(sentence, #"\b(still|now|today|again|since|this morning|tonight|noch|immer noch|jetzt|heute|seit|wieder|just)\b"#)
            && !matches(sentence, #"\b(i'm|i am|i feel|bin|have|got) (\w+ )?(sick|ill|krank|a fever|a cold|the flu|fieber)\b"#)
    }

    /// "I was sick yesterday but I'm fine now": over, and well again.
    static func isFineNow(_ sentence: String) -> Bool {
        matches(sentence, #"\b(was|were|had|war|hatte)\b[^;]*\b(fine|better|good|ok|okay|healthy|gut|fit|gesund|besser)\b"#)
            && matches(sentence, #"\b(now|today|again|jetzt|heute|wieder)\b"#) && !matches(sentence, #"\b(not|never|no|nicht|kein\w*|still|noch)\b|n't\b"#)
    }

    /// Won or lost, said with a "not", an "almost" or a "could have": no result.
    static func resultIsDenied(_ sentence: String) -> Bool {
        matches(sentence, #"(\b(not|never|nicht|nie|niemals|almost|nearly|fast|beinahe|could|should|would|could've|should've|would've|might|hätte|hätten|hättest|können|if)\b|n't\b)(\s+\S+){0,3}\s+(won|win|gewonnen|gewinnen|lost|lose|verloren|verlieren|beaten|beat|geschlagen|drawn|tied)\b"#)
    }

    /// "Maybe", "might", "Tuesday or Wednesday": not a fact yet.
    static func isUnsure(_ words: [String], _ sentence: String) -> Bool {
        !Set(words).isDisjoint(with: ["maybe", "might", "benched", "either", "entweder", "perhaps", "possibly", "probably", "vielleicht", "eventuell", "quizás", "quizá"])
            || matches(sentence, "\\b(" + weekday + "|today|tomorrow|heute|morgen) (or|oder)( on| am)? (" + weekday + "|tomorrow|today|morgen)\\b")
            || sentence.contains("not sure if") || sentence.contains("don't know if") || sentence.contains("weiß nicht ob") || sentence.contains("weiß nicht, ob")
    }

    // MARK: Several changes in one sentence

    /// "My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today" → three sentences. Split
    /// only where both sides name something of their own; "squats, bench and rows" and "Tuesday and Thursday" stay whole, and
    /// so does "a game and a test on Friday" (one day for both).
    static func clauses(_ sentence: String) -> [String] {
        let text = sentence as NSString
        guard let regex = pattern(#",\s+(?:and |but |und |aber |also |y |pero |because |weil |denn |then |dann |danach |after that |so )?|\s+(?:and|but|so|because|then|while|und|aber|also|weil|denn|dann|pero|y)\s+"#) else { return [sentence] }
        var parts: [String] = [], joins: [String] = [], from = 0
        for match in regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)) {
            let left = text.substring(with: NSRange(location: from, length: match.range.location - from))
            let right = firstClause(text.substring(from: match.range.location + match.range.length))
            guard namesOwnThing(left) && namesOwnThing(right) || twoWorkouts(left, right), !sharesTheDay(left, right),
                  !(TellParser.mentionsNoGym(left) && saysADay(left) && !saysADay(right) && matches(right, #"\b(on holiday|on vacation|vacation|away|travell?ing|traveling|urlaub|verreist|unterwegs)\b"#)) else { continue }
            joins.append(text.substring(with: match.range))
            parts.append(left)
            from = match.range.location + match.range.length
        }
        parts.append(text.substring(from: from))
        var out = parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard out.count == joins.count + 1 else { return out }
        for index in out.indices.dropFirst() {
            let before = out[index - 1]
            // "Did upper body on Sunday and legs on Monday": the second is a workout too.
            if twoWorkouts(before, out[index]), !matches(out[index], #"\b(did|trained|hit|gemacht|trainiert)\b"#) { out[index] = "did " + out[index] }
            // "Exams next week, then a tournament on Saturday": the Saturday of that week.
            if matches(joins[index - 1], #"\b(then|dann|danach|after that)\b"#), let week = before.range(of: #"\b(next week|nächste woche|nächsten woche|kommende woche)\b"#, options: .regularExpression), matches(out[index], "\\b" + weekday + "\\b") { out[index] = before[week] + " " + out[index] }
            // "Good game yesterday, we won 2-0": won yesterday.
            if !saysADay(out[index]), let past = before.range(of: #"\b(yesterday|last night|gestern|vorgestern)\b"#, options: .regularExpression), matches(out[index], #"\b(won|lost|tied|gewonnen|verloren|unentschieden|came \d)"#) { out[index] = before[past] + " " + out[index] }
            guard !saysADay(out[index]) || matches(out[index], #"\b(until|bis)\b"#), let day = before.range(of: "\\b(" + weekday + "|tomorrow|morgen|übermorgen)\\b", options: .regularExpression) else { continue }
            // "Game Friday, then I'm away until Monday" starts on Friday; "exam tomorrow and I can't get to the gym" is tomorrow.
            if matches(joins[index - 1], #"\b(then|dann)\b"#) && matches(out[index], #"\b(until|bis)\b"#) || !saysADay(out[index]) && (TellParser.mentionsNoGym(out[index]) || matches(out[index], #"\b(can't|cannot|won't|nicht) (play|spielen)\b"#)) { out[index] = before[day] + " " + out[index] }
        }
        // "Tomorrow practice is cancelled and we have a game": the day in front counts for both.
        if out.count > 1, let first = out.first, let lead = first.range(of: #"^((on|am|this|next|nächsten|kommenden)\s+)?(\#(weekday)|tomorrow|morgen|übermorgen)\b"#, options: .regularExpression) {
            for index in 1..<out.count where !saysADay(out[index]) && matches(out[index], #"\b(practice|training|\#(event))\b"#) && !matches(out[index], #"\b(was|were|had|war|hatte|hatten)\b"#) {
                out[index] = first[lead] + " " + out[index]
            }
        }
        return out
    }

    static func saysADay(_ text: String) -> Bool {
        matches(text, #"\b(\#(weekday)s?|sat|sun|mon|tue|wed|thu|fri|today|tonight|tomorrow|yesterday|weekend|week|heute|morgen|übermorgen|gestern|vorgestern|wochenende|woche|january|february|march|april|june|july|august|september|october|november|december|jan|feb|aug|sep|oct|nov|dec|januar|februar|märz|mai|juni|juli|oktober|dezember)\b|\b\d{1,2}[./]\d{1,2}\b|\bin \d+ (days?|weeks?|tagen|wochen)\b"#)
    }

    private static func twoWorkouts(_ left: String, _ right: String) -> Bool {
        saysADay(left) && saysADay(right) && matches(left, #"\b(did|trained|hit|lifted|gemacht|trainiert)\b"#) && !TellParser.workoutParts(left).names.isEmpty && !TellParser.workoutParts(right).names.isEmpty
    }

    /// "I have a game | a test on Friday", "On Friday practice | a game": two things on the one day that is said.
    private static func sharesTheDay(_ left: String, _ right: String) -> Bool {
        let thing = #"\b(practice|training|exam|exams|test|klausur|prüfung|\#(event))\b"#
        guard matches(right, #"^(a|an|the|my|our|ein|eine|einen|das|die)\s"#), !matches(right, #"\b(is|was|got|hurts?|ist|war|fällt|has|have|tut)\b"#), matches(left, thing), matches(right, thing),
              !negates(left, thing) else { return false }
        return saysADay(left) != saysADay(right)
    }

    private static func firstClause(_ text: String) -> String {
        text.range(of: #",\s+|\s+(and|but|und|aber|pero|y)\s+"#, options: .regularExpression).map { String(text[..<$0.lowerBound]) } ?? text
    }

    private static func namesOwnThing(_ text: String) -> Bool {
        if matches(text, #"\b(practice|training|game|match|race|meet|tournament|exam|exams|test|gym|sick|ill|krank|only have|minutes|mins|trip|travel(l)?ing|spiel|turnier|rennen|wettkampf|klausur|prüfung|minuten|entrenamiento|partido|carrera|torneo|examen|minutos|gimnasio|can't train|cannot train|nicht trainieren|can't play|nicht spielen|rest day|ruhetag|day off|won|lost|gewonnen|verloren|push-?ups|liegestütze|hit my head|concussion|gehirnerschütterung|i want to|ich will|ich möchte|season|saison|preseason|pre-season|off-season)\b"#) { return true }
        if TellParser.containsAny(TellParser.tokens(text), text, TellParser.sickWords) || TellParser.mentionsNoGym(text) || matches(text, #"\b(away|flying|out of town|on holiday|on vacation|verreist|im urlaub|homework|scrimmage)\b"#) { return true }
        // A body part and what is with it: "my legs are cooked", "ankle hurts". "Calves and quads are sore" stays whole.
        let words = TellParser.tokens(text)
        let body = TellParser.areaWords.contains { TellParser.containsAny(words, text, $0.0) } || TellParser.regionWords.contains { TellParser.containsAny(words, text, $0.0) }
            || words.contains("head") || words.contains("kopf")
        return body && (TellParser.containsAny(words, text, TellParser.painWords) || TellParser.containsAny(words, text, TellParser.fatigueWords) || headReading(text) != .none
                        || matches(text, #"\b(fine|fresh|good|ok|okay|gut|fit|frisch)\b"#))
    }
}
