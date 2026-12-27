# Open: Check-in and evening (15)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/checkin2.md](../hooks/checkin2.md).

### CH09 · Änderung 9: Zwei Sicherheitsfragen, Check-in mit 3 Seiten

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Files:** `app/Shared/Sources/CheckInCard.swift`
- **After:** NP02, F055, F056, B067, B065, B068, F060, F061, F063, B056, N027

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### DEC06 · Entscheidung 6: Zwei Sicherheitsfragen vor dem Workout, Check-in auf 3 Seiten

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `cfda6cf`, `3824be3`, `9b1fe7b`, `3be245b`
- **After:** CH09, NP02
- **Note:** Every door, also the Watch; cannot be skipped

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F055 · First check-in: 3 pages instead of 8, safety first

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Files:** `app/Shared/Sources/CheckInCard.swift`
- **Note:** part of CH09

- **Screen:** Morning check-in, mornings 1-3
- **Problem:** A newcomer gets 8 separate pages (9 with pain), each needing a tap plus Next: about 16 taps for a promised '30-second check-in'. Pain, the most important question, comes sixth. Each page is mostly empty.
- **Solution:** Three pages that fit without scrolling. A tap still only selects; Next or Save moves on. Page 1 'Anything wrong today?': 'Does anything hurt?' with 'Not normal sore muscles.' [No] [Yes], and 'Are you sick, or told to rest?' [No] [Not sure] [Yes]. Yes to pain opens the existing 'Where does it hurt?' page. Page 2 'How did you sleep?': 'How long' [<6 h] [6-7] [7-8] [8-9] [9+] and Not sure, or '7 h 40 min · Apple Health' when known; 'How well' [Badly] [OK] [Good] [Great]. Page 3 'How do you feel?': Energy [Low] [OK] [Good] [Great], Sore muscles [None] [A little] [Sore] [Very], Stress [None] [A little] [A lot] [Too much], button Save. Follow-up questions stay in front when due; a legs follow-up replaces Sore muscles. At large text sizes each row becomes today's one-column list.
- **Text before:** What's on today? / How long did you sleep? / How well did you sleep? / How is your energy? / How sore are you? / Any pain or discomfort? / Are you ill, or told to hold back? / How do you feel today? (8 pages)
- **Text after:** Anything wrong today? / How did you sleep? / How do you feel? (3 pages, 7 answers, about 11 taps including Done)
- **Who it hits:** Every new user on the first three mornings, especially 13-15 year olds
- **Seen:** code:CheckInCard.swift:142-161 (steps), :550-565 (Next after every tap); style of one page seen in screenshot:shots/all/iPhone109ProMax-home-checkIn.png (short flow)
- **Effort:** medium
- **Effect:** high
- **Risk:** Denser pages could be tapped through faster. Both safety answers stay explicit, unselected and required. Four short labels per row must be checked in German and Japanese.
- **Moves to:** 'What's on today?' becomes a row on the result page ('Today: Practice at 4:00 PM · Change') with the same picker; still on Home's day sheet too
- **Better if:** Most first check-ins are finished, in a median under 40 seconds

### F060 · 'Something's different' becomes 2 pages

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Files:** `app/Shared/Sources/CheckInCard.swift`
- **Note:** part of CH09

- **Screen:** Short check-in (from the 4th answered morning)
- **Problem:** One small change ('slept badly') costs five pages: pain, ill, what's different, sleep quality, result. Without Apple Health there is one more for sleep hours. The final button changes between 'Nothing else — save' and 'Next'.
- **Solution:** Page 1 is the same 'Anything wrong today?' page as on day 1. Page 2 'What's different?' with 'The rest stays as usual.' and chips Sleep · Energy · Sore muscles · Stress · Today's plan. Tapping a chip opens its answer row directly underneath, with the usual marked and nothing picked. The button is always 'Save' and is disabled while an opened row is unanswered. If the watch shows body signs, Energy is already open with its note.
- **Text before:** What's different this morning? · Tap what changed. Everything else stays as your usual. · Nothing else — save
- **Text after:** What's different? · The rest stays as usual. · Save
- **Who it hits:** Returning users on a slightly unusual day
- **Seen:** code:CheckInCard.swift:142-156, :569-592; screenshot:shots/all/iPhone109ProMax-home-checkIn.png (first page)
- **Effort:** medium
- **Effect:** medium
- **Risk:** The page grows when several chips are open and may need scrolling. Per-item 'assumed usual' marking must stay as it is.
- **Better if:** One change takes two pages plus the result

