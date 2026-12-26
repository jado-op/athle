# Open: Logging, history, progress (35)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/progress.md](../hooks/progress.md).

### B091 · Logging practice for a second sport overwrites the first sport's log of that day

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 1, nothing gets lost · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `34053e2`
- **Files:** `app/Shared/Sources/ProgressTabView.swift`

- **Where:** app/Shared/Sources/ProgressTabView.swift:954
- **Severity:** blocks
- **Second check:** confirmed
- **Steps:** Athlete with two sports. Today's soccer practice is logged. Open "Edit today's practice" (or the day's "Edit this practice"), tap the Basketball chip, fill it in and save.
- **What happens:** The soccer log is gone; only a basketball log exists for the day. The effort, minutes and mood of the soccer log are also carried into the basketball form.
- **Expected:** Each sport keeps its own log for the day, and switching the chip shows that sport's log or an empty form.
- **Cause:** `existing` is set only in init for the active sport. The chip changes only sportSlug and types. save() reuses existing.id, and PracticeLogStore.save filters out every log with that id, so the first sport's log is removed.
- **Fix:** As proposed. Reloading `existing` on the chip tap also makes "Delete this log" act on the sport shown.
- **First proposal (the fix above wins):** When the chip is tapped, set `existing = PracticeLogStore.log(on: DayKey.of(date), sportSlug: sport.sportSlug)` and reload all fields from it (or reset them). In save() reuse the id only when `existing?.sportSlug == sportSlug`.

### B098 · Editing a practice log silently drops data and adds invented numbers

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 1, nothing gets lost · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ProgressTabView.swift`

- **Where:** app/Shared/Sources/ProgressTabView.swift:953
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** 1) A practice was saved with a kind ("Dry land"), or has a note while the switch is on Quick Log: open it, change the mood, save. 2) A log without minutes, or a new log: open and save without touching length or effort.
- **What happens:** 1) The kind is always lost. In Quick Log the note, ratings and tired muscles are lost too. 2) The log now says 90 minutes and effort 3/5 although nobody entered that.
- **Expected:** Fields that are not shown keep their value, and nothing unsaid is saved as an answer.
- **Cause:** save() builds a new PracticeLog whose init has no kind, so kind is always lost, and a log without minutes becomes 90. Correction: logs with tired muscles or ratings open in Detailed Log, so those are lost only if the athlete switches to Quick Log; a note-only log loses its note directly in Quick Log. On a brand-new log, 90 min and effort 3 are visible presets, not silent.
- **Fix:** Start from the existing log and set only visible fields, keeping kind, note, ratings and muscles in Quick Log. Keep minutes nil when they were nil and the athlete didn't touch the stepper. Leaving effort unset on a new log is a separate design choice.
- **First proposal (the fix above wins):** Start from the existing log: `var log = existing ?? PracticeLog(…)`, set only the fields that were visible, and leave kind, note, ratings and muscles untouched in Quick Log. Make minutes optional ("not said") and write it only when set or known from the schedule. Require or mark the effort instead of presetting 3.

### B085 · The big set values stay English in every other language

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Files:** `app/Shared/Sources/LiveSet.swift`
- **Same finding:** F155 (closed with this one)
- **Note:** part of CH11

**From B085**
- **Where:** app/Shared/Sources/LiveSet.swift:37
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Set the app language to German and open an exercise with reps, or a one-side hold.
- **What happens:** The largest text on the card reads "8 reps each side · 60 kg", "0:30 each side" or "10 jumps".
- **Expected:** Translated, for example "8 Wdh. pro Seite · 60 kg".
- **Cause:** LiveSet.values uses plain interpolation. Text(String) looks up the finished sentence ("8 reps each side"), and l10n/en.json has no such keys: only " each side", "%@ of %@ jumps" and "+%@ reps" come close. An unknown key comes back in English.
- **Fix:** As proposed. LiveSet and Localization are both in the engine source list, so tr() works there; LiveSetTests expect the English text and stay valid in English.
- **First proposal (the fix above wins):** Use whole sentences with tr(): "\(reps) reps", "\(reps) reps each side", "1 rep", "1 rep each side", "\(clock) each side", "\(contacts) jumps", "1 jump". Then run l10n extract, translate and build. Already noted as B7 in w1-area-live.md, re-checked.

**From F155**
- **Screen:** Live workout: set values
- **Problem:** A German, Spanish or Japanese 13-year-old reads '8 reps each side' as the main instruction, between otherwise translated text.
- **Solution:** Return whole translated sentences with tr for each case (times, reps, each side, jumps), and do the same in DoseFormatter. Extract, translate and build together with the copy changes above.
- **Text before:** German app: '8 reps each side · 10 kg'
- **Text after:** German app: '8-mal pro Seite · 10 kg' (first 3 workouts), then '8 Wdh. pro Seite · 10 kg'
- **Who it hits:** All users not using English
- **Seen:** code:LiveSet.swift values() builds '8 reps', ' each side' and 'jumps' without tr; no '%@ reps' key in l10n/de.json (checked). Not seen on a German device
- **Effort:** small
- **Effect:** high
- **Risk:** LiveSet is covered by the harness; its expected English strings change.
- **Better if:** l10n status shows no open keys and the live screen has no English word in German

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

### B096 · Scheduled practice is missing from the strip, calendar, Edit week and tomorrow's plan until the season starts

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ProgressTabView.swift`
- **Same finding:** B155 (closed with this one)
- **Note:** part of CH20

