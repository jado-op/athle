# Open: Talk to ATHLE (6)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/tell.md](../hooks/tell.md).

### B191 · "We won't..." is read as a win

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:c2eac8a`)
- **Package:** 2, Tell ATHLE · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1a401d1`
- **Files:** `app/Shared/Sources/TellParser.swift`

- **Where:** app/Shared/Sources/TellParser.swift:1003
- **Severity:** blocks
- **Second check:** confirmed
- **Steps:** Open Tell ATHLE and type "We won't have practice on Friday" (or "We won't play the match on Saturday").
- **What happens:** It proposes "Result: Won", dated last Friday, and also "Fri · Team practice" switched ON. Apply creates a won game in Competitions and adds a practice.
- **Expected:** It proposes no team practice on Friday (or the match taken off), and no result.
- **Cause:** Proven by reading, not run. tokens() (1085 area, alphanumerics only) gives won + t. gameOutcome's guard has 'will' but not won't; 'we' satisfies team, so it returns win. The date is moved back to last Friday by pastDay. practiceChange matches 'have practice on' and returns true; report is false, so practice ON is proposed. TellSpelling keeps the word (won and won't are known) and the lexicon does not translate it.
- **Fix:** In gameOutcome return nil when sentence.contains("won't"). Do not put "won't" in a containsAny list: a key without a space is compared with tokens and can never match ("wont" is already turned into "won't" by the alias list). In practiceChange, before the on list, return false for "won't have practice", "don't have practice", "not have practice", "kein training". Add parser tests.
- **First proposal (the fix above wins):** In gameOutcome, return nil when the sentence contains "won't" or "wont", or keep apostrophes inside tokens. In practiceChange, return false before the "on" list when the sentence contains "won't have practice", "don't have practice", "not have practice" or "kein training". Add parser tests.

### B193 · "No game on Saturday" adds a game on Saturday

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:c2eac8a`)
- **Package:** 2, Tell ATHLE · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TellParser.swift`

- **Where:** app/Shared/Sources/TellParser.swift:1022
- **Severity:** blocks
- **Second check:** confirmed
- **Steps:** Type "No game this Saturday" or "Kein Spiel am Samstag".
- **What happens:** The proposal is "Add a game · Sat". Apply creates it and the week tapers for a game that does not exist.
- **Expected:** It offers to remove the stored game, or says there is no game that day.
- **Cause:** competitionWord returns .game, cancelWords (built in and lexicon v3) contain no 'no game' / 'kein spiel', gameOutcome is nil and there is no other negation check, so .competition is appended for the found day.
- **Fix:** In competitionCancelled also return true for \b(no|not|don't have an?|kein|keine|keinen)\s+(\w+\s+)?(game|match|race|meet|tournament|spiel|turnier|rennen|wettkampf)\b. Also show a line when no competition is stored that day, because TellView.changes() drops competitionOff silently in that case. Add tests.
- **First proposal (the fix above wins):** In competitionCancelled also return true for a negation in front of a competition word: regex `\b(no|not|don't have an?|kein|keine|keinen)\s+(\w+\s+)?(game|match|race|meet|tournament|spiel|turnier|rennen|wettkampf)\b`. Add tests.

### B210 · Siri words are ignored while Tell ATHLE is open and show up later

- **Status:** open
- **Package:** 2, Tell ATHLE · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `0fbe125`, `53234f0`
- **Files:** `app/Shared/Sources/TellView.swift`

- **Where:** app/Shared/Sources/TellView.swift:58
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Open Tell ATHLE from Home, leave the app, then say "Tell ATHLE" to Siri with a sentence.
- **What happens:** The app opens with the old, unchanged sheet. The Siri sentence appears the next time Tell ATHLE is opened, perhaps days later.
- **Expected:** The sentence is in the field right away.
- **Cause:** TellIntent stores the text and the route. Home takes the route on scenePhase .active and sets showingTell = true, which is already true, so there is no new onAppear, and TellView reads takeTellText only there. The text stays in UserDefaults without a time and fills the next empty Tell sheet.
- **Fix:** In TellView also listen for scenePhase == .active and IntentRoute.didChange and call takeTellText there, adding it on a new line if text is already present. Save the time with the text and ignore it after about 10 minutes.

### B215 · Starters and confirm rows stay English in other languages

- **Status:** open
- **Package:** 2, Tell ATHLE · **Kind:** l10n
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `0fbe125`, `a7be558`
- **Files:** `app/Shared/Sources/TellView.swift`
- **Same finding:** F191 (closed with this one)

**From B215**
- **Where:** app/Shared/Sources/TellView.swift:141
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Set the app to German, open Tell ATHLE, tap the first starter, or tell about a hard practice and apply.
- **What happens:** The field fills with "Did a workout today: ". Rows read "Hard practice · today", "Legs very tired · yesterday", "Sa. 26. Dez. · Team practice". After removing a game, the done screen repeats the "remove" wording instead of "removed".
- **Expected:** All of it in the chosen language.
- **Cause:** text = item.2 is assigned raw. Single-day practice / sick rows, fatigue, training, workout and result rows are joined strings that are not keys. relative() returns 'today' / 'yesterday', which have no entry in de.json. In German 'Remove the %@ · %@' becomes '%@ entfernen · %@', so replacing 'Remove the' does nothing and the done screen repeats the remove wording.
- **Fix:** Use tr(item.2), but first make the parser read the translations. German 'Das Teamtraining heute war brutal' is not read as a report today, because 'teamtraining' is not in the session or trainingReport lists; add it (and the other languages' starters) with a test. Wrap each part of the joined titles and relative() in tr(), add tr("Removed the \(kind) · \(day)"), then run l10n extract, translate and build.
- **First proposal (the fix above wins):** Use `text = tr(item.2)` and wrap each part in tr(), including relative(). Give the removed game its own sentence, tr("Removed the \(kind) · \(day)"). Then run l10n extract, translate the new keys and build. Check that the parser reads the translated starters.

**From F191**
- **Screen:** Tell ATHLE, starters, confirm rows, done
- **Problem:** A German athlete taps "Ein Workout gemacht" and the box fills with "Did a workout today: ". Rows such as "Hard practice · today" or "Legs very tired · today" stay English, because the joined sentence is not a translation key.
- **Solution:** Use tr() for the inserted text and build every row with one tr sentence. Add the missing keys, then extract, translate and build. Check that each translated starter is read correctly by the parser in all 7 languages.
- **Text before:** Did a workout today: (in the German app)
- **Text after:** Heute ein Workout gemacht: 
- **Who it hits:** Everyone not using English
- **Seen:** code:TellView.swift:141 (`text = item.2` without tr), :495-563 (rows joined outside tr), :566-570 ("today", "yesterday"). l10n/de.json has "Did a workout today: " but no entry for "today", "yesterday" or "No training".
- **Effort:** small
- **Effect:** high
- **Risk:** A translated starter could be misread by the parser. Add one harness case per language and starter.
- **Better if:** No English words in a German walk through Tell.

### F306 · Rewrite the 25 longest and hardest app texts

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Files:** `app/Shared/Sources/TellView.swift`, `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/PlanExplanation.swift`
- **Note:** part of CH14

- **Screen:** Whole app
- **Problem:** The worst text is one 45-word sentence shown when Tell ATHLE understood nothing. Plan reasons use coach language: "training age", "full intent", "max testing".
- **Solution:** Use the 25 finished texts in the notes. Detail goes behind "More" or a button. Every privacy and deletion fact is kept.
- **Text before:** Tell works with days and what happens on them: games, practice and what it was like, how your body feels, workouts you did, the equipment and time you have, the season, pain, exams, being sick or away, and what you want to get better at.
- **Text after:** Try one of these: [Game on Saturday] [My legs are tired] [Exams next week]. Tapping one fills the field.
- **Who it hits:** 13-15 year olds and beginners most
- **Seen:** code:TellView.swift:333, MeView.swift:316, PlanExplanation.swift:48, 102, 212, 220, 298; script findings/text-metrics.mjs
- **Effort:** small
- **Effect:** high
- **Risk:** All six other languages need new translations of the same 25 keys.
- **Moves to:** What Tell ATHLE understands: Me > Help. Counting rules, encryption and sources: behind "More" or "How this works" on the same screen.
- **Better if:** 25 texts go from 897 to 361 words; none has a sentence over 20 words.

### CH10 · Änderung 10: "Something hurts" auf Home, Body und Workout

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `cfda6cf`, `9b1fe7b`, `f54ea8f`, `3be245b`
- **Files:** `app/Shared/Sources/DailyLoop.swift`, `app/Shared/Sources/TellView.swift`, `app/Shared/Sources/LiveSessionView.swift`
- **After:** NP02, NP03, F189, F244, F245, F246, F247, F248, F249, B058
- **Note:** One page for all doors; ships only after NP02

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).
