import Foundation

extension String {
    /// "20 min no weights game tomorrow": typed without commas. A "no weights" ends where the next thing starts, else it reads "no … game".
    var replacingRunOns: String {
        let thing = "(?:gym|weights|equipment|time|geräte|hanteln|zeit)"
        let next = "(?:game|match|meet|race|tournament|practice|spiel|training|turnier|rennen)"
        return replacingOccurrences(of: #"\b(\d{1,3} ?min(?:s|utes|uten)?) (?=(?:no|kein|keine) "# + thing + #"\b)"#, with: "$1, ", options: .regularExpression)
            .replacingOccurrences(of: #"\b((?:no|kein|keine) "# + thing + ") (?=" + next + #"\b)"#, with: "$1, ", options: .regularExpression)
    }
}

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

    /// "Lifting with the team" is a team lift.
    static func teamLift(_ text: String) -> String { replacing(text, #"\b(?:lift|lifted|lifting) with the team\b"#, with: "team lift") }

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
        if ache {
            // Only a "no" about the headache itself takes it back. "No practice today, I have a headache after getting hit" is one.
            if matches(sentence, #"\b(no|not|never|without|keine?|ohne|(don't|do not|didn't|did not|doesn't|never|haven't) (have|had|get|got|feel))( (a|any|the|my|real|really|more|had|have|got|get|even))* (headaches?|kopfschmerzen|kopfweh)\b|\b(headaches?|kopfschmerzen|kopfweh)\b( (is|are|was|has|ist|sind|now|all|jetzt|wieder))* (gone|over|weg|vorbei)\b"#) { return .none }
            guard matches(sentence, #"\b(no|not|never|without|keine?|nicht|ohne)\b|n't\b"#) else { return matches(sentence, after) ? .pause : .unclear }
            // A "no" about something else: a hit still pauses, unless the hit is what's denied. Anything less is asked.
            let hitSaid = matches(sentence, #"\b(hit|tackled?|fall|fell|crash|crashed|collision|sturz|gestürzt|gefallen|zusammenstoß)\b"#)
            let hitDenied = matches(sentence, #"(\b(no|not|never|without|keine?n?|nicht|ohne)\b|n't\b)( \w+){0,3} (hit|tackled?|fall|fell|crash|crashed|collision|sturz|gestürzt|gefallen|zusammenstoß)\b"#)
            return hitSaid && !hitDenied ? .pause : .unclear
        }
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
            #"\b(i'm|i am|feel|feeling|been|bin|fühle mich) (\w+ )?(depressed|hopeless|worthless|depressiv|hoffnungslos|wertlos)\b"#, #"\b(i hate (myself|my life)|hasse mein leben|hasse mich( selbst)?|panic attacks?|panikattacken?)\b"#,
            // Sad for a long time, not after one bad day.
            #"\b(sad|unhappy|empty|traurig|unglücklich) (all the time|every ?day|for (weeks|months|so long)|die ganze zeit|jeden tag|seit (wochen|monaten))\b|\b(always|constantly|immer|ständig) (so |nur |feel |feeling )?(sad|unhappy|empty|traurig|unglücklich)\b"#,
            #"\b(ritze|ritzen|ritz) (mich|mir)\b|\bmich (zu )?ritzen\b|\bmich ritze\b"#, #"\b(verletze|verletzen) (ich )?mich selbst\b|\bmich selbst (zu )?(verletzen|verletze)\b"#, #"\b(nicht mehr leben|keinen sinn mehr (im leben|zu leben)|lieber tot|wäre ich (nur )?tot|will nicht mehr da sein)\b"#,
            // "I have no motivation to live", "nothing matters anymore": never an answer about a workout.
            #"\bno (more |real )?(motivation|will|desire|energy|strength|reason|point)( left)? (to (live|exist|be alive|go on|keep going)|for (life|living)|in (life|living))\b"#,
            #"\b(don't|dont|do not|can't|cannot|no longer) see (a|any|the|much) (point|reason|sense)( left)? (in|of|to|for) (living|life|live|anything|going on|being here)\b"#,
            #"\bnothing (really )?(is fun|matters|makes sense|is worth it|makes me happy)( to me)? (anymore|any more)\b"#, #"\b(don't|dont|do not|can't|cannot) (feel like|want to|wanna|enjoy|care about) (do |doing )?anything (at all )?(anymore|any more)\b"#,
            #"\b(keine|null|keinerlei) (lust|motivation|kraft|energie|grund) (mehr )?(zu leben|zum leben|am leben|aufs leben|auf das leben|auf mein leben|weiterzuleben)\b"#, #"\b(auf|zu) (gar )?nichts mehr (lust|bock|motivation|kraft)\b"#,
            #"\bnichts (macht|hat|ergibt) (für mich )?(noch|mehr|keinen) (mehr )?(sinn|spaß|freude)\b"#,
            #"\b(suicidarme|quitarme la vida|quiero morir|me quiero morir|no quiero vivir|hacerme daño|suicidio)\b"#, #"\b(me suicider|me tuer|envie de mourir|veux mourir|plus envie de vivre|me faire du mal)\b"#,
            #"\b(me matar|quero morrer|não quero (mais )?viver|me machucar de propósito|suicídio)\b"#, #"\b(uccidermi|voglio morire|non voglio (più )?vivere|farmi del male|suicidarmi)\b"#,
        ].contains { matches(s, $0) } || ["死にたい", "自殺", "消えたい", "リスカ", "リストカット", "自傷"].contains(where: s.contains)
    }

    /// "I'm not nervous": good to hear, nothing to ask about.
    static func saysCalm(_ said: String) -> Bool {
        matches(said, #"^(i'm |i’m |i am |im |ich bin |bin )?(really |actually |gar |überhaupt )?(not|nicht) (really |so |very |at all |even |mehr )*(nervous|scared|worried|afraid|stressed|anxious|nervös|aufgeregt|gestresst)( at all| anymore| today| mehr| heute)*[.!]?$"#)
    }

    /// How somebody feels about their sport or their day. Only plain statements about oneself: "not nervous" isn't one, and words about
    /// not wanting to live are read before this (`needsSomeoneToTalkTo`).
    static func feeling(_ sentence: String) -> TellParser.Feeling? {
        let s = sentence.replacingOccurrences(of: "’", with: "'")
        let cope = matches(s, #"\b(can't|cant|cannot|can not) (really |even )?(handle|take|deal with|cope with)\b[^.]{0,20}\b(stress|pressure)\b"#)
        if !cope, matches(s, #"(\b(not|never|no|without|less|no longer|nicht|kein\w*|nie|weniger|ohne)|n't)\b( \w+){0,2} (nervous|anxious|scared|afraid|worried|stress\w*|pressure|nerves|nervös|aufgeregt|angst|druck|gestresst)\b"#) { return nil }
        let soft = "( (so|very|super|really|pretty|a bit|a little|kinda|too|just|always|getting|feeling|extremely|sehr|total|mega|echt|richtig|etwas|ein bisschen|immer))*"
        let events = #"game|match|race|meet|tournament|tryouts?|competition|regatta|bout|final|finals|spiel|rennen|wettkampf|turnier|finale"#
        let event = "(" + events + ")"
        if matches(s, "\\b(i'm|i am|im|i was|i feel|feel|feeling|i get|get|getting|been|bin|ich|war|werde|fühle mich|fühl mich)" + soft + " (nervous|anxious|jittery|nervös|aufgeregt)\\b")
            || matches(s, #"^(so |very |super |really |too |sehr |total |mega |echt )*(nervous|anxious|nervös|aufgeregt)\b"#)
            || matches(s, "\\b(pre-?)?" + event + "( day)? (anxiety|nerves|jitters)\\b|\\b(have|got|my|such) (bad |big |so many )?nerves\\b|\\b(butterflies|lampenfieber)\\b|\\b(freaking|freaked) out\\b")
            || matches(s, #"\b(can't|cant|cannot|can not) (seem to |really )?calm (myself )?down\b|\bkann mich (\w+ )?nicht beruhigen\b"#)
            || matches(s, "\\b(scared|afraid|terrified|worried|panicking)\\b[^.]{0,30}\\b(mess(ing)? (it |this )?up|fail\\w*|los(e|ing)|chok(e|ing)|mistakes?|" + events + ")\\b")
            || matches(s, "\\b(angst|schiss|bammel)\\b[^.]{0,30}\\b(versag\\w*|fehlern?|verlier\\w*|" + events + ")\\b")
            || matches(s, "\\b(can't|cant|cannot) (ever |really )?sleep\\b[^.]{0,20}\\bbefore (a |the |my |our |big )*(" + events + "|games|matches|races|meets)\\b") { return .nervous }
        if cope || matches(s, #"\b(stressed|overwhelmed|gestresst|überfordert)\b|\b(so much|a lot of|too much|so viel|zu viel|viel|lots of) (\w+ )?(stress|pressure|druck)\b|\bstress (at|with|from|in|mit|bei|wegen)\b|\b(under|unter) (so much |a lot of |so viel )?(pressure|druck)\b"#) { return .stressed }
        if matches(s, #"\b(coach|trainer|trainerin)\b"#), matches(s, #"\b(me|us|i|mich|mir|uns)\b"#),
           matches(s, #"\b(yell\w*|scream\w*|shout\w*|mad|angry|hates?|ignor\w*|unfair|disappointed|doesn't (like|trust|believe)|angeschrien|angeschrieen|sauer|enttäuscht)\b"#) { return .coach }
        if matches(s, #"\b(played|performed|raced|swam|ran|shot|threw|wrestled|gespielt|spielte)( \w+){0,2} (terrible|terribly|awful|awfully|horrible|horribly|bad|badly|poorly|like (trash|crap|garbage|shit)|schlecht|furchtbar|mies|scheiße)\b|\b(schlecht|furchtbar|mies|scheiße|beschissen) (gespielt|geworfen|geschossen|gelaufen|geschwommen)\b"#)
            || matches(s, "\\b(my )?worst " + event + "\\b|\\b(bad|terrible|awful|horrible|rough) " + event + "\\b|\\b(schlechtes|furchtbares|schlechter) " + event + "\\b")
            || matches(s, #"\bi (really |totally |completely |kinda )?(sucked|choked|messed (it |everything )?up|blew it)\b|\b(lost (all )?my|have no|got no|zero) confidence\b|\bi missed (the|a|my) (\w+ )?(penalty|free throws?|shot|kick|putt)\b|\bselbstvertrauen (verloren|weg)\b"#) { return .badGame }
        if matches(s, #"\b(got|been|being|was|am|i'm) (benched|cut|dropped)\b|\b(benched me|cut me)\b|\b(didn't|did not|didnt|won't|not) make (the|varsity|jv|our|my) ?(\w+ )?(team|varsity|jv|roster|squad|cut|lineup|final|finals)?\b|\blost my (starting )?(spot|position|place)\b|\bon the bench\b|\bauf der bank\b|\bnicht (im|in den) kader\b|\bnicht nominiert\b"#)
            || matches(s, #"\b(bad|rough|terrible|awful|horrible|hard|tough) (day|week)\b|\b(schlechten|harten|blöden|miesen) tag\b"#)
            || matches(s, #"\b(i'm|i am|im|i feel|feeling|bin)( (so|very|really|just|pretty|super|kinda|sehr|total|echt))* (sad|angry|frustrated|upset|discouraged|lonely|traurig|wütend|frustriert|enttäuscht)\b|\bi (really )?suck( at \w+)?$|\b(i'm|i am|im) (just )?not good enough\b|\bbin nicht gut genug\b"#) { return .setback }
        return nil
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
            // "My coach gave me a lifting program": no workout that was done.
            (#"\b(gave|gives|sent|wrote|made|got|have) (me |us )?(a |my |our |the )?(new )?(lifting|weight ?lifting|strength|gym|workout) (program|plan)\b(?= (for|from|to)\b|[.!,]?$)"#, " program "),
            // "Practice was a pain", "foam rolled my back": nobody is hurt. "Rolled my ankle" stays an ankle.
            (#"\b(practice|training|school|homework|traffic|the (bus|drive|trip|weather)|my (schedule|week|exam)) (was|is) (such |just |really )?a (real |huge |total |big )?pain\b(?! (in|under|behind|on))"#, " "),
            // "Game anxiety" has no game in it, and "can't calm down before the match" calls none off.
            (#"\b(pre-?)?(game|match|race|meet|tournament|competition)( day)? (anxiety|nerves|jitters)\b|\b(can't|cant|cannot) (seem to |really )?calm (myself )?down\b"#, " have nerves "),
            (#"\bfoam[- ]?roll(ed|ing)?\b|\broll(ed|ing) out\b(?= (my |the )?(calf|calves|quads?|hamstrings?|glutes?|back|lats|legs?|it band|hips?)\b)"#, " "),
        ] { s = replacing(s, idiom, with: new) }
        return replacing(s, #"\s{2,}"#, with: " ").trimmingCharacters(in: .whitespaces)
    }

    /// "What does knee pain mean?": a word asked about, nobody hurt.
    static func asksForMeaning(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(what does .* mean|what do .* mean|meaning of|was bedeutet|was heißt|qué significa|que significa)\b"#, options: .regularExpression) != nil
    }

    /// A "no" somewhere in the sentence. When the rules can't say what it denies, a change that adds something isn't offered.
    static func hasNegation(_ said: [String], _ whole: String) -> Bool {
        // "Actually no, practice is on": that "no" answers what was said before, it denies nothing in this sentence.
        let sentence = whole.replacingOccurrences(of: #"^(?:(?:actually|sorry|wait|oh|ok|okay|ach|doch)[, ]+)*(?:no|nope|nein),\s*"#, with: "", options: .regularExpression)
        let words = sentence == whole ? said : TellParser.tokens(sentence)
        return !Set(words).isDisjoint(with: ["no", "not", "never", "without", "instead", "cannot", "cant", "dont", "wont", "isnt", "nicht", "kein", "keine", "keinen", "nie", "ohne", "non", "não", "pas", "nunca", "sin"])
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
        // "Our goalie got hit in the head": a role is somebody else only as "our" or "my" one.
        let roles = ["goalie", "goalkeeper", "keeper", "captain", "quarterback", "striker", "torwart", "torhüter", "kapitän"]
        // "My little brother", "my best friend".
        let kinds: Set<String> = ["little", "big", "older", "younger", "best", "twin", "baby", "good", "other", "kleiner", "kleine", "großer", "große", "bester", "beste", "guter", "gute", "älterer", "jüngerer"]
        func whose(_ at: Int) -> String? { at > 1 && kinds.contains(words[at - 1]) ? words[at - 2] : at > 0 ? words[at - 1] : nil }
        guard words.count >= 2, let at = words.prefix(6).indices.first(where: { people.contains(words[$0]) || roles.contains(words[$0]) && ["our", "my", "unser", "mein"].contains(whose($0) ?? "") }),
              at > 0 ? mine.contains(whose(at) ?? "") : ["coach", "trainer", "mom", "mum", "dad", "mama", "papa"].contains(words[0]) else { return false }
        // The athlete turns up later: read it as usual.
        let own: Set<String> = ["i", "im", "me", "my", "we", "us", "our", "ich", "mir", "mich", "mein", "meine", "wir", "uns", "yo", "mi"]
        guard !words.suffix(from: at + 1).contains(where: own.contains) else { return false }
        let state = #"\b(missed|skipped|went to (bed|sleep)|stayed up|was up|headaches?|kopfschmerzen|kopfweh|dizzy|sick|ill|flu|fever|cold|hurt|hurts|injured|injury|pain|tired|sore|exhausted|concussion|concussed|broke|broken|tore|torn|sprained|hit|elbowed|fainted|collapsed|passed out|away|travell?ing|holiday|vacation|exam|exams|test|krank|erkältet|fieber|verletzt|schmerzen|müde|gehirnerschütterung|gebrochen|gestoßen|verreist|urlaub|prüfung|klausur|enfermo|enferma)\b"#
        let owns = #"\b(has|have|had|got|hat|hatte|plays?|played|spielt|spielte|is playing|is racing|läuft|tiene)\b[^,;]{0,16}\b"#
        // "Coach says…", "has cancelled": news about the athlete's own plan.
        if matches(sentence, #"\b(says?|said|told|texted|wrote|meint|sagt|sagte|hat gesagt|schreibt|cancell?ed|canceled|called off|moved|abgesagt|verschoben|verlegt)\b"#) { return matches(sentence, state) && !matches(sentence, event + "|practice|training") }
        return matches(sentence, state) || matches(sentence, owns + "(" + event + #"|practice|training)\b"#)
    }

    /// Whether the sentence takes back or denies what its words name.
    static func isDenied(_ sentence: String) -> Bool {
        // "I never said this but my knee hurts": what comes after the "but" is meant.
        if matches(sentence, #"\b(say|said|gesagt) (this|that|it|anything|so|yet|before)( before| yet| earlier| until now)?,? (but|aber)\b|\b(das|es|nichts)\b[^,;]{0,12}\bgesagt,? aber\b"#) { return false }
        return ["didn't say", "didnt say", "did not say", "never said", "i was asking", "i was just asking", "was only asking", "habe nicht gesagt", "hab nicht gesagt",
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
            // "Film session instead of practice": the team meets, but nobody trains. A lift or a scrimmage instead is still training.
            #"\b(meeting|film|video\w*|movie|dinner|lunch|bonding|party|theory|analysis|photos?|pictures|besprechung|teambesprechung|mannschaftsbesprechung|theorie\w*|analyse|essen|teamessen|fotos?)\b[^,;]{0,20}\b(instead of|rather than|statt|anstatt|anstelle von)( the| our| dem| unserem)? \#(p)\b"#,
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
        if let to = after.range(of: #"^\s*(from\s+(on\s+)?[^\s]+\s+)?(back\s+|forward\s+)?(to|until|till|for|auf|al|para el)\s+"#, options: .regularExpression) { return String(after[to.upperBound...]) }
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

    /// "The game Saturday is now on Sunday", "on Sunday instead of Saturday": moved, without the word. The new day comes back.
    static func nowOn(_ sentence: String) -> String? {
        let day = #"(?:today|tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday|heute|morgen|übermorgen|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)"#
        let shapes = [#"\b("# + day + #")(?: at \d{1,2}(?::\d{2})?(?: ?[ap]m)?)? (?:instead of|rather than|statt|anstatt)(?: on| am)? "# + day + #"\b"#,
                      // "The match on Friday is off, we play Sunday instead", "wir spielen stattdessen am Sonntag".
                      #"\b"# + day + #"\b.*\b(?:we play|we're playing|playing|wir spielen|it's)(?: stattdessen)?(?: on| am)? ("# + day + #"\b.*?)(?: instead| stattdessen)?$"#,
                      // "The game isn't on Saturday, it's on Sunday", "nicht am Samstag, sondern am Sonntag".
                      #"\b(?:isn't|isnt|is not|aren't|not|ist nicht|nicht)(?: on| am)? "# + day + #",? (?:(?:but|it's|its|it is|and|sondern|es ist|er ist|ist) )+(?:on |am )?("# + day + #"\b.*)$"#,
                      #"\b(?:is|ist|are|will be) (?:now|jetzt|nun)(?: on| am)? ("# + day + #"\b.*)$"#]
        for shape in shapes {
            guard let regex = try? NSRegularExpression(pattern: shape), let hit = regex.firstMatch(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)),
                  let found = Range(hit.range(at: 1), in: sentence) else { continue }
            return String(sentence[found])
        }
        return nil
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

    // MARK: Corrections and what is missing

    /// "Forget the last change", "undo that", "never mind": the whole sentence, so "forget practice today" stays what it says.
    static func isUndo(_ sentence: String) -> Bool {
        let said = sentence.trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
        return said.range(of: #"^(please |actually |no |ok |okay |bitte |nein |doch )*(undo( (that|it|this|the last (one|change|thing)|my last change))?|(forget|cancel|revert|scratch|delete|remove|ignore) (that|it|this|the last (one|change|thing)|my last (one|change|message)|what i (just )?said)|take (that|it|the last change) back|take back (that|it|the last change)|never ?mind|(mach|mache) (das|es|die letzte änderung) (wieder )?rückgängig|(das |die letzte änderung )?rückgängig( machen)?|nimm (das|die letzte änderung) (wieder )?zurück|vergiss (das|es|die letzte änderung)|vergiss was ich gesagt habe)( please| again| bitte| wieder)?$"#,
                          options: .regularExpression) != nil
    }

    /// "I meant tomorrow, not today", "not today, tomorrow", "nicht heute, sondern morgen": the day meant and the day not meant.
    static func meantDay(_ sentence: String) -> (to: String, notDay: String?)? {
        let day = #"(?:on |am |next |this )?(?:today|tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday|heute|morgen|übermorgen|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)"#
        let lead = #"(?:(?:no|sorry|wait|actually|oh|nein|entschuldigung),? )*"#
        let shapes: [(String, Int, Int)] = [
            ("^" + lead + #"(?:i |ich )?(?:mean|meant|meinte|meine)(?: that)? (?:for |für )?("# + day + #")(?:,? (?:and )?(?:not|nicht) (?:for )?("# + day + "))?$", 1, 2),
            ("^" + lead + "(?:not|nicht) (" + day + #"),? (?:but |sondern |i meant? |ich meinte )?("# + day + ")$", 2, 1),
            ("^" + lead + "(" + day + "),? (?:not|nicht) (" + day + ")$", 1, 2),
        ]
        let text = sentence.trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
        for (shape, to, not) in shapes {
            guard let regex = try? NSRegularExpression(pattern: shape), let hit = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let meant = Range(hit.range(at: to), in: text) else { continue }
            return (String(text[meant]), Range(hit.range(at: not), in: text).map { String(text[$0]) })
        }
        return nil
    }

    private static let toldSpan = #"(?: for (?:fun|about )?(?:an hour(?: and a half)?|half an hour|\d{1,3}(?:[.,]\d)? ?(?:hours?|hrs?|h|minutes?|mins?))| for fun| \d{1,3} ?(?:hours?|minutes?|mins?))"#
    private static let toldWhen = "(?: (?:today|yesterday|last night|this (?:morning|afternoon|evening)|tonight|earlier|just now|after (?:school|practice|class|work)|before (?:school|practice|class|work|bed)|(?:on |last )\(weekday))(?: (?:morning|afternoon|evening|night))?)"
    private static let toldWith = #"(?: with (?:some |my |a |the |our |few |couple |of )*(?:friends?|buddy|buddies|dad|mom|mum|father|mother|parents?|brothers?|sisters?|siblings?|cousins?|family|neighbou?rs?|classmates|roommates?|kids|dog|teammates?|team|coach|girlfriend|boyfriend))"#
    private static let toldPlace = #"(?: (?:at|in|around) (?:the |my |our |a )?(?:park|rec|rec center|gym|school|recess|lunch|pe|gym class|home|neighbou?rhood|backyard|driveway|beach|house))"#
    private static let toldStart = #"^(?:hey |so |and |also |but |oh )*"#

    /// "I played pickup basketball yesterday", "we played soccer with friends for two hours": sport for fun. No practice and no
    /// game of theirs, but training their body did. Only with a word that says so (pickup, friends, for fun, its length).
    static func playedForFun(_ sentence: String) -> String? {
        let sport = #"(basketball|soccer|football|flag football|touch football|volleyball|beach volleyball|tennis|table tennis|ping pong|pickleball|badminton|squash|racquetball|hockey|street hockey|lacrosse|baseball|softball|ultimate|ultimate frisbee|frisbee|handball|rugby|cricket|spikeball|futsal|dodgeball)"#
        let tail = "(?:\(toldSpan)|\(toldWhen)|\(toldWith)|\(toldPlace))"
        let pickup = #"(?:a game of |a )?(?:some |a little )?(pickup |pick-up |pick up |casual |friendly |pickup game of |casual game of )?"#
        let whole = toldStart + "(?:i|we)(?: also| just)? played " + pickup + sport + "(?: pickup| games?)?" + tail + "*$"
        guard let regex = pattern(whole), let match = regex.firstMatch(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)),
              let name = Range(match.range(at: 2), in: sentence) else { return nil }
        let said = match.range(at: 1).location != NSNotFound || matches(sentence, "pickup|pick-up|" + toldSpan + "|" + toldWith + "| (recess|lunch|pe|gym class|park|driveway|backyard|beach)\\b")
        return said ? String(sentence[name]) : nil
    }

    /// "We got knocked out of the playoffs", "we got eliminated yesterday": over and sad, nobody is hurt and no game is ahead.
    /// "I got knocked out in the first round" isn't read here: in a fight that is a blow to the head.
    static func isOutOfTheCompetition(_ sentence: String) -> Bool {
        let stage = #"(?: (?:of|in|during|from) (?:the |our |a )?(?:\w+ )?(?:tournament|cup|playoffs?|round|semis?|semifinals?|quarters?|quarterfinals?|finals?|championships?|bracket|competition|regionals|sectionals|states?))"#
        if matches(sentence, #"\bi\b.*\bknocked out (?:in|during|from|by)\b"#) { return false }
        return matches(sentence, toldStart + "(?:i|we)(?:'re| are|'m| am| got| were| was)* (?:(?:knocked out|out)" + stage + "|eliminated" + stage + "?)" + toldWhen + "*$")
            || matches(sentence, #"^(?:ich |wir )?(?:bin|sind) (?:ich |wir )?(?:gestern |heute |am \w+ |leider )*(?:aus dem \w+ |im \w+ |in der \w+ )?ausgeschieden$"#)
    }

    /// "I did yoga this morning", "I stretched for 20 minutes", "I went for a walk": easy movement, nothing the plan has to change for.
    static func wasEasyMovement(_ sentence: String) -> Bool {
        let easy = #"(?:yoga|pilates|mobility(?: work)?|stretching|stretches|foam rolling|breathing(?: exercises)?|meditation)"#
        let tail = "(?:\(toldSpan)|\(toldWhen)|\(toldWith)|\(toldPlace))*$"
        return matches(sentence, toldStart + #"(?:i|we)(?: also| just)? (?:did|had|finished)(?: some| my| a| a little| a bit of| a quick| a short| \d{1,3}[ -]?(?:minutes?|mins?)(?: of)?)* "# + easy + "(?: session| class| routine)?" + tail)
            || matches(sentence, toldStart + #"(?:i|we)(?: also| just)? (?:stretched|meditated|foam rolled|walked(?: (?:my|the|our) dog| \d{1,2}(?:[.,]\d)? ?(?:miles?|km|k|kilometers?)| home| to school)?|(?:went for|took|went on)(?: a)?(?: short| long| quick| little| nice| \d{1,3}[ -]?minutes?)* walk)"# + tail)
            || matches(sentence, #"^(?:ich |wir )?(?:habe?n? |hab )?(?:ich )?(?:mich |heute |gestern |noch |etwas |ein bisschen |kurz |(?:für )?\d{1,3} ?(?:minuten|min) )*(?:gedehnt|(?:yoga|pilates|mobility|dehnübungen|dehnen) gemacht)$"#)
            || matches(sentence, #"^(?:ich |wir )?(?:war|waren|bin|sind) (?:ich )?(?:heute |gestern |noch |kurz |mit dem hund |(?:für )?\d{1,3} ?(?:minuten|min) )*(?:spazieren|spazieren gegangen|beim yoga)$"#)
    }

    private static let teamLiftWords = Set("""
        a an i we our my the us it have got do always usually also already still now regularly every each week weekly once twice times on at in as and from to until till by of for with during \
        together before after practice morning mornings afternoon afternoons evening evenings am pm o'clock hour hours hr hrs min mins minute minutes team teams squad school schools teammates club \
        whole varsity jv soccer football basketball volleyball baseball softball lacrosse hockey track wrestling class period room gym coach tomorrow today tonight next \
        lift lifts lifting weight weights training strength work conditioning s&c s c session sessions day days \
        ich wir haben habe machen mache mit dem der das die im in am um uhr und immer jeden jede woche auch schon noch team mannschaft verein schule meinem meiner unserem unserer bei beim \
        krafttraining teamkrafttraining mannschaftskrafttraining vor nach training morgens abends nachmittags früh morgen heute einmal zweimal dreimal pro
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    /// The team or the school runs strength training: "we have team lifting on Tuesday and Thursday", "I already lift with my
    /// team". Not a lift that happened, not one that is off.
    static func saysTeamLift(_ sentence: String) -> Bool {
        let group = #"(?:the |my |our )?(?:(?:soccer|football|basketball|volleyball|baseball|softball|lacrosse|hockey|track|wrestling|school|whole|varsity|jv) )?(?:team|squad|school|teammates|club)"#
        let lift = #"(?:lift|lifting|weights|weight training|strength training|strength work|strength|s&c|strength and conditioning|weight room)"#
        let named = #"\b(?:team|school) (?:lifts?|lifting|weights|weight training|weight room|strength(?: training| work)?|s&c)\b"#
            + "|\\b(?:lifts?|lifting|do \\w+|have \\w+|weights|strength training|weight training|strength work)(?: \\w+)? (?:with|at) " + group + "\\b(?=.*)"
            + #"|\bwe (?:(?:all|always|usually|also|already) )*lift (?:as a team|together|before practice|after practice|in the (?:morning|weight room)|at school|on \w+day|every|\w+days\b|twice|once|two|three|\d)"#
            + #"|\b(?:team|mannschafts)-?krafttraining\b|\bkrafttraining (?:mit|im|in der|mit der|mit dem|mit meinem|mit meiner|beim) (?:dem |der |meinem |meiner )?(?:team|mannschaft|verein|schule)\b"#
        guard matches(sentence, named), matches(sentence, "\\b" + lift + "\\b|krafttraining|\\blifts\\b") else { return false }
        // Only when nothing else is said: one more word ("my knee hurt at team lifting") may matter more than the lift.
        return !matches(sentence, "[?]") && TellParser.tokens(sentence).allSatisfy { $0.allSatisfy { !$0.isLetter } || teamLiftWords.contains($0) || matches($0, "^" + weekday + "s?$") }
    }

    /// "What's my workout today?", "when is my next game?", "I'm at the gym now": the plan has the answer. Only when the whole
    /// message is that one question: with anything else in it (a sore knee, feeling sick) it is read like every other message.
    static func planQuestion(_ message: String, now: Date, calendar: Calendar) -> TellParser.PlanQuestion? {
        let text = replacing(replacing(message, #"[?!.,;:¿¡"“”]+"#, with: " "), #"\s+"#, with: " ").trimmingCharacters(in: .whitespaces)
        guard text.count <= 90 else { return nil }
        let day = "(?:(?:on |this |am )?(?:" + weekday + ")|today|tonight|tomorrow|heute|heute abend|morgen)"
        let training = "(?:workout|training|plan|schedule|session|practice|lift|trainingsplan|einheit)"
        let game = "(?:game|match|race|meet|tournament|competition|event|fight|bout|round|regatta|show|contest|spiel|match|rennen|turnier|wettkampf|wettkampf|kampf|runde)"
        func asks(_ patterns: [String]) -> Bool { patterns.contains { matches(text, "^(?:hey |hi |ok |okay |so |and |und |also )?(?:" + $0 + ")$") } }

        if asks(["(?:when(?:'s| is|s)?|what day is|who(?:'s| is)) (?:my |our |the )?next " + game,
                 "how (?:long|many days)(?: is it| are there| left)?(?: until| till| to) (?:my |our |the )?(?:next )?" + game,
                 "(?:when|who) do (?:i|we) (?:play|race|compete|fight)(?: next| again)?", "when do (?:i|we) have (?:a |our |my )?(?:next )?" + game,
                 "wann ist (?:mein |unser |das )?(?:nächste[rs]? )?" + game, "wann (?:spiele|spielen|habe|haben) (?:ich|wir)(?: das nächste| unser nächstes| mein nächstes| wieder| das nächste mal)*(?: ein)?(?: " + game + ")?",
                 "wie (?:lange|viele tage)(?: ist es| sind es)?(?: noch)? bis zu[mr] (?:nächsten )?" + game]) { return .next(.game) }
        if asks(["when(?:'s| is|s)? (?:my |our |the )?(?:next )?(?:team )?practice", "when do (?:i|we) (?:have )?practice(?: next| again)?",
                 "wann ist (?:mein |unser |das )?(?:nächste[s]? )?(?:mannschafts)?training", "wann (?:habe ich|haben wir)(?: wieder| das nächste mal)? training"]) { return .next(.practice) }
        if asks(["when(?:'s| is|s)? my next (?:workout|gym day|lift|gym session)", "when do i (?:go to the gym|work out|lift)(?: next| again)", "wann ist mein nächstes workout", "wann ist mein nächster gym-?tag"]) { return .next(.workout) }
        if asks(["what(?:'s| is|s| does) (?:my |our |the )?(?:week|plan for the week|" + training + "(?: for)? this week|week's plan)(?: look like)?", "what(?:'s| is|s) (?:on |planned )?this week", "how does my week look",
                 "what (?:do|should) i (?:do|have|train) this week", "was steht diese woche(?: noch)? an", "wie (?:sieht|schaut) (?:mein|meine|die|diese) woche aus", "was (?:ist|habe ich) diese woche(?: geplant)?"]) { return .week }
        let muscle = "(?:legs|upper body|core|arms|gym|workout|training|running|jumping|lifting|beine|oberkörper|arme)"
        if asks(["why (?:is|was) (?:my |the |this |today's )?(?:workout|training|session|plan)(?: today)?(?: so| only| this| that| just)* (?:short|easy|light|long|hard|small|\\d+ min(?:ute)?s?)(?: today)?", "why (?:this|these) (?:workout|exercises)(?: today)?",
                 "why (?:no|only|just|so little) (?:" + muscle + "|\\d+ min(?:ute)?s?)(?: today)?", "why (?:do|did|don't|dont|am|can't|cant) i (?:not )?(?:have |get |train |do )?(?:no |a |only |just )?(?:rest(?:ing)?(?: day)?|" + muscle + "|train|work out|lift|\\d+ min(?:ute)?s?) today",
                 "why is (?:it |today )(?:a )?(?:rest day|day off)(?: today)?", "warum (?:ist )?(?:heute )?(?:mein |das |dieses )?(?:workout|training)(?: heute)?(?: nur| so)*(?: kurz| leicht| lang| schwer| \\d+ min(?:uten)?)?",
                 "warum (?:heute )?(?:keine?|nur) " + muscle + "(?: heute)?", "warum (?:habe ich heute|ist heute) (?:frei|ruhetag|ein ruhetag|kein " + muscle + ")"]) { return .why }

        let gym = "(?:gym|weight room|weightroom|fitnessstudio|studio|kraftraum)"
        if asks(["(?:i'm|im|i am|we're|just got|i just got)(?: now| already| finally| here)? (?:at|in|to) the " + gym + "(?: now| right now| already)?(?: (?:and |so )?(?:what (?:should|do|can) i (?:do|train|start with)(?: now| today| first)?|what now|now what))?",
                 "(?:start|open|show(?: me)?) (?:my |the |today's |my today's )?(?:workout|training)(?: for today| today| now)?", "(?:let's|lets) (?:work ?out|lift|train)", "(?:ready to|let's|lets|i'm ready to|im ready to|i am ready to|i want to) (?:train|work ?out|lift|start)(?: now| right now)",
                 "ich bin (?:jetzt |gerade |schon )?(?:im|beim|in der) " + gym + "(?: jetzt)?(?: (?:und )?was (?:soll|mache|trainiere|kann) ich(?: jetzt| heute)?(?: machen| trainieren)?)?",
                 "(?:starte|öffne|zeig(?: mir)?) (?:mein |das )?(?:heutiges )?(?:workout|training)(?: von heute| heute)?", "what(?:'s| is|s) (?:my |the )?(?:plan|workout)", "was ist mein (?:workout|plan)"]) { return .day(calendar.startOfDay(for: now)) }

        guard asks(["what(?:'s| is|s| does) (?:my |our |the )?" + training + "(?: look like)?(?: for| on)? " + day, "what(?:'s| is|s) (?:on |planned |on for |planned for |the plan for )" + day, "what(?:'s| is|s) " + day + "'s " + training,
                    "what (?:do|should|will|am) (?:i|we) (?:do|doing|train|training|have|work out|lift|doing for (?:my )?(?:workout|training))(?: at the gym| in the gym| for (?:my )?(?:workout|training))? " + day,
                    "what (?:workout|training|exercises) (?:do|should) i (?:do|have)(?: " + day + ")", "what should my workout be " + day,
                    "(?:do|will|should) (?:i|we) (?:have (?:a |any )?(?:workout|training|practice|gym|" + game + "|rest day)|train|work ?out|lift|go to the gym|practice) " + day,
                    "is (?:there |it )?(?:a )?(?:practice|training|workout|gym|" + game + "|rest day|leg day)(?: on)? " + day, "is " + day + " (?:a )?(?:rest day|gym day|leg day|practice|game ?day)", "(?:when|what time) (?:is|do we have) (?:my |our |the )?(?:practice|training|" + game + ") " + day,
                    "was (?:steht|ist|liegt) " + day + "(?: an| geplant)?", "was (?:trainiere|mache|muss|soll|sollte|habe) ich " + day + "(?: machen| trainieren| tun| im gym)*", "was ist " + day + " (?:mein |das )?" + training, "was ist (?:mein |das )?" + training + " (?:für )?" + day,
                    "wie sieht (?:mein |der )?(?:tag|plan|training) " + day + " aus", "(?:habe|hab) ich " + day + " (?:frei|training|gym|ruhetag|ein (?:workout|" + game + "))", "(?:haben wir|ist) " + day + " (?:training|ein " + game + "|" + game + "|ruhetag)", "(?:soll|sollte) ich " + day + " trainieren",
                    "wann (?:ist|haben wir) " + day + " (?:das )?(?:training|" + game + ")"]) else { return nil }
        let today = calendar.startOfDay(for: now)
        if matches(text, #"\b(tomorrow|morgen)\b"#) { return calendar.date(byAdding: .day, value: 1, to: today).map { .day($0) } }
        let names = [["sunday", "sonntag"], ["monday", "montag"], ["tuesday", "dienstag"], ["wednesday", "mittwoch"], ["thursday", "donnerstag"], ["friday", "freitag"], ["saturday", "samstag", "sonnabend"]]
        guard let weekday = names.firstIndex(where: { $0.contains { text.contains($0) } }) else { return .day(today) }
        // The coming one; today's own name means today.
        let away = (weekday + 1 - calendar.component(.weekday, from: now) + 7) % 7
        return calendar.date(byAdding: .day, value: away, to: today).map { .day($0) }
    }

    /// "Hard practice tomorrow", "practice will be light today", "we have a scrimmage on Thursday": how hard a practice will be.
    /// The same words as in a calendar title (`ScheduleClassifier.practiceCharacter`). Only when nothing else is said; "was" is a report.
    static func practiceAhead(_ sentence: String) -> Bool? {
        let text = sentence.trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
        let day = "(?:(?:on |this |am |diesen )?(?:" + weekday + ")|today|tomorrow|tonight|heute|morgen|übermorgen)"
        let very = #"(?:(?:really|very|super|pretty|quite|kind of|extra|a bit|just|only|sehr|richtig|ziemlich|eher|ganz|nur) )*"#
        let hard = "(?:hard|tough|brutal|intense|heavy|conditioning|fitness|hartes|hart|intensives|intensiv|anstrengendes|anstrengend)"
        let light = "(?:light|lighter|easy|easier|recovery|relaxed|low-key|low key|chill|lockeres|locker|leichtes|leicht)"
        let lead = "^(?:so |and |but |" + day + ",? )*(?:(?:my |our |the )?coach (?:says|said) )?(?:(?:we have|we've got|we got|i have|i've got|there's|there is|there will be|it's|it is|it will be|it'll be|is|wir haben|haben wir|ich habe|habe ich|es gibt|gibt es|ist|wird) )?(?:" + day + " )?(?:(?:just|only|nur) )?(?:a |an |our |the |my |ein |eine |unser )?"
        let practice = "(?:team |mannschafts|team-)?(?:practice|training)"
        for (words, answer) in [(hard, true), (light, false)] {
            if matches(text, lead + very + words + " " + practice + "(?: " + day + ")?$")
                || matches(text, "^(?:" + day + ",? )?(?:(?:my |our |the )?coach (?:says|said) )?(?:our |the |my |das |unser |mein )?(?:" + day + "'s )?" + practice + "(?: " + day + ")? (?:is going to be|is gonna be|is supposed to be|should be|will be|is|'s|wird|ist|soll) (?:" + day + " )?" + very + words + "(?: " + day + ")?(?: werden| sein)?$") { return answer }
        }
        if matches(text, lead + very + "(?:intrasquad |team )?(?:scrimmage|two-a-days|two a days|(?:two|2) (?:practices|trainings)|fitness test|beep test|trainingsspiel|leistungstest)(?: in practice| at practice)?(?: " + day + ")?$") { return true }
        if matches(text, lead + very + "(?:team )?(?:walkthrough|walk-through|walk through|shootaround|abschlusstraining)(?: practice)?(?: " + day + ")?$") { return false }
        return nil
    }

    /// "No, 40 minutes", "actually practice is on": this one counts, not the one before.
    static func isCorrection(_ sentence: String) -> Bool {
        sentence.range(of: #"^(but )?(no|nope|sorry|wait|actually|oh|correction|i mean|i meant|make (that|it)|or rather|rather|nein|doch|quatsch|halt|ich meine|ich meinte|eher|besser gesagt)\b"#, options: .regularExpression) != nil
            || sentence.range(of: #"\b(i actually|after all|ich (habe|hab) doch|doch noch)\b"#, options: .regularExpression) != nil
    }

    /// "15 min", "half an hour today", "no, 40 minutes": a length and nothing else. Only the length and its day come back.
    static func bareDuration(_ sentence: String, corrects: Bool) -> String? {
        let text = sentence.trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
        let lead = corrects ? #"(?:but |no|nope|sorry|wait|actually|oh|i mean|i meant|make (?:that|it)|or rather|rather|nein|doch|quatsch|ich meine|ich meinte|eher|[, ])*"# : #"(?:instead |dafür |stattdessen )?"#
        let day = #"(?:today|tomorrow|tonight|(?:on )?(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)|heute|morgen|übermorgen|(?:am )?(?:montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag))"#
        let shape = "^" + lead + "((?:" + day + #",? )?(?:about |around |maybe |like |etwa |ungefähr )?(?:\d{1,3} ?(?:minutes|minute|mins|min|minuten|hours|hour|h|stunden|stunde)|half an hour|half hour|an hour|one hour|an hour and a half|(?:eine )?halbe stunde|eine stunde|eineinhalb stunden"#
            + #"|(?:\d|an|one|eine) ?(?:hours?|h|stunden?) ?(?:and |und )?\d{1,2} ?(?:minutes|mins|min|minuten))"#
            + #"(?: of (?:gym|training|lifting)| for (?:gym|training|lifting))?"#
            + (sentence.range(of: #"^(instead|dafür|stattdessen) |\binstead$"#, options: .regularExpression) != nil ? "(?: gym| krafttraining| lifting)?(?: instead)?" : "") + #"(?: (?:every ?day|each day|a day|per day|jeden tag|pro tag|am tag))?(?: (?:today|tomorrow|now|this week|this weekend|next week|heute|morgen|jetzt|diese woche|nächste woche|(?:until|till|bis) [\p{L}]+))?)$"#
        guard let regex = try? NSRegularExpression(pattern: shape), let hit = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let found = Range(hit.range(at: 1), in: text) else { return nil }
        return String(text[found])
    }

    /// "An hour and 15 minutes", "1h 10min": both parts together.
    static func hoursAndMinutes(_ sentence: String) -> Int? {
        let shape = #"\b(\d|an|one|eine|1) ?(?:hours?|hrs?|h|stunden?),? ?(?:and |und )?(\d{1,2}) ?(?:minutes|minute|mins|min|minuten)\b"#
        guard let regex = try? NSRegularExpression(pattern: shape), let hit = regex.firstMatch(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)),
              let hours = Range(hit.range(at: 1), in: sentence), let minutes = Range(hit.range(at: 2), in: sentence).flatMap({ Int(sentence[$0]) }),
              minutes < 60 else { return nil }
        return (Int(sentence[hours]) ?? 1) * 60 + minutes
    }

    /// "Cancelled in 30 minutes", "20 min early", "off for 2 hours": the length says when or by how much, not how much time there is.
    static func lengthSaysWhen(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(in|by|after|for|before|nach|für|um|vor) (about |around |etwa )?(\d|half|an?\b|eine|the next|den nächsten)|\b(early|earlier|late|later|sooner|ago|shorter|longer|früher|später|kürzer|länger)\b"#,
                       options: .regularExpression) != nil
    }

    /// "30 minutes until practice": time of the athlete's own, although practice is named.
    static func isUntilPractice(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(until|till|before|bis zum|vor dem) (team )?(practice|training)\b"#, options: .regularExpression) != nil
    }

    /// "I can lift for an hour", "kann 30 Minuten trainieren", "can't do gym": what is possible, not what was done.
    static func saysWhatIsPossible(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(can|can't|cant|cannot|kann)( \w+){0,3} (lift|train|do|go|work ?out|get|use|make|trainieren|machen|gehen)\b"#, options: .regularExpression) != nil
    }

    /// "I can do 30 minutes before school", "can lift for an hour", "less time today, like 20 min": a limit without "only" or "have".
    static func saysTimeLimit(_ sentence: String) -> Bool {
        sentence.range(of: #"\bcan (only |still |just )?(do|train|lift|work ?out|squeeze in|fit in|manage|spend)\b|\bkann (nur |heute |morgen |noch )*(\d|eine|ne|halbe)|\b(less|not much|weniger|wenig) (time|zeit)\b"#,
                       options: .regularExpression) != nil
    }

    /// "Less time today", "make it shorter", "bin knapp dran": there is a limit, but how much isn't said.
    static func wantsShorter(_ sentence: String) -> Bool {
        // "Running late": less time, how much isn't said. "Late for practice" is about practice, not the workout.
        matches(sentence, #"^(sorry |hey |ugh |so )*(i'm |i am |we're |ich bin |bin )?(running |already )?(really |so |very |super |a bit |a little |bit |heute |etwas |zu |viel zu )*(late|spät dran|zu spät)( today| again| heute| for (the |my )?(gym|workout))?$|\bshort on time\b"#)
            // The day got shorter: practice ran over, or somewhere until a time today.
            || matches(sentence, #"\b(practice|training) (just )?(ran|went|is running|runs|hat) (really |way |so |a bit |a little )*(long|late|over|länger gedauert|überzogen)( today| tonight| heute)?$|\b(training|practice) hat (heute )?(länger gedauert|überzogen)( heute)?$"#)
            || matches(sentence, #"^(i'm |i am |ich )?(still )?(stuck|sitze|hänge|stecke)\b[^,;]*\b(until|till|til|bis)( about| around| ca| etwa)? \d{1,2}([:.]\d{2})?( ?(am|pm|uhr|o'clock))?( (in|auf|bei) (der|dem|den) \w+| (im|beim) \w+)?( today| tonight| fest| heute)*$"#)
            || sentence.range(of: #"\b(less|not much|not a lot of|weniger|wenig|kaum|nicht viel|nicht so viel) (time|zeit)\b|\b(don't|dont|do not) have (much|a lot of|lots of) time\b|\b(make|keep|do) (it|this|today|today's workout|the workout) (a bit |a little |much )?short(er)?\b|\b(short|low|tight) on time\b|\b(something|etwas|bitte|mach es|machs) (kürzer|kürzeres|shorter|short|quick)\b"#,
                       options: .regularExpression) != nil
    }

    /// "I just want to chill today", "can I take a break", "ich will heute nur chillen": a day to do nothing. The whole sentence, so
    /// "I want to rest between sets" and "rest my knee" stay out.
    static func wantsToRest(_ sentence: String) -> Bool {
        matches(sentence, #"^(today |tonight |honestly |so )*(i |i'd )(really |just |honestly |would |kinda )*(want|wanna|need|like|rather|prefer)( to)?( just)? (chill|rest|relax|do nothing|stay home|stay in bed|take it easy|lie down)( today| tonight| tomorrow| for today| instead)*$|^(can|could|may) i (please |just )*((skip|take|have|get) (today|tonight|tomorrow|(a|the) (break|day off|rest day))( off)?|skip (the |my |today's )?(gym|workout|training|session|lift))( today| tonight| tomorrow| please)*$"#)
            || matches(sentence, #"^(heute |morgen )?(ich )?(will|möchte|würde) (ich )?(mich |heute |morgen |gern |gerne |lieber |einfach |nur )*(chillen|ausruhen|entspannen|nichts machen|nichts tun)( heute)*$|^(kann|darf) ich (heute |morgen |bitte |mal )*(pausieren|aussetzen|(eine )?pause machen|(einen tag )?frei (machen|haben|nehmen))( heute| bitte)*$"#)
    }

    /// "I need a week off", "taking two days off", "can I take a break this week", "ich brauche eine Woche Pause": several days to
    /// rest. The whole sentence; how many days is read like any other span and seen before it is saved.
    static func wantsDaysOff(_ sentence: String) -> Bool {
        let start = "^(sorry |hey |so |and |but |honestly |please )*"
        // "I have this week off" may be school: only asked for or taken.
        let want = "((i |i'm |i am |im |i'll |i'd |can i |could i |may i )(just |really |think i |please |probably )*(need|want|wanna|would like|like|(?<=can i |could i |may i )have|take|taking|am taking|gonna take|going to take|will take|get|be taking)( to)?( take| have| get)? )"
        let end = "( (from|off|of) (training|working out|lifting|the gym|everything|sports?))?( please| now| to rest| to recover)*$"
        return matches(sentence, start + want + "((this|next|the|a) (whole |full )?(week|weekend)|(the next )?[2-9] days)( off| of rest)" + end)
            || matches(sentence, start + want + "a (short |little )?break( from (training|working out|lifting|the gym|everything|sports?))? (this|next) (week|weekend)" + end)
            || matches(sentence, "^(ich )?(brauche|mache|will|möchte|nehme|nehm|brauch|mach|kann ich|darf ich) (ich )?(mir )?(bitte |mal |jetzt )*(diese woche|nächste woche|eine (ganze )?woche|[2-9] tage)( lang)? (eine )?(pause|frei|ruhe|trainingspause)( machen| haben| nehmen)?( vom (training|gym))?$")
    }

    /// "I want to rest between sets", "rest my knee": not a day off.
    static func restsSomethingElse(_ sentence: String) -> Bool { matches(sentence, #"\bwant to rest (between|my|the|it)\b"#) }

    /// "I don't feel like training", "no motivation today", "do I have to train?", "something easy today": less is wanted, how much isn't
    /// said. Team practice isn't ATHLE's to shorten, so a sentence about it stays out.
    static func wantsLess(_ sentence: String) -> Bool {
        if wantsToRest(sentence) { return true }
        guard !matches(sentence, #"\b(practice|game|match|race|meet|spiel|rennen|wettkampf|eat|eating|food|essen|live|alive|exist|(it|that|es|das) (was|were|war)|did|had|hatte|school|schule|anything|living|nothing|nichts|life|leben|he|she|brother|sister|friends?|teammates?|coach|bruder|schwester|freund(in)?|trainer)\b"#) else { return false }
        let own = "(training|train|work ?out|working out|a workout|the gym|gym|lift|lifting|exercising|exercise|it|moving|doing (it|much|a lot))"
        let end = "( today| tonight| tomorrow| at all| right now| anymore| this morning| this evening)*$"
        let soft = "(really |just |honestly |kinda |so |totally |at all )*"
        // "Not feeling it today", but not "not feeling it in my chest", which is about an exercise.
        return matches(sentence, "\\b(not|ain't) " + soft + "feeling it" + end)
            || matches(sentence, #"\b(nicht|null) in (der )?stimmung\b|\bfühl('s|e? es) (heute |gerade |einfach |grad )*nicht( heute)?$"#)
            || matches(sentence, "\\b(don't|dont|do not|not) " + soft + "(feel|feeling) (like |up (to|for) )(going to |doing |hitting )?(the |a |my )?" + own + end)
            || matches(sentence, "\\b(don't|dont|do not) " + soft + "want to (go to |do )?(the |a |my )?" + own + end)
            || matches(sentence, "\\btoo (stressed|nervous|sad|upset|angry|overwhelmed|gestresst) (to|for) (go to |do |hit )?(the |a |my )?" + own + end)
            || matches(sentence, #"\b(no|zero|not much|lost my|lack of|not) (motivation|motivated|energy to train)\b|\bnot in the mood\b|\b(can't|cant|cannot) be (bothered|arsed)\b|\b(so|too|really|feeling|feel|just|am|i'm) lazy\b"#)
            || matches(sentence, #"\bdo i (really )?(have|need) to (train|work ?out|go to the gym|lift)\b|\b(can|could) i (please )?(do|train) (less|a bit less|a little less)\b|\bsomething (easy|easier|light|lighter)( today| tonight| tomorrow| please| instead| for today)*$|^((something|an|a|just|only|maybe|please) )*(easy|easier|light|lighter) (day|one|workout|session)( today| please| tomorrow)*$"#)
            || matches(sentence, #"\b(can|could|may) (i|we) (please )?(go|train|do it|take it|make it|make today|keep it) (a bit |a little |much )?(light|lighter|easy|easier|slower)( today| tonight| tomorrow| please)*$|\b(want|need|like|prefer) (an?|something) (bit |little )?(easy|easier|light|lighter|chill) (day|one|workout|session)( today| tonight| tomorrow| please)*$|^(please )?(make|keep|take) (it|this|today|(today's|the|my) workout) (a bit |a little |really |nice and )?(easy|easier|light|lighter|chill)( today| tonight| tomorrow| please)*$"#)
            || matches(sentence, #"\bkann ich (heute |bitte |morgen )*(etwas |was |ein bisschen |bisschen )*(leichter?|lockerer?|weniger) (trainieren|machen)\b|^(heute |bitte |morgen )*(lieber|nur) (was |etwas )?(locker|leicht|ruhig)( heute| bitte)*$"#)
            // The joy is gone: the same calm question, never a pep talk.
            || matches(sentence, #"\b(don't|dont|do not|no longer) (really |even |just )*(enjoy|like|love) (training|working out|lifting|the gym|it) (anymore|any more|at all)\b|\b(i'm|i am|im|feel|feeling) (so |just |totally |really |completely |kinda )*(burned|burnt) out( today| right now)*$|\bbin (so |total |völlig |echt |einfach )*ausgebrannt\b|\b(training|gym|krafttraining) macht (mir )?(gerade |einfach |echt |heute )*keinen spaß\b"#)
            || matches(sentence, #"\b(kein|null|keinen) bock\b|\b(keine|null|wenig) (lust|motivation)\b|\b(unmotiviert|bin (so |zu |total |heute )*faul)\b|\bmuss ich (heute |morgen |wirklich )*(trainieren|ins gym|zum training)\b|\b(was|etwas) (leichtes|leichteres|lockeres|einfaches)\b"#)
    }

    /// "I don't feel like going to practice", "do I have to go to practice today": a wish, not news about practice. Only when the
    /// sentence says nothing else: "…because my knee hurts" and "I'm not going to practice" are read for what they say.
    static func wantsNoPractice(_ sentence: String) -> Bool {
        let start = "^(sorry |hey |ugh |but |so |and |honestly |today |tonight |tomorrow )*"
        let soft = "(really |just |honestly |kinda |so |totally |at all )*"
        let practice = "(the |my |our |a )?(team |soccer |football |basketball |volleyball |swim |track )?practice( practice)?( today| tonight| tomorrow| at all| right now| anymore| this morning| this afternoon| this evening)*$"
        // "Practice or the gym", in either order: both are meant, and the calm question covers the day.
        let sentence = sentence.replacingOccurrences(of: #"\bpractice (or|and|nor) (going )?(to )?(the |my |a )?(gym|workout|training|lifting|weights)\b|\b(gym|training|lifting|weights) (or|and|nor) (going )?(to )?(the |my )?practice\b"#,
                                                     with: "practice", options: .regularExpression)
        return matches(sentence, start + "(i |i'm |im |i am )?" + soft + "(don't|dont|do not|not) " + soft + "(feel|feeling) (like |up (to|for) )(going to |doing |having )?" + practice)
            || matches(sentence, start + "(i )?" + soft + "(don't|dont|do not) " + soft + "want (to (go to |do |have ))?" + practice)
            || matches(sentence, start + "(i have |i've got |i got )?(no|zero|not much) (motivation|energy) (for|to go to) " + practice)
            || matches(sentence, start + "(i'm |im |i am )?" + soft + "(not motivated for|not in the mood for|dreading) " + practice)
            || matches(sentence, start + "do i (really )?(have|need) to (go to |do |be at )" + practice)
    }

    /// "Do I have to train today?": with or without its question mark a wish for less, not a question about training.
    static func asksForLess(_ sentence: String) -> Bool {
        matches(sentence, #"^do i (really )?(have|need) to (train|work ?out|go to the gym|lift)( today| tonight| tomorrow| now| this evening)*$|^muss ich (heute |morgen |wirklich )*(trainieren|ins gym|zum training)( heute| morgen)*$"#)
            || matches(sentence, #"^(can i|could i|may i|kann ich) "#) && wantsLess(sentence) || wantsNoPractice(sentence)
    }

    /// "I have to study tonight", "I work until 8 today", "ich muss heute lernen": the day is full, and what that means for the
    /// workout is theirs to say. Gets the same one-tap question, never a changed plan. Needs a day, so "I have homework" alone stays talk.
    static func dayIsFull(_ sentence: String) -> Bool {
        let filler = "(really |so |very |just |still |also |lots of |a lot of |a ton of |tons of |so much |too much |much |some |a |an |my |the )*"
        let day = "( (until|till|til) \\d{1,2}([:.]\\d{2})?( ?(am|pm))?| late| all (day|evening|night)| at \\w+| after (school|practice))*( (today|tonight|tomorrow|this (afternoon|evening)))( (until|till|til) \\d{1,2}([:.]\\d{2})?( ?(am|pm))?| late| after (school|practice))*$"
        let start = "^(sorry |hey |ugh |but |so |and |today |tonight |tomorrow )*"
        return matches(sentence, start + "(i |we |i've |ive )" + filler + "(have|got|have got|need|gotta|must)( to)? " + filler
                       + "(do )?" + filler + "(homework|schoolwork|study|studying|work|shift|babysit|babysitting|dentist appointment|orthodontist appointment|help (at home|my (mom|dad|mum|parents)))( for \\w+| for my \\w+)?" + day)
            || matches(sentence, start + "i (work|get home|get back|am at school|am at work|am at my job)" + day) && matches(sentence, #"\b(until|till|til|late|all|at (school|work|my job))\b"#)
            || matches(sentence, start + "(school|class|work) (runs|goes|is running|is going) (late|long|until \\d{1,2})( today| tonight| tomorrow)$")
            || matches(sentence, #"^(sorry |aber |und )*(heute |morgen )?(ich )?(muss|habe|hab) (ich )?(heute |morgen |heute abend )?((noch|so|sehr|viel|viele|lange|abend|bis \d{1,2}( uhr)?|für \w+|für die \w+) )*(lernen|arbeiten|babysitten|hausaufgaben( machen)?|schicht|einen zahnarzttermin|zahnarzt)( heute| morgen| heute abend)?$"#) && matches(sentence, #"\b(heute|morgen)\b"#)
            || matches(sentence, #"^(heute |morgen )?(ich )?(bin|komme) (ich )?(heute |morgen )?((noch|erst|sehr|so|lange|abend|bis \d{1,2}( uhr)?) )*(in der schule|auf der arbeit|arbeiten|spät nach hause|spät heim|später nach hause|später heim)$"#) && matches(sentence, #"\b(heute|morgen)\b"#)
                && matches(sentence, #"\b(lange|bis|spät|später)\b"#)
    }

    /// What was named to be left out: "no legs", "without squats", "skipped leg day", "keine Kniebeugen".
    private static let leftOut = #"\b(no|not|without|skip|skipped|skipping|hate|kein|keine|keinen|ohne)( any| more| another| a| the| my| doing| to do| mehr)* \w+(-\w+)?( (day|body|press|work|curls|raises|squats|ups|downs))?( (or|oder|and|und) \w+( (day|body))?)?"#

    /// The sentence without what wasn't trained: "I did legs, no upper body" trained legs.
    static func withoutLeftOut(_ sentence: String) -> String {
        sentence.replacingOccurrences(of: leftOut, with: " ", options: .regularExpression)
    }

    /// "Please no leg day", "skip leg day": a workout they don't want, never one they did.
    static func refusesWorkout(_ sentence: String) -> Bool {
        matches(sentence, #"\b(no|not|skip|skipped|skipping|hate|kein|keinen)( \w+)? (leg|legs|upper|push|pull|arm|back|chest|core) (day|workout)\b|\b(no|kein) (workout|lifting|krafttraining)\b"#)
            && !matches(withoutLeftOut(sentence), #"\b(did|ran|rode|swam|biked|cycled|rowed|went|gelaufen|gefahren|geschwommen|trained|hit|lifted|finished|trainiert|gemacht)\b"#)
    }

    /// What the workout should train instead: "no legs today" and "can I do upper body" both mean upper body. Only a wish for
    /// what comes, never a report, and only parts a gym workout can be picked by. "No squats" is one exercise, so it isn't read.
    /// Each part between commas on its own ("no legs please, only 30 minutes"); two different wishes are not guessed between.
    static func focusWanted(_ sentence: String) -> GymFocus? {
        let parts = sentence.replacingOccurrences(of: #"\b(and|so|(?<!anything )(?<!everything )but|und|also|aber)\b"#, with: ",", options: .regularExpression).split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let wishes = Set(parts.compactMap(focusWish))
        // "No legs and arms", "no legs, no chest": more than one part, so nothing is picked for them.
        let more = parts.contains {
            focusWish($0) == nil && matches($0, #"^(no |not |keine?n? )?(the |my )?(legs?|arms?|chest|back|shoulders|push|pull|core|abs|upper body|lower body|beine|arme|brust|rücken|schultern|bauch|oberkörper)( today| please| heute)*$"#)
        }
        return wishes.count == 1 && !more ? wishes.first : nil
    }

    /// "My legs are dead, can I do upper body?": said as a question, meant as a wish for today.
    static func asksForFocus(_ sentence: String) -> Bool {
        matches(sentence, #"^(.*, ?(so |also |dann )?)?(can i|can we|could i|could we|kann ich|könnte ich) "#) && focusWanted(sentence) != nil
    }

    private static func focusWish(_ sentence: String) -> GymFocus? {
        guard !matches(sentence, #"\b(did|done|was|were|had|trained|finished|yesterday|practice|game|match|race|coach|gestern|war|hatte|gemacht|trainiert|spiel|rennen|every|always|never|immer|nie|jeden|week|weeks|woche)\b"#) else { return nil }
        let legs = "(legs?|leg day|leg workout|leg training|lower body|beine|beintag|beintraining|unterkörper)"
        let upper = "(upper body|upper body day|oberkörper|oberkörpertraining)"
        let start = #"^(.*\b(and|but|so|then|und|aber|dann|also) |)(please |bitte |maybe |just |vielleicht |einfach )*"#
        let end = "( day| workout)?( on| am| next)?( " + weekday + "| tomorrow| morgen| today| tonight| please| this time| for today| for once| heute| bitte| mal| diesmal)*$"
        let day = "(heute |bitte |diesmal |mal )*"
        func leavesOut(_ part: String) -> Bool {
            matches(sentence, start + "(today |heute |(on |am )?" + weekday + " |tomorrow |morgen |bitte |can we |can i |could i |could we |i want to |i'd like to |i'll |let's |lass |lieber )*(no|not|skip|without|kein|keine|ohne)( more| the)? " + part + end)
                || matches(sentence, "\\b(don't|dont|do not|can't|cant|cannot|rather not|won't) (really |feel like |want to |want |wanna |like to )*(do |doing |train |training |hit |hitting )?(the )?" + part + end)
                || matches(sentence, "\\b(anything|everything|all) (but|except) " + part + end)
                || matches(sentence, "\\b(will|möchte|mag|kann) (ich )?" + day + "(keine?|nicht) " + part + "( machen| trainieren)?" + end)
                || matches(sentence, "\\b(alles )?(außer|bloß keine|kein bock auf|keine lust auf|null bock auf) " + part + "( machen| trainieren)?" + end)
        }
        if leavesOut(legs) { return .upper }
        if leavesOut(upper) { return .lower }
        let wants = start + "(today |heute |(on |am )?" + weekday + " |tomorrow |morgen )?(can (i|we) (please |just )?(do|train|hit|work) |could (i|we) (do|train|hit) |(i'd|i would|i) (much |really |just )?(rather|prefer to|prefer|like to|want to|wanna|want)( just)? (do |train |hit |work )?|let's (do|train|hit) |make it |switch to |change (it|today) to |kann ich |lass uns |ich (will|möchte|würde|mache|trainiere) |lieber )" + day + "(lieber |gerne |gern )?(my |an? )?"
        let instead = "( day| workout)?( on| am| next)?( " + weekday + "| tomorrow| morgen)?" + #"( instead| today| tonight| please| for today| heute| bitte| stattdessen| lieber| machen| trainieren)*( (instead of|not|statt|anstatt|rather than) \w+( \w+)?)?( today| please| heute)*$"#
        let parts: [(GymFocus, String)] = [
            (.upper, "(upper body|upper|arms|arm|chest|back|shoulders|oberkörper|arme|brust|rücken|schultern)"),
            (.lower, legs), (.core, "(core|abs|bauch|rumpf)"), (.full, "(full body|whole body|ganzkörper|ganzkörpertraining)")
        ]
        // "Upper body today", "just legs today". "Legs today" alone may be what they did, so it isn't read.
        let bare = "( day| workout)?( today| tonight| please| heute| bitte)*$"
        let wished = matches(sentence, #"\b(today|tonight|please|heute|bitte)\b"#)
        let whole: [(GymFocus, String)] = [(.upper, "(upper body|oberkörper)"), parts[2], parts[3]]
        for (focus, part) in whole where wished && matches(sentence, "^(heute |bitte |please )*" + part + bare) { return focus }
        for (focus, part) in [whole[0], (.upper, "(arms|chest|arme|brust)"), parts[1], parts[2], parts[3]]
        where wished && matches(sentence, "^(heute |bitte |please )*(just|only|nur) " + part + bare) { return focus }
        for (focus, part) in parts where matches(sentence, wants + part + instead)
            || matches(sentence, #"^(maybe|vielleicht|rather|lieber) (just |only |nur |do |train )*"# + part + instead)
            || matches(sentence, start + part + "( day| workout)?( instead| statt| anstatt| stattdessen| lieber)( of)?( \\w+( body)?)?( today| please| heute| bitte)*$") { return focus }
        return nil
    }

    /// "Move today's workout to tomorrow", "I'll train tomorrow instead": the day it can't happen, in the athlete's words. The
    /// planner looks for the next free day itself, and the preview shows which one it is. nil: nothing like that was said.
    static func workoutLeaves(_ sentence: String) -> String? {
        let day = "(today|tomorrow|heute|morgen|" + weekday + ")"
        let own = "(workout|session|lift|lifting|gym|gym day|strength|krafttraining|gym workout|leg day)"
        guard !matches(sentence, #"\b(practice|game|match|race|meet|spiel|rennen|not|don't|never|nicht)\b|\binstead of\b|\bstatt\b"#) else { return nil }
        // "Move Friday's workout to Saturday": the first day named belongs to the workout, the one after "to" is where it goes.
        // "My lift moved up to 100 kg" and "I pushed my workout hard" go nowhere: a day or "later" has to be said, or "postpone".
        let whither = "\\b(to|until|till|auf)\\b( the| den)?( next| nächsten?)? (" + day + "|another day|some other day|the next day|next week|einen anderen tag|nächste woche)\\b"
        let moves = matches(sentence, "\\b(move|push|shift|switch|verschieb\\w*|moved|pushed|verschoben)\\b") && (matches(sentence, whither) || matches(sentence, "\\bmove (my |the |today's )*" + own + "($|,)"))
        let puts = matches(sentence, "\\b(postponed?|reschedule|verschieb\\w*|verschoben)\\b")
        if moves || puts, matches(sentence, "\\b" + own + "\\b") {
            guard let regex = pattern("\\b" + day + "('s)?\\b(?= " + own + "\\b)|\\b" + own + " (from |on |von |am )?" + day + "\\b(?= (to|until|auf)\\b)"),
                  let hit = regex.firstMatch(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)), let range = Range(hit.range, in: sentence) else { return "today" }
            return String(sentence[range])
        }
        let later = "\\b(train|work out|lift|do (it|this|the workout|my workout)|go to the gym|trainiere|trainieren)\\b[^,;]{0,14}\\b" + day + "( (morning|evening|night))? (instead|stattdessen)\\b"
        // "Train tonight instead" is still today.
        return matches(sentence, later) && !matches(sentence, "\\b(today|tonight|heute)\\b[^,;]{0,12}\\b(instead|stattdessen)\\b") ? "today" : nil
    }

    private static let lengthPattern = #"(?:only |just |about |nur |etwa |noch )*(?:\d{1,3} ?(?:minutes|minute|mins|min|minuten|hours|hour|h|stunden|stunde)\b|half an hour|an hour|(?:eine )?halbe stunde|eine stunde)"#

    /// "Practice is only 45 minutes today", "Training dauert nur 45 Minuten": how long practice is. The app doesn't plan with
    /// that, and it is never the athlete's own time, so the words are shown as not used.
    static func practiceLength(_ sentence: String, takesPlace: Bool) -> String? {
        guard !lengthSaysWhen(sentence), !isUntilPractice(sentence), !isCondition(sentence),
              takesPlace || sentence.range(of: #"\b(practice|dry ?land)( \w+){0,2}? (is|lasts|takes|goes|runs|will be|will only be|got cut|is cut)\b|\btraining( \w+)? (dauert|geht|lasts)\b"#,
                             options: .regularExpression) != nil,
              let found = sentence.range(of: lengthPattern, options: .regularExpression) else { return nil }
        return String(sentence[found])
    }

    /// "Practice is done": the time after it is the athlete's own.
    static func practiceIsOver(_ sentence: String) -> Bool {
        practiceEndedEarly(sentence) || sentence.range(of: #"\b(done|over|finished|vorbei|fertig|zu ende)\b"#, options: .regularExpression) != nil
    }

    /// "…, only 45 minutes": nothing but a length, so it belongs to what was named just before it.
    static func isOnlyALength(_ sentence: String) -> Bool {
        sentence.range(of: "^" + lengthPattern + "( long| lang)?( today| heute)?$", options: .regularExpression) != nil
    }

    /// "No gym tomorrow but I can run", "…, aber es gibt einen Pool": what the athlete can do instead.
    static func insteadPart(_ sentence: String) -> String? {
        guard let found = sentence.range(of: #"\b(but|aber)\s+(?=(i|we|ich|wir|there|es|da)\b)(?=.*\b(can|could|have|got|is|are|kann|könnte|habe|hab|haben|gibt|ist)\b)"#,
                                         options: .regularExpression) else { return nil }
        return String(sentence[found.upperBound...])
    }

    /// "No gym until then": until the day just named.
    static func isUntilThen(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(until|till|til|before) (then|that)\b|\bbis dahin\b"#, options: .regularExpression) != nil
    }

    /// "Gym's packed", "gym is open again", "Gym ist voll": how the gym is, not a workout done there.
    static func saysHowTheGymIs(_ sentence: String) -> Bool {
        sentence.range(of: #"\bgym('s| is| ist| war| was)? (\w+ ){0,2}(packed|full|busy|crowded|open|closed|shut|voll|überfüllt|offen|geschlossen|zu)\b"#, options: .regularExpression) != nil
            || matches(sentence, #"\b(gym|weight ?room|fitnessstudio|studio|kraftraum)( only)? (opens?|closes|closing|opening|is (opening|closing)|öffnet|schließt|macht)\b"#)
    }

    /// "The gym closes at 9", "Gym schließt um 20 Uhr": open until then, so the time that is left is what counts.
    static func gymClosesLater(_ sentence: String) -> Bool {
        let gym = #"\b(gym|weight ?room|fitnessstudio|studio|kraftraum)"#
        return matches(sentence, gym + #" (closes|is closing|schließt)\b[^,;]*\b(at|in|um|early|earlier|soon|früher|gleich|bald|\d{1,2})\b"#)
            || matches(sentence, gym + #" macht\b[^,;]*\b(um|in|früher|gleich|bald)\b[^,;]*\b(zu|dicht)$"#)
    }

    private static let away = #"(vacation|holidays?|trip|travell?ing|travels|break|urlaub|ferien|reise|klassenfahrt|ausflug)"#

    private static let schoolExams = #"(?:exams|finals|midterms|final exams|exam (?:week|weeks|period|season|phase)|finals week|prüfungen|prüfungs(?:woche|phase|zeit)|klausuren|klausur(?:en)?(?:woche|phase)|klassenarbeiten|abitur|abi)"#

    /// "Finals next week", "finals start Monday", "I have finals": school. "The finals are on Saturday", "we're in the finals": a game.
    static func saysSchoolFinals(_ sentence: String) -> Bool {
        guard matches(sentence, #"\bfinals\b"#),
              !matches(sentence, #"\b(the|our|in|to|for|state|city|county|national|regional|district|sectional|conference|league|cup|tournament|playoffs?|world|club|swim|track) finals\b|\b(game|match|meet|team|heats?|prelims?|race|swim|bracket|opponent|against|vs|coach)\b"#) else { return false }
        return matches(sentence, #"\bfinals (start|starts|begin|begins|are coming|coming up|next week|this week|all week|in (a|one|two|three|\d) weeks?)\b"#)
            || matches(sentence, #"\b(have|got|taking|my|with) (\w+ )?finals\b"#) && !matches(sentence, #"\b(today|tonight|tomorrow|this weekend|at \d)\b|\b"# + weekday + #"\b"#)
    }

    /// "I have finals on Friday", "a final tomorrow": school or sport, the words don't say. Anything that names the sport ("the
    /// finals", "swim finals", "we", an opponent) is a game.
    static func mayBeSchoolFinals(_ sentence: String) -> Bool {
        matches(sentence, #"(?:(?:^|\band )finals|\b(?:have|got|my|a) finals?)(?=$| (?:on|is|are|today|tomorrow|at|and|this|next|from|"# + weekday + #")\b)"#)
            && !matches(sentence, #"\b(we|us|our|team|play|playing|game|match|meet|heats?|prelims?|race|swim|bracket|opponent|against|vs|coach|cup|league|tournament|playoffs?|semis?|semifinals?|championships?|tonight|evening)\b"#)
    }

    /// "I have open gym tonight", "we have lifting with the team on Monday": still to come, so nobody can say yet what it trained.
    static func workoutIsToCome(_ sentence: String) -> Bool {
        matches(sentence, #"\b(i|we|i've|we've|there's|there is|have|got) (have |got |also |still )*(an? |our |my |the |some )?(\w+ )?(open gym|open mat|lift|lifting|weights|weight ?room|workout|gym|strength session|(leg|upper|lower|push|pull|arm|back|chest|core) day)\b"#)
            && matches(sentence, #"\b(tonight|later|today|this (afternoon|evening)|"# + weekday + #")\b"#)
            && !matches(sentence, #"\b(had|did|done|finished|already|just|earlier|last|was|were|went|hit|this morning|yesterday)\b|\bgot (a|my|an) [^,;]*\bin\b"#)
    }

    /// "Exams are over", "I'm done with finals", "Prüfungen sind geschafft": school is lighter from now on. Never "until exams are over".
    static func examsAreOver(_ sentence: String) -> Bool {
        guard !matches(sentence, #"\b(until|till|til|when|once|if|after|before|almost|nearly|soon|not|aren't|will|tomorrow|next|bis|wenn|sobald|nach|fast|bald|nicht|noch|morgen|nächste\w*|the finals)\b|\b"# + weekday + #"\b"#) else { return false }
        return matches(sentence, #"\b"# + schoolExams + #"('re| are| is| sind| ist)? ((now|finally|all|already|jetzt|schon|endlich|alle) )*(over|done|finished|behind (?:me|us)|vorbei|rum|geschafft|durch|hinter mir)\b"#)
            || matches(sentence, #"\b(done|finished|through|fertig|durch) (with |mit )?((all|my|the|our|meinen|den|allen) )*"# + schoolExams + #"\b"#)
            || matches(sentence, #"\b(no more|keine) "# + schoolExams + #"( mehr)?[.!]*$"#) && matches(sentence, #"\b(more|mehr)\b"#)
    }

    /// "No exams next week after all", "keine Klausuren diese Woche": that week is a usual one.
    static func noExamsThatWeek(_ sentence: String) -> Bool {
        matches(sentence, #"\b(no|not any|don't have( any)?|keine) (more )?"# + schoolExams + #"\b"#) && matches(sentence, #"\b(this|next) week\b|\b(diese|nächste) woche\b"#)
            // "No exams this week but next week": which week is free isn't clear enough to change one.
            && !matches(sentence, #"\b(but|only|until|till|aber|sondern|erst|nur|bis)\b"#)
    }

    /// "I'm back from vacation", "the trip is over", "bin wieder da": coming home, whenever that is.
    static func saysTheReturn(_ sentence: String) -> Bool {
        [#"\b(back|home|return|returning|returned) (home )?(again )?(from|after) ((the|my|our|a|being) )?(\w+ )?"# + away + #"\b"#,
         #"\b"# + away + #"('s| is| are| ist| sind)? ((now|finally|already|jetzt|schon|endlich|leider) )?(over|done|finished|vorbei|zu ende|rum)\b"#,
         #"\b(no longer|not|nicht mehr)( on| in| im| auf)? (vacation|holiday|away|travell?ing|urlaub|unterwegs|verreist)( anymore| any more)\b|\b(no longer|nicht mehr)( on| in| im)? (vacation|holiday|away|travell?ing|urlaub|unterwegs|verreist)\b"#,
         #"\b(zurück|wieder (da|zuhause|zu hause|daheim|hier)) (aus|von|vom)( dem| der| den| unserem| unserer| meinem| meiner)? "# + away + #"\b"#,
         #"\b(aus|von|vom)( dem| der| den| unserem| unserer| meinem| meiner)? "# + away + #" (zurück|wieder (da|zuhause|zu hause|daheim|hier))\b"#,
         #"^((i'm|i am|im|we're|we are|ich bin|bin|wir sind|sind) )?((finally|just|now|wieder|endlich|jetzt|got) )*(back home|home again|back in town|back|wieder da|da|zuhause|zu hause|daheim|zurück)( again| now| today| wieder| jetzt| heute)?[.!]*$"#,
        ].contains { matches(sentence, $0) } && !matches(sentence, #"^(da|back|zuhause|zu hause|daheim)$"#)
    }

    /// Already home: not "when I'm back", "I'll be back Sunday", "komme Sonntag zurück".
    static func isBackNow(_ sentence: String) -> Bool {
        saysTheReturn(sentence)
            && !matches(sentence, #"\b(when|once|if|until|till|before|after i|as soon as|will|i'll|we'll|won't|going|gonna|not back|be back|(come|coming|get|getting|fly|flying) back|tomorrow|soon|next|wenn|sobald|bis|bevor|werde|werden|komme|kommen|fliege|fliegen|morgen|bald|nächste\w*|noch)\b"#)
            && !matches(sentence, #"\b(on|am|this|diesen) "# + weekday + #"\b|^[^,;]*\bback "# + weekday + #"\b"#)
    }

    /// "I'm back from being sick", "back after the flu": well again, said as a return.
    static func isBackFromIllness(_ sentence: String) -> Bool {
        matches(sentence, #"\bback (from|after) ((being|a|the|my) )*((bad|nasty|little) )?(sick|ill|flu|cold|covid|stomach bug|sickness|illness)\b"#)
            && !matches(sentence, #"\b(will|i'll|when|once|if|until|before|hope|hopefully|soon|tomorrow|still|not|be back)\b"#)
    }

    /// "I'm back in the gym", "went back to training": a return, not a back workout.
    static func withoutComingBack(_ sentence: String) -> String {
        replacing(sentence, #"\b(i'm|i am|im|we're|we are|be|been|being|am|is|are|was|get|gets|getting|got|go|going|goes|went|come|coming|came|finally|glad|good|happy|great|straight|right) back (?=(in|at|to|on|into|from|home|after|with|for|again|here|now|today|lifting|training)\b)"#, with: "$1 ")
    }

    /// "We play Sunday", "wir spielen am Samstag": a game, without the word.
    static func saysWePlay(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(we play|we're playing|we are playing|wir spielen)( at home| away| again)?( stattdessen)?( on| am)? (tomorrow|monday|tuesday|wednesday|thursday|friday|saturday|sunday|morgen|übermorgen|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)\b"#,
                       options: .regularExpression) != nil
    }

    /// "Every day", "jeden Tag": without an end the next seven days are meant.
    static func isEveryDay(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(every ?day|each day|a day|per day|daily|jeden tag|pro tag|am tag|täglich)\b"#, options: .regularExpression) != nil
    }

    /// "I can train today after all", "ich kann heute doch trainieren": there is time, but how much isn't said.
    static func canTrain(_ sentence: String) -> Bool {
        sentence.range(of: #"\bi can (still |actually |also )?(train|work ?out)\b|\bich kann (?!.*\b(nicht|kein|keine)\b)(\w+ ){0,3}trainieren\b"#, options: .regularExpression) != nil
    }

    /// The sentence without the things the athlete says they don't have: "20 minutes and no machines" → "20 minutes and ".
    static func withoutMissingThings(_ sentence: String) -> String {
        let word = #"(?!(?:gym|practice|training|time|studio)\b)[\p{L}-]+"#
        let things = #"(?:dumbbells?|barbells?|weights?|plates|rack|bench|cables?|machines?|equipment|bands?|kettlebells?|box|pull-?ups? bar|med ball|hanteln?|kurzhanteln?|langhantel|hantelbank|bank|kabelzug|geräte|bänder|klimmzugstange|medizinball)"#
        let no = #"(?:no|without|without any|don't have (?:a|an|any|my|the)|dont have (?:a|an|any|my|the)|do not have (?:a|an|any|my|the)|kein|keine|keinen|ohne)"#
        let article = #"(?:(?:a|an|any|eine?|einen|keine?|keinen)\s+)?"#
        return sentence.replacingOccurrences(of: #"\b"# + no + #"\s+(?:"# + word + #"\s+)?"# + things + #"\b(?:(?:\s*,\s*"# + article + things
                                             + #"\b)*,?\s+(?:or|nor|oder)\s+"# + article + things + #"\b)*"#,
                                             with: " ", options: .regularExpression)
    }

    /// "Practice is on after all", "practice is back on", "is not cancelled": said about now.
    static func practiceIsOnNow(_ sentence: String) -> Bool {
        cancelIsDenied(sentence) || ["practice is on", "practice is happening", "training ist doch", "training findet"].contains(where: sentence.contains)
    }

    /// "If practice is cancelled …": not a fact.
    static func isCondition(_ sentence: String) -> Bool {
        sentence.range(of: #"^(and |but |und |aber )?(if|unless|in case|falls|wenn)\b"#, options: .regularExpression) != nil
    }

    /// "I already trained today": done, but not what. Never read as a workout with a made-up content.
    static func trainedAlready(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(already|bereits|schon) (trained|worked out|did (a|my) (workout|training|session)|went to the gym|trainiert)\b|\b(trained|worked out) already\b"#, options: .regularExpression) != nil
    }

    /// "Practice finished early", "Training war früher aus": there is time, but how much isn't said.
    static func practiceEndedEarly(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(practice|training)\b[^,;]{0,24}\b(finished|ended|over|done|stopped|war|ist|endete|cut|got cut|was cut)\b[^,;]{0,12}\b(early|earlier|sooner|short|früher|eher)\b"#, options: .regularExpression) != nil
            // "We stopped early", "wir haben früher aufgehört": only practice is something "we" stop.
            || sentence.range(of: #"\bwe (just )?(finished|stopped|ended|got out|got done|were done|got let out) (practice |training )?(early|earlier)\b|\bwir (haben|hatten|waren|sind) (heute )?(früher|eher) (aufgehört|schluss|fertig|raus)\b"#,
                              options: .regularExpression) != nil
    }

    /// "Maybe", "might", "could be cancelled", "off if it rains", "Tuesday or Wednesday": not a fact yet.
    static func isUnsure(_ words: [String], _ sentence: String) -> Bool {
        !Set(words).isDisjoint(with: ["maybe", "might", "benched", "either", "entweder", "perhaps", "possibly", "probably", "likely", "vielleicht", "eventuell", "wahrscheinlich",
                                      "womöglich", "könnte", "quizás", "quizá"])
            || matches(sentence, "\\b(" + weekday + "|today|tomorrow|heute|morgen) (or|oder)( on| am)? (" + weekday + "|tomorrow|today|morgen)\\b")
            || matches(sentence, maybeVerb) || matches(sentence, weatherClause) || matches(sentence, notKnowing)
    }

    /// "Could have been harder" looks back and "could be better" wishes: neither is a maybe about the day.
    private static let maybeVerb = #"\b(may|could)( still| also| even| well)? (be|get|have|not be|not have|not happen|not train|not lift|not work out)\b(?! (been|better|worse|harder|easier)\b)"#
    private static let weatherClause = #"\b(if|when|wenn|falls) (it|there's|es) (\w+ )?(rains?|raining|snows?|snowing|storms?|storming|lightning|thunder|regnet|schneit|gewittert|stürmt)\b( (today|tomorrow|tonight|heute|morgen)\b)?"#
    private static let notKnowing = #"\b(not sure|unsure|don't know|dont know|no idea|ich weiß nicht|weiß nicht|weiß noch nicht|keine ahnung|nicht sicher),? (if|whether|ob)\b|\b(hasn't|haven't|has not|have not) (told|said|decided|texted|heard|let)\b[^,;]{0,16}\b(if|whether)\b"#

    /// "Might not get to the gym": not a workout that was done, and not a day without a gym yet.
    static func mayMissTheGym(_ sentence: String) -> Bool {
        matches(sentence, #"\b(might|may|maybe|probably)\b[^,;]{0,12}\b(not|won't|can't)( be able to)? (get|make it|go|come) to (the |a )?gym\b"#)
    }

    /// "Maybe no gym tomorrow", "I might not be able to train on Friday", "only 20 minutes, maybe": the maybe is about the day
    /// without a gym, without training or with little time. "The gym is closed, maybe until Friday" is certain about the gym.
    static func maybeAboutTraining(_ sentence: String) -> Bool {
        let maybe = "(maybe|might|may|perhaps|possibly|probably|likely|vielleicht|eventuell|wahrscheinlich|womöglich|könnte)"
        let thing = "(no gym|without a gym|gym (is |be |being )?closed|no equipment|((not be able to|can't|cannot|won't|not) (train|work ?out|lift))|no time|busy|((have |got )?(only|just) (have |got )?\\d{1,3} ?(min|mins|minutes|minuten))|(train|work ?out|lift)\\b[^,;]{0,14}\\binstead|kein gym|gym zu|nicht (trainieren|ins gym)|keine zeit|nur \\d{1,3} ?(min|minuten))"
        return matches(sentence, "\\b" + maybe + "\\b[^,;]{0,24}\\b" + thing + "\\b") || matches(sentence, "\\b" + thing + "\\b[^,;]{0,16},? (maybe|perhaps|possibly|probably|vielleicht|eventuell|wahrscheinlich)$")
            || matches(sentence, "\\bgym\\b[^,;]{0,8}\\b" + maybe + "\\b( be)? closed\\b")
    }

    /// "I didn't go to the gym yesterday", "missed my workout today": a workout that didn't happen, never one to log.
    static func missedWorkout(_ sentence: String) -> Bool {
        let day = "( today| yesterday| tonight| last night| this morning| (on |last )?(" + weekday + ")| heute| gestern)?( (and|but|because|cause) (my|it|i feel|i felt|i'm|i am|i was) [^,;]{0,30}(hurts?|hurting|sore|pain|sick|tired))?$"
        let start = "^(sorry |hey |so |and |but |ugh |today |yesterday |last night )*"
        return matches(sentence, start + "(i )?(just |totally |completely )?(missed|forgot|didn't (go to|make it to|get to|do|hit)|did not (go to|make it to|do)|couldn't (go to|make it to|do)|haven't (been to|done)) (the |my |my planned |today's |yesterday's )?(gym|workout|lift|weights)" + day)
            || matches(sentence, start + "i (didn't|did not|couldn't|haven't) (train|trained|work out|worked out|lift|lifted)" + day)
            || matches(sentence, start + "i skipped (the |my |yesterday's )?(gym|workout|lift)( yesterday| last night| (on |last )?(" + weekday + "))$")
            || matches(sentence, "^(gestern |heute )?(ich )?(war|habe|hab|konnte) (ich )?(gestern |heute )?nicht (im gym|trainiert|trainieren)( gestern| heute)?$")
    }

    /// "I'm watching the game tonight", "going to watch my brother's match": somebody else plays.
    static func watchesIt(_ sentence: String) -> Bool {
        matches(sentence, "\\bwatch(es|ing|ed)? ((the|a|my|our|his|her|their|some|this|that|tonight's|today's) )?([\\w']+ )?" + event + "\\b")
            || matches(sentence, #"\b(schaue?|gucke?|sehe)\b[^,;]{0,24}\b(spiel|finale|derby|rennen)\b"#)
    }

    /// "I missed practice on Monday", "I didn't go to practice yesterday", "war gestern nicht im Training": the athlete wasn't there.
    /// Always about a day that is over (or today), so a weekday in it is the last one.
    static func missedPractice(_ sentence: String) -> Bool {
        let practice = "((the|our|my|team|yesterday's|today's|last) )*(practice|training)\\b"
        return matches(sentence, "\\b(i|we|just|totally|completely|and|but|^)? ?(missed|skipped) " + practice)
            || matches(sentence, "\\b(didn't|did not|couldn't|could not) (go to|make it to|get to|make|attend|come to) " + practice)
            || matches(sentence, "\\b(wasn't|was not) (at|in) " + practice)
            || matches(sentence, #"\b(war|konnte)\b[^,;]{0,24}\bnicht (im|beim|zum|ins) (team)?training\b"#)
            // "We had no practice on Monday", "wir hatten am Montag kein Training": nobody was there.
            || matches(sentence, "\\b((i|we) had no|there was no|there wasn't (any |a )?|(i|we) didn't have (any |a )?) ?(team )?(practice|training)\\b")
            || matches(sentence, #"\b(hatte|hatten|gab es|gab's)\b[^,;]{0,24}\bkein (team)?training\b"#)
            || matches(sentence, #"\b(team)?training\b[^,;]{0,20}\b(verpasst|geschwänzt)\b"#)
    }

    /// "I missed the game on Saturday", "I didn't play yesterday", "wir hatten am Samstag kein Spiel": the athlete wasn't in it, or
    /// there was none. Always a day that is over (or today). "I missed a penalty in the game" and "I missed the game winner" are played games.
    static func missedCompetition(_ sentence: String) -> Bool {
        let those = "((the|our|my|a|any|last|yesterday's|today's|this|that|whole|entire|\(weekday)'s|\(weekday)) )*"
        let it = those + "(\\w+ )?(" + event + "|games|matches|races|meets|spiele)\\b(?<!\\b(video|computer|card|board) (game|games))(?! (winner|winning|point|points|ball|plan|film))"
        let day = "( (yesterday|today|last night|at all|(on |last )?" + weekday + "))*($|,| because| since)"
        return matches(sentence, "\\b(missed|skipped|sat out|sat out of) " + it)
            || missedBoth(sentence)
            || matches(sentence, "\\b(didn't|did not|couldn't|could not) (get to )?(play in|play|race in|race at|race|compete in|compete at|run in|swim in|swim at|go to|make it to|make|attend) " + it)
            || matches(sentence, "\\b(didn't|did not|couldn't|could not) (get to )?(play|race|compete)" + day)
            || matches(sentence, "\\b(wasn't|was not) (at|in) " + it)
            || matches(sentence, "\\b((i|we) had no|there was no|there wasn't|(i|we) didn't have) " + it)
            || matches(sentence, "^no " + it + " (yesterday|last night|last " + weekday + ")")
            || matches(sentence, "\\b(hatte|hatten|gab es|gab's)\\b[^,;]{0,24}\\bkein(en)? " + event + "\\b")
            || matches(sentence, "\\b" + event + "\\b[^,;]{0,20}\\bverpasst\\b")
            || matches(sentence, "\\b(war|konnte)\\b[^,;]{0,24}\\bnicht (beim|im|zum) " + event + "\\b")
            || matches(sentence, #"\b(habe|hab)\b[^,;]{0,24}\bnicht (mit)?gespielt\b|\bkonnte\b[^,;]{0,30}\bnicht (mit)?spielen\b"#)
    }

    /// "I missed practice and the game yesterday": one day, both gone.
    static func missedBoth(_ sentence: String) -> Bool {
        matches(sentence, "\\b(missed|skipped|had no) practice or the " + event + "\\b")
    }

    /// Said as something that already was: who it happened to comes first ("I had", "we were at"), so "coach said we had a game on
    /// Saturday" stays a game to come, and no word in it points ahead.
    private static func tellsWhatWas(_ sentence: String, _ what: String) -> Bool {
        let time = "(?:yesterday|last night|last week|last weekend|(?:on |last )?\(weekday)|today|this (?:morning|afternoon)|gestern|vorgestern|heute|(?:am )?(?:letzten )?\(weekday)|letzte woche|letztes wochenende|am wochenende)"
        let start = "^(?:(?:so|and|but|well|hey|oh|also|und|aber) )*"
        // "Gestern hatte ich ein Spiel" is "ich hatte ein Spiel".
        let straight = replacing(sentence, start + time + " (hatte|hatten|war|waren|habe|haben) (ich|wir)\\b", with: "$2 $1")
        return matches(straight, start + "(?:\(time),? )?(?:i|we|there|ich|wir|es) (?:also |just |actually |auch )?" + what)
            && !matches(sentence, #"\b(tomorrow|next|coming|upcoming|planned|scheduled|supposed|going to|will|until|moved|cancel\w*|postponed|instead|if|nächste\w*|kommende\w*|übermorgen|geplant|verschoben|abgesagt|bis)\b|(?<!heute )\bmorgen\b"#)
    }

    /// "I had a game on Saturday", "we played yesterday", "the race on Sunday was brutal": a competition that is over.
    static func competitionIsBehind(_ sentence: String) -> Bool {
        let words = #"(?:(?!about|for|before|after|of|with|on|to|practice|training|no|not|kein|keinen|am|im|vor|nach|für)[\w'-]+ ){0,4}"#
        let day = "( \\w+ (minutes|goals?|points))?( (on |last |am |letzten )?(\(weekday)|yesterday|today|gestern|heute|this morning|last night|last weekend|last week))+($|,| and| but| so| und| aber)"
        return tellsWhatWas(sentence, "(had|played|raced|ran|swam|competed in|was|were) (in |at )?" + words + event + "\\b")
            || tellsWhatWas(sentence, "(hatte|hatten) " + words.replacingOccurrences(of: "|am|im", with: "") + event + "\\b")
            || tellsWhatWas(sentence, "(war|waren) ((am |letzten )*\(weekday) |gestern |heute |letztes wochenende )?" + words + "(auf|bei|beim|in) (einem |einer |dem |der )?" + event + "\\b")
            || tellsWhatWas(sentence, "(played|raced|competed|scored)( (a|one|two|three|\\d+))?" + day)
            || tellsWhatWas(sentence, "(habe?n? )(am |gestern |heute |letzten )*(\(weekday) )?(gespielt)\\b")
            || matches(sentence, "^(the|our|my|das|unser|mein) (\\w+ )?" + event + "( (on |last |am |letzten )?(\(weekday)|yesterday|gestern))? (was|war) (?!at \\d|on\\b|supposed|um \\d|am\\b|moved|cancel|postponed|scheduled|planned)")
    }

    /// "Last weekend", "last week": the days it can have been.
    static func lastDays(_ sentence: String, today: Date, calendar: Calendar) -> [Date] {
        func back(_ days: Int) -> Date? { calendar.date(byAdding: .day, value: -days, to: today) }
        if matches(sentence, #"\b(last weekend|letztes wochenende)\b"#) {
            // The one before this one: on a Sunday "last weekend" is the week before, never today.
            guard let sunday = (1...7).compactMap(back).first(where: { calendar.component(.weekday, from: $0) == 1 }),
                  let saturday = calendar.date(byAdding: .day, value: -1, to: sunday) else { return [] }
            return [saturday, sunday]
        }
        guard matches(sentence, #"\b(last week|letzte woche)\b"#), !matches(sentence, "\\b" + weekday + "\\b"),
              let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start else { return [] }
        return (1...7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: start) }
    }

    /// "I was on vacation last week", "I had a math test on Monday": a time that is over, so nothing ahead changes.
    static func timeIsBehind(_ sentence: String) -> Bool {
        let when = #"\b(yesterday|last night|last week|last weekend|gestern|vorgestern|letzte woche|letztes wochenende)\b|\b(on |last |from |am |letzten |von )"# + weekday + "\\b"
        return matches(sentence, when)
            && (tellsWhatWas(sentence, #"(was|were) (on|away|at|in|out of|off|travell?ing|visiting|gone)\b"#)
                || tellsWhatWas(sentence, #"(had|took|wrote) (?!to\b|no\b)"#)
                || tellsWhatWas(sentence, #"(hatte|hatten) (?!kein)"#)
                || tellsWhatWas(sentence, #"(war|waren) "#))
    }

    /// "I rested yesterday", "I took Monday off", "gestern war Pause": a day off that is over.
    static func dayOffIsBehind(_ sentence: String) -> Bool {
        let day = "(yesterday|on \(weekday)|last \(weekday))"
        return tellsWhatWas(sentence, "(rested|took it easy|had (a|my|the) (day off|rest day)|took (a|the) (day off|rest day)|did nothing|didn't do anything) " + day)
            || tellsWhatWas(sentence, "took (yesterday|\(weekday)) off")
            || matches(sentence, "^(yesterday|last \(weekday)) was (a |my )?(rest day|day off)")
            || matches(sentence, "^(gestern|(am )?(letzten )?\(weekday)) (war|hatte ich|hatten wir) (\\w+ )?(pause|frei|ruhetag|trainingsfrei)")
            || matches(sentence, "^(ich|wir) (hatte|hatten) (gestern|am \(weekday)) (\\w+ )?(pause|frei|ruhetag|trainingsfrei)")
    }

    /// "I won't train tomorrow", "not training today": the whole day. "I won't train legs tomorrow" is only about legs.
    static func wontTrain(_ sentence: String) -> Bool {
        let day = "( (on )?(" + weekday + ")| today| tomorrow| tonight| heute| morgen| am (" + weekday + "))"
        let span = "( this week| next week| the whole week| all week| until (" + weekday + ")| (for|for the next) (a|\\d+) (days|weeks?)| diese woche| nächste woche| bis (" + weekday + ")| (für )?\\d+ (tage|wochen))"
        return matches(sentence, "\\b(won't|will not|not going to|not gonna|i'm not|i am not|we're not)( be)? (train|training|work ?out|working out|lift|lifting)" + day + "?($|,| because)")
            || matches(sentence, "^not (training|working out|lifting)" + day + "($|,)")
            // "I'm not going to the gym today", "skipping practice and the gym": the workout is off, whatever happens to practice.
            || matches(sentence, "^(sorry |hey |so |and |but |today |tonight |tomorrow )*(i'm |i am |im |i'll |i )?(not going to|not gonna go to|skip|won't go to|will not go to|can't go to|cannot go to|can't make it to|skipping|skipped|will skip) "
                       + "(practice (and|or|nor) (to )?)?(the |my )?(gym|workout|training session)( (and|or|nor) (to )?(the |my )?practice)?" + day + "?($|,| because)")
            // "No workout today", "coach said no lifting today": the day, never a workout they did.
            || matches(sentence, "^(.*(,|\\b(said|says|wants|want|told (us|me)|sagt|sagte|hat gesagt|and|but|so|und|aber)) |)(there's |there is |i'm doing |doing |please |bitte |heute |morgen )*(no|kein) (workout|lifting|strength training|krafttraining)( for me| please| bitte)*" + day + "?($|,| because| please| weil)") && saysADay(sentence)
            // "Coach said no lifting this week", "no workouts until Friday", "coach doesn't want us to lift this week".
            || matches(sentence, "^((my |our |the |mein |unser |der )?(coach|trainer|trainerin) (said|says|told (us|me)|sagt|sagte|hat gesagt),? )?(there's |there is |we have |i have )?(no|keine?) (workouts?|lifting|weight training|strength training|krafttraining|workouts)" + span + "($|,| because| weil)")
            || matches(sentence, "^(my |our |the )?(coach|trainer) (doesn't|does not|didn't) want (us|me) to (lift|train|work ?out)(" + span + "|" + day + ")($|,| because)")
            || matches(sentence, "\\b(told|asked|wants) (us|me) (not to|to not) (train|lift|work ?out)" + day + "($|,| because)")
            || matches(sentence, "\\bich trainiere" + day + " nicht($|,)|\\b" + "trainiere ich" + "( nicht)($|,)")
    }

    /// "I might be too sick for practice": the practice is the maybe. "Might be a sick game" is praise.
    static func mayBeSick(_ sentence: String) -> Bool {
        matches(sentence, #"\b(i|i'm|i'll)\b.*\b((too|be|get|getting|am|i'm|feel|feeling) (sick|ill))\b(?! (of|and tired))|\bich\b.*\b(zu krank|krank (bin|werde|bleibe))\b"#)
    }

    /// "I can barely walk", "I could hardly stand up", "ich kann kaum laufen". "Can't walk to practice" is about the way there.
    static func barelyWalks(_ sentence: String) -> Bool {
        matches(sentence, #"\b(i|ich)\b.*\b((can|could|can't|cannot) (barely|hardly|even|really|properly)|kaum|nicht (richtig|mehr)) (walk|stand|laufen|gehen|stehen|auftreten)\b(?! (to|home|over|there|the dog|my|this|that|nach|zu|zum|zur))|\bich kann\b.*\bnicht auftreten\b|\bi (can't|cannot|couldn't) walk\b(?! (to|home|over|there|the dog|my|this|that))"#)
    }

    /// The same sentence as if it were certain: "practice might be cancelled today" → "practice is cancelled today". Only so that
    /// the day can be looked at, never to change anything. nil: there is no maybe that can be taken out ("Tuesday or Wednesday").
    static func supposed(_ sentence: String) -> String? {
        var text = sentence
        for (from, to) in [
            (weatherClause, " "), (notKnowing, " "),
            (#"\b(might|may|could)( still| also| even| well)? not (be able to )?(get|make it|go|come) to (the |a )?gym\b"#, "no gym"),
            (#"\b(might|may|could)( still| also| even| well)? not (happen|take place)\b"#, "is off"),
            (#"\b(might|may|could)( still| also| even| well)? not be\b"#, "is not"), (#"\b(might|may|could)( still| also| even| well)? not\b"#, "won't"),
            (#"\b(might|may|could)( still| also| even| well)? (be|get)\b"#, "is"), (#"\b(might|may|could)( still| also| even| well)?\b"#, " "),
            (#"\bkönnte\b([^,;]*)\bausge?fallen\b"#, "fällt$1aus"),
            (#"\b(maybe|perhaps|possibly|probably|(most |very )?likely|vielleicht|eventuell|wahrscheinlich|womöglich|quizás|quizá)\b"#, " "),
        ] { text = replacing(text, from, with: to) }
        text = replacing(text, #"\s+"#, with: " ").trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
        return text == sentence || text.isEmpty || isUnsure(TellParser.tokens(text), text) ? nil : text
    }

    // MARK: Several changes in one sentence

    /// "My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today" → three sentences. Split
    /// only where both sides name something of their own; "squats, bench and rows" and "Tuesday and Thursday" stay whole, and
    /// so does "a game and a test on Friday" (one day for both).
    private static func readsAlone(_ part: String) -> Bool { [.sport, .teamLift].contains(TellLasting.read(part)) || saysTeamLift(part) }

    static func clauses(_ sentence: String) -> [String] {
        if saysTeamLift(sentence) { return [sentence] }
        let text = sentence as NSString
        guard let regex = pattern(#",\s+(?:and |but |und |aber |also |y |pero |because |weil |denn |then |dann |danach |after that |so )?|\s+(?:and|but|so|because|then|while|und|aber|also|weil|denn|dann|pero|y)\s+"#) else { return [sentence] }
        var parts: [String] = [], joins: [String] = [], from = 0
        let wishes = focusWanted(sentence) != nil
        for match in regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)) {
            let left = text.substring(with: NSRange(location: from, length: match.range.location - from))
            let rest = text.substring(from: match.range.location + match.range.length)
            // "Practice today is 2 hours and tomorrow is off": the second half is still about practice, on its own day.
            // "Practice today and tomorrow is off" stays whole: both days are off.
            if let day = anotherDayOff(rest), matches(left, #"\b(practice|training)\b.*\b(is|ist|on|normal|as usual|wie immer|findet)\b"#) {
                parts.append(left)
                parts.append("practice " + day)
                return parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            }
            let right = firstClause(rest)
            // "Dry land was brutal and I have 20 minutes left": what somebody has left is always its own thing.
            // "Game tomorrow, no legs today", "20 minutes and no legs": what the workout should train is its own thing.
            let wish = wishes && (focusWish(left) != nil || focusWish(right) != nil)
            // "I'm a goalie now and we have a game Saturday", "team lifting on Tuesday and a game on Saturday".
            let apart = (readsAlone(left) || readsAlone(right)) && (readsAlone(left) || namesOwnThing(left)) && (readsAlone(right) || namesOwnThing(right))
            guard apart || namesOwnThing(left) && namesOwnThing(right) || finalsApart(left, right) || twoWorkouts(left, right) || saysTimeLeft(right) || wish || trainedInstead(left, right) || trainedBefore(left, right), !isOneLength(left, rest), !sharesTheDay(left, right),
                  !(TellParser.mentionsNoGym(left) && saysADay(left) && !saysADay(right) && matches(right, #"\b(on holiday|on vacation|vacation|away|travell?ing|traveling|urlaub|verreist|unterwegs)\b"#)) else { continue }
            joins.append(text.substring(with: match.range))
            parts.append(left)
            from = match.range.location + match.range.length
        }
        parts.append(text.substring(from: from))
        // "Practice was cancelled yesterday so I did legs": the legs were yesterday too.
        for index in parts.indices.dropFirst() where trainedInstead(parts[index - 1], parts[index]) && !saysADay(parts[index]) {
            if let day = ["yesterday", "gestern"].first(where: { matches(parts[index - 1], "\\b" + $0 + "\\b") }) { parts[index] += " " + day }
        }
        var out = parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard out.count == joins.count + 1 else { return out }
        for index in out.indices.dropFirst() {
            let before = out[index - 1]
            // "Did upper body on Sunday and legs on Monday": the second is a workout too.
            if twoWorkouts(before, out[index]), !matches(out[index], #"\b(did|trained|hit|gemacht|trainiert)\b"#) { out[index] = "did " + out[index] }
            // "Prelims Thursday and finals Friday": the finals of that competition, never school's.
            if matches(out[index], #"^finals?\b"#), matches(before, #"\b(prelims?|preliminaries|heats|semis|semifinals?|quarterfinals?|meet|race|tournament)\b"#) { out[index] = "the " + out[index] }
            // "Exams next week, then a tournament on Saturday": the Saturday of that week.
            if matches(joins[index - 1], #"\b(then|dann|danach|after that)\b"#), let week = before.range(of: #"\b(next week|nächste woche|nächsten woche|kommende woche)\b"#, options: .regularExpression), matches(out[index], "\\b" + weekday + "\\b") { out[index] = before[week] + " " + out[index] }
            // "Good game yesterday, we won 2-0": won yesterday.
            if !saysADay(out[index]), let past = before.range(of: #"\b(yesterday|last night|gestern|vorgestern)\b"#, options: .regularExpression), matches(out[index], #"\b(won|lost|tied|gewonnen|verloren|unentschieden|came \d)"#) { out[index] = before[past] + " " + out[index] }
            // "Double header Saturday and no gym until then": up to that day, not on it.
            guard !isUntilThen(out[index]), !saysADay(out[index]) || matches(out[index], #"\b(until|bis)\b"#), let day = before.range(of: "\\b(" + weekday + "|tomorrow|morgen|übermorgen)\\b", options: .regularExpression) else { continue }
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

    /// "Finals tomorrow and a game on Saturday", "prelims on Friday and finals on Saturday": each on its own day.
    private static func finalsApart(_ left: String, _ right: String) -> Bool {
        let round = #"\b(finals?|midterms?|prelims?|preliminaries|heats|semis|semifinals?|quarterfinals?)\b"#
        guard saysADay(left), saysADay(right), matches(left, round) || matches(right, round) else { return false }
        return (matches(left, round) || namesOwnThing(left)) && (matches(right, round) || namesOwnThing(right))
    }

    private static func twoWorkouts(_ left: String, _ right: String) -> Bool {
        saysADay(left) && saysADay(right) && matches(left, #"\b(did|trained|hit|lifted|gemacht|trainiert)\b"#) && !TellParser.workoutParts(left).names.isEmpty && !TellParser.workoutParts(right).names.isEmpty
    }

    private static let didAWorkout = #"^(so |then |dann )?(today |this morning |yesterday |heute |gestern )?(i |ich )?(just |still |then |heute |gestern |habe? |bin |dann |einfach )*(did (?!nothing|not\b|n't)|lifted|trained|worked out|ran (?!late|out|into)|biked|cycled|swam|rode|went (for a |to the gym|to the pool|running|swimming|biking|cycling|lifting)|hit the (gym|weights)|war (ich )?(im gym|laufen|joggen|schwimmen)|\w+ (trainiert|gemacht)|gelaufen|joggen gegangen)"#

    /// "I did legs today | and no practice tomorrow": a workout that is done, and what is coming with a day of its own.
    private static func trainedBefore(_ left: String, _ right: String) -> Bool {
        saysADay(right) && (matches(left, didAWorkout) && namesOwnThing(right)
            || saysADay(left) && matches(right, #"^(there's |there is |we have |wir haben |es ist )?(no|kein) (team )?(practice|training|gym)\b"#))
    }

    /// "Practice was cancelled so | I did a workout": what they did instead is its own thing.
    private static func trainedInstead(_ left: String, _ right: String) -> Bool {
        matches(left, #"\b(practice|training)\b.*\b(off|cancell?ed|called off|rained out|abgesagt|ausgefallen|aus|gestrichen)\b|^no (team )?practice\b|\bkein training\b"#)
            && matches(right, didAWorkout)
    }

    /// "I have a game | a test on Friday", "On Friday practice | a game": two things on the one day that is said.
    private static func sharesTheDay(_ left: String, _ right: String) -> Bool {
        let thing = #"\b(practice|training|exam|exams|test|klausur|prüfung|\#(event))\b"#
        guard matches(right, #"^(a|an|the|my|our|ein|eine|einen|das|die)\s"#), !matches(right, #"\b(is|was|got|hurts?|ist|war|fällt|has|have|tut)\b"#), matches(left, thing), matches(right, thing),
              !negates(left, thing) else { return false }
        return saysADay(left) != saysADay(right)
    }

    /// "tomorrow is off", "on Friday it's cancelled", "morgen fällt aus": a day and that it's off, nothing else.
    private static func anotherDayOff(_ text: String) -> String? {
        let day = #"(on |am )?(today|tomorrow|heute|morgen|monday|tuesday|wednesday|thursday|friday|saturday|sunday|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)"#
        guard text.range(of: "^" + day + #"( it)?('s| is| ist| fällt)( it)? (off|cancelled|canceled|aus|abgesagt|frei)$"#, options: .regularExpression) != nil,
              let found = text.range(of: "^" + day, options: .regularExpression) else { return nil }
        return String(text[found]) + " is cancelled"
    }

    /// "An hour and 15 minutes" is one length, not two.
    private static func isOneLength(_ left: String, _ right: String) -> Bool {
        left.range(of: #"\b(hours?|h|stunden?)$"#, options: .regularExpression) != nil
            && right.range(of: #"^\d{1,2} ?(minutes|minute|mins|min|minuten)\b"#, options: .regularExpression) != nil
    }

    /// "20 minutes trained", said the German way: over, not free time.
    static func isTimeSpent(_ sentence: String) -> Bool {
        // "I only played 10 minutes today": what was, not what there is.
        if matches(sentence, #"\b(played|subbed in|sat out|benched|gespielt)\b"#), !matches(sentence, #"\b(left|to train|for training|free|übrig)\b"#) { return true }
        return sentence.range(of: #"\b(min\w*|h|stunden?)\b.*\b(trainiert|gemacht|gelaufen|gefahren|geschwommen|gespielt|geschlafen|gehoben)\b"#, options: .regularExpression) != nil
            || matches(sentence, #"^[^,;]*\b(h|hrs?|hours?|stunden?) ((of )?sleep|schlaf)\b[^\d]*$"#)
    }

    /// "I barely slept", "hab nur 4 Stunden geschlafen": last night. Not a habit ("I usually sleep 6 hours"), not weeks of it
    /// ("I haven't slept in days"), and not the other slepts ("slept in", "slept through practice", "slept on my neck").
    static func saysHowTheNightWas(_ sentence: String) -> Bool {
        guard !matches(sentence, #"\b(usually|normally|always|never|every|most|often|lately|anymore|days|weeks|months|years|nights|next|tomorrow|immer|nie|normalerweise|meistens|oft|jede\w*|tagen|wochen|monaten|nächten|morgen|mehr)\b"#),
              !matches(sentence, #"\bslept (in|over|through|with|on|at|past)\b"#) else { return false }
        return matches(sentence, #"(\bi |^)(only |just |barely |hardly |really |basically |maybe |like )*slept\b"#)
            || matches(sentence, #"(^|\bi |\band |\bbut |\bso |\bbecause |\bjust |\breally )(barely|hardly|only|didn't|did not|couldn't|could not) (really |even )?(slept|sleep|(got|get|had) (any|much|enough|a lot of) sleep)\b"#)
            || matches(sentence, #"(\b(got|had|with|on) |^)(only |just |about |like |maybe )*([\d.,]+ ?(h|hrs?|hours?) (of )?|no |zero |little |barely any |bad |terrible |great |good )sleep\b"#)
            || matches(sentence, #"\b(kaum|nicht|nicht gut|schlecht|gut|super|wenig|zu wenig|gar nicht|nur [\d.,]+ ?(h|std|stunden?)|[\d.,]+ ?(h|std|stunden?)) geschlafen\b"#)
            || matches(sentence, #"\b(pulled|did) an all-? ?nighter\b|\b(was|been) (up|awake) all night\b|\b(die )?(ganze )?nacht (durchgemacht|wach)\b"#)
            || matches(sentence, #"\b(kaum|wenig|zu wenig|keinen|nur [\d.,]+ ?(h|std|stunden?)) schlaf\b"#)
            || wasUpLate(sentence)
    }

    /// "I stayed up until 3", "went to bed at 2", "erst um 2 ins Bett": a late night that is over, never one still planned.
    static func wasUpLate(_ sentence: String) -> Bool {
        let small = #"((12|[1-5])(:\d\d)?( ?am)?|midnight|after midnight)\b(?! ?pm)"#
        return matches(sentence, #"\b(stayed|was|been|were) (up|awake) (\w+ )?(until|till|til|past) (like |about |almost )?(late\b|"# + small + ")")
            || matches(sentence, #"\b(stayed|was|been|were) up (really |very |too |so |pretty |way too |super )?late\b"#)
            || matches(sentence, #"\b(went|got) to (bed|sleep) (only |just )?(really |very |too |so |pretty |way too |super )?(late\b|(at |around |after )?(like |about )?"# + small + ")")
            || matches(sentence, #"\bfell asleep (only |just )?(at|around|after) (like |about )?"# + small)
            || !matches(sentence, #"\b(gehe?|muss|werde|will|möchte|bleibe?)\b"#) && (
                matches(sentence, #"\bbis (um |nach |ca |etwa )?(([1-5]|12)(:\d\d)?( uhr)?|mitternacht|spät)( morgens| nachts| in die nacht)? (wach|auf)\b"#)
                    || matches(sentence, #"\b(erst )?(um|nach|gegen) (([1-5]|12)(:\d\d)?( uhr)?|mitternacht)( morgens| nachts)? (ins bett|eingeschlafen)\b"#)
                    || matches(sentence, #"\b(zu |so |sehr |richtig |viel zu |erst )?spät (ins bett|eingeschlafen)\b|\blange wach\b"#))
    }

    /// "I have a day off school tomorrow": more time that day, not a day without training.
    static func isOffSchool(_ sentence: String) -> Bool {
        matches(sentence, #"\boff (from |of )?(school|class|classes|work|uni|college)\b|\bschulfrei\b"#)
            && !matches(sentence, #"\b(rest day|ruhetag|can't train|cannot train|not training|no training|no workout|break from training)\b"#)
    }

    /// The hours said for the night; nil when there are none or they can't be one night.
    static func hoursSlept(_ sentence: String) -> Double? {
        guard let range = sentence.range(of: #"\d{1,2}([.,]\d)?(?= ?(h|hrs?|hours?|std|stunden?)\b)"#, options: .regularExpression),
              let hours = Double(sentence[range].replacingOccurrences(of: ",", with: ".")), hours > 0, hours <= 14 else { return nil }
        return hours
    }

    static func saysTimeLeft(_ text: String) -> Bool {
        text.range(of: #"^(i|ich) (actually |still |now |only |just )?(have|got|hab|habe) (only |just |nur |noch |nur noch )?(about |etwa )?(\d{1,3} ?(min|h\b|hour|stunde)|half an hour|an hour|(eine )?halbe stunde|eine stunde)"#,
                   options: .regularExpression) != nil && !isTimeSpent(text)
    }

    private static func firstClause(_ text: String) -> String {
        text.range(of: #",\s+|\s+(and|but|und|aber|pero|y)\s+"#, options: .regularExpression).map { String(text[..<$0.lowerBound]) } ?? text
    }

    private static func namesOwnThing(_ text: String) -> Bool {
        if matches(text, #"\b(practice|training|double[ -]?header|game|match|race|meet|tournament|exam|exams|test|gym|sick|ill|krank|no weights|no equipment|keine geräte|keine hanteln|no time|keine zeit|only have|minutes|mins|min|\d{1,3}(?:min|mins|h)|\d h|hours?|half an hour|stunden?|trip|travel(l)?ing|spiel|turnier|rennen|wettkampf|klausur|prüfung|minuten|entrenamiento|partido|carrera|torneo|examen|minutos|gimnasio|can't train|cannot train|nicht trainieren|can't play|nicht spielen|rest day|ruhetag|day off|won|lost|gewonnen|verloren|push-?ups|liegestütze|hit my head|concussion|gehirnerschütterung|i want to|ich will|ich möchte|season|saison|preseason|pre-season|off-season)\b"#) || practiceEndedEarly(text) { return true }
        if TellParser.containsAny(TellParser.tokens(text), text, TellParser.sickWords) || TellParser.mentionsNoGym(text) || matches(text, #"\b(away|flying|out of town|on holiday|on vacation|verreist|im urlaub|homework|scrimmage)\b"#) { return true }
        // A body part and what is with it: "my legs are cooked", "ankle hurts". "Calves and quads are sore" stays whole.
        let words = TellParser.tokens(text)
        let body = TellParser.areaWords.contains { TellParser.containsAny(words, text, $0.0) } || TellParser.regionWords.contains { TellParser.containsAny(words, text, $0.0) }
            || words.contains("head") || words.contains("kopf")
        return body && (TellParser.containsAny(words, text, TellParser.painWords) || TellParser.containsAny(words, text, TellParser.fatigueWords) || headReading(text) != .none
                        || matches(text, #"\b(fine|fresh|good|ok|okay|gut|fit|frisch)\b"#))
    }
}

extension TellParser {
    /// The athlete's own words as they wrote them. The parser reads in small letters; a quote shows "I already trained
    /// today", not "i already trained today". Words that aren't there like that (joined or corrected) stay as they were read.
    public static func asWritten(_ line: String, in text: String) -> String {
        let written = text.replacingOccurrences(of: "\u{2019}", with: "'")
        return written.range(of: line.replacingOccurrences(of: "\u{2019}", with: "'"), options: .caseInsensitive).map { String(written[$0]) } ?? line
    }
}