**From B096**
- **Where:** app/Shared/Sources/ProgressTabView.swift:102
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Set a season that starts in the future (pre-season) and practice days Mon/Wed. Open Workout on a Wednesday.
- **What happens:** The card can say "Your practice is today's training. Nothing to add today." while today's tile, the calendar and Edit week show "Rest". Tomorrow's plan and the evening message leave the practice out too.
- **Expected:** A practice day the athlete entered shows everywhere, before the season as well.
- **Cause:** facts(on:) requires date >= activeSport.seasonStart for scheduled practice on every day, not just the past. PracticeSchedule.hasPractice, used by the card and the planner, has no such limit. PlanStore.days and WeekBendView.describe use the same CalendarSource, so tomorrow's plan misses it too.
- **Fix:** Apply the limit to the past only: `else if (facts.when != .past || date >= practiceFrom), PracticeSchedule.hasPractice(…)`.

**From B155**
- **Where:** app/Shared/Sources/ProgressTabView.swift:102
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Have a season start date in the future (pre-season or off-season). Set practice days Monday and Wednesday, add an extra training, or connect a team calendar. Open Workout, Edit week or the training calendar, and look at Home's Tomorrow.
- **What happens:** Those days show no practice ("Rest" or only a workout), although Home's today plan says team practice, gym days move off the practice days and the next morning asks "Yesterday's practice?".
- **Expected:** Every scheduled practice shows, the same on all screens.
- **Cause:** ProgressTabView:102 requires date >= practiceFrom, and practiceFrom is seasonStart (line 81). PracticeSchedule.hasPractice, used by Home and by the planner's alignToSchedule, has no such limit. PlanStore builds its record from CalendarSource, so Tomorrow misses the practice too. It happens only while the season start is in the future.
- **Fix:** Limit only the past: let from = min(practiceFrom, calendar.startOfDay(for: .now)); show the practice when date >= from && hasPractice. Extra trainings and practices from a calendar should show without any limit.

### B100 · Push-ups done in a workout don't appear on the push-up card when the workout closes

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/PushUpViews.swift`

- **Where:** app/Shared/Sources/PushUpViews.swift:76
- **Severity:** annoying
- **Second check:** plausible
- **Steps:** Workout tab > start a workout with push-ups > log 2 x 12 > finish. Look at the push-up card on the same tab.
- **What happens:** The card still shows the old number. It jumps by 24 plus 10 at the next "+10" tap, or updates only after switching tabs or leaving the app. The same happens after Watch taps, or after editing push-up sets in the history. From code reading: a full-screen cover closing does not normally trigger onAppear again underneath.
- **Expected:** The count and chart update as soon as the workout closes.
- **Cause:** The card holds a @State copy reloaded only in onAppear, on scenePhase active and on day change, and PushUpStore.save sends no signal. The stale count is therefore certain for Watch taps and pencil edits while the tab stays visible. After a workout it depends on whether onAppear fires again when the full-screen cover closes, which usually it does not.
- **Fix:** As proposed. The Changed notification fixes all paths, whatever onAppear does.
- **First proposal (the fix above wins):** Post a `PushUpStore.changed` notification from PushUpStore.save on the main thread and reload in the card with `.onReceive`, wrapped in withAnimation so the number rolls.

### B101 · Deleting a workout leaves its push-ups in the counter, and push-up sets added with the pencil are never counted

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/SessionHistoryView.swift`

