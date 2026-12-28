# Open: Live workout (7)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/live.md](../hooks/live.md).

### N6 · Dominik N6: weights can go up on an area that eases back in after pain

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:57a6b65`)
- **Package:** 0c, pain, head, illness · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4abf669`
- **Files:** `app/Shared/Sources/ProgressionEngine.swift`, `app/Shared/Sources/LiveSessionView.swift`, `app/Shared/Sources/TodayEngine.swift`
- **Note:** Not N006. Plain lines for days 1 to 10 are DEC09

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F244 · Chest pain gets the same prompt as a sore knee

- **Status:** open
- **Package:** 0d, safety texts · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `9a76ca6`
- **Files:** `app/Shared/Sources/LiveSessionView.swift`, `app/ATHLEWatch/Sources/WatchSessionView.swift`, `app/Shared/Sources/Safety.swift`
- **After:** NP02, NP03
- **Note:** ending the workout on chest pain is code; every line needs NP02; part of CH10

- **Screen:** Workout > Something hurts? > Chest (iPhone and Watch)
- **Problem:** Choosing Chest shows 'Stop this exercise' with 'Skip this exercise' and 'It's fine, keep going'. The app's own Safety Center lists chest pain, trouble breathing and faintness as reasons to stop straight away.
- **Solution:** Give chest its own prompt that ends the workout first and offers the call. A sore muscle or a bump remains a quiet second choice. Same on the Watch.
- **Text before:** Stop this exercise / Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away. Today's plan will leave it alone. [Skip this exercise] [End the workout] [It's fine, keep going]
- **Text after:** Stop training / Chest pain, trouble breathing or feeling faint: no more training today, and tell an adult now. If it's strong or doesn't stop, call 112. [End the workout] [Call 112] / quiet: A sore muscle or a bump: skip this exercise
- **Who it hits:** Everyone, above all 13 to 17 year olds training alone
- **Seen:** code:LiveSessionView.swift:221-242; code:WatchSessionView.swift:773-792; code:Safety.swift:179
- **Effort:** small
- **Effect:** high
- **Risk:** Medical wording; have a clinician read it. Some alarm for plain chest soreness, which the quiet choice covers.
- **Better if:** Chest reports end the workout or are marked as muscle or bump, none continue without a choice

### B089 · Turning a Health workout into practice (or "Not training") from its detail page leaves a deleted workout on screen: likely crash

- **Status:** open
- **Package:** 0e, dead buttons · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c310a7e`, `1287b61`, `b3da7cd`
- **Files:** `app/Shared/Sources/SessionEditView.swift`
- **Note:** report section 11 lists it as a dead end (likely crash) though not in the 0e table

- **Where:** app/Shared/Sources/SessionEditView.swift:176
- **Severity:** blocks
- **Second check:** plausible
- **Steps:** Workout > Training calendar > All workouts > open an Apple Health workout > pencil > Change > answer "Yes, this was practice" and finish, or tap "Not training" > Remove it.
- **What happens:** WorkoutCheckSheet.finish() deletes the Session. Only the check sheet and the edit sheet close. SessionDetailView stays in the navigation stack and redraws session.startedAt, session.sets and so on from the deleted model. SwiftData normally traps on that. From code reading, not reproduced on a device.
- **Expected:** The detail page closes together with the edit sheet and the athlete lands on the history list.
- **Cause:** Proven: saveAsPractice/remove delete and save the Session, afterChangingWhat() closes only the edit sheet, and SessionDetailView has no guard and redraws when its `editing` binding flips. Whether reading the deleted model traps, and whether the list's @Query dropping the row pops the detail page first, is runtime behaviour. SessionEditSheet itself also draws the deleted session while closing, including when it is opened from the history row.
- **Fix:** As proposed (report before deleting, close the sheets, pop the detail page, delete after about 450 ms, guard both bodies). Also cover the pencil in the SessionHistoryView list, which opens the same SessionEditSheet without a detail page.
- **First proposal (the fix above wins):** Give SessionEditSheet an onGone callback. In WorkoutCheckSheet, report "becomes practice / removed" before deleting, close the edit sheet and pop SessionDetailView, then delete after about 450 ms, as deleteSession() does. Also guard the SessionDetailView and SessionEditSheet bodies with `if session.isDeleted || session.modelContext == nil { Color.clear } else { … }`.

### F301 · Learners get two different rules, and first-timers are told they are "back"

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `8304453`
- **Files:** `app/Shared/Sources/LiveSessionView.swift`, `app/Shared/Sources/SessionBuilder.swift`, `app/Shared/Sources/WorkoutEngine.swift`
- **Note:** part of CH07

- **Screen:** Live workout
- **Problem:** A 13-year-old who isn't marked as beginner counts as a learner in the plan but not when weights go up. Someone who never trained reads "First sessions back".
- **Solution:** Use one rule in both places: foundation stage or beginner. Keep the lighter first workouts, but choose the words by whether any history exists.
- **Text before:** "First sessions back: stop each set with 3–4 reps left."
- **Text after:** No history: "First workouts: stop when you could still do 3–4 more." After a break: "First workouts back: stop when you could still do 3–4 more."
- **Who it hits:** 13-year-olds and first-time lifters
- **Seen:** code:LiveSessionView.swift:1258 checks only beginner; SessionBuilder.swift:451 checks foundation stage or beginner; WorkoutEngine.swift:390 isComeback is true with no history
- **Effort:** small
- **Effect:** medium
- **Risk:** Weights rise a little more slowly for 13-year-olds. That matches the plan's own rule.
- **Better if:** A test with age 13 and no beginner setting shows the same learner behaviour in plan and weights

### N037 · The "Aerobic intervals" workout labels its main exercise "Anaerobic"

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/LiveSessionView.swift`, `app/Shared/Sources/LiveSet.swift`
- **Note:** conditioning block now named by the plan's type; F150 replaces the label later; part of CH14

