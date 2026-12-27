# Hooks from workouttab (branch fix/workouttab; it already contains foundation, data, engine and live by merge)
Each: file (owner) · exact change · why.

## Needed so nothing gets lost
- `ProgressTabView.swift` (progress): under the month card add `MuscleTrainingRow(athlete: athlete, catalogue: catalogue)`. "Muscles trained" left the Workout tab (canon 3.2: Calendar > Muscles trained). Until then `MuscleTrainingDetailView` has no door.
- `ProgressTabView.swift` (progress): title "Training calendar" → "Calendar" (twice); labels "After-practice workout" → "After practice", "Travel workout" → "No equipment" (F128). In `DayDetailSheet` "Log a team practice on this day" → "Log a practice".
- `AppSearch.swift` (me): "Training calendar" → "Calendar", "Exercise library" → "Exercises" (old names stay search words); new entries: "Train something else", "My workouts", "Muscles trained", "First time in a gym?" (`FirstGymVisitPage()`).
- `Guidance.swift` HelpView (foundation): a row "First time in a gym?" that opens `FirstGymVisitPage()` (canon 2.5: always in Me > Help).

## Home
- `HomeView.swift` (home): `SessionPreviewSheet` and `PreviewBox` moved to `SessionPreviewSheet.swift` (only deleted here; take the deletion in a conflict). Pass `slot: box.slot` and set it for today's gym day (`week?.sessions.first { today }?.slot`, see `WorkoutTabView.box`), so "Keep this workout" is offered on Home too; for a coach's workout pass `coach:` and `coachNote:`.
- `HomeView.swift` (home), workout message: words "Later" / "Don't count this"; the full check stays behind "Add details" (`WorkoutCheckSheet`).

## One effort question everywhere (F034)
- `MindsetViews.swift` (checkin, twice) and `SessionEditView.swift` (progress): `EffortScale(rating: $x…)` → `EffortChoice(rating: $x, estimate: …, breath: true)`; drop the `estimateNote` text. The choice "Pick a number instead" is shared (`ui.effortByNumber`).
- `TwinKnowledge.swift` (twin): `WorkoutTagging.word(level).lowercased()` now gives "medium", "hard", "as hard as i can": say it as its own sentence instead of lowercasing.

## Pain (F037)
- `MindsetViews.swift` (checkin): "Something hurt" in the evening opens `PainPage(onSaved:)`, as the workout check does now.

## Undo of a removed game
- `WeekBendView.removeGame` uses `RemovedGame` (B094). When `DayChoiceStore.gameAdded(on:)` from fix/checkin is merged, call it at the end of `RemovedGame.restore` (data), so every Undo gets it.

## Names of the day (DE01)
- `Text(String)` looks every text up as a sentence: "Do" (Thursday) came back as "Machen". Dates must be `Text(verbatim:)`. Same mistake still in `CompetitionViews` 306 (games), `WeekReviewViews` 250 (progress), `TwinWeekView` 406 (body), `TellView` 407 (tell).

## Editor
- `WorkoutCustomizeViews.swift` (progress): hide the name field unless the workout is the athlete's own (canon 8: name field only in My workouts); `PlanSettingsSheet` weekdays start on the phone's first weekday.

## Not type-checked here (no Xcode)
`WorkoutTabView`, `SessionPreviewSheet`, `PlanViews`, `OtherTrainingViews`, `WorkoutWeekViews`, `WeekBendView`, `GymSetupView`, `WorkoutCheckSheet`, `PushUpViews`, `MuscleTrainingViews` were only parsed. They also compile into the Watch target.

## tools/l10n.mjs (l10n pass) — titles that never got translated
- `CODE_CONTEXT`: `log` also matches the end of `.confirmationDialog(`, so **no dialog title in the app is a key** (27 places; `build` ships only keys in `en.json`). Put `\b` in front of the group (or `(?<!Dia)log`), then run `extract`. The dialogs of this group say `AppLanguage.t("…")` and are found either way.
- "Add" reads as a colour (`/^#?[0-9A-F]{3,8}$/i`): written as `AppLanguage.t("Add")` here.

## Before the athlete joined (F312) — not finished until these two lines are in
- `AcademyHomeView.swift` (twin/body, on fix/twin line 665): `TwinKnowledgeStore.letter(m.knowledge, state: m.state)` → `TwinKnowledgeStore.letter(m.knowledge, state: m.state, joined: TodayEngine.joinDay(athlete))` (on the old page line 364 the same with `knowledge`, `state`). The rule is in `TwinKnowledgeStore.letter`; without `joined` it doesn't apply.
- `HomeView.swift` (home) `practiceToAsk`, or wherever yesterday's practice is asked: `PracticeRoutine.dayToAsk(…, joined: TodayEngine.joinDay(athlete), calendar: calendar)`.
- Done here: `SeasonReviewStore.due` (three weeks of that season).

## Not finished until the hooks above are in
F034 (evening, edit a workout), F037 (evening), F079 (Muscles trained has no door), F088 (Keep on Home), F128 (calendar, search and Home names), N076: `HomeView.swift` (home) 2044 "Train as planned instead" has to go; the switch with what it changes is on "Why this one?".

## Merge
fix/engine (503f5ec, 9a392bf) and fix/live (8304453) are newer than the versions merged here; no file of this group changed there.
