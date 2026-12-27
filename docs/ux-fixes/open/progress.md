# Open: Logging, history, progress (11)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/progress.md](../hooks/progress.md).

### F289 · One word per thing for training

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Files:** `app/Shared/Sources/WorkoutEngine.swift`, `app/Shared/Sources/WorkoutModes.swift`, `app/Shared/Sources/SessionBuilder.swift`, `app/Shared/Sources/ExerciseProfile.swift`, `app/Shared/Sources/GymFocus.swift`, `app/Shared/Sources/WorkoutTabView.swift`
- **Note:** part of CH14

- **Screen:** Workout card, week, gym setup, live workout, calendar, reasons
- **Problem:** The first card a beginner sees says 'trunk control and injury resilience', 'Lighter load' and 'Pulling first: 34 pushing sets this week, 0 pulling.' Elsewhere there are primer, anchor, deload, downshift, conditioning, movement prep and mobility. Workout, training and session are used for the same thing (191, 399 and 196 different texts).
- **Solution:** Fixed rule: gym part = workout, team = practice, both together = training; 'session' disappears from the UI. Mobility → Stretching. Trunk → Core. Conditioning → Endurance. Primer → Quick warm-up for tomorrow's game. Anchor → Main lift. Accessory → Extra exercises. Deload week → Easier week. Load → Weight, or Lighter today. Gym development day → Gym workout. Evening downshift → Evening stretch. Official exercise names stay.
- **Text before:** Builds upper-body strength, trunk control and injury resilience · Lighter load · Pulling first: 34 pushing sets this week, 0 pulling. · Anchors, power and accessories · stop with 3–4 reps left
- **Text after:** Upper body and core. Helps protect you from injury. · Lighter today · More rows and pull-ups today: last week was mostly pushing. · Main lifts, fast strength, extra exercises · Stop when you could still do 3 more
- **Who it hits:** Beginners and ages 13-15; also non-native English readers
- **Seen:** screenshot:screenshot iPhone109ProMax-workout.png; screenshot:screenshot fresh/demo-home/028-today-open-Workout.jpeg; code: the lines listed under file
- **Effort:** medium
- **Effect:** high
- **Risk:** Reasons are built from short code phrases, so each needs a grammar check in 7 languages. Coaches and experienced lifters keep the exact terms on the detail page.
- **Moves to:** Exact terms live on the exercise detail page and in Learn.
- **Better if:** A 13-year-old can read the whole Workout card aloud and explain it.

### F080 · Push-ups as one slim row under the week

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** redesign
- **Files:** `app/Shared/Sources/PushUpViews.swift`
- **After:** CH09, CH10
- **Same finding:** F127 (closed with this one)
- **Note:** part of CH22

**From F080**
- **Screen:** Workout tab, push-up card
- **Problem:** The second black button on the page competes with Start. On day 1 a large card says 0 and pushes the week off the screen, so the app looks like a push-up counter.
- **Solution:** One row with today's number and a light +10 button, placed last. Tapping the row opens the chart, the total and -10. After +10, 'Undo' shows for 6 seconds. Hidden while sick or paused.
- **Text before:** Push-ups / Tap after every ten. / 0 today / -10 / + 10 push-ups
- **Text after:** 'Push-ups   0 today   [+10]'
- **Who it hits:** Newcomers and anyone who doesn't count push-ups
- **Seen:** screenshot:shots/iPhone109ProMax-workout.png (the card fills almost half the screen, its black button is under the tab bar). code:PushUpViews.swift:27-60 and subtitle 'Tap after every ten.'
- **Effort:** small
- **Effect:** medium
- **Risk:** The owner likes the chart and its animation; both stay, one tap away.
- **Moves to:** Chart, total and -10: tap the row
- **Better if:** The week is visible on the first screen and push-up counting doesn't drop among current users

