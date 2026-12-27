# Open: Single items (19)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/misc.md](../hooks/misc.md).

### DEC01 · Entscheidung 1: Zuerst Dominiks Arbeit prüfen und übernehmen

- **Status:** open
- **Package:** 0a, Dominik's corrections · **Kind:** bugfix
- **Note:** Jacob: ja. Independent review of 0f4eecb, then integrate; Campus and marketing commits reviewed apart; iPhone and Watch checks green. The shared list of today's facts (D4) is F303

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### N018 · 'Bodyweight only' athlete gets a bike workout as today's training

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:782b74c`)
- **Package:** 0b, server redeploy · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ConditioningEngine.swift`
- **After:** NP14
- **Same finding:** N044 (closed with this one)
- **Note:** reaches athletes only after the server redeploy (NP14); part of CH03

**From N018**
- **Problem:** The app promises to use only the picked equipment, then the main part needs a bike. The lead noted the bike exercise in seen-by-lead.md, but it is in neither list.
- **Fix:** Treat bike and rower as equipment in the plan. Without them choose intervals that need nothing, and change the sentence to match.
- **Seen:** 274-me-open-Equipment--Bodyweight-only.jpeg ('Your plan only ever uses what you pick here', nothing picked); 226-workout-open-View-workout-scroll1.jpeg (Bike Intervals 10 × 1 min is the only main exercise); 244-workout-open-Wednesday--Full-body---31-min text ('ends with 12 minutes of conditioning on a bike or rower').
- **Severity:** blocks

**From N044**
- **Problem:** The main exercise of the first workout needs a bike the athlete never said they have. It contradicts the promise made in setup.
- **Fix:** Treat the bike as equipment for conditioning choices and offer running or bodyweight intervals when it was not picked.
- **Seen:** 018: no equipment chosen, page promises there is always a bodyweight version; 054: 'Ausrüstung Nur Körpergewicht'; 082, 086, 091: 'Danach: Intervalle auf dem Rad'. Also in seen-by-lead.md, not in the two lists.
- **Severity:** annoying

### DEC16 · Entscheidung 16: Beim ersten Öffnen springt nichts auf

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** redesign
- **After:** CH06, XD16
- **Note:** Google only under Welcome back until the review is done

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC17 · Decision 17: clean up old copies on the server (N2)

- **Status:** open
- **Package:** 1b, old copies on the server · **Kind:** server
- **After:** NP04, NP14, XS02
- **Note:** Separate server task, only with Jacob's own go. Not part of the app work.

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### B208 · With Apple Intelligence, a pain report can vanish and removed ticks come back

- **Status:** open
- **Package:** 2, Tell ATHLE · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TellModelReader.swift`
- **Note:** partly at 0f4eecb: pain kept; removed ticks still come back

- **Where:** app/Shared/Sources/TellModelReader.swift:155
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** iPhone with Apple Intelligence: type "Why does my knee hurt? Game on Saturday." and wait a second. Also: untick a row right after typing and wait.
- **What happens:** The row "Report pain: knee" appears first, then disappears when the second reading arrives. Rows you unticked are ticked again.
- **Expected:** Pain that was read stays in the list, and unticked rows stay unticked.
- **Cause:** Proven from code for iOS 26 phones with Apple Intelligence whenever the model answers. The prompt holds only rules.statements when there are questions, and the merge loop has no .pain case (default: break), so pain read out of a question is dropped. readWithModel sets skipped = [] when the result arrives, and skipped holds row offsets.
- **Fix:** Merge pain by area: add the rules' pain only for areas that no model .pain entry covers, because !out.contains(pain) would duplicate the row when only the level differs. Do not re-add the rules' competition / examWeek / dayStatus: the model may have corrected a misread one. Store unticked rows as Set<Proposal> and keep them when the model answers.
- **First proposal (the fix above wins):** Add `case .pain where !out.contains(pain)` (and the same for competition, examWeek and dayStatus) to the merge loop. Store unticked rows as a Set of Proposal instead of row numbers and do not clear it when the model answers.

### DEC07 · Entscheidung 7: Krank heißt: nichts startet, auch kein Dehnen

- **Status:** open
- **Package:** 4, one pain page · **Kind:** bugfix
- **After:** N5, NP02
- **Note:** Dominik's gate leaves easy mobility open for "I'm ill": close it after NP02; "I feel better" one tap away

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC08 · Entscheidung 8: Schmerz überall schnell melden, neue Texte

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **After:** CH10, F251, B084, NP02
- **Note:** Tell ATHLE's new emergency sentence (c2eac8a) ships only after NP02

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC09 · Entscheidung 9: Nach Schmerz zehn Tage lang nichts schwerer

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **After:** N6, F252, NP02
- **Note:** Rule built (57a6b65). Open: lines of canon 3.3, empty weight field on days 1 to 3, "Stay at 40 kg / Use 45 kg"

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### K20 · K20: Eigene und geteilte Workouts beachten Alter und "needs a coach"

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:57a6b65`)
- **Package:** 4, one pain page · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TrainingGate.swift`, `app/Shared/Sources/ExerciseEligibility.swift`
- **Note:** Own workout on a game day stays allowed (S1)

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### B160 · Changes to a calendar game are undone without a word

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/CalendarSync.swift`
- **Note:** other solution than ours: the athlete's version wins