- **Where:** app/Shared/Sources/SessionHistoryView.swift:98
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** 1) Finish a workout with 40 push-ups, then delete it in the history. 2) Open a logged workout with the pencil, "Add a set" of 15 push-ups, save.
- **What happens:** 1) The counter and chart still show the 40. 2) The counter does not move, although changing or removing an existing set does move it.
- **Expected:** The counter follows the logged sets, as it does for Undo and a discarded workout.
- **Cause:** deleteSession() never calls PushUpStore.removeWorkoutSet, while LiveSessionView.discard does (line 1520). SessionEditSheet.save() inserts new SetLogs without addWorkoutSet, while changed and removed rows do update the counter.
- **Fix:** In deleteSession(), before deleting: `for set in session.sets { PushUpStore.removeWorkoutSet(id: set.clientId) }`, and post WeeklyPlan.inputsChanged after the save. In save(), after insert: `PushUpStore.addWorkoutSet(id: set.clientId, slug: row.slug, reps: reps, setIndex: index, date: session.startedAt)`.

### B102 · Today's game stays "Still to come" after it was played and rated

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/TrainingCalendar.swift`

- **Where:** app/Shared/Sources/TrainingCalendar.swift:76
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Have a match today at 3 pm, enter the result in the evening, then tap today in the week strip or calendar.
- **What happens:** The day sheet lists the match under "Still to come" and the mark is an empty "Coming up" ring until midnight.
- **Expected:** Once a result or rating is saved, the game shows as done under "What happened".
- **Cause:** TrainingCalendar.items sets a game's state only from facts.when == .past, and Facts.games carries nothing about a saved result or rating. DayDetailSheet lists today's planned items under "Still to come".
- **Fix:** Add `played: Bool` to the Facts.games tuple, set in CalendarSource.facts from CompetitionStore.results()[game.id] != nil or an evening rating, and use `past || game.played ? .done : .planned`.

### B154 · A game without a start time shows as "12:00 AM"

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ProgressTabView.swift`
- **Note:** part of CH20

- **Where:** app/Shared/Sources/ProgressTabView.swift:107
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Add a game and leave "I know the start time" off (the default). Look at the games hub, the week strip, Edit week, the day sheet, Home on game day and the "Today" sheet.
- **What happens:** "Match · 12:00 AM · home", "Saturday, 12 Dec at 12:00 AM", "It's match day at 12:00 AM", "match at 12:00 AM". The same line goes into the plan record's reason ("12:00 AM · home · save everything for it"), which the Lock Screen card reads.
- **Expected:** Only the day, no time. Home's "Next game" row already does this.
- **Cause:** AddGameForm saves local midnight when knowsTime is false (the default). ProgressTabView:107, CompetitionViews:219, HomeView:1271 and TodayChoiceViews:69 format game.date with its time and no midnight check. PlanRecord.because puts the same detail into the plan's reason. Only gameGlance handles midnight.
- **Fix:** As proposed, and also fix HomeView:1873, which formats game.date the same way.
- **First proposal (the fix above wins):** Add GameTime.label(_ date: Date) -> String? that returns nil when hour and minute are 0. Use it in the four places and leave out the time part ("at …", "… · ") when it is nil.

