# Open: Training engine (8)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/engine.md](../hooks/engine.md).

### B245 · "Your run yesterday…" becomes "Dein gelaufen yesterday war hart für die Beine – bereit tomorrow"

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Files:** `app/Shared/Sources/GymFocus.swift`

- **Where:** app/Shared/Sources/GymFocus.swift:283
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** German app. Do a hard run or ride of 30+ minutes yesterday (from Apple Health), then open the gym setup or "Why this plan?".
- **What happens:** "Dein gelaufen yesterday war hart für die Beine – bereit tomorrow". For a ride: "Dein gefahren yesterday…".
- **Expected:** "Dein Lauf gestern war hart für die Beine – morgen wieder bereit".
- **Cause:** LegCardio.noun lowercases the activity ("Run" to "run", "Ride" to "ride"). Those keys hold the verb forms "gelaufen" and "gefahren". "yesterday", "today" and "tomorrow" have no key, while the template "Your %@ %@ was hard on the legs — ready %@" does. The result is exactly the quoted sentence. PlanExplanation 217 has the same pattern. BodyScores 205 and TwinReadings 237 leak only "tomorrow" or "in 2 days".
- **Fix:** Once run/ride are nouns (see the race fix), write whole tr sentences per case (yesterday or N days ago, ready tomorrow or in N days) in GymFocus 274 and 283, PlanExplanation 217, BodyScores 205 and TwinReadings 237. Then extract, translate and build.
- **First proposal (the fix above wins):** Return tr-able nouns from LegCardio.noun that do not collide with the verb keys ("easy run"-style unique keys or "run (noun)"). Write whole sentences per case: left == 1 ? tr("Your \(noun) yesterday was hard on the legs — ready tomorrow") : tr("… ready in \(left) days"). Add translations.

### CH14 · Änderung 14: Die 25 schwersten Texte neu

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `ece8fbb`, `503f5ec`
- **Files:** `app/Shared/Sources/PlanExplanation.swift`, `app/Shared/Sources/SessionBuilder.swift`, `app/Shared/Sources/BodyScoresViews.swift`
- **After:** F084, F105, F289, F306, N037, N083
- **Note:** F089 and F157 (Why?) ship in package 9

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F288 · Fix the labels that say the opposite or lead nowhere

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** copy
- **Files:** `app/Shared/Sources/GymFocus.swift`, `app/Shared/Sources/GymSetupView.swift`, `app/Shared/Sources/TwinAnalysis.swift`, `app/Shared/Sources/PaywallView.swift`, `app/Shared/Sources/BodyScoresViews.swift`, `app/Shared/Sources/LiveSessionView.swift`, `app/Shared/Sources/AcademyHomeView.swift`

- **Screen:** Gym setup, Body page, paywall, workout menu
- **Problem:** 'You pick' labels the choice ATHLE made, right above 'Or choose yourself'. An insight sends people to 'Academy → Performances → Tests' and the paywall promises 'the Academy', but no tab has that name. 'Improvements' also contains declines (Twin area notes, B3). 'Talk to ATHLE' is a typing page in one place and the microphone in another, and the typing page then titles itself 'Tell ATHLE'.
- **Solution:** Correct the labels now, independent of any rename. Give every direction in a text a button that opens the place.
- **Text before:** You pick / Test your sprint (Academy → Performances → Tests) so the twin can see whether the strength carries into speed. / Always free: … the Academy, teams. / Improvements / Talk to ATHLE (typing and microphone)
- **Text after:** ATHLE's pick / Test your sprint to see if you got faster too. [Add a sprint test] / Always free: … your body page, teams. / Biggest changes / Tell ATHLE (typing), Use your voice (microphone)
- **Who it hits:** All users
- **Seen:** screenshot:screenshot all/iPhone109ProMax-workout-gym.png; screenshot:screenshot fresh/demo-home/022-today-open-Twin-scroll1.jpeg; code: the lines listed under file
- **Effort:** small
- **Effect:** high
- **Risk:** The paywall sentence must still list exactly what is free.
- **Better if:** No visible text names a place that doesn't exist.