- **Where:** app/Shared/Sources/CalendarSync.swift:70
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Open a game that came from the team calendar, change its time, Home/Away or note and tap "Save changes". Come back after 3 hours or tap "Update now".
- **What happens:** The old time, place and note are back. The form gave no hint.
- **Expected:** The athlete's change stays, or the form says that this game follows the team calendar.
- **Cause:** applyGames overwrites date, kind, isHome and notes of the existing game whenever they differ (CalendarSync:70-73). AddGameForm never checks isImported and shows no hint.
- **Fix:** In AddGameForm, when editing and CalendarSync.isImported(game), disable the date, type, place and note fields and show "This game comes from your team calendar. Changes there show up here by themselves." Keep delete, which hides the game.

### N041 · Pigeon Stretch picture has a loose black piece under the foot

- **Status:** open
- **Package:** 6, first set explains itself · **Kind:** bugfix
- **Files:** `content/src/poses/strength.js`, `content/src/poseAssignments/exercises.js`
- **After:** NP14
- **Same finding:** KL03 (closed with this one)
- **Note:** animation pattern: also ships through animations.json (needs NP14)

- **Problem:** It looks like a drawing error, and the front foot is hard to read.
- **Fix:** Correct the front foot in this pattern (probably a sole part cut off by the floor or shadow; cause not checked) and render it again.
- **Seen:** screenshot fresh/first-en/117-firstworkout-34.jpeg: a small separate black shape below the front shoe, next to the hand; the shoe is partly covered by the hand.
- **Severity:** minor

### DEC13 · Entscheidung 13: Laufendes Workout mit klarer Anleitung

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** redesign
- **After:** CH05, CH16, CH18, NP09
- **Note:** Jacob looks at the page (NP09)

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC14 · Entscheidung 14: "Zu leicht" darf das Gewicht einmal erhöhen

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `270e52e`
- **After:** CH17, NP06
- **Note:** New protection: new and alone = no bar over the body

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### XR01 · New to strength training and alone: no bar over the body

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ExerciseEligibility.swift`
- **After:** NP06
- **Note:** DEC14 second half; after NP06

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC04 · Entscheidung 4: Erst das Wort, dann die Zahl

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **After:** CH13, CH12, XD02, XD03
- **Note:** D1: percent stays on the Recovery page and in Full; D2: ratio line goes at once

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC10 · Entscheidung 10: Twin wird "Body": der Test entscheidet

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **After:** CH23, NP01
- **Note:** Once, before anybody builds

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### XD03 · D2: replace the twin's hidden 1.5-times load rule

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TwinAnalysis.swift`
- **Note:** Changes training: only after a simulation

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC11 · Entscheidung 11: Lockeres Laufen beendet den Tag nicht mehr

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `270e52e`
- **After:** F038, CH04
- **Note:** Last, after simulations; the form becomes a message with the pain question first

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F343 · Season review in three short steps

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/SeasonReview.swift`
- **After:** CH04

- **Screen:** Season review
- **Problem:** One long scroll mixes numbers, two chip lists, two text fields, past seasons, a PDF, a recruiting form and a legal paragraph. In mid-season it asks 'What did you learn this season?'.
- **Solution:** Step 1 your numbers, step 2 the two chip questions, step 3 the two text questions with Skip, then Save and 'Share'. Before the season ends the row is called 'Your season so far' and opens numbers and sharing first; the questions stay reachable.
- **Text before:** Season review / Soccer · what it was like for you. / ... / Your answers are private: only you see them, and they're never in the PDF. A season counts as a success when you stayed healthy and want to carry on - not only when you won.
- **Text after:** Your season: 9 workouts · 6 h · 8 practices [Next] / What did you enjoy? What was too much? Only you see your answers. [Next] / What did you learn? What's next? [Skip] [Save] / Share: PDF for a coach or parent · Recruiting profile
- **Who it hits:** All athletes at season end; younger ones give up at the empty text fields
- **Seen:** screenshot:screenshot all/iPhone109ProMax-home-seasonReview.png; rest from code:SeasonReview.swift:98-300
- **Effort:** medium
- **Effect:** low
- **Risk:** Answers typed but not saved must survive going back a step
- **Moves to:** PDF and recruiting profile on the last page, and directly from 'Your season so far'
- **Better if:** More started reviews are saved