### B167 · Practice times from the team calendar are missing in the week and for bedtime

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/WorkoutModes.swift`

- **Where:** app/Shared/Sources/WorkoutModes.swift:71
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Connect a team calendar with practices, for example Tuesday 4:00 to 6:00 PM or Saturday 7:00 AM. Compare Home with the week strip, the day sheet, the evening message and tonight's bedtime.
- **What happens:** Home shows "Team practice 4:00 PM" today, but the strip and day sheet show no time. The evening message leaves the time out and an early Saturday practice does not move the bedtime. A watch workout during that practice is not recognised by time.
- **Expected:** The calendar's time is used everywhere.
- **Cause:** PracticeSchedule.time(on:) reads only ExtraPractices and PracticeTimes. grep shows PracticeTimes.all is only set in DemoData. The strip and day sheet (ProgressTabView:103), the bedtime reminder (ReminderScheduler:23), the evening line and the watch-workout overlap check (HealthWorkoutInbox:452) all depend on it. Home reads the imported events separately.
- **Fix:** In PracticeSchedule.time(on:), after the extra trainings, use the first event in ScheduleStore.imported.practices(on: date) that is not cancelled and not all-day. Build PracticeTime from its start and end minutes, with start + 90 when the end is missing or on another day.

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

### N025 · Push-up chart with one day is one huge block

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** bugfix
- **Files:** `app/Shared/Sources/PushUpViews.swift`
- **Same finding:** KL08 (closed with this one)

- **Problem:** On the first day the chart shows nothing useful and looks like a graphics error.
- **Fix:** Show the chart from the second counted day, or cap the bar width and centre the date under it.
- **Seen:** 227-workout-open-Add-10-push-ups.jpeg: a single bar about two thirds of the plot width, 'Dec 22' to the left of it instead of under it.
- **Severity:** minor

### N057 · 'Nothing on this day.' directly above a check-in from that day

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 5, new Home and week · **Kind:** copy
- **Files:** `app/Shared/Sources/ProgressTabView.swift`, `app/Shared/Sources/TrainingCalendar.swift`
- **Same finding:** N064 (closed with this one)

**From N057**
- **Problem:** The empty message is wrong as soon as a check-in follows it.
- **Fix:** Say 'No training on this day.' when there is a check-in.
- **Seen:** demo-home/098 and 099, Saturday, December 5: 'Nothing on this day.', then 'Check-in, Sleep 8h 30m · energy great · soreness moderate'.
- **Severity:** minor

**From N064**
- **Problem:** The sentence contradicts the card under it. The calendar itself names the day 'Rest' (file name of the tapped day).
- **Fix:** Write 'Rest day' or 'No training on this day' when a check-in exists.
- **Seen:** demo-home/112 and 113 (Saturday, December 12): 'Nothing on this day.' followed by 'Check-in, Sleep 8h 0m · energy good · soreness moderate'.
- **Severity:** minor

### B005 · Live workout: tapping the exercise figure does nothing

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 6, first set explains itself · **Kind:** bugfix
- **Files:** `app/Shared/Sources/RigPoseView.swift`
- **Same finding:** KL04 (closed with this one)

- **Where:** app/Shared/Sources/RigPoseView.swift:73
- **Severity:** annoying
- **Second check:** plausible
- **Steps:** Start a workout with an exercise that has a figure (Reduce Motion off). Tap the figure to see how to do it.
- **What happens:** Nothing opens. Only the thin strip around the figure and the cue line at the bottom react.
- **Expected:** A tap anywhere on the figure card opens 'How to do it'.
- **Cause:** The code is as claimed. LiveSessionView.swift:473-511 is a Button whose label holds RigPoseView with detailed false, and RigPoseView.swift:72-77 always attaches contentShape plus onTapGesture and returns early when not detailed. No allowsHitTesting guards it. That the inner tap gesture beats the Button is well-known SwiftUI behaviour, but it is decided at runtime and was not run here. With Reduce Motion the other branch has no gesture and works.
- **Fix:** LiveSessionView.swift:481: add .allowsHitTesting(false) to the RigPoseView. The card's filled rectangle behind it keeps the whole Button tappable.
- **First proposal (the fix above wins):** At LiveSessionView.swift:481 add .allowsHitTesting(false) to the RigPoseView. Or in RigPoseView attach the gesture only when active: .gesture(TapGesture().onEnded { ... }, including: detailed && stills.count > 1 ? .all : .none).

### B086 · Lock Screen stays on "Rest 0:00" after the rest is over

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 6, first set explains itself · **Kind:** bugfix
- **Files:** `app/Shared/Sources/WorkoutActivity.swift`

- **Where:** app/Shared/Sources/WorkoutActivity.swift:42
- **Severity:** minor
- **Second check:** plausible
- **Steps:** Complete a set, lock the phone and wait past the end of the rest. Look at the Lock Screen or Dynamic Island.
- **What happens:** The Live Activity still says "Rest" with a timer stuck at 0:00 until the app is opened.
- **Expected:** It switches to the next set and the progress ring when the rest ends.
- **Cause:** The code matches: the end of the rest is only pushed by restTask inside the app, `rest > .now` is evaluated only when the widget is drawn, staleDate is 2 hours, and `detail` is the fixed text "Rest". The visible result depends on iOS suspending the app and not redrawing the activity, which needs a device to prove.
- **Fix:** As proposed. Make the new ContentState field optional so an activity still running from an older build can be decoded.
- **First proposal (the fix above wins):** Set `staleDate: state.restEndsAt ?? .now + 2 h`, add a nextDetail field ("Set 3 of 4") to ContentState, and in the widget show the ring and nextDetail when `context.isStale` and restEndsAt is not nil. Apply it to the Lock Screen, expanded and compact views.

### B087 · "Talk to ATHLE" says it is listening when the microphone is not allowed

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 6, first set explains itself · **Kind:** bugfix
- **Files:** `app/Shared/Sources/WorkoutVoiceListener.swift`

- **Where:** app/Shared/Sources/WorkoutVoiceListener.swift:45
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Deny the microphone or speech permission. In a workout tap ... > Talk to ATHLE, then tap it a second time.
- **What happens:** The second time only "Listening: say ..." appears for 3 s. The explanation about Settings doesn't come back, and nothing is listening.
- **Expected:** The Settings explanation every time, and "Listening" only when it really listens.
- **Cause:** The menu shows the listening note right after toggle(), whose start() runs asynchronously. On the second try status gets the same .unavailable(reason), so onChange doesn't fire and the false "Listening" note stays for 3 seconds.
- **Fix:** Setting .off and then the same .unavailable can be merged into one view update, so it isn't reliable. Give the listener an `onUnavailable: (String) -> Void` callback (like onCommand), called on every failed start, and show the reason from there. Show the "Listening: say ..." note only when status becomes .listening.
- **First proposal (the fix above wins):** Set `status = .off` at the top of start(), and in LiveSessionView show the "Listening: say ..." note from onChange when status becomes .listening instead of in the menu button.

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

### N090 · Empty new workout shows a time and a Reorder button

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 9, training without puzzles · **Kind:** bugfix
- **Files:** `app/Shared/Sources/WorkoutCustomizeViews.swift`

- **Problem:** There is nothing yet to time, swap or reorder. The real next step, 'Add an exercise', comes last.
- **Fix:** With 0 exercises show only the name and 'Add an exercise'. Bring in time, help and Reorder once there are exercises.
- **Seen:** demo-workout/078-workout-open-New-workout.jpeg: 'About 1 min · 0 exercises', help text about swapping and swiping, and 'Reorder' in full black.
- **Severity:** minor

### B010 · Health charts for daily totals: touching just right of a dot shows the next day

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HealthWidgetView.swift`

