# Open: Workout tab and week (9)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/workouttab.md](../hooks/workouttab.md).

### B090 · With a head injury or sick day set, every other workout on the tab can still be started

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:57a6b65`)
- **Package:** 0c, pain, head, illness · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `615db55`, `4e1820c`, `4abf669`
- **Files:** `app/Shared/Sources/WorkoutTabView.swift`
- **Same finding:** F075, N5 (closed with this one)
- **Note:** Dominik's N5; easy mobility stays open for "I'm ill" until decision 7

**From B090**
- **Where:** app/Shared/Sources/WorkoutTabView.swift:276
- **Severity:** blocks
- **Second check:** confirmed
- **Steps:** Set the day to head injury or sick. Open Workout. The card says "Rest today". Scroll to "Other workouts" and tap Gym > Start, or After practice / Travel / Mobility > Start, or start one of My workouts.
- **What happens:** A full session is built and starts. For a head injury the card itself only says "Rest today" and "Recovery is part of the plan." The doctor sentence is hidden behind "Why this?".
- **Expected:** While training is paused nothing can be started, and the card says in plain sight that training is paused until a doctor clears it.
- **Cause:** session(for:), the tiles, myWorkoutCard and GymSetupView have no status check. TodayEngine.workout/session and SessionPlanner.decide never look at .sick/.concussion (trainingDay uses status only for travelling), and LiveSessionView has no guard at start. Only todaysPick and skillPlanDays check. With no mode the card prints "Recovery is part of the plan.", and the doctor sentence is behind "Why this?".
- **Fix:** Add `private var paused: Bool { status == .sick || status == .concussion }`. Return nil from session(for:) when paused, hide or disable the tiles, Gym and the My workouts Start button, and return early in GymSetupView. In recommendedCard show recommendation.reason instead of "Recovery is part of the plan." when paused, with the title "Training paused" for .concussion.

**From F075**
- **Screen:** Workout tab, Other workouts
- **Problem:** The card pauses training, but the Gym, After-practice and No-equipment tiles, My workouts and the push-up button below it stay live. The app says both stop and go.
- **Solution:** While the status is sick or head injury, replace everything under the today card with the week only. Hide the workout tiles, the push-up row and the Start buttons in My workouts. Add the same check once in TodayEngine.session so no other screen can get around it.
- **Text before:** Rest today / Recovery is part of the plan. Then: Other workouts, Gym day, Travel workout, + 10 push-ups
- **Text after:** Sick: 'Rest up. No training until you feel better.' Link: 'I'm better'. Head injury: 'Training is paused. Until a doctor clears you.' Button: 'What to do now' (Safety). No workouts offered below.
- **Who it hits:** Every athlete who is sick or paused after a head knock
- **Seen:** code:WorkoutTabView.swift:317-330 and 755-790 have no status check; code:TodayEngine.swift:202-262 uses the status only for travel/holiday; GymSetupView has no check; only skill drills are held back (code:WorkoutTabView.swift:735). Not run on a device.
- **Effort:** small
- **Effect:** high
- **Risk:** Low. Coach workouts and the Watch need the same check.
- **Moves to:** The tiles come back when the status ends
- **Better if:** No workout can be started from any screen while the status is sick or paused

### F037 · Head injury and pain in the workout check: same words as the evening

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 0c, pain, head, illness · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `b1ece1b`
- **Files:** `app/Shared/Sources/WorkoutCheckSheet.swift`, `app/Shared/Sources/HealthWorkoutInbox.swift`, `app/Shared/Sources/MindsetViews.swift`
- **Same finding:** F137 (closed with this one)

**From F037**
- **Screen:** Workout check, pain and done pages
- **Problem:** Choosing the head pauses all training, but the check only says tomorrow stays lighter. The pain level is preset to "Quite a bit". The X on this page means later, so chosen pain areas are not saved.
- **Solution:** Use one shared pain view for check-in, evening and workout check, including the head-knock note and pause text. Start the level empty and enable Save when area and level are both set. Save pain once both are answered, also on close.
- **Text before:** Stop that movement and get it checked. Tomorrow's plan stays lighter.
- **Text after:** Head: "Training is paused until a doctor clears you. Tell a parent or coach now."
  Other: "Stop that movement and get it checked. Tomorrow's plan stays lighter."
- **Who it hits:** Anyone hurt, especially after a head knock
- **Seen:** code:WorkoutCheckSheet.swift:40,302-317,513,561; code:HealthWorkoutInbox.swift:537-548; code:MindsetViews.swift:243-253
- **Effort:** small
- **Effect:** high
- **Risk:** Safety path: keep the existing store calls and the pause exactly as they are.
- **Better if:** Every head report shows the pause text; no preset level

**From F137**
- **Screen:** Workout check, pain page and done page
- **Problem:** Picking the head here pauses all training, but the page only says tomorrow stays lighter. The pain level is already filled in for the athlete. Closing with X drops the areas they tapped.
- **Solution:** Use the evening's pain content as one shared view: the head note and the pause text when the head is picked, no preset level, Save active after area and level. Save pain as soon as both are answered, also when closed with X. Safety behaviour itself stays unchanged.
- **Text before:** Stop that movement and get it checked. Tomorrow's plan stays lighter.
- **Text after:** Head picked: Training pauses when you go on, until a doctor clears you. You lift the pause in the Safety Center.
  Other areas: Stop that movement and get it checked. Tomorrow's plan stays lighter.
  Done page after a head report: Training is paused until a doctor clears you. Tell a parent or coach today.
- **Who it hits:** Anyone hurt in a workout, critical for head knocks
- **Seen:** code:WorkoutCheckSheet.swift:40 (painLevel preset to .some), 302-318 (X means later, one general sentence); code:HealthWorkoutInbox.swift:537-548 (head pauses training); code:MindsetViews.swift:262-275
- **Effort:** small
- **Effect:** high
- **Risk:** Safety path: test it with every area and with an already open pain report.
- **Better if:** Every head report shows the pause text, and no pain answer is lost

### CH22 · Änderung 22: Workout-Seite: die ganze Woche sichtbar

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f23c1ae`
- **Files:** `app/Shared/Sources/WorkoutTabView.swift`, `app/Shared/Sources/PushUpViews.swift`
- **After:** CH04, F077, F079, F080, F091, N083

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F079 · Three plain rows instead of five sections

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f23c1ae`
- **Files:** `app/Shared/Sources/WorkoutTabView.swift`
- **After:** CH09, CH10
- **Same finding:** F124 (closed with this one)
- **Note:** part of CH22

**From F079**
- **Screen:** Workout tab, below the week
- **Problem:** Other workouts, Build and explore, Your body, My workouts and Your plan are five headings with about 12 entry points. On day 1 they include a large empty body and an empty My workouts with two buttons. Nothing tells a newcomer that all of it is optional.
- **Solution:** Three rows under the week, and plan settings behind a gear in the page bar. 'My workouts' appears once one exists; until then 'Make your own workout' is the last entry in the first row's sheet.
- **Text before:** Other workouts / Build and explore: Skill plans, Exercise library / Your body / My workouts / Your plan: Gym days and length
- **Text after:** 'Train something else' (Gym, After practice, Stretching, No equipment, Get better at a skill) / 'My workouts' / 'Exercises'. Gear: 'Gym days'.
- **Who it hits:** Newcomers; also shortens the page for everyone
- **Seen:** code:WorkoutTabView.swift:147-168 (section order), 750-800, 930-1065. The lower half has no screenshot.
- **Effort:** medium
- **Effect:** high
- **Risk:** Regular users of a tile need one more tap. After 3 weeks, put the kind they use most first in the sheet.
- **Moves to:** Skill plans: Train something else. Exercise library: Exercises. Your body: Month > Muscles you trained (the Twin has its own body map). Gym days and 'Back to my first plan': gear. Workouts you changed: My workouts.
- **Better if:** The page fits in about one scroll, and more people open a second workout type

**From F124**
- **Screen:** Workout tab, below the week
- **Problem:** Other workouts, Build and explore, body map, My workouts and Your plan all compete at the same size. On day 1 two of them are empty: a large grey body with 'No workouts logged yet. Log one and your body map fills in here.' and My workouts with only two buttons.
- **Solution:** Three rows: 'Train something else', 'My workouts' (appears once one exists), 'Exercises'. 'Train something else' opens a sheet with five rows, each with icon, name and minutes. Plan settings become a gear at the top right.
- **Text before:** Other workouts: After-practice workout, Gym development day, Mobility & movement prep, Travel workout / Build and explore: Skill plans, Exercise library / body map / My workouts / Your plan: Gym days and length
- **Text after:** 'Train something else >' with 'Gym · pick what and how long', 'After practice · 15 min', 'Stretching · 10 min', 'No equipment · 15 min', 'Get better at a skill', last row 'Make your own workout'; 'My workouts >'; 'Exercises >'
- **Who it hits:** Newcomers; also experienced athletes hunting for one thing
- **Seen:** code:WorkoutTabView.swift:169-173, :754-800, :946-1008, :1026-1067; MuscleTraining.swift:282. No screenshot of this part exists.
- **Effort:** medium
- **Effect:** high
- **Risk:** Experienced users lose one-tap access to the gym sheet. Offset: after 3 weeks show a focus and length chip on the Today card.
- **Moves to:** Skill plans and Add with a code -> Train something else (code entry also in My workouts). Body map -> Month > Muscles you trained, and the Twin. Gym days, length and Back to my first plan -> gear. Workouts you changed -> My workouts.
- **Better if:** The tab fits about one scroll on a Pro Max; no empty section on day 1.

### F128 · Plain names for workouts

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `f23c1ae`
- **Files:** `app/Shared/Sources/WorkoutTabView.swift`, `app/Shared/Sources/ImproveView.swift`, `l10n/de.json`

- **Screen:** Workout tab, gym sheet, week
- **Problem:** A 13-year-old does not know 'mobility', 'deload', 'trunk control', 'injury resilience' or 'anti-twist'. 'You pick' means the app picks, but reads as the opposite, also in German ('Du wählst'). Three texts name a 'Today screen' that does not exist.
- **Solution:** Rename once, everywhere, including Watch and calendar, then retranslate all languages.
- **Text before:** You pick / Mobility & movement prep / Gym development day / Game-eve primer / Travel workout / Train as planned instead / Skill plans / Anti-arch, anti-twist, carries / trunk control / injury resilience / your Today screen
- **Text after:** ATHLE picks (German: ATHLE wählt) / Stretching / Gym workout / Quick warm-up for tomorrow's game / No-equipment workout / Do the full version / Get better at a skill / Planks and carries / core / stay injury-free / Home
- **Who it hits:** Under-16s, never-trained, German users
- **Seen:** screenshot:screenshot iPhone109ProMax-workout.png and shots/all/iPhone109ProMax-workout-gym.png; code:WorkoutTabView.swift:613, ImproveView.swift:236, :465, :489; l10n/de.json:6954
- **Effort:** small
- **Effect:** medium
- **Risk:** All language files change together. 'Stay injury-free' must not read as a promise; use it only as the aim of a block.
- **Better if:** No help questions about what a workout name means.

### F034 · Effort in words first, the 0-10 grid on request

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/checkin2`)
- **Package:** 6, first set explains itself · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `b1ece1b`
- **Files:** `app/Shared/Sources/WorkoutCheckSheet.swift`, `app/Shared/Sources/WorkoutTagging.swift`, `app/Shared/Sources/Mindset.swift`
- **After:** CH07, CH14
- **Same finding:** F133 (closed with this one)
- **Note:** canon words: Very easy, Easy, Medium, Hard, As hard as I can = 2, 3, 5, 7, 9