### N056 · Body text says chest and shoulders were not trained in four weeks, despite 770 push-ups

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `616a074`
- **Files:** `app/Shared/Sources/MuscleTraining.swift`, `app/Shared/Sources/GymFocus.swift`

- **Problem:** Three statements on one tab contradict each other, so the athlete cannot trust the body map.
- **Fix:** Count push-ups in this sentence, or say 'in logged workouts, push-ups not included'.
- **Seen:** demo-home/031: 'Chest, shoulders and 4 more haven't been trained in four weeks'. The same tab shows '770 since Dec 1, 60 today' (029) and '34 pushing sets this week' (012).
- **Severity:** annoying

### N083 · Workout card says upper body was not trained for two weeks, next to 34 pushing sets this week and 770 push-ups

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `616a074`
- **Files:** `app/Shared/Sources/MuscleTraining.swift`, `app/Shared/Sources/GymFocus.swift`
- **Note:** partly at 0f4eecb: says "No upper-body workout in two weeks"; body page still ignores push-ups; part of CH14; part of CH22

- **Problem:** The same screen contradicts itself for an athlete with real data. F091/F162 cover missing data and gym setup reasons, not push-ups. The body page also ignores the push-ups. Seen in several earlier notes, but not in either list as its own item.
- **Fix:** When push-ups or pushing sets exist, say 'No upper-body workout in two weeks, only push-ups' or show just the pulling reason. On the body page, count push-ups or say that they are not included.
- **Seen:** demo-de/012-today-open-Workout.jpeg: 'Oberkörper seit zwei Wochen nicht trainiert … 34 Drücksätze diese Woche'. demo-de/013: push-up card '60 today', '770 since 1. Dez.'. demo-workout/077: Chest, Shoulders, Arms 0 %, 'haven't been trained in four weeks'.
- **Severity:** annoying

### B220 · After finishing a "Something light" workout every screen still offers it

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `676dbeb`
- **Files:** `app/Shared/Sources/TodayEngine.swift`

- **Where:** app/Shared/Sources/TodayEngine.swift:495
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Tap the day chip on Home, choose "Something light" and save. Start the mobility workout on the iPhone, finish it and go back to Home.
- **What happens:** Home still says "Today: 15 min of training" with Start training, and the Workout door says "15 min today". The Workout card, Watch and widget still offer it. Today's strip tile shows the workout as planned and the mobility as done.
- **Expected:** The day's workout counts as done everywhere.
- **Cause:** todaysPick returns .mobility for .light without .gym, workoutKind maps it to .mobility, and TodayEngine.workoutDone and HomeView.workoutDoneToday both exclude mobility. TodayPlan gets workoutPlanned true and workoutDone false. TrainingCalendar.items drops the plan only when a non-mobility workout is done, so the day shows both.
- **Fix:** As proposed: one shared workoutDone that counts a finished mobility session when today's answer is .light without .gym, used by Home, and plannedWorkout nil for today in CalendarSource.facts when it is true.
- **First proposal (the fix above wins):** In workoutDone, also count a finished mobility session when today's answer is .light without .gym (the mobility session is then the plan). Let HomeView.workoutDoneToday use the same function. In CalendarSource.facts leave plannedWorkout nil for today when workoutDone is true.

### CH03 · Änderung 3: Ein erstes Workout, das passt

- **Status:** open
- **Package:** 7, first workout that fits · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `ece8fbb`
- **Files:** `app/Shared/Sources/TodayEngine.swift`, `app/Shared/Sources/SessionBuilder.swift`, `app/Shared/Sources/ConditioningEngine.swift`
- **After:** CH07, N018, F311, F312

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### K17 · K17: Neue Namen: ATHLE's pick, Change your week, Goals, Tell ATHLE

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** copy
- **Files:** `app/Shared/Sources/GymFocus.swift`, `app/Shared/Sources/WorkoutTabView.swift`, `app/Shared/Sources/TellView.swift`
- **After:** F093, F073, F078
- **Note:** "Goals" page text ships in package 12 (F235); the names can go earlier

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).