- **Where:** app/Shared/Sources/HealthWidgetView.swift:250
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** Open a daily-total chart such as Steps under the health insights. Put a finger on a day's dot and move slightly to the right.
- **What happens:** The number, date and line jump to the next day although the finger is still beside the first dot.
- **Expected:** The day whose dot is nearest to the finger is shown.
- **Cause:** HealthKitInsights uses statistics.startDate anchored at the start of the day, so day.date is midnight. The .sum marks use unit: .day, which Swift Charts draws in the middle of the day. All four lookups in HealthWidgetView.swift (card, selectedDate, rule mark, detail) take the smallest distance to midnight, so the switch happens at noon, on the dot. Touches from noon to midnight read the next day, except on the last day.
- **Fix:** Use one shared helper on HealthSeries for all four lookups. For .sum metrics compare the selection with day.date + 43,200 seconds; for .average metrics keep the present comparison.
- **First proposal (the fix above wins):** Use one shared helper for the lookup in all four places. For metric.aggregation == .sum compare with day.date.addingTimeInterval(43_200), or pick the day where Calendar.current.isDate(day.date, inSameDayAs: selected) and fall back to the nearest. Keep the present comparison for .average metrics.

### B113 · HRV in the Health cards compares one single reading with a usual made of daily averages

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HealthMetric.swift`

- **Where:** app/Shared/Sources/HealthMetric.swift:461
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** With an Apple Watch, open Twin, Extra information, How you're changing, the body and Health page, and look at Heart-rate variability later in the day.
- **What happens:** The card can say, for example, "24 ms, 38 below your usual" from one daytime reading, while the Twin's HRV widget shows a normal daily value.
- **Expected:** The same daily value everywhere, compared like with like.
- **Cause:** HealthSummary's else branch (HealthMetric ~461) sets current = series.latest for HRV, while usual is the median of the daily values before today. Only heartRate has the like-with-like branch. The tile prints the difference as "… below usual".
- **Fix:** Extend the heartRate branch at line 456 to heartRateVariability (also sensible for respiratoryRate and bloodOxygen): use todayDay.value, or the last day's average and date when today has none.

### B115 · A faster sprint is shown as "+0.20 s"

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/PerformanceViews.swift`