- **Problem:** The card and the exercise contradict each other. Anyone who knows the words sees an error; anyone who doesn't sees two confusing words.
- **Fix:** Take the label from the block's purpose in this session (for example 'Main part' or 'Intervals'), not from the exercise's own quality. The planned change F150 would also remove it.
- **Seen:** screenshot fresh/first-en/082-workout-day1.jpeg: 'Aerobic intervals', 'Builds aerobic fitness', 5 exercises. After Start, 087-firstworkout-4.jpeg: '3 of 5 · Anaerobic', Bike Intervals, 10 x 1:00.
- **Severity:** annoying

### B088 · The watch's estimate overwrites the athlete's own effort number

- **Status:** in Dominik's corrections, already in this branch, confirm only (`dominik:d34b8da`)
- **Package:** 6, first set explains itself · **Kind:** bugfix
- **Files:** `app/Shared/Sources/LiveSessionView.swift`

- **Where:** app/Shared/Sources/LiveSessionView.swift:282
- **Severity:** minor
- **Second check:** confirmed
- **Steps:** With heart-rate data in Health: finish, pick 8, tap back to keep training, do another set and finish again.
- **What happens:** The question reopens and jumps from the athlete's 8 to the heart-rate estimate, which is saved if not noticed. Tapping the preset 6 on purpose before the data arrives is overwritten too.
- **Expected:** A number the athlete picked is never changed.
- **Cause:** `asked` is read from rpe each time the sheet opens. After an earlier pick of 8 the comparison is 8 == 8, so the estimate replaces it. Tapping the preset 6 is also not seen as an answer. Needs heart-rate samples in Health.
- **Fix:** As proposed. Set rpePicked through a custom binding setter, `Binding(get: { rpe }, set: { rpe = $0; rpePicked = true })`, and check it after the await.
- **First proposal (the fix above wins):** Add `@State private var rpePicked = false`, set it to true in the number buttons (through a callback or a custom binding), and only apply the estimate when `!rpePicked`.

### F282 · Live Activity says what to do next

- **Status:** open
- **Package:** 6, first set explains itself · **Kind:** redesign
- **Files:** `app/Shared/Sources/LiveSessionView.swift`, `app/ATHLEWidget/Sources/AthleWidgetBundle.swift`, `app/Shared/Sources/WorkoutActivity.swift`
- **After:** CH07, CH14

- **Screen:** Lock Screen and Dynamic Island during a workout
- **Problem:** It shows 'Set 2 of 3' and an unlabelled ring, but no reps or weight, so the athlete unlocks the phone for every set. Rest says only 'Rest', a timed set only 'Timed set'. After two hours it just turns grey.
- **Solution:** Add the set's values, and the next set during rest. Put the total in words. Run a countdown for timed sets. Say something useful when it goes stale. Buttons for +15 s and Skip can follow later.
- **Text before:** Upper body / Split squat / Set 2 of 3 / (ring) — Rest 0:48
- **Text after:** Split squat / Set 2 of 3 · 8 reps · 20 kg / 5 of 14 sets — Rest 0:48 / Next: Split squat, set 3 · 8 reps · 20 kg — Stale: Still training? Tap to finish or go on.
- **Who it hits:** Everyone training with the phone locked
- **Seen:** code:LiveSessionView.swift:1021-1031; AthleWidgetBundle.swift:16-83; WorkoutActivity.swift:39-42
- **Effort:** small
- **Effect:** medium
- **Risk:** Long exercise names and German need one line with scaling. Check on a small phone and in the Island.
- **Better if:** A set can be done from the Lock Screen without unlocking to look something up.
