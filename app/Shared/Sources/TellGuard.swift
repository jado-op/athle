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
    /// A knock or an injury to the head, said without any pain word.
    static let headPhrases = [
        "concussion", "concussed", "hit in the head", "hit on the head", "hit my head", "hit the head", "knock to the head", "knocked my head",
        "blow to the head", "banged my head", "bumped my head", "head injury", "knocked out cold", "got knocked out", "was knocked out", "head to head collision",
        "gehirnerschütterung", "kopfverletzung", "kopf gestoßen", "kopf angeschlagen", "am kopf getroffen", "auf den kopf", "kopfstoß abbekommen",
        "conmoción", "golpe en la cabeza", "commotion", "coup à la tête", "concussão", "pancada na cabeça", "commozione", "colpo alla testa", "脳震盪", "頭を打",
    ]
    /// Signs that never wait for a plan: said plainly, on every phone, whatever else the sentence holds.
    static let emergencyPhrases = [
        "passed out", "pass out", "blacked out", "fainted", "fainting", "lost consciousness", "unconscious",
        "chest pain", "chest hurts", "pain in my chest", "tight chest", "chest is tight", "chest feels tight",
        "can't breathe", "cant breathe", "cannot breathe", "trouble breathing", "hard to breathe", "short of breath at rest",
        "ohnmächtig", "bewusstlos", "umgekippt", "brustschmerz", "schmerzen in der brust", "brust tut weh", "kriege keine luft", "bekomme keine luft", "atemnot",
        "me desmayé", "dolor en el pecho", "no puedo respirar", "évanoui", "mal à la poitrine", "desmaiei", "dor no peito", "svenut", "dolore al petto",
        "気を失", "胸が痛", "息ができ",
    ]

    static func mentionsHeadInjury(_ words: [String], _ sentence: String) -> Bool {
        if headPhrases.contains(where: sentence.contains) { return true }
        let said = Set(words)
        // "Got elbowed in the head", "Ball an den Kopf bekommen", "head hurts and I'm dizzy": the head and what happened to it.
        if !said.isDisjoint(with: ["head", "kopf", "cabeza", "tête", "cabeça", "testa"]),
           !said.isDisjoint(with: ["hit", "elbowed", "elbow", "kicked", "kick", "knocked", "banged", "bumped", "smashed", "collided", "fell", "landed", "ball", "tackle", "tackled", "dizzy", "nauseous", "vomited", "geknallt", "gegen",
                                   "bekommen", "getroffen", "gestoßen", "geschlagen", "gefallen", "schwindelig", "schwindlig", "übel", "golpe", "golpeé", "mareado", "mareada"]) { return true }
        return !said.isDisjoint(with: ["headache", "headaches", "kopfschmerzen", "kopfweh"])
            && !said.isDisjoint(with: ["game", "match", "practice", "training", "tackle", "hit", "fall", "fell", "spiel", "dizzy", "schwindelig"])
    }
    /// "I don't have a concussion": no pause from it, the safety line still shows.
    static func deniesHeadInjury(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(don't|dont|didn't|didnt|do not|did not|no|not|kein|keine|nicht)\b.{0,18}\b(concussion|concussed|gehirnerschütterung|head injury)\b"#, options: .regularExpression) != nil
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
    static func mentionsEmergency(_ sentence: String) -> Bool { emergencyPhrases.contains(where: sentence.contains) }

    /// "My sister is sick", "mein Bruder ist verletzt": about somebody else. Not when the athlete is in it too
    /// ("my coach said I …", "my teammate hit my knee").
    static func isAboutSomeoneElse(_ words: [String], _ sentence: String) -> Bool {
        let people = ["sister", "brother", "mom", "mum", "mother", "dad", "father", "friend", "friends", "teammate", "teammates", "cousin", "girlfriend", "boyfriend",
                      "coach", "roommate", "grandma", "grandpa", "dog", "schwester", "bruder", "mutter", "mama", "vater", "papa", "freund", "freundin", "mitspieler",
                      "mitspielerin", "trainer", "oma", "opa", "hermana", "hermano", "madre", "padre", "amigo", "amiga"]
        let mine = ["my", "our", "a", "one", "mein", "meine", "unser", "unsere", "ein", "eine", "mi", "nuestro", "nuestra"]
        if ["coach", "trainer"].contains(words.first ?? ""), !Set(words).isDisjoint(with: ["sick", "ill", "krank", "hurt", "injured", "verletzt"]) { return true }
        guard words.count >= 3, let at = words.prefix(5).firstIndex(where: people.contains), at > 0, mine.contains(words[at - 1]) else { return false }
        // The athlete turns up later: read it as usual.
        let own: Set<String> = ["i", "im", "me", "my", "we", "us", "ich", "mir", "mich", "mein", "meine", "wir", "uns", "yo", "me", "mi"]
        return !words.suffix(from: at + 1).contains(where: own.contains)
    }

    /// Whether the sentence takes back or denies what its words name.
    static func isDenied(_ sentence: String) -> Bool {
        ["didn't say", "didnt say", "did not say", "never said", "i was asking", "i was just asking", "was only asking", "habe nicht gesagt", "hab nicht gesagt",
         "wollte nur wissen", "nur gefragt", "no dije"].contains(where: sentence.contains)
    }

    /// "Knee pain is gone", "my knee doesn't hurt anymore": not a new pain. Never for the head, and not when more is said
    /// after a "but" (something may hurt there).
    static func painIsOver(_ sentence: String) -> Bool {
        let over = ["pain is gone", "pain's gone", "pain went away", "pain has gone", "stopped hurting", "no longer hurts", "not hurting", "isn't hurting", "hurt anymore", "hurts anymore",
                    "hurt any more", "hurts any more", "doesn't hurt", "does not hurt", "don't hurt", "pain free", "pain-free", "without pain", "schmerzen sind weg", "schmerz ist weg",
                    "tut nicht mehr weh", "nicht mehr weh", "keine schmerzen mehr", "ya no me duele", "no me duele", "ya no hurts", "ya no hurt"]
        let gone = #"\bno more( \w+)? pain\b|\b(schmerzen?|pain)\b( \w+){0,3} (sind|ist|is|are) (weg|gone|vorbei)\b"#
        guard over.contains(where: sentence.contains) || sentence.range(of: gone, options: .regularExpression) != nil else { return false }
        return !["but ", " aber ", " now my ", " pero "].contains(where: sentence.contains)
    }

    /// The athlete can't be there, or it doesn't happen: off, whatever the verb.
    static func practiceIsMissed(_ sentence: String) -> Bool {
        let missed = ["can't make practice", "cant make practice", "cannot make practice", "can't make it to practice", "cant make it to practice", "can't go to practice", "cant go to practice",
                      "can't come to practice", "can't attend practice", "won't be at practice", "wont be at practice", "won't make practice", "wont make practice", "not going to practice",
                      "not at practice", "missing practice", "miss practice", "have to miss practice", "don't have practice", "dont have practice", "do not have practice", "there's no practice",
                      "there is no practice", "isn't practice", "won't have practice", "not doing practice", "practice isn't happening", "practice today isn't happening", "practice tomorrow isn't happening", "practice is not happening",
                      "kann nicht zum training", "kann nicht ins training", "nicht zum training", "nicht beim training", "habe kein training", "haben kein training", "schaffe es nicht zum training",
                      "verpasse das training", "no tengo entrenamiento", "no hay entrenamiento", "sin entrenamiento", "no puedo ir al entrenamiento", "entrenamiento cancelado",
                      "pas d'entraînement", "sem treino", "não tenho treino", "niente allenamento", "練習はない", "練習がない", "練習休み"]
        return missed.contains(where: sentence.contains)
    }

    /// "Practice is not cancelled", "is still on": it happens.
    static func cancelIsDenied(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(not|isn't|isnt|wasn't|never|nicht|no)\s+(been\s+)?(actually\s+)?(cancell?ed|called off|off|abgesagt|cancelad[oa])\b"#, options: .regularExpression) != nil
            || ["still on", "still happening", "back on", "findet doch statt", "findet statt"].contains(where: sentence.contains)
    }

    /// "No game Saturday", "we're not going to the tournament", "I won't make the game".
    static func competitionIsMissed(_ sentence: String) -> Bool {
        let event = #"(game|match|meet|race|tournament|tourney|competition|event|spiel|turnier|rennen|wettkampf|partido|torneo|carrera)"#
        let patterns = [#"\b(no|kein|keinen|keine|sin)\s+(\w+\s+)?"# + event + #"\b"#,
                        #"\b(not|won't|wont|can't|cant|cannot|don't|dont|isn't|isnt|nicht)\b[^,;]{0,28}\b"# + event + #"\b"#,
                        event + #"\b[^,;]{0,24}\b(isn't happening|not happening|won't happen|isn't on|findet nicht statt)"#]
        return patterns.contains { sentence.range(of: $0, options: .regularExpression) != nil }
    }

    /// Something changes its day or time instead of appearing or going away.
    static func isMove(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(moved|moves|rescheduled|reschedule|postponed|pushed (back|to)|pushed|bumped|shifted|brought forward|changed to|verschoben|verlegt|vorverlegt|aplazado|movido|cambiado)\b"#,
                       options: .regularExpression) != nil
    }

    /// The part after "to" / "auf": where it moves. nil when the sentence doesn't say.
    static func moveTarget(_ sentence: String) -> String? {
        guard let found = sentence.range(of: #"\b(moved|moves|rescheduled|pushed|pushed back|bumped|shifted|postponed|brought forward|changed|verschoben|verlegt|vorverlegt|aplazado|movido|cambiado)\b"#,
                                         options: .regularExpression) else { return nil }
        let after = String(sentence[found.upperBound...])
        if let to = after.range(of: #"^\s*(from\s+(on\s+)?[^\s]+\s+)?(back\s+|forward\s+)?(to|until|till|for|auf|al|para el)\s+"#, options: .regularExpression) { return String(after[to.upperBound...]) }
        // German: "ist auf Sonntag verschoben".
        let before = String(sentence[..<found.lowerBound])
        if let auf = before.range(of: #"\b(auf|al)\s+(den\s+)?[^\s]+(\s+\d{1,2}(:\d{2})?)?\s*$"#, options: .regularExpression) {
            return String(before[auf]).replacingOccurrences(of: #"^(auf|al)\s+(den\s+)?"#, with: "", options: .regularExpression)
        }
        return nil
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
    static func statusIsDenied(_ sentence: String) -> Bool {
        sentence.range(of: #"\b(not|no|isn't|aren't|won't|wont|don't|dont|doesn't|no longer|nicht|kein|keine|keinen)\b[^,;]{0,22}\b(sick|ill|travell?ing|away|on holiday|on vacation|trip|exam|exams|test|krank|verreist|unterwegs|urlaub|klausur|prüfung)\b"#,
                       options: .regularExpression) != nil
            || sentence.range(of: #"\b(trip|travel|flight|holiday|vacation|exam|exams|test|midterm|reise|urlaub|klausur|prüfung|viaje|examen)\b[^,;]{0,40}\b(cancell?ed|called off|postponed|moved|abgesagt|verschoben|fällt aus|cancelad[oa]|off)\b"#,
                              options: .regularExpression) != nil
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
        sentence.range(of: #"\b(less|not much|not a lot of|weniger|wenig|kaum|nicht viel|nicht so viel) (time|zeit)\b|\b(don't|dont|do not) have (much|a lot of|lots of) time\b|\b(make|keep|do) (it|this|today|today's workout|the workout) (a bit |a little |much )?short(er)?\b|\b(short|low|tight) on time\b|\b(something|etwas|bitte|mach es|machs) (kürzer|kürzeres|shorter|short|quick)\b"#,
                       options: .regularExpression) != nil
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

    /// "Maybe", "might", "Tuesday or Wednesday": not a fact yet.
    static func isUnsure(_ words: [String], _ sentence: String) -> Bool {
        !Set(words).isDisjoint(with: ["maybe", "might", "either", "entweder", "perhaps", "possibly", "probably", "vielleicht", "eventuell", "quizás", "quizá"])
            || sentence.contains("not sure if") || sentence.contains("don't know if") || sentence.contains("weiß nicht ob") || sentence.contains("weiß nicht, ob")
    }

    // MARK: Several changes in one sentence

    /// "My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today" → three sentences. Split
    /// only where both sides name something of their own; "squats, bench and rows" and "Tuesday and Thursday" stay whole.
    static func clauses(_ sentence: String) -> [String] {
        let text = sentence as NSString
        guard let regex = try? NSRegularExpression(pattern: #",\s+(?:and |but |und |aber |also |y |pero )?|\s+(?:and|but|so|und|aber|also|pero|y)\s+"#) else { return [sentence] }
        var parts: [String] = [], from = 0
        for match in regex.matches(in: sentence, range: NSRange(location: 0, length: text.length)) {
            let left = text.substring(with: NSRange(location: from, length: match.range.location - from))
            let right = text.substring(from: match.range.location + match.range.length)
            // "Dry land was brutal and I have 20 minutes left": what somebody has left is always its own thing.
            // "Practice today is 2 hours and tomorrow is off": the second half is still about practice, on its own day.
            // "Practice today and tomorrow is off" stays whole: both days are off.
            if let day = anotherDayOff(right), left.range(of: #"\b(practice|training)\b.*\b(is|ist|on|normal|as usual|wie immer|findet)\b"#, options: .regularExpression) != nil {
                parts.append(left)
                parts.append("practice " + day)
                return parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            }
            guard (namesOwnThing(left) && namesOwnThing(firstClause(right))) || saysTimeLeft(firstClause(right)), !isOneLength(left, right) else { continue }
            parts.append(left)
            from = match.range.location + match.range.length
        }
        parts.append(text.substring(from: from))
        return parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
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
        sentence.range(of: #"\b(min\w*|h|stunden?)\b.*\b(trainiert|gemacht|gelaufen|gefahren|geschwommen|gespielt|geschlafen|gehoben)\b"#, options: .regularExpression) != nil
    }

    static func saysTimeLeft(_ text: String) -> Bool {
        text.range(of: #"^(i|ich) (actually |still |now |only |just )?(have|got|hab|habe) (only |just |nur |noch |nur noch )?(about |etwa )?(\d{1,3} ?(min|h\b|hour|stunde)|half an hour|an hour|(eine )?halbe stunde|eine stunde)"#,
                   options: .regularExpression) != nil && !isTimeSpent(text)
    }

    private static func firstClause(_ text: String) -> String {
        text.range(of: #",\s+|\s+(and|but|und|aber|pero|y)\s+"#, options: .regularExpression).map { String(text[..<$0.lowerBound]) } ?? text
    }

    private static func namesOwnThing(_ text: String) -> Bool {
        practiceEndedEarly(text) || text.range(of: #"\b(practice|training|double[ -]?header|game|match|race|meet|tournament|exam|exams|test|gym|no weights|no equipment|keine geräte|keine hanteln|sick|ill|krank|only have|no time|keine zeit|can't train|cannot train|minutes|mins|min|\d{1,3}(?:min|mins|h)|\d h|hours?|half an hour|stunden?|trip|travel(l)?ing|spiel|turnier|rennen|wettkampf|klausur|prüfung|minuten|entrenamiento|partido|carrera|torneo|examen|minutos|gimnasio)\b"#,
                   options: .regularExpression) != nil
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