- **Where:** app/Shared/Sources/PerformanceViews.swift:32
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Log a sprint test of 5.00 s, then 4.80 s more than six weeks after the first one. Open the Performances page.
- **What happens:** The tile says "+0.20 s in 6 weeks" in green, which reads as slower. The list of changes says "−0.2 s" for the same test.
- **Expected:** "−0.20 s in 6 weeks" (or "0.20 s faster"), still green, the same in both places.
- **Cause:** For lower-is-better records PerformanceRecord.improvement returns old − best, which is never negative. PerformanceTile.change prefixes "+", while TwinChanges.signed uses the raw delta and gives "−0.2 s".
- **Fix:** Take the sign from the real value change: `let sign = (delta > 0) == record.higherIsBetter ? "+" : "−"`. Colour by delta > 0 instead of by the text prefix.

### B130 · Bedtimes ignore the phone's 12-hour clock

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 11, Body instead of Twin · **Kind:** bugfix
- **Files:** `app/Shared/Sources/HealthMetric.swift`

- **Where:** app/Shared/Sources/HealthMetric.swift:589
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** On an iPhone set to 12-hour time (US), open the Sleep rhythm card or a line about falling asleep.
- **What happens:** It shows "22:45", while the Twin's own reading time says "10:05 PM".
- **Expected:** "10:45 PM" on 12-hour phones.
- **Cause:** SleepSchedule.clock returns a fixed "%02d:%02d". It is used in the Sleep rhythm card (HealthWidgetView 455, 456, 480), TwinChanges:129 and TwinKnowledge:625, while the Twin's reading time uses the locale's short time.
- **Fix:** Build a Date from startOfDay plus the minutes and use date.formatted(date: .omitted, time: .shortened). Keep the fixed format only for the Linux tests.

### B099 · After editing a shared workout, "Share" still shows the old code, so friends get the old version

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** bugfix
- **Files:** `app/Shared/Sources/WorkoutCustomizeViews.swift`

- **Where:** app/Shared/Sources/WorkoutCustomizeViews.swift:590
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** My workouts > Share a workout (gets a code) > Change it: add or remove exercises > Share again and send the code.
- **What happens:** The sheet says e.g. "8 exercises" for the new version but shows the old code. Whoever opens it gets the workout as it was first shared.
- **Expected:** The code delivers the workout as it is now.
- **Cause:** The editor's draft starts from the workout and keeps shareCode, and upsert stores it. ShareWorkoutSheet.onAppear shows that code. The backend has POST, GET and DELETE for shared workouts but no update, so the code still delivers the first copy.
- **Fix:** Clear shareCode in save(_:for:) when title or items changed, and also call DELETE /shared/:code for the old one, because the server limits shared workouts per athlete. A new code needs active Pro, so an owner update route is the better long-term fix.
- **First proposal (the fix above wins):** In WorkoutTabView.save(_:for:), when title or items differ from target.workout, set `workout.shareCode = nil` before upsert so sharing creates a new code. Alternatively add an update route for the owner's existing code.

### B235 · Timed test results cannot be typed as 6:12, the keyboard has no colon

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** bugfix
- **Files:** `app/Shared/Sources/BenchmarkViews.swift`