**From F034**
- **Screen:** Effort scale (evening and workout check)
- **Problem:** Eleven unlabelled tiles, a small dot and a sentence explaining the dot. A 13-year-old cannot tell 5 from 6. The app also contradicts itself: 7 is called "Very hard" on the effort scale but maps to "Hard" for the day.
- **Solution:** For the first 14 days, and always in the foundation stage, show five rows that store 2, 4, 6, 8 and 10. The link "Pick an exact number" opens today's grid and is remembered. The watch estimate becomes a small label on the matching row and is never preselected. Use the same words everywhere.
- **Text before:** Pick a number / 0 is rest, 10 is the hardest you can go / Your heart rate suggests about 6 (the dot). How it felt decides.
- **Text after:** Easy: could chat the whole time
  Medium: short sentences
  Hard: only a few words   (your watch says this)
  Very hard: close to my limit
  All out: nothing left
  Pick an exact number
- **Who it hits:** Under-16s, beginners, first two weeks
- **Seen:** screenshot:screenshot all/iPhone109ProMax-home-workoutCheck.png; screenshot:screenshot all/iPhone109ProMax-home-workoutCheckDone.png; code:WorkoutCheckSheet.swift:831; code:WorkoutTagging.swift:62; code:Mindset.swift:52-59
- **Effort:** medium
- **Effect:** high
- **Risk:** Coarser effort data early on. The stored 0-10 value stays compatible.
- **Better if:** Less time on the effort page, fewer Ask me later taps