**From F127**
- **Screen:** Workout tab, push-up card
- **Problem:** The counter is almost as large as today's workout and has a second black main button, which the floating tab bar covers in the screenshot. A newcomer may think push-ups are the daily task.
- **Solution:** One row under the week with a small +10 button. Tapping the row opens the chart, total and -10. After a tap, Undo shows for 6 seconds. The row keeps the rolling number.
- **Text before:** Push-ups / 770 since Nov 18 / 60 today / chart / Per day / -10 / + 10 push-ups
- **Text after:** 'Push-ups   60 today   [+10]'; day 1: 'Push-ups   Did ten? Tap.   [+10]'
- **Who it hits:** Newcomers
- **Seen:** screenshot:screenshot iPhone109ProMax-workout.png; code:PushUpViews.swift:28-75, WorkoutTabView.swift:163-164
- **Effort:** small
- **Effect:** medium
- **Risk:** The owner likes the visible chart; it is one tap further away.
- **Moves to:** Chart, total and -10 -> sheet behind the row
- **Better if:** One black button per screen; push-up taps don't drop.

### F098 · Say "each side" where the exercise needs both sides

- **Status:** open
- **Package:** 6, first set explains itself · **Kind:** redesign
- **Files:** `content/src/items/exercisesExtra.js`, `content/src/expand.js`, `app/Shared/Sources/LiveSet.swift`
- **After:** CH07, CH14
- **Same finding:** F146 (closed with this one)
- **Note:** part of CH05

**From F098**
- **Screen:** Live workout: work card and timed set
- **Problem:** A beginner who follows the screen literally trains one leg only. The hold clock already knows "Switch sides" but never says it for these exercises. Some of the 69 alternate sides inside the set (dead bug, A-skip) and are fine, so the list needs checking by hand.
- **Solution:** Go through the 69 items by hand. Set perSide: true where each side needs its own reps or time. The existing "each side" text and the two-sided clock then work without new UI. Add a content test: a step that says "switch sides" or "other side" without perSide fails unless the item is marked as alternating.
- **Text before:** 5 reps
- **Text after:** 5 times each side (timed: "0:30 each side", then the clock says "Switch sides.")
- **Who it hits:** Everyone, worst for first-timers
- **Seen:** screenshot:screenshot all/iPhone109ProMax-workout-live.png shows "5 reps" and no side. code: a text search over the 871 base items found 69 whose steps mention switching or the other/each side. None of the 69 has perSide, and 22 of them are timed (side-plank, copenhagen-plank, couch-stretch, pigeon-stretch). The only perSide:true in content/src is in the variant generator (expand.js:127).
- **Effort:** medium
- **Effect:** high
- **Risk:** Sessions get longer because SessionDuration doubles the time per side. Run the engine harness and the simulation suite again.
- **Better if:** No item with "switch sides" in its steps lacks perSide or an "alternating" mark.

