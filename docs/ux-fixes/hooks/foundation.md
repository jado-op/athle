# Hooks from foundation (branch fix/foundation)
Each: file (owner) · exact change · why. Everything called here exists on fix/foundation; see foundation-api.md.

## Every door asks the two questions (DEC06, F334)
- `HomeView.swift` (home) and `WorkoutTabView.swift` (workouttab): in the `fullScreenCover` replace `LiveSessionView(` with `GuardedLiveSession(`; the arguments stay. Done here for links and `StartWorkoutButton` (library, skill plans, plan days, own workouts).
- Watch (outside): `WatchSessionView` / `WatchHomePages` start: the same two questions with `StartQuestions` (Foundation) before a workout without a check-in; send the answers like the Watch check-in.

## Backup (F269, conflict 7)
- `CloudSync.swift` (data): add `"detail."` to `settingsPrefixes`. Why: Detail is its own small group; one tap on an old iPad must not overwrite newer goals. Old versions ignore the group.

## Pain notes survive no internet (XS01)
- `TeamViews.swift` (team), `HealthShare.send`: body becomes `HealthOutboxSender.add(kind: kind, areas: areas, level: level, day: day)`.
- `TeamViews.swift` (team): after every successful `teams(…)` load and in `ShareHealthToggle.save`: `TeamSharing.save(teams.member)` / `await TeamSharing.refresh(apiClient: apiClient)`, so the pain page's team line is right at once.

## The gate (engine) — safety, please take first
- `TrainingGate.swift`: chest pain at any level holds like strong pain. Today only `level == .lot` does; the pain page saves the chest as `.lot`, but the check-in, Tell, the Watch and the evening can save "a little". In `PlanningRules` SAFE-PAIN-03: `when: { $0.painToday?.level == .lot || $0.painToday?.areas.contains(.chest) == true }`.
- DEC07 "sick means nothing starts": `personRules` SAFE-ILLNESS-02 `gentle: false`, behind `static let sickClosesStretching = false` until NP02 (a doctor) is done.
- Words from workout-final 2.0 A for `TrainingHoldMessage`.

## "Back" is a place (N042, N052). One word each
- `DesignV9.swift` (outside) `SheetTopBar`: `leadingLabel ?? "Back"` → `leadingLabel ?? BackWord.button`.
- `CompetitionViews.swift` (games): `backToOverview ? "Back" : "Close"` → `BackWord.button`.
- `LibraryView.swift` (me): `closes ? "Close" : "Back"` → `BackWord.button`.
- `MindsetViews.swift` (evening): `Button("Back")` → `Button(BackWord.button)`.
- `TwinWeekView.swift` (body): `"Front" : "Back"` → `"Front" : BackWord.figure`.
- Then `node --test tools/back-words.test.mjs` must be green after the l10n pass (it is not wired into check.yml yet: add it to the content job).

## Home (home)
- Page from `DayFactsBuilder` + `NowCard`; delete `homePager`, `homeScreen`, `bodyScreen`, doors (B001, B002, F011, F013).
- Route handling: before `IntentRoute.take` → `guard await RouteGate.clear()`; `.closesForRoutes { … }` for Home's own sheets (B024, B031). The other tabs too.
- `HomeView` still answers `TopBarRoute.Request.today`; nothing asks it any more, it can go with the old chip.
- `MyWorkoutsStore` (workouttab): post a `changed` notification, `WorkoutTabView` reloads on it (B034).

## Settings, search, safety (me, checkin, tell)
- `MeView.swift`: rows "Safety & help" and "Emergency card"; Settings row `DetailControl(inSettings: true)` after Language; winter icon toggle needs no change (`WinterIcon.enabled` now means the athlete's yes).
- `AppSearch.swift`: "Safety Center" → "Safety & help" (keep the old name as a search word); new targets "Something hurts" (`.painPage`), "Change today", "Detail" (words: numbers, percent, stats, formula, sources, simple, less text, expert).
- `CheckInCard.swift`: page 1 uses `PainNowRows` and `StartQuestions`' wording; when it is saved call `StartQuestions.markAnswered()`; the head and chest rows as on the pain page. Then set `NowCard.shortCheckInShips = true` (with F055).
- `CheckInCard.swift`: "Fill in from Apple Health" opens `HealthPermissionView` as a sheet and reloads in `onFinished` (F272: one ask, one flag).
- `TellView.swift`: pain without a place opens `PainPage(suggested:)` (F189); write through `PainIntake`.
- `SetupFlowView.swift` / `OnboardingView.swift` (setup): `Hints.settle(hasHistory: false, known: true)` and `FirstOpen.markSeen()` on the first page.
- `LifeFeatures.swift` (team): B184 and F250 are not done here.

## l10n
`l10n-todo/foundation.json` also **changes** three keys that exist: "Back" (de, it), "Full" (Detail's Full), "Holiday" (pt-BR). "Something hurts" stays.

## Left open by the review (not in done/foundation.json, each needs its owner)
- B156 (engine + workouttab): one shared plan calendar (`firstWeekday = 2`, `minimumDaysInFirstWeek = 4`) in `WeeklyPlan.input/generate`, `PlanStore.rebuild`, `WeekBendView`, `Deload`, the exam-week helpers (`CalendarImport` 565, 582), `TodayEngine` 322, `WidgetSnapshot` 84. Stored exam weeks must still be found. At least: the strip gets `ahead: PlanStore.shared.weeks.flatMap(\.sessions)` and looks the workout up in both weeks.
- F274 (workouttab + team/paywall): with a second game this week on free, one line on the week page: "Your plan eases off before Friday's game. Pro also eases off before Sunday's."; list it under Pro in `PaywallView`. Easing every game for free would be Jacob's decision.
- F264 (team, with K16): the half sheet in `Guidance.swift` (`proFeature`) and `PaywallView` become one page led by the tapped feature.
- F311 (engine): the first week from the joining day, in fix/engine.
- F317 (twin or me, `HealthWorkoutInbox.pending`): never ask about a workout that ended before `athlete.createdAt`; it is logged quietly. The page after Allow is done here.
- N022 (home): `DecisionTraceStore.record(selected:)` in `HomeView` uses the workout's own title (`DayFacts.workout.title` · minutes), not "Gym day". One card a day is done here.
- F026, F272 (checkin2, me): `HealthPermissionView` opens from the sleep question and Me; nothing opens it on this branch alone.
- F285: `AcademyHomeView` 440, `AcademyTabView` 12, `AppSearch` 98 still write "Twin": use `AreaNames.body`.
- F024, F298: the pages must show the hints (live, body, workouttab, home) and setup must stop opening `AppTourView`.
- `tools/engine-harness.sh` without a folder uses /tmp/aos-engine-harness: two runs at once destroy each other. Pass your own folder.
