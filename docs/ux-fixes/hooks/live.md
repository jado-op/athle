# Hooks from group "live" (branch fix/live)
Each: file (owner) · exact change · why.

## Needed to compile
`LiveSupport.swift` is the one adapter. fix/live needs **fix/foundation** (`Adaptation*`, `Hints`, `PainDraft`, `PainIntake`, `PageWithButton`, `ChoicePill`, `QuestionLabel`, `FitRow`, `QuietLink`, `EmergencyCallButton`, `SafetyTopicView`, `ConcussionGuideContent`, `BackWord`), **fix/engine** (`item.mainLift`, `TrainingExperience.answeredOn`, `ExperienceQuestion`) and **fix/data** (`WorkoutClockStore`). Merge those three first.

## B089: a workout that becomes practice (likely crash until both are in)
- `HealthWorkoutInbox.swift` (progress): in `saveAsPractice(…)` and `remove(_:context:)` replace `context.delete(session)` + `try? context.save()` with `SessionRemoval.removeOnceClosed(session, context: context)`. Why: the pages about it leave first, then it is deleted.
- `SessionHistoryView.swift` (progress), `SessionDetailView`: `let clientId` set from the session in an init; body starts with `if leaving || SessionRemoval.isGone(session) { Color.clear } else { … }`; add `@State private var leaving = false` and `.onReceive(NotificationCenter.default.publisher(for: SessionRemoval.leaving)) { if SessionRemoval.isLeaving($0, clientId) { leaving = true; editing = false; dismiss() } }`.
- `SessionHistoryView.swift`, the list: `.onReceive(…leaving) { note in if let open = editing, SessionRemoval.isLeaving(note, open.clientId) { editing = nil }; hiddenId = note.object as? String }` and leave the row with `hiddenId` out of the list.
- `WorkoutCheckSheet.swift` (workouttab): same guard at the top of its body (`SessionRemoval.isGone(session)`).

## Lock Screen and Dynamic Island (F282, B086)
- `ATHLEWidget/Sources/AthleWidgetBundle.swift` (outside), `WorkoutLiveActivity`: `let resting = (context.state.restEndsAt ?? .distantPast) > .now && !context.isStale`; both `Text(context.state.detail)` → `Text(verbatim: context.state.line(resting: resting))`; every `if let rest = context.state.restEndsAt, rest > .now` → `if resting, let rest = context.state.restEndsAt`. Why: the activity goes stale exactly when the rest ends, so the locked phone turns "Rest 0:48" into "Set 3 of 4 · 8 reps · 60 kg" without the app running. Without the hook it keeps saying "Rest" until the phone is unlocked.

## Watch (outside)
- `WatchSessionView.swift`: use `LiveSet.values(… newcomer:)`, `LiveWords.effort`, `EffortWord` (five words, nothing preselected, Skip), the chest path (end at once, no effort question: F244) and `HoldClock(ready: HoldClock.readySeconds)`. Nothing there breaks without it: the Watch has its own clock.

## Engine
- `LiveQueue.Part` cuts blocks exactly like `SessionPart`; after the merge it may become a typealias. `LiveWords.plain` keeps the old effort sentences so a workout left open by an older version still reads well.

## Workouts, library (workouttab, me)
- `HowToSheet(item:planned:onClose:)` (picture, at most four steps, Watch out, More tips), or `ExerciseSteps.steps(slug)`, `.visible(_:perSide:)` and `ExerciseStepList(steps:)`, for the preview's and the library's How to do it. Same steps everywhere (F100).

## UI test (outside)
- `ATHLEUITests/WebsiteVideoUITests.swift` 47 and 51: `"Complete set"` → `"Done"`. Identifiers: `live.action`, `live.hurts`, `live.undo`, `effort.save`, `effort.<2|3|5|7|9>`, `result.done`.

## CI
- `content/test/exercise-steps.test.js` runs with `npm test` in `content/`.

## Merge
A trial merge of fix/live with foundation, engine and data (local, thrown away) conflicts only in the one-line lists of `tools/engine-sources.sh` and `tools/engine-harness.sh`: take the union of the words and foundation's `DayKey` shim. With that the live tests pass on the merged sources. The SwiftUI files were parsed, never type-checked: the first Mac build must do that.