### K14 · K14: Ein-Tipp-Morgen zählen zu den sieben für Recovery

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ReadinessEngine.swift`, `app/Shared/Sources/CheckInStore.swift`
- **After:** F065
- **Note:** Simulation first; never into the spread

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### N027 · Check-in answers 'Moderate' soreness and 'Stressed' with 'You're feeling good'

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/CheckInCard.swift`
- **Note:** part of CH09

- **Problem:** The result contradicts what the athlete just entered (sleep and energy were Good). The listed cases (B067, F057) cover illness only.
- **Fix:** Say what was heard: 'Normal day. A bit sore and stressed, but nothing that changes the plan.' Use 'feeling good' only when no answer is on the worse side.
- **Seen:** first-en/067 (Moderate soreness), 073 (Stressed), 074 (Normal, 'You're feeling good — train as planned.')
- **Severity:** annoying

### F043 · Shorter practice cards with honest buttons

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** copy
- **Files:** `app/Shared/Sources/PracticeCards.swift`

- **Screen:** Home, practice cards
- **Problem:** Three lines of text for a one-tap answer, and "Not quite" does not say what it does.
- **Solution:** Make the title the question and name each action on its button. Behaviour is unchanged.
- **Text before:** Yesterday's practice / It was on your schedule. How was it? ... Practice on Tuesday and Thursday? You've logged it there most weeks. Say yes and your gym days plan around it. Yes / Not quite / No
- **Text after:** Practice yesterday?  [Normal] [Hard] [Didn't go]
  Practice every Tuesday and Thursday?  [Add to schedule] [Change days] [No]
- **Who it hits:** Everyone with a schedule or a routine
- **Seen:** code:PracticeCards.swift:52-55,86-94
- **Effort:** small
- **Effect:** low
- **Risk:** Longer button labels in German and French need a wrap check.
- **Better if:** Higher answer rate on both cards

### CH24 · Änderung 24: Der Abend fragt, was du gemacht hast

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`, `app/Shared/Sources/Mindset.swift`
- **After:** CH09, F018, F032, F033, F036

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F032 · Ask "What did you do today?" when the app knows nothing

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** CH09
- **Same finding:** F131 (closed with this one)
- **Note:** part of CH24

**From F032**
- **Screen:** Evening reflection, first page
- **Problem:** The practice page only appears when the schedule has practice that day. A new user without a schedule who trained with the team is asked only about the body and cannot say they had practice.
- **Solution:** Show a new first page only when no practice, game or workout is known. It has multi-select rows and Next. Practice adds the practice page and saves the day's PracticeLog. Game opens add-game with today set, then rates it. My own workout asks effort, with "Add details" leading to Tell ATHLE. Rest day goes straight to the body page. Skip today stays.
- **Text before:** How did your body feel?
- **Text after:** What did you do today?
  [Practice] [Game] [My own workout] [Rest day]
  Next · Skip today
- **Who it hits:** New users, anyone with an irregular schedule
- **Seen:** code:MindsetViews.swift:186-211; code:HomeView.swift:125-142
- **Effort:** medium
- **Effect:** high
- **Risk:** One more page on empty days. Game and practice words must come from SportLanguage.
- **Better if:** More evenings with a practice saved among users without a schedule

**From F131**
- **Screen:** Evening reflection, first page
- **Problem:** Without a schedule, a saved game or a logged workout, the evening is one question about the body. A new athlete who had practice cannot say so here, so the plan learns nothing.
- **Solution:** Only when no practice, game or workout is known for the day, open with 'What did you do today?'. Four rows, several can be ticked, then Next. Practice adds the practice page and saves a PracticeLog. Game opens add-game with today filled in, then the game page. My own workout asks how hard it was and links 'Add details' to Tell ATHLE. Rest day goes to the body page and unticks the others. Never shown when the day is already known.
- **Text before:** How did your body feel?
- **Text after:** What did you do today?
  Practice
  Game
  My own workout
  Rest day
  [Next]
- **Who it hits:** New users in the first days, and anyone who skipped the schedule
- **Seen:** code:MindsetViews.swift:186-211 (practice page only if practiceToday, game page only if gameToRate, otherwise only the body question)
- **Effort:** medium
- **Effect:** high
- **Risk:** One more page on days with no known activity. Use the sport's own words (race, training). A told workout must not be counted twice when Health delivers it later.
- **Moves to:** Nothing moves
- **Better if:** More first-week evenings contain a practice, game or workout

### F033 · One page per practice or game instead of two or three

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`
- **After:** CH09
- **Same finding:** F132 (closed with this one)
- **Note:** part of CH24

**From F033**
- **Screen:** Evening reflection, practice and game
- **Problem:** Practice is split into how it went and how hard it was. A game is split into played, rating and effort. A Sunday with both is 8 questions plus an optional pain page. The screenshot shows the first page leaves its lower 40 percent empty.
- **Solution:** Use one page with two blocks. Block 1 has four chips (Poor, Okay, Good, Great) with a quiet "Didn't go". Block 2 is the effort question. Minutes become one line with Change. The practice-kind switch stays on top. For team games, "Did you play?" is on top and the rest appears under it. Next activates when both blocks are answered. Nothing auto-continues.
- **Text before:** Page 1: How did practice go? Page 2: How hard was practice? Think of the whole practice, not just the end.
- **Text after:** Practice
  How did it go?  Poor · Okay · Good · Great   (Didn't go)
  How hard was it?  Easy · Medium · Hard · Very hard · All out
  90 min, from your schedule · Change
  [Next]
- **Who it hits:** Everyone, most of all tired athletes on game days
- **Seen:** code:MindsetViews.swift:186-211,268-306,415-440; screenshot:screenshot all/iPhone109ProMax-home-reflection.png
- **Effort:** medium
- **Effect:** high
- **Risk:** Large text sizes need scrolling. Chips must wrap in German.
- **Better if:** Practice evenings drop from 4 questions to 3 pages or fewer; more are finished

**From F132**
- **Screen:** Evening reflection, practice and game
- **Problem:** 'How did practice go?' leaves more than a third of the page empty, and a second page then asks how hard it was. A Sunday with a game and practice reaches 8 questions, plus a pain page if needed.
- **Solution:** One page titled 'Practice' with two blocks: 'How did it go?' as four chips with a quiet 'Didn't go', then 'How hard was it?'. Minutes become one line, tap to change. 'Didn't go' hides the lower block. Next appears when both are answered. Game works the same, and team sports get 'Did you play?' on top. The practice-kind switch stays at the top of the page.
- **Text before:** Page 1: How did practice go? Poor / Okay / Good / Great / Didn't go
  Page 2: How hard was practice? Think of the whole practice, not just the end. / Pick a number / About 90 min
- **Text after:** Practice
  How did it go?  Poor · Okay · Good · Great
  Didn't go
  How hard was it?  Easy · Medium · Hard · Very hard · All out
  90 min, from your schedule · Change
  [Next]
- **Who it hits:** Everyone, especially in-season athletes
- **Seen:** screenshot:screenshot all/iPhone109ProMax-home-reflection.png; code:MindsetViews.swift:190-198, 278-315, 418-440
- **Effort:** medium
- **Effect:** high
- **Risk:** Must fit small phones and large text: chips wrap or stack and the page scrolls. There is still no auto-continue, so the 2026-12-13 decision holds.
- **Moves to:** Minutes −/+ sit behind 'Change' on the same page
- **Better if:** A practice evening is 3 question pages plus done instead of 4 plus done, and more evenings are finished

### F035 · Save every answer at once and let the evening be reopened

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`
- **After:** CH09
- **Same finding:** F134 (closed with this one)

**From F035**
- **Screen:** Evening reflection
- **Problem:** Everything except pain is saved only at the end, so closing on page 4 loses the earlier answers. Effort and next-week pages have no Next until answered, and Skip exists only on the first page. After saving, Home offers no way back in.
- **Solution:** Save answered items on every Next and on close. Mark the evening finished only at the end, so it can be resumed. Add a quiet Skip to every page except pain. After finishing, show a small Home row that reopens it with the answers filled in.
- **Text before:** Skip today (first page only); closing discards the answers
- **Text after:** Skip on every page except pain. Home, after saving: "Today's reflection · Edit"
- **Who it hits:** Everyone who gets interrupted or mis-taps
- **Seen:** code:MindsetViews.swift:306,315,408-413,605-615,670-715
- **Effort:** medium
- **Effect:** high
- **Risk:** Repeated saves must stay idempotent (the fatigue event and practice log already guard against this). Plan rebuild should run once, on close.
- **Better if:** Fewer abandoned evenings; partial answers present

**From F134**
- **Screen:** Evening reflection, closing and reopening
- **Problem:** Closing on page 3 or 4 loses every answer except pain. The effort and next-week pages have no Next until answered and no skip. After saving, no visible way back in was found on Home, only search or the reminder.
- **Solution:** Write the answers on every Next and on close. Mark the evening finished only at the end. Reopening continues at the first unanswered page. Every page except pain gets a quiet 'Skip', which stores 'not said'. After saving, Home's quiet list shows one row until 05:00.
- **Text before:** (X closes and the answers are lost; no row on Home after saving)
- **Text after:** Page footer: Skip
  Home row after closing early: Today's reflection · Finish
  Home row after saving: Today's reflection · Edit
- **Who it hits:** Everyone, most of all tired or interrupted athletes
- **Seen:** code:MindsetViews.swift:601-613 (only pain is saved early), 670-690 (all else in save() at the end), 306, 316, 421 (no Next until answered), 402-410 (Skip today on the first page only)
- **Effort:** medium
- **Effect:** high
- **Risk:** Partial evenings must not trigger the twin line, the insight or the 'done' reminder state. Saving repeatedly must not add duplicate fatigue events (save() already guards this).
- **Moves to:** Editing an evening: Home's quiet list
- **Better if:** No answers lost on close, and part-finished evenings get finished

### F036 · Stop claiming "harder than usual" on the first evening

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ReflectionInsight.swift`
- **Same finding:** F135 (closed with this one)
- **Note:** part of CH24

**From F036**
- **Screen:** Evening reflection, done page
- **Problem:** With no earlier evenings, usual.isEmpty counts as harder than usual. A first-ever "Very hard" after practice therefore claims a comparison that does not exist. The text also says tomorrow's session was changed without checking that one exists.
- **Solution:** With fewer than 5 earlier evenings, make no comparison. With 5 or more, compare with the athlete's own median. Say "lighter" only when the saved plan for tomorrow really changed.
- **Text before:** Practice felt harder than usual today. Tomorrow's supplemental session has been adjusted.
- **Text after:** No history: "Hard day. We'll keep tomorrow in mind."
  With history: "Harder than your usual. Tomorrow is planned with that in mind."
  Plan changed: "Tomorrow is lighter: Legs, 25 min."
- **Who it hits:** New users
- **Seen:** code:ReflectionInsight.swift:20-25
- **Effort:** small
- **Effect:** high
- **Risk:** Low. Text and one condition; the plan must be rebuilt before the last variant is shown.
- **Better if:** No comparison sentence before 5 evenings exist

**From F135**
- **Screen:** Evening reflection, done page
- **Problem:** On the first practice evening, 'very hard' produces 'harder than usual' although nothing is known yet. It also states that tomorrow's session was adjusted without checking whether there is one. 'Supplemental session' is not a word a 13-year-old uses.
- **Solution:** With fewer than 5 earlier rated evenings, say only that the day was hard. From 5 on, compare with the athlete's own median. Say 'Tomorrow is lighter' only when the saved plan really changed.
- **Text before:** Practice felt harder than usual today. Tomorrow's supplemental session has been adjusted.
  Today felt very hard. Tomorrow's session is lighter, so the hard work turns into fitness.
- **Text after:** New: Hard day. We'll keep that in mind for tomorrow.
  With history: Harder than your usual.
  Only if the plan changed: Tomorrow is lighter.
- **Who it hits:** New users, on the evening that should build trust
- **Seen:** code:ReflectionInsight.swift:17-23 ('usual.isEmpty ||' counts as harder)
- **Effort:** small
- **Effect:** high
- **Risk:** The new plan must be rebuilt before the sentence is chosen.
- **Better if:** No comparison sentence appears before 5 rated evenings

### F040 · Done pages that say what happens next

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`
- **After:** CH09
- **Same finding:** F140 (closed with this one)

**From F040**
- **Screen:** Evening done page and workout check done page
- **Problem:** The evening's last page has only an X and a vague sentence. The workout page shows "Core: Ready now" right after core was trained, and a twin row that asks for nothing.
- **Solution:** Evening: show tomorrow's plan from PlanStore and a Done button. Workout: list only body parts that still need rest, then Done.
- **Text before:** Day done. Your answers shape tomorrow's plan. / Ready for hard work again: Legs Saturday, Core Ready now / In your twin: Body map and weekly training updated
- **Text after:** Evening: "Done for today." Tomorrow: Legs · 40 min [Done]
  Workout: "Saved." Legs: go easy until Saturday [Done]
- **Who it hits:** Everyone
- **Seen:** code:MindsetViews.swift:334-342; screenshot:screenshot all/iPhone109ProMax-home-workoutCheckDone.png
- **Effort:** small
- **Effect:** medium
- **Risk:** Rebuild the plan before showing tomorrow. Hide the line when no plan exists.
- **Moves to:** Twin update: visible on the Twin tab as today
- **Better if:** Users can say what tomorrow brings

**From F140**
- **Screen:** Evening done page and workout check done page
- **Problem:** The evening's last page has no button, only X, and says 'Your answers shape tomorrow's plan' without showing tomorrow. The workout page lists 'Core: Ready now' right after core was trained and a twin row that asks for nothing.
- **Solution:** Evening: a short title, tomorrow's plan from PlanStore and a Done button; pain and head messages keep their place above it. Workout: one line per part that still needs rest, and Done. Hide parts that are ready.
- **Text before:** Day done. Your answers shape tomorrow's plan.
  Saved. Here's what it changes now. / Ready for hard work again: Legs Saturday, Core Ready now / In your twin: Body map and weekly training updated
- **Text after:** Done for today.
  Tomorrow: Legs · 40 min
  [Done]
  
  Saved.
  Legs: go easy until Saturday
  [Done]
- **Who it hits:** Everyone, most of all newcomers who don't know the twin
- **Seen:** screenshot:screenshot all/iPhone109ProMax-home-workoutCheckDone.png; code:MindsetViews.swift:335-372 (buttonTitle nil)
- **Effort:** small
- **Effect:** medium
- **Risk:** The plan must be rebuilt before tomorrow is shown. If there is no current record, leave the line out.
- **Moves to:** Body map and weekly training stay on the Twin page
- **Better if:** The athlete can say what tomorrow is after the evening

### F041 · One small reflection question instead of 18 chips

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`, `app/Shared/Sources/Mindset.swift`
- **After:** CH09
- **Same finding:** F139 (closed with this one)

**From F041**
- **Screen:** Evening reflection, went well / to improve
- **Problem:** Nine abstract areas appear twice on one page (Decisions, Communication, Recovery). That is a lot to read for an optional step.
- **Solution:** For the first 10 evenings and the foundation stage, show one text field with chips behind "Need ideas?" and "Add what went well" as a link. Later, open went-well by default for athletes who finish most evenings. Clearer labels, same stored keys.
- **Text before:** Effort, Focus, Technique, Speed, Strength, Decisions, Communication, Confidence, Recovery (twice)
- **Text after:** One thing for next time? [text field]
  Need ideas? · + Add what went well · Skip
  Labels: Good choices, Talking to teammates (team sports), Rest
- **Who it hits:** Under-16s, first 10 evenings
- **Seen:** code:MindsetViews.swift:205-208; code:Mindset.swift:60
- **Effort:** small
- **Effect:** medium
- **Risk:** Fewer area ticks early, so repeated-strength messages come later.
- **Moves to:** Chips: behind Need ideas? on the same page
- **Better if:** More evenings with at least one improvement noted

**From F139**
- **Screen:** Evening reflection, went well / to improve
- **Problem:** Eighteen chips plus text fields at the end of the evening. 'Decisions', 'Communication' and 'Recovery' are abstract for a 13-year-old.
- **Solution:** For the first 10 evenings, and always in the foundation stage, show one text field with the chips behind 'Need ideas?'. 'What went well?' opens with one tap. Later, or when it has been used often, both blocks are open. Change only the visible labels and keep the stored keys. Show 'Talking to teammates' only in team sports.
- **Text before:** Effort, Focus, Technique, Speed, Strength, Decisions, Communication, Confidence, Recovery (twice)
- **Text after:** One thing for next time?
  Call for the ball earlier (optional)
  Need ideas?
  + Add what went well
  Labels: Good choices · Talking to teammates · Rest
- **Who it hits:** Younger athletes and the first two weeks
- **Seen:** code:MindsetViews.swift:206-209; code:Mindset.swift:60 (nine areas, offered twice)
- **Effort:** small
- **Effect:** medium
- **Risk:** Fewer 'went well' answers early on. The labels need translating in all languages.
- **Moves to:** 'Went well' chips: '+ Add what went well' on the same page
- **Better if:** More evenings with at least one own line

### K6 · K6: Abends eine Seite pro Training, Notizen hinter einer Zeile, sonntags vorn

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 10, Campus and evening · **Kind:** redesign
- **Files:** `app/Shared/Sources/MindsetViews.swift`
- **After:** F033, F041

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).