**From F133**
- **Screen:** Effort scale in the evening and the workout check
- **Problem:** Eleven number tiles, 'Pick a number', a small dot and a sentence explaining the dot. A 13-year-old cannot tell a 6 from a 7. The words also disagree inside the app: 7 is shown as 'Very hard' but counted one step lower.
- **Solution:** Five rows, each with a short example. They store 2, 4, 6, 8 and 10, so the load maths still works. Below them, a quiet link 'Pick an exact number' opens today's 0-10 grid and the choice is remembered. If the watch has an estimate, the matching row says 'your watch says' and is never preselected. Performance-stage athletes may start on the grid. Use one word table for both the label and the calculation.
- **Text before:** Pick a number
  0 is rest, 10 is the hardest you can go
  0 1 2 3 4 5 6 7 8 9 10
  Your heart rate suggests about 6 (the dot). How it felt decides.
- **Text after:** Easy: could chat the whole time
  Medium: short sentences
  Hard: only a few words · your watch says
  Very hard: close to my limit
  All out: nothing left
  Pick an exact number
- **Who it hits:** Newcomers, younger and less experienced athletes
- **Seen:** screenshot:screenshot all/iPhone109ProMax-home-workoutCheck.png; screenshot:screenshot all/iPhone109ProMax-home-workoutCheckDone.png (7 = Very hard); code:Mindset.swift:52-59 (6 and 7 map to 3, only 8 and up to very hard)
- **Effort:** medium
- **Effect:** high
- **Risk:** Coarser values for athletes who stay on words. Odd numbers appear only through the grid or the watch.
- **Moves to:** The 0-10 grid sits behind 'Pick an exact number' on the same page
- **Better if:** Less time on the effort page and fewer closes there

