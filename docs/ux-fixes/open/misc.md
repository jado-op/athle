# Open: Single items (27)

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

### F320 · System alert about a changed icon covers the first screen

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 0e, dead buttons · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `02cb9dc`, `02cb9dc`
- **Files:** `app/Shared/Sources/WinterIcon.swift`
- **Same finding:** F318 (closed with this one)
- **Note:** part of CH06

**From F320**
- **Screen:** Welcome and every first launch, December to February
- **Problem:** The first thing a new user sees is 'You have changed the icon for ATHLE' with OK, on top of the welcome page. They changed nothing. In the German run the text is English.
- **Solution:** Never change the icon by itself. Offer it once, from the third day, as a normal notice on Home with a button. The switch in Me stays. If it was accepted, change back only the next time the athlete touches the switch or accepts a spring notice, because iOS shows the alert on every change.
- **Text before:** Alert: You have changed the icon for "ATHLE". OK
- **Text after:** Home notice from day 3: "Snow on your ATHLE icon?" [Use it] [No thanks]. Me > Settings: "Snow icon in winter"
- **Who it hits:** Everyone who installs or first opens the app between December and February
- **Seen:** screenshot:shots/fresh/fresh-en/001, fresh-de-u16-small/001, fresh-big-dark-small/001, demo-home/demo-de/demo-twin/demo-campus-me/demo-workout first captures; code:WinterIcon.swift:15-21, called from AthleApp on the first active scene
- **Effort:** small
- **Effect:** high
- **Risk:** Fewer people will see the winter icon.
- **Moves to:** Me > Settings, switch unchanged
- **Better if:** No system alert before the first check-in

**From F318**
- **Screen:** First launch, December to February
- **Problem:** In winter, iOS shows "You have changed the icon for ATHLE" to someone who changed nothing, at the moment they first look at the app. It looks like a fault or something suspicious.
- **Solution:** Don't change the icon before setup is finished and the first seven days are over. After that, show one row on Home where the athlete chooses it. The switch in Me stays as it is. The iOS message can't be avoided when the icon changes, but then it follows the athlete's own tap.
- **Text before:** Alert on first use: "You have changed the icon for “ATHLE”." [OK]
- **Text after:** No alert in the first week. Later, once: "Snow on your app icon this winter?" [Yes] [No thanks]
- **Who it hits:** Everyone who installs between December and February
- **Seen:** screenshot:screenshot fresh/demo-campus-me/001-campus-root.jpeg (the iOS alert covers Campus in the demo run); code:AthleApp.swift:102-107 (applied whenever the app becomes active, with no onboarding check). That it hits new users on the first launch is concluded from code.
- **Effort:** small
- **Effect:** medium
- **Risk:** Fewer people will see the winter icon.
- **Moves to:** Me > Winter icon (exists)
- **Better if:** A fresh install in December shows no system alert before Home.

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

### F309 · Set a text budget and check it automatically

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Files:** `.github/workflows/check.yml`

- **Screen:** Whole app
- **Problem:** Nothing stops texts from growing again. Every new feature adds a helper sentence, and spelling mixes British and US (programme 18, program 4 in the app code).
- **Solution:** Limits: title 5 words; button 3 words or 18 characters (German 22); tile label 2 words; row subtitle 6 words; explanation 1 sentence of 15 words; 25 words before a tap; root screen 60 words, 1 dark button, 8 things to tap. The check starts from today's numbers and fails only when a file gets worse. Pick US English for the English file.
- **Text before:** No limit; 63 app texts over 25 words, 186 with a sentence over 15 words
- **Text after:** The check names the file, the text and its limit, for example: "Row subtitle: 11 words, limit 6"
- **Who it hits:** Everyone; the team
- **Seen:** code: findings/text-metrics.mjs and metrics/by-file.tsv (TeamViews 924 source words, Guidance 801, HomeView 771)
- **Effort:** medium
- **Effect:** medium
- **Risk:** Safety, consent, price and legal texts need an exemption list so nobody shortens them just to pass.
- **Better if:** Texts over 25 words fall from 63 to under 25 and stay there.

### XD02 · D2: remove "up 40 % on your four-week average"; show "This week 4 h 10 min. A usual week for you is about 3 h."

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Files:** `app/Shared/Sources/LoadCalculator.swift`
- **Note:** At once per decision 4. Dominik N15

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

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

### F012 · Parent email and consent page in the family's language

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 8, setup in 7 pages · **Kind:** server
- **Files:** `backend/src/routes/consent.js`, `backend/src/lib/webPage.js`
- **After:** NP05, NP14, CH03, CH05, CH09

- **Screen:** Parent email and consent page
- **Problem:** The app speaks seven languages, but the parent has to understand and approve in English. The text names only Sign in with Apple although Google exists.
- **Solution:** Send the app language with the request, and store and use it for the email and page, with English as the fallback. Name both sign-ins.
- **Text before:** English only; Sign in with Apple
- **Text after:** The parent reads it in the athlete's app language; 'Sign in with Apple or Google'
- **Who it hits:** Parents of under-16s in the EU, EEA and Switzerland, i.e. mostly non-English families
- **Seen:** code:backend/src/routes/consent.js:200-232; backend/src/lib/webPage.js:60 (from the first pass)
- **Effort:** medium
- **Effect:** medium
- **Risk:** This is legal text: a wrong translation matters more here than elsewhere. It may need a small database field.
- **Better if:** More requests answered within 14 days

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

