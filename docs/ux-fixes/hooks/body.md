# Hooks from group "body" (branch fix/body, with fix/foundation merged in)

New files: `BodyPage.swift` (Foundation: top line, words, first days, `WhatChanged`), `BodyReadingPages.swift`, `WhatChangedPage.swift`, `KnowsPage.swift`.
Links into the page (`AcademyNavigation.shared.openTwin(…)`): top · know · learning · changes · trends · tests · reading.sleep / .recovery / .hrv / .resting / .week / .legs.

## twin
1. **TwinKnowledgeStore.swift** `changes(…)`: `let loads = base.loads + base.gameLoads + base.practices.compactMap …` (B108: games are missing in "Training per week"; the page's own weeks already have them).
2. **TwinKnowledge.swift** `gameFactorUnit`: return `"yesno"` for the yes/no factor instead of `""` (B114). `TwinFormat.unit(of:area:)` already reads both.
3. **TwinKnowledge.swift** pain line (B120, B251): one whole sentence per place ("Your knee"), dates with `AppLanguage.locale`. The page shows `line.text` and `line.basis` as they are.
4. **TwinAnalysis.swift** 485: "Academy → Performances → Tests" is a dead direction: "Test your sprint (What changed, Test yourself) …" (F340). `coachRead` (755) is shown nowhere any more: remove it with its tests (F068).
5. **TwinReadings.swift**: `slotValue`, `slotState`, `progress`, `figure`, `title`, `factors`, `stats` are no longer drawn (words come from `BodyPage`); the pages read `series`, `band`, `lit`, `learning`, `lineIDs`. B110: Sleep reads `BodyToday.sleepLast` (today's morning only).
6. **TwinKnowledgeView.swift** `LineMenu`: "Hide this line", "Fix what it read", "How ATHLE knows this" (K12); `NotRightRow` in `KnowsPage.swift` holds the plan question ("Yes, go back" / "Keep it") for the opened line.
7. Interview: the button counts `AcademyContent.intake(forSport:)`, so three questions there make it "3 questions about you" by itself.
8. **TwinPulse.swift**: targets unchanged; `TwinLearned.newPrefix` is now in the athlete's language.

## data / foundation
1. **GymStore.swift** `MeasuredSleepStore.backfill`: post `WeeklyPlan.inputsChanged` (main thread) when a night was saved (B106, second half).
2. **MainTabView.swift** `.active` task, after the backfill: read `HealthKitManager.shared.sleepHours()`, save it for today, post `inputsChanged` if it changed (B106).
3. **CanonViews.swift** `HowRow`: opened by Full and then switched to Short, it should stay open until the page is left (adaptation-final 2.2): keep `tapped = isOpen` when `detail` changes.
4. `hooks/data.patch`: the AcademyHomeView hunk is obsolete (only-opened workouts are already left out of the week on the body).

## engine / integration
1. When `TrainingExperience.effective(birthDate:…)` is merged: use it in `BodyScoresStore.fullRegions` instead of `.current` (B232: same level as the plan), and let `TodayEngine.trainingDay` call that helper if wanted.

## outside (Watch, widgets)
1. **WatchPayload.swift** `watchBody`: `muscles: today.muscles.filter(\.known).map …` (F072: an unknown region is never "Ready"); recovery only from `today.shownRecovery`; strain word from `today.strain.shown ?? ""`. Title "Strain" on the Watch: `BodyPage.trained`.

## me / search / help
1. **AppSearch.swift** 98: title `AreaNames.body`, old names stay search words. New entries: "What changed", "Records and tests" (old: performances, improvements), "What ATHLE knows about you" (old: extra information, twin), "HRV", "Detail".
2. **AcademyTabView.swift** 12 and **HomeView.swift** 830: `AreaNames.body` instead of "Twin".
3. **Settings > My data**: "Delete my answers and added records" (same `CloudSync.deleteTwin()`). Legal texts still say "Delete twin" (NP05).
4. **Guidance.swift** Help > Words (F290): the one-line explanations are the lines on the pages (`BodyReadingPages`), one for everyone.
5. `StrugglesView`, `MeView`: "My goals" (F292).
6. **HealthConnectionView.swift** 85: "They're in your twin, under More insights into your health." is now a wrong direction: "You see them under What changed, Sleep & heart."
7. **PlanExplanation.swift** 13 (engine): "What does your twin change?" becomes "What changed because of you?" (F286).

## misc
1. **LoadCalculator.swift** `message` and **TrendsViews.swift**: "Your training load is up 40 % on your four-week average" goes (rule A28, canon 3.4). Use `BodyPage.weekLine`.

## campus2
1. **CampusLessonsBody.swift** 141 and the lesson "Recovery, what the number means": words are now Good · OK · Low, Muscles Ready · Almost ready · Tired · Very tired, "Trained today" for Strain. **CampusGrowth.swift**: "body signs", "flatter", "resting heart" (F291).
2. `CampusView`, `CampusPage`, `BriefingReaderView`: the F292 names.

## progress
1. `PerformanceTile` is gone (one list now); B115 (a faster sprint as "+0.20 s") is solved by `TwinChange.short` / `bestLine`.
2. `HealthMetric.swift` and `HealthWidgetView.swift` were edited here too (names, `HealthSummary.reading(_:)`, start and end dates on the sleep axis, one time format).

## l10n pass
"%@ of %@", "%@ new", "best %@", "now %@", "usual %@", "reps", "level", "start", "medium" are asked for with `AppLanguage.t`, so extract finds them. All 210 keys: `l10n-todo/body.json`.