**From F146**
- **Screen:** Live workout: set values and hold clock
- **Problem:** The very first exercise in the demo workout says '5 reps', while its steps want both sides. Someone who follows the screen literally trains one side. For timed ones such as side plank or couch stretch, the clock never says 'Switch sides'.
- **Solution:** Go through the 69 items by hand. Mark those that finish one side before the other as perSide: true. Leave the ones that alternate inside the set (dead bug, A-skip, cossack squat) and say so in the sentence ('left and right in turn'). The live screen and hold clock already handle perSide.
- **Text before:** '5 reps'; Couch Stretch '0:45'
- **Text after:** '5 times each side'; Couch Stretch '0:45 each side', then 'Switch sides', then the second side
- **Who it hits:** Everyone; newcomers notice it least
- **Seen:** code:content/src/expand.js:127 is the only perSide: true in content/src; code:content/src/items/exercisesExtra.js:1282 (World's Greatest Stretch: 'step through to the other side', dose R(2, 5), no perSide); screenshot:screenshot all/iPhone109ProMax-workout-live.png ('5 reps', no sides). Text search from the earlier run: 69 of 871 base items mention sides, none has perSide, 22 of them are timed
- **Effort:** medium
- **Effect:** high
- **Risk:** Sessions get longer once both sides are counted, so re-run the engine harness and simulation suite. Users need the new content pack.
- **Better if:** A content test fails when steps mention 'other side' without perSide or an 'alternates' mark

### F094 · Swap in two taps, without an instruction paragraph

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** redesign
- **Files:** `app/Shared/Sources/WorkoutCustomizeViews.swift`
- **After:** CH05
- **Same finding:** F161 (closed with this one)
- **Note:** part of CH18

**From F094**
- **Screen:** Workout editor and swap list
- **Problem:** The editor needs a paragraph to explain a symbol, a swipe and a mode. A swap leads through a list with up to 300 exercises and a full exercise page. The most common wish is simply 'I can't do this one'.
- **Solution:** 'Change' in the preview switches the same list into edit mode. Each row shows its dose as a tappable pill (sets, reps, rest), a 'Swap' button with the word, a remove button and a drag handle; 'Add exercise' sits at the end. Swap opens a half-height sheet with three options, each with picture and 'Use this'; tapping the picture shows how to do it. Below them: 'More options' and 'Search all exercises'. The workout name can be edited by tapping it.
- **Text before:** Tap an exercise to change its sets, reps and rest. ⇄ swaps it for another, swipe left removes it, and Reorder lets you drag them into a new order. / Good swaps / Swap in
- **Text after:** Instead of Pull-Up / Lat Pulldown [Use this] / Inverted Row [Use this] / Band Row [Use this] / More options / Search all exercises
- **Who it hits:** Newcomers and anyone in a busy gym
- **Seen:** code:WorkoutCustomizeViews.swift:75 (the instructions), code:WorkoutCustomizeViews.swift:394-408 (a swap opens a list, then a full exercise page, then 'Swap in')
- **Effort:** large
- **Effect:** medium
- **Risk:** The safety check on tap (pain, age, coach, same purpose) must run on 'Use this' too. Example names above are illustrative; the engine's own list decides.
- **Moves to:** Full library: behind 'Search all exercises' in the swap sheet.
- **Better if:** Swapping an exercise takes two taps after 'Change'.

**From F161**
- **Screen:** Workout editor and exercise picker
- **Problem:** A sentence of about 30 words explains icons and gestures. Removing relies on a hidden swipe, and swapping on an unlabelled icon. The swap list puts good swaps and up to 300 exercises in one list, and choosing one needs a detail page first. After an edit the preview loses its header, groups and why, and every row says 'You changed this workout.'
- **Solution:** 'Change' turns the preview itself into edit mode: each row shows a labelled 'Swap' button and a drag handle; tapping the row opens sets, reps and rest, with 'Remove' at the bottom of that sheet. Swipe still works. The swap sheet shows three good options with pictures and 'Use this', then 'More good swaps' and 'Search all exercises'. Tapping the picture still opens how to do it. After saving, keep the header and groups and mark only the changed rows with 'Your pick'.
- **Text before:** Tap an exercise to change its sets, reps and rest. ⇄ swaps it for another, swipe left removes it, and Reorder lets you drag them into a new order.
- **Text after:** (no paragraph) Row button: Swap. Sheet title: Instead of Pull-Up. Buttons: Use this / More good swaps / Search all exercises
- **Who it hits:** Beginners, and athletes in a busy gym with no time
- **Seen:** code:WorkoutCustomizeViews.swift:75; code:WorkoutCustomizeViews.swift:357-407 (no screenshot)
- **Effort:** large
- **Effect:** medium
- **Risk:** The safety check on tap (pain, age, coach, different purpose) must also run for 'Use this'. Keeping the groups means the edited session must carry its block data.
- **Moves to:** Remove: also inside the exercise's sets and reps sheet. Workout name: tap the title in edit mode.
- **Better if:** Swaps take two taps, and fewer edits are abandoned.

### K3 · K3: Änderung gilt für heute, "Keep this workout" als Angebot

- **Status:** open
- **Package:** 9, training without puzzles · **Kind:** redesign
- **Files:** `app/Shared/Sources/WorkoutCustomizeViews.swift`, `app/Shared/Sources/PlanCustomization.swift`
- **After:** F088

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### B115 · A faster sprint is shown as "+0.20 s"

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `29e9291`
- **Files:** `app/Shared/Sources/PerformanceViews.swift`
- **Note:** Review 2026-12-27: the tile it names is gone and PerformanceRecord.improvement has no caller. Looks obsolete, confirm.

- **Where:** app/Shared/Sources/PerformanceViews.swift:32
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Log a sprint test of 5.00 s, then 4.80 s more than six weeks after the first one. Open the Performances page.
- **What happens:** The tile says "+0.20 s in 6 weeks" in green, which reads as slower. The list of changes says "−0.2 s" for the same test.
- **Expected:** "−0.20 s in 6 weeks" (or "0.20 s faster"), still green, the same in both places.
- **Cause:** For lower-is-better records PerformanceRecord.improvement returns old − best, which is never negative. PerformanceTile.change prefixes "+", while TwinChanges.signed uses the raw delta and gives "−0.2 s".
- **Fix:** Take the sign from the real value change: `let sign = (delta > 0) == record.higherIsBetter ? "+" : "−"`. Colour by delta > 0 instead of by the text prefix.

### F081 · Month: the calendar first, everything else as rows

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/ProgressTabView.swift`
- **After:** CH04
- **Same finding:** F126, F341 (closed with this one)

**From F081**
- **Screen:** Training calendar
- **Problem:** One page mixes a calendar, a practice form starter, statistics and history, with three segment switches. Seven legend entries are needed to read the dots. 'Quick Log / Detailed Log' asks for a choice before the athlete knows what a log is, and the second choice opens the paywall.
- **Solution:** Keep the month with Month/Season/Year. Show the legend only for kinds that appear that month. Below it one list of rows. Remove the Quick/Detailed switch here; it is also in the form.
- **Text before:** Practice log / Quick Log, Detailed Log / Time, effort, mood and result. / Log today's practice / What you practised / 30 days, This season, All time / Training history
- **Text after:** Title 'Month'. Rows: 'Log a practice', 'Past workouts 24', 'What you practised', 'Muscles you trained', 'Past check-ins', 'Season review'.
- **Who it hits:** Newcomers, 13 to 15
- **Seen:** screenshot:shots/iPhone109ProMax-progress.png; code:ProgressTabView.swift:434-650
- **Effort:** medium
- **Effect:** medium
- **Risk:** Low. Siri's log-practice route must open the form directly.
- **Moves to:** Statistics and history: one tap behind their rows. Detailed Log: 'Add more' in the form.
- **Better if:** More practice logs saved from this page

**From F126**
- **Screen:** Training calendar and practice log
- **Problem:** Under the month come a Quick Log / Detailed Log choice, a big black button and further sections with their own filters. The legend explains seven signs. The log form starts at effort 3 of 5 and 90 minutes (or the scheduled length) and saves them untouched, so the plan learns an effort nobody gave. From the week strip, 'Log a team practice on this day' opens the calendar instead of the form and forgets the day.
- **Solution:** Keep the month and its Season/Year switch. The legend lists only kinds present. Below it plain rows. The form's first page has three questions with nothing chosen; the rest sits behind 'Add more'. The strip's button opens the form for that exact day.
- **Text before:** Training calendar / Practice log / Quick Log | Detailed Log / Time, effort, mood and result. / Log today's practice / What you practised / 30 days | This season | All time
- **Text after:** 'Month' / '+ Log a practice' / 'Past workouts · 24' / 'What you practised' / 'Muscles you trained' / 'Past check-ins' / 'Season review'. Form: 'How long?' 'How hard?' 'How did it go?' [Save] 'Add more'
- **Who it hits:** Everyone who logs practice
- **Seen:** screenshot:screenshot iPhone109ProMax-progress.png; code:ProgressTabView.swift:733, :737, :757, :950-965; WorkoutTabView.swift:642-645
- **Effort:** medium
- **Effect:** medium
- **Risk:** Unanswered effort needs a 'not said' value that all readers of PracticeLog accept. The paid gate on the detailed log must stay as it is, on 'Add more'.
- **Moves to:** Quick/Detailed switch -> 'Add more' in the form. Lists -> one row each on the Month page.
- **Better if:** No practice saved with an effort the athlete didn't tap.

**From F341**
- **Screen:** Training calendar and practice log
- **Problem:** One page holds a calendar, a seven-item legend, a Quick/Detailed switch, a log button, practice bars with another switch, and a history list. The largest button is 'Log a practice', although the page is called a calendar. The practice form asks up to seven things at once and presets effort 3 and 90 minutes, which can be saved untouched.
- **Solution:** Page: month, a legend with only the kinds present this month, then rows. Practice form page 1 has three questions and Save; 'Add more' opens the rest, including the Pro parts. Nothing preset. Agrees with the 'Month' proposal in the workout-tab notes.
- **Text before:** Practice log / Quick Log | Detailed Log / Time, effort, mood and result. / Log a practice / What you practised / Nothing logged yet. Log a practice and pick what you worked on.
- **Text after:** Month / calendar / + Log a practice / Past workouts 8 / What you practised / Past check-ins 20 / Season review. Form: How long? · How hard? · How did it go? [Save] Add more >
- **Who it hits:** Newcomers with an empty page; everyone logging practice
- **Seen:** screenshot:_lib1.png and shots/iPhone109ProMax-progress.png; form from code:ProgressTabView.swift:740-966
- **Effort:** medium
- **Effect:** medium
- **Risk:** Free and Pro limits of season/year view and detailed log must stay as they are
- **Moves to:** Practice bars behind 'What you practised' (row appears after 3 logs); Quick/Detailed switch inside 'Add more'
- **Better if:** Practice saved in under 15 seconds; no saved effort the athlete didn't choose

### F262 · Sharing a workout: one code, one button; opening one: straight to the workout

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/CodeSharing.swift`, `app/Shared/Sources/WorkoutCustomizeViews.swift`
- **After:** CH04

- **Screen:** Share workout, Add a workout
- **Problem:** The share page has four buttons and a footnote that prints an aos:// address. Someone who taps a friend's link first sees 'Add a workout. Got a code…?' and a filled-in code field above the workout they came for.
- **Solution:** Share: QR code, code (tap to copy), one button, the rest behind ⋯. Opened from a link: title, minutes, exercises, two buttons; no headline and no code field. Typing a code keeps the field.
- **Text before:** "Send the QR code · Send the link · Copy code · Copy app link · The link opens the app on this screen, or a web page with the code if the app isn't installed. App link: aos://workout/ABC234"
- **Text after:** [QR] "ABC234" "Tap to copy" [Send the link] ⋯. Received: "Leg day" / "32 min · 6 exercises" / list / [Start] [Save] / "Report"
- **Who it hits:** Teammates sending or receiving a workout; coaches use the same code page
- **Seen:** code:CodeSharing.swift:41-110; code:WorkoutCustomizeViews.swift:639-650
- **Effort:** small
- **Effect:** medium
- **Risk:** Low. Report must stay visible on the received workout (App Store rule 1.2).
- **Moves to:** Send as picture and Copy app link → ⋯ on the share page
- **Better if:** A received workout starts in two taps

### F268 · Say 'Pro' before the tap, not after

- **Status:** open
- **Package:** 12, the rest · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c310a7e`, `23d060f`
- **Files:** `app/Shared/Sources/ProgressTabView.swift`, `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/TeamViews.swift`
- **Note:** Done: calendar and practice form. Open: Performances, games hub, TeamViews.

- **Screen:** Training calendar, practice log, performances, games hub, team, sports
- **Problem:** Season, Year and Detailed Log look like normal switches, tapping shows an upsell and the switch jumps back. A newcomer learns that tapping things leads to a sales page.
- **Solution:** Add the quiet grey word 'Pro' after the label, with no lock and no colour, and hide it for Pro users. Limited things (own workouts, calendars, sports) show it only once the free amount is used. For the first 7 days, hide the teaser 'See what you practise least' and the recruiting block.
- **Text before:** 'Month | Season | Year', 'Quick Log | Detailed Log', 'Visualization'
- **Text after:** 'Month | Season | Year  Pro', 'Quick | Detailed  Pro', 'Visualization  Pro'
- **Who it hits:** Free users exploring in the first days
- **Seen:** screenshot:screenshot fresh/demo-home/086-progress-open-Detailed-Log.jpeg; screenshot:screenshot fresh/demo-home/077-progress-open-Year.jpeg
- **Effort:** small
- **Effect:** medium
- **Risk:** Too many tags could feel like a wall; use them only on always-Pro items.
- **Moves to:** Recruiting block: stays in Season review, shown after the first week and from age 14
- **Better if:** Fewer gate sheets closed without a choice

### F339 · Tests start with three, without 'overdue'

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/BenchmarkViews.swift`, `app/Shared/Sources/Benchmarks.swift`
- **After:** CH04

- **Screen:** Tests
- **Problem:** Day 1 shows six rows saying 'Not tested yet', each with a button and no hint which to do first, or that jump and sprint need a second person. The 10 m and 30 m sprints are the same run in two rows, and tapping 10 m ends on the 30 m result. 'Tests are overdue ... keep your progress honest' sounds like blame.
- **Solution:** Offer Jump, Push-ups and the sport's own test first, with 'Alone' or 'With a friend' and the minutes. Sprint and plank sit under 'More tests'. One sprint row saves and shows both times. The fresh-day hint moves above the tool. Neutral reminder after 8 weeks.
- **Text before:** Tests. The same few every 6-8 weeks show how far you've come. / Your first tests / Tests are overdue - It's been over 8 weeks. Test this week to keep your progress honest.
- **Text after:** Test yourself / Do them again in 6 weeks and see what changed. / Jump · with a friend · 5 min / Push-ups · alone · 2 min / Juggling · alone · 5 min / More tests > / after 8 weeks: Ready to test again?
- **Who it hits:** Newcomers; athletes training alone; anyone back after a break
- **Seen:** code:BenchmarkViews.swift:23-105 and Benchmarks.swift:88-135; SprintStopwatch saves both runs, then the card shows 30 m only (BenchmarkViews.swift, sprintStopwatch case and save). No screenshot exists.
- **Effort:** medium
- **Effect:** medium
- **Risk:** Jump can be typed in or filmed (Pro); label the alone/friend hint per tool. Times are estimates and must be tried out.
- **Moves to:** Plank and sprint under 'More tests'; 10 m and 30 m keep their own histories
- **Better if:** More new users record one test in their first two weeks

### F342 · Past workouts say what they were

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `0d402b9`
- **Files:** `app/Shared/Sources/TodayView.swift`, `app/Shared/Sources/SessionHistoryView.swift`
- **After:** CH04
- **Note:** Done: backup line. Open: SessionRow title, pencil in the list row.

- **Screen:** Past workouts and workout detail
- **Problem:** A finished ATHLE workout is listed as date, time, minutes and sets only, with the same dumbbell icon each time. Nobody can find 'my leg day last week'. Detail shows 'Backed up' on every workout and terms such as '30 contacts'.
- **Solution:** Title is what it was: the focus, else the first two exercises. Second line has the facts. Picture of the first exercise. Show the backup line only when a workout is not yet backed up. One line of sets per exercise. Move the pencil from the row into the opened workout.
- **Text before:** 42 sessions, 1890 minutes of training. / Monday, December 21 5:10 PM / 42 min · 12 sets done · Effort 7/10 [pencil]
- **Text after:** Past workouts · 42 so far / Squat, row + 4 / Mon, Dec 21 · 42 min · 12 sets · effort 7. Detail: Squat 60 kg x 8, 8, 7
- **Who it hits:** Everyone with more than a handful of workouts
- **Seen:** code:TodayView.swift:13-55, SessionHistoryView.swift:28-90 and 101-240. No screenshot exists.
- **Effort:** small
- **Effect:** medium
- **Risk:** Older workouts may lack a stored focus; the exercise names always work
- **Moves to:** Edit pencil: top right of the opened workout, where it already exists too
- **Better if:** Testers find 'last week's leg workout' in one try
