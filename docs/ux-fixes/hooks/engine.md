# Hooks from group "engine" (branch fix/engine)
Each entry: file (owner) · exact change · why. Nothing here is needed to compile; without a hook the old behaviour stays on that screen.

## Safety and one level (please first)
- `KnowledgeLink.swift` (data/home), `context(_:sessions:)`: `context.experience = TrainingExperience.current` → `TodayEngine.experience(of: athlete, on: now, calendar: calendar)`. Why: under 14 and "Not sure" count as the starting level in the gate too (DEC05).
- `LiveSessionView.swift` (live), `prefill`: `learning: TrainingExperience.current == .beginner` → `learning: level == .beginner || TrainingStage.of(age: age, experience: level) == .foundation`, and the same `level == .beginner` in the `rpe:` line, with `let level = TodayEngine.experience(of: athlete)`. Why: one rule for the plan and for weights (F301).
- `OpenWorkout.swift` / `LiveSessionView.swift` (live): `EffortProvenance.markOpenQuestion()` → `EffortProvenance.markOpenQuestion(session.startedAt)`. Why: the very first own answer "6" is thrown away, its workout started before the question was marked (review of 45883af).
- `PhoneWatchBridge.swift` (outside): where a finished Watch workout with an effort answer arrives, call `EffortProvenance.markOpenQuestion(<that session's start>)` first. Why: somebody who only trains with the Watch never opens the phone's question, so every 6 is thrown away. Only for Watch builds that ask without a preset.

## Main lifts are marked, not recognised by a word
- `GymSetupView.swift` (workouttab) 196 and 298, `LiveSessionView.swift` (live) 1621: `item.rationale.hasPrefix("Anchor")` → `item.isMainLift`. **Without this the pin on the main lifts and "last time" on the gym page stay empty.**

## The gym page saves nothing until the athlete starts (B093, B092)
- `GymSetupView.swift` (workouttab): hold focus and length in `@State draft: GymChoiceStore.Choice`; the preview = `TodayEngine.gymPreview(draft, athlete:, catalogue:)`; advice = `GymHistoryBuilder.request(…, draft: draft).1`; call `GymChoiceStore.save(draft, lengthTapped: <the athlete tapped a length>)` only in Start and Keep, never in onAppear, onChange or on close.
- Titles: `Label("You pick", …)` → `Label(GymFocus.auto.title, …)` ("ATHLE's pick", K17, F288); line 233 → "Main lifts stay for four weeks so you can see yourself improve." (F096); `advice.details` behind "Why?".

## One answer to "is today's training done?" (B220, DEC11)
- `HomeView.swift` (home): `workoutDoneToday` → `TodayEngine.workoutDone(athlete)`.
- `ProgressTabView.swift` (progress) `CalendarSource.facts`: `if facts.when == .today { facts.plannedWorkout = TodayEngine.workoutDone(athlete) ? nil : todayPlan.map … }` (compute it once per draw, beside `todayPlan`).
- `WorkoutCheckSheet` / its notification (workouttab, misc DEC11): the form becomes a message; its first question is the pain question. An easy run (effort 4 or less, under 75 min) now leaves the planned strength workout open: `DayDone`.

## "Why this one?" page by page (F166, F252, F089)
- `PlanViews.swift` (home/workouttab): draw `explanation.pain` (first, open), `explanation.today` (`line`, tap → `more`; `page` = arrow to Sleep, Recovery, the body page or the check-in), `trains`, `goal`, `howHard`, and `how` as the closed row "How this works". An explanation saved by an older build has only `parts`: keep that list as the fallback. Title "Why this plan?" → "Why this one?" (also `HomeView.swift` 2017).
- Above the exercises (F252): for each `TodayEngine`/`TrainingDay.easing` area `PainReturn.shortLine(area:day:)`, tap opens `PainReturn.line(area:day:)`. In the app only, never on the Lock Screen.
- Count exercises with `SessionPart.exercises(session.items)`; group with `block.part` (Warm-up, Workout, Cool-down).

## The first workout (CH03, DEC05)
- Setup (setup): `TrainingExperience.saved = answer` or "Not sure"; when the season isn't asked, `SeasonAnswer.markUnknown()`. "At the gym right now?" → `RightHereStore.set(.gym, on: DayKey.of(.now))`; "Not there right now?" and "Not at the gym? 15 min, no equipment" → `.here`. Then post `WeeklyPlan.inputsChanged`.
- Every place that saves season dates (schedule page, Me, "Is your season on right now?"): `SeasonAnswer.markAnswered()`.
- After a finished workout (live, already read there): `ExperienceQuestion.due(…)`.

## Whole sentences (B245, DE02, L1)
- `BodyScores.swift` (body) 205: `reason = tr("\(cardio.activity) · ready …")` → `reason = cardio.restSentence`.
- `TwinReadings.swift` (twin) 237: two whole sentences: `input.legsReadyIn == 1 ? "Your legs are still recovering. Ready for heavy work tomorrow." : tr("Your legs are still recovering. Ready for heavy work on \(dayName).")`.

## Body map counts push-ups (N056, N083)
- `MuscleTrainingViews.swift` 76 and `AcademyHomeView.swift` 383 (body): `MuscleTraining.report(…loggedSets(…), pushUps: GymHistoryBuilder.pushUpSets(catalogue), now: …)`.

## Plain names outside the engine's files
- `ProgressTabView.swift` (progress) 130, 132, 618 and `WorkoutModes.swift`'s titles are kept alike: use `WorkoutMode.title` / `SessionType.title` instead of the literals.
- `CampusLessonsSelfCoaching.swift` 26, 51 (campus2): "Movement prep" → "Warm-up", "trunk" → "core", "conditioning" → "endurance work", so the lesson uses the words the workout uses.
- `FirstDayDemo.swift` (setup) 25: "Movement prep" → "Warm-up".

## Change your week (workouttab, review note)
- `WeekBendView.swift`, undo of "Remove the game": the game comes back without its calendar link and the hidden mark set by `CalendarSync.removeForAthlete` stays. Undo should take the mark back and keep the feed id, so the next sync neither doubles nor hides the game.

## Switches
- `StarterRules.noBarOverBodyAlone` and `WeightHelp.isApprovedByCoach` (live): OFF until a strength coach has read `coach-review.md`.
- `TrainingGate.sickClosesStretching`: OFF until a doctor has read it (NP02).
- `ChangeToday.twentyMinutesReady` (foundation): see `simulation-report.md`.

## Bike and rower for athletes from before the tags (review of 782b74c)
- Equipment page (me) / one quiet row on "You need" (workouttab): someone with "rack" saved but none of `bike`, `rowing-machine`, `battle-rope` is asked once "Does your gym have a bike or a rower?" and the answer adds the tags to `athlete.equipmentAvailable`. Never added by itself (canon 15: nobody without a machine gets one). Without it they keep their workouts, only without bike and rower sessions.

## Review: hooks still open on the branches seen on 2026-12-23 (the ids are finished only once these are in)
- B245: `BodyScores.swift` 205 → `cardio.restSentence` (not on fix/body); `TwinReadings.swift` 237.
- N056, N083: `MuscleTraining.report(…, pushUps: GymHistoryBuilder.pushUpSets(catalogue), …)` in both body views (not on any branch).
- B220: `HomeView.workoutDoneToday` and `CalendarSource.facts` → `TodayEngine.workoutDone(athlete)`.
- CH03: `SeasonAnswer.markUnknown()` / `markAnswered()` and `RightHereStore.set` from setup and the schedule page (nobody calls them yet).
- F288, K17, CH14: the labels in twin, body, me and tell files.