- **Where:** app/Shared/Sources/BenchmarkViews.swift:479
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Open a timed test, for example 500 m on the rowing machine, or the 1 mile run and "I measured it another way - type it in". Tap the result field and try to type 1:45 or 6:12 as the text below suggests.
- **What happens:** The keyboard shows only digits and the decimal separator. The colon does not exist, so the format the screen asks for is impossible. Typing 6.12 is saved as 6.12 seconds.
- **Expected:** Minutes and seconds can be typed as described.
- **Cause:** entry always uses .decimalPad, which has no colon, while the hint for every seconds test says to type 6:12 and parse() accepts minutes only with a colon. The 500 m rowing test has runner .entry, so typing is its only input. 6.12 is parsed as 6.12 seconds. The only workarounds are typing total seconds or pasting.
- **Fix:** Use .keyboardType(test.unit == .seconds ? .numbersAndPunctuation : .decimalPad), or better two number fields (min and s) for tests in seconds.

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

### F082 · Practice log: three answers, nothing chosen beforehand

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/ProgressTabView.swift`
- **After:** CH04

- **Screen:** Log a practice
- **Problem:** Effort starts at 3 of 5 and is saved even if nobody touched it, so the plan reads an answer that was never given. The 'quick' version has seven questions.
- **Solution:** First page: three questions and Save. Effort starts empty. Minutes are filled in only from the schedule. All other questions move behind 'Add more'.
- **Text before:** How long? 90 min / Effort 1-5 (3 chosen) / Mood afterwards / Result: how did it go? / What kind of practice? / Enjoyed it? / Worked on
- **Text after:** 'How long?' / 'How hard?' Easy, OK, Hard, Very hard, All out / 'How did it go?' Badly to Great / [Save]. 'Add more': mood, kind, fun, what you worked on, details.
- **Who it hits:** Everyone who logs practice by hand
- **Seen:** code:ProgressTabView.swift PracticeLogSheet (hard = 3, minutes = 90, save() writes both untouched; 7 sections in the quick version)
- **Effort:** small
- **Effect:** medium
- **Risk:** Logs without effort must be treated as 'not said' by the readers of 'hard'.
- **Moves to:** Behind 'Add more' in the same form
- **Better if:** No saved log has an effort the athlete didn't tap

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

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** copy
- **Files:** `app/Shared/Sources/ProgressTabView.swift`, `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/TeamViews.swift`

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

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/TodayView.swift`, `app/Shared/Sources/SessionHistoryView.swift`
- **After:** CH04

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

### N055 · Past game days hide the result

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** bugfix
- **Files:** `app/Shared/Sources/ProgressTabView.swift`, `app/Shared/Sources/TrainingCalendar.swift`
- **Same finding:** KL16 (closed with this one)

- **Problem:** The calendar knows the game but not how it ended, and it offers a practice log instead of the game's result.
- **Fix:** Show the result in the game row, let the row open that game, and use 'Add result' when it is missing.
- **Seen:** demo-home/097 (Dec 4) and 124 (Dec 18): only 'Game, 4:00 PM · home' and 'Log a team practice on this day'. The Games hub (054) has Dec 18 as Won and Dec 4 as Won.
- **Severity:** annoying

### N065 · Practice shows 'effort 3/5 · went 4/5' without explanation

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** copy
- **Files:** `app/Shared/Sources/ProgressTabView.swift`, `app/Shared/Sources/TrainingCalendar.swift`
- **Same finding:** KL17 (closed with this one)

- **Problem:** Two bare scores with no hint which end is good. By the project notes, effort is asked as 0 to 10 in the evening and the workout check, so this is a second scale for the same thing. The line also breaks with a stray dot at the start of the second line.
- **Fix:** Use words: 'medium effort, went well', with one effort scale everywhere.
- **Seen:** demo-home/106 to 109, 116, 117, 120 to 123, for example 'Passing & first touch, Set pieces · 120 min · effort 3/5 · went 4/5'.
- **Severity:** annoying

### XD09 · D9: tired muscles leave the practice form

- **Status:** started: the code exists, continue it on the branch, don't write it again (`fix/progress`)
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/ProgressTabView.swift`
- **After:** CH04

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).