### F235 · Goals in plain words, six first

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 12, the rest · **Kind:** copy
- **Files:** `app/Shared/Sources/StrugglesView.swift`, `app/Shared/Sources/ProgressModels.swift`

- **Screen:** Me > My Development Goals
- **Problem:** Fifteen choices in coach language: 'Relative strength', 'Repeated-effort fitness', 'Aerobic fitness', 'Movement quality'. The explanation only appears after you pick one.
- **Solution:** Title 'What do you want to get better at?', line 'Pick up to 3.' Six tiles with icons, the same six as the setup proposal. 'More goals' opens the other nine, each with its explanation always visible. Stored values stay the same.
- **Text before:** My Development Goals / Pick up to 3. Your training leans towards them. / Acceleration, Max speed, Agility, Strength, Relative strength, Power, Vertical jump, Repeated-effort fitness, Aerobic fitness, Mobility, Movement quality, Sport skill, Recovery habits, Confidence, Focus
- **Text after:** What do you want to get better at? / Pick up to 3. / Faster · Stronger · Jump higher · Last longer · Move better · My sport's skills / More goals: Top speed · Quick turns · Strong for my size · Power · Easy endurance · Better movement · Recovery · Confidence · Focus
- **Who it hits:** 13 to 16-year-olds, beginners
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-struggles.png; code:ProgressModels.swift:351-416
- **Effort:** small
- **Effect:** medium
- **Risk:** Experienced athletes want the exact terms: keep the precise line under each goal ('More first-step and short-sprint work').
- **Better if:** More users with at least one goal

### F284 · Reminders page: say what arrives, not what it is called

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 12, the rest · **Kind:** copy
- **Files:** `app/Shared/Sources/SettingsSheets.swift`

- **Screen:** Me > Reminders
- **Problem:** Five switches with inside names ('Game eve', 'Smart timing', 'Evening reflection'). Closing with X drops the changes silently, and a refused iPhone permission still leaves the switches saved as on.
- **Solution:** Name rows by what the athlete gets and use the sport's own word. Save at once. If permission is refused, the switch springs back and a button opens iPhone Settings. Show one sample message under the first active switch.
- **Text before:** A nudge at the right moment — never spam. / Morning check-in: Four taps to start the day / Game eve / Bedtime: In the evening message, or a silent nudge before bed / Smart timing
- **Text after:** Two a day at most. / Morning: today's plan / Evening: tomorrow's plan / The evening before a match / Bedtime: 30 minutes before, no sound / Fit my day: Later at weekends, after practice
- **Who it hits:** New users and parents looking over their shoulder
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-reminders.png and code:SettingsSheets.swift:22-46, 135-160
- **Effort:** small
- **Effect:** medium
- **Risk:** 'Morning: today's plan' is only true once the message really carries the plan. Ship them together.
- **Better if:** Nobody asks what 'Game eve' means, and switches match what really arrives.

### F338 · Skill plan appears after one tap, not three pages

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/ImproveView.swift`
- **After:** CH04

- **Screen:** Skill plans
- **Problem:** The page explains itself with a three-step graphic, then asks 'When is your next game?' even of athletes without one. It shows bars for qualities, eight exercises, and only then the plan. 'Needs vertical power and cutting' is not a child's language. The save text names a 'Today screen' that doesn't exist. There is no close button on the first page.
- **Solution:** Page 1 is only skill tiles (icon and name). A tap opens the finished plan at once, dated to the next game or 7 days ahead, and the date is a small menu at the top. Day 1 is open; other days are one line each. One fixed button. Bars, expectation and best exercises go behind 'Why these exercises?'. The free limit shows only when 1 or 0 plans are left.
- **Text before:** Improve. Extra training for the one thing you want to get better at. / What do you want to improve? / 1 Choose a skill 2 Set your game 3 Get the plan / When is your next game? / Build my plan / Saving puts each day's drills on your Today screen.
- **Text after:** Get better at a skill / [Shooting] [Dribbling] [First touch] ... then: Shooting / Ready by Sat, Dec 26 v / Day 1 today · 18 min [Start] / Day 2 Wed · 20 min ... / [Add to my days] / Added. Today's drills are on Home.
- **Who it hits:** Athletes 13-16; anyone off-season without a game
- **Seen:** code:ImproveView.swift:91-190 (menu), 300-445 (date, quality bars, 8 exercises), 447-690 (plan and save). No screenshot exists.
- **Effort:** medium
- **Effect:** high
- **Risk:** The plan is rebuilt when the date changes; keep it fixed once added, as today
- **Moves to:** Quality bars, 'What to expect' and best exercises are under 'Why these exercises?'; saved plans are on top as 'Your skills'
- **Better if:** More started plans are saved; people without a game finish the flow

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

### N082 · Skill plans: step icons look like buttons, skill icons do not fit the skill

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/misc`)
- **Package:** 12, the rest · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ImproveView.swift`

- **Problem:** The most prominent card on the page does nothing and pushes the actual choice down. The icons mislead instead of helping.
- **Fix:** Remove the step card. Use sport-specific icons, or no icons.
- **Seen:** demo-workout/069-workout-open-Skill-plans.jpeg: three round icons 'Choose a skill, Set your game, Get the plan' in a card look like buttons but are plain text in the text file. A rabbit stands for 'Shooting power' and 'Dribbling under pressure', a meditating figure for 'Shooting accuracy' and 'First touch'.
- **Severity:** minor