### F312 · Never look back to before the athlete joined

- **Status:** open
- **Package:** 7, first workout that fits · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `7eff2c4`, `f23c1ae`, `737302b`, `676dbeb`
- **Files:** `app/Shared/Sources/TwinKnowledgeStore.swift`, `app/Shared/Sources/PracticeRoutine.swift`, `app/Shared/Sources/SeasonReview.swift`, `app/Shared/Sources/WorkoutTabView.swift`, `app/Shared/Sources/GymFocus.swift`, `app/Shared/Sources/TwinAnalysis.swift`
- **Note:** part of CH03

- **Screen:** Twin letter, Home practice question, Home season review, Workout week strip, gym advice
- **Problem:** A new athlete can be told things about a time ATHLE never saw. Someone who joins on 5 December gets a November letter. Setting practice days on day one brings up "Yesterday's practice" at once. Someone who joins just after their season gets a season review. The strip shows "Rest / Nothing logged" for days before the install.
- **Solution:** Use one joined date: the account's creation day, or the oldest own entry if that is earlier. Every sentence about the past asks it first. The monthly letter appears only if the athlete was here for at least 14 days of that month. Practice is asked about only for days after joining. The season review needs at least 3 weeks of own data in that season. Strip days before joining show only the date and can't be tapped. "Not trained in two weeks" needs 14 days of history. The weeks count is left out below one full week.
- **Text before:** "November: what I learned about you" / "Nothing new I can say for sure yet — I'd rather wait than guess."; "Upper body not trained in two weeks"; "1 week of your data"
- **Text after:** No letter, no practice question and no season review until there is something to look back on. Gym advice on day one: "Upper body today · everything is fresh".
- **Who it hits:** New athletes in their first two weeks, and anyone joining in the first ten days of a month
- **Seen:** code:TwinKnowledgeStore.swift:217-229 (monthly letter has no join check); code:PracticeRoutine.swift:65-70 (no join check); code:SeasonReview.swift:30-35 (due from 7 days before to 30 days after the season's end, no data check); code:WorkoutTabView.swift:691 ("Nothing logged"); code:GymFocus.swift:451-452; code:TwinAnalysis.swift:341 (weeks is at least 1). Not run.
- **Effort:** small
- **Effect:** high
- **Risk:** Someone on a new phone must not count as new, so use the server's creation date. A manual way to the season review stays under Workout > Training calendar.
- **Moves to:** Season review stays in Workout > Training calendar and in search.
- **Better if:** With a fresh account on any date, no text mentions a day before the joined date.

### F088 · Ask whether a change is for today or for good

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1287b61`, `af32fc4`, `737302b`
- **Files:** `app/Shared/Sources/WorkoutTabView.swift`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/PlanCustomization.swift`
- **After:** CH05
- **Same finding:** F159 (closed with this one)
- **Note:** part of CH15

**From F088**
- **Screen:** Workout editor, on save
- **Problem:** The same button has different effects. After practice, mobility, travel and gym days opened from the week are replaced permanently, so ATHLE stops building them. Edits from Home or to today's engine-built gym session count for one start. The preview never says which. One swap because a machine was taken can freeze that workout for good.
- **Solution:** After the checkmark, a small dialog: 'Keep this change?' with 'Just today' first and 'Every time' second. 'Just today' returns to the preview with the change and Start ready. 'Every time' uses today's permanent save. A permanently changed workout shows 'Your version · Reset' under its title. An edited preview keeps its groups and header instead of printing 'You changed this workout.' under every row.
- **Text before:** Edit exercises > checkmark > (silent: once or for good). Every row: 'You changed this workout.'
- **Text after:** Keep this change? / Just today / Every time. Under the title when permanent: Your version · Reset
- **Who it hits:** Everyone who swaps an exercise; newcomers won't notice their plan stopped adapting
- **Seen:** code:WorkoutTabView.swift:874 (with a slot the edit is saved for good), HomeView.swift:2421 (without one it counts for this start only)
- **Effort:** medium
- **Effect:** high
- **Risk:** One extra tap on save. The owner's note says plan slots save; this adds a choice, and saving for good stays available. Existing saved versions must stay as they are.
- **Moves to:** 'Back to the app's version' stays in the editor and also appears as 'Reset' under the title.
- **Better if:** Fewer permanent versions saved by accident, and the plan still changes the day after a swap.

**From F159**
- **Screen:** Edit exercises
- **Problem:** The same 'Edit exercises' button has different effects. From Home it changes only this start. From a planned gym day, after practice, mobility or travel in the Workout tab it saves a permanent version, and the engine stops building that workout. Nothing says so beforehand; the only hint appears later, next to 'Back to the app's version'.
- **Solution:** After Done, whenever the workout belongs to a plan slot, ask one question with 'Just today' as the default. 'Just today' edits this start only. 'Every time' saves the slot as now and says how to undo it. Behave the same from Home and the Workout tab. Own saved workouts keep saving directly, with no question.
- **Text before:** (no message; the change is saved for good)
- **Text after:** Keep this change? / Just today / Every time: ATHLE will stop changing this workout. You can switch back in Workout → Your plan.
- **Who it hits:** Anyone who swaps one exercise because a machine is taken
- **Seen:** code:WorkoutTabView.swift:923-928; code:HomeView.swift:2411; code:WorkoutCustomizeViews.swift:123-125
- **Effort:** medium
- **Effect:** high
- **Risk:** One more tap after editing. Existing permanent edits must stay as they are.
- **Better if:** Fewer resets with 'Back to the app's version'.

### N076 · 'Lighter' and 'Normal' are the same workout

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1287b61`, `af32fc4`, `737302b`
- **Files:** `app/Shared/Sources/PlanViews.swift`, `app/Shared/Sources/HomeView.swift`
- **Note:** part of CH15

- **Problem:** The athlete taps 'Train as planned instead' and only one word changes. The switch feels broken, and neither version explains what is lighter.
- **Fix:** Show what changes ('2 sets instead of 3', 'stop with 3-4 reps left') next to the switch, and hide the switch when both versions have the same sets and minutes.
- **Seen:** demo-workout/029 (preview while the card says 'Lighter') and demo-workout/057 (preview after 'Train as planned instead', card says 'Normal'): the text files are identical. Both cards show 11 min, 6 exercises, 2 sets of 6 reps. The only visible difference is 'Easier today: stop each set with 3-4 reps left' in the lighter card's exercise list (018).
- **Severity:** annoying
