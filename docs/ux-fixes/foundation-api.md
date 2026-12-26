# Foundation API (branch fix/foundation, worktree worktree foundation)

The shared base of the redesign (#40). Use these; do not build your own version. All in `app/Shared/Sources`.
Foundation-only files are in `tools/engine-sources.sh` and tested (`NowCardTests`, `PainDraftTests`, `DetailLevelTests`,
`HintsTests`, `ChangeTodayTests`, `FirstOpenTests`, `AdaptationTests`). SwiftUI files were only parsed here, not type-checked: the first
Mac build must do that.

## Names · `AppWords.swift`
- `AreaNames.home / .body / .campus / .workout`, `.bodyLine`, `.campusLine`. **Never write "Twin" as an area name yourself.** After the
  name test one line changes (`AreaNames.body`).
- `BackWord.place` "Back" (body part) · `.button` "Go back" · `.figure` "From behind". A button never says "Back".
  `node --test tools/back-words.test.mjs` checks seven languages (fails until the l10n pass and the hooks are in).

## The day · `DayFacts.swift`, `DayFactsBuilder.swift`
- `DayFactsBuilder.build(athlete:week:catalogue:sessions:pick:history:)` → `DayFacts`: pain, head, illness, hold, practice, games,
  ATHLE's workout (= `TodayEngine.todaysPick`, never a second decision), coach's workout, open workout, check-in, evening,
  first day, next workout, tomorrow, sleep, recovery word. Build it once per change (check-in, sheet closed, minute tick), not per redraw.
  Pass `pick:` when you already have today's pick and `history:` (GymHistory) for a full recovery word.
- Read from it: `isPaused`, `isResting`, `isJustBack`, `isHeld`, `painLine`, `bodyLine`, `pain.places`, `pain.easing`.
- Pieces alone: `DayFactsBuilder.pain()`, `.games(athlete)`, `.practice(athlete)`, `.openSession(today)`, `.openAssignment(today:)`.
- `DayFacts.RecoveryWord.of(percent:checkInZ:)` is the one place a percent becomes Good · OK · Low (never Good when the athlete feels worse).

## The card · `NowCard.swift`, `NowCardActions.swift`, `CanonViews.swift`
- `NowCard.decide(facts)` → `state, tone, title, line, buttons, link, key`. Texts are already in the athlete's language.
- `NowCardView(card:meta:perform:)` draws it, on Home (`meta:` date and greeting) and Workout (no meta).
- `NowCardActions.perform(action, athlete:, context:) -> Bool` does everything that only saves (normal day, skip, practice answers, not
  tonight, back to normal, finish…). **false = your page opens something:** checkIn, somethingDifferent, start, seeExercises,
  startCoach, seeCoachWorkout, continueWorkout, endWorkout, wantMore, getReady, addGameTime, rateGame, evening, yesterdayEvening,
  feelBetter (`FeelBetterSheet`), whenToGetHelp (`SafetyCenterView`), headInjury (`HeadInjurySheet`), easyMovement, travelTips,
  loadExercises, seeWeek, seeTrained.
- `NowCardChange.mayShow(byClock:secondsSinceTouch:voiceOverOnCard:)`: the clock never changes the card under a finger.
- `NowCard.afterCheckIn(minutesBefore:minutesNow:reason:)`: "Changed: 20 min now." once after a check-in.
- Switches: `NowCard.shortCheckInShips` (**false** until the 3-page check-in is merged, then true),
  `NowCard.easyCardioKeepsWorkout` (decision 11, false; `DayFacts.cardio` is not filled before it is on).
- `PutOff` ("Skip for now", "Not tonight"… for this day only) · `PracticeAnswer.normal` 5, `.hard` 7.

## Something hurts · `PainPage.swift`, `PainDraft.swift`, `PainIntake.swift`
- From a page: `.painPage(isPresented: $x, suggested: [.knee], onSaved: {})`. From a tab: `@Environment(\.dayDoors) var doors` → `doors?.hurts()`.
- `PainUpdateSheet()` = "How is it now?" with Still hurts / Gone for each place. `PainNowRows(places:gone:)` = the rows alone (check-in page 1).
- **Write pain only through `PainIntake`**: `save(draft)`, `saveChest()`, `pauseForHead()`, `gone([.knee])`, `endIllness()`. It joins, tells the
  team, rebuilds the plan. "Gone" for one place never closes another. The live workout keeps its own prompt (use `PainDraft.head/chest`).
- `PainNames.list(areas)`: places after a colon, translated. `TeamSharing.painLine`: who sees it.
- Chest pain is saved at the strictest level, so `TrainingGate` stops everything today.

## Change today · `ChangeToday.swift`, `ChangeTodaySheet.swift`
- `.changeToday(isPresented:athlete:onChanged:)` or `doors?.change()`. Paused: it shows only the head injury page.
- `ChangeToday.twentyMinutesReady` stays false until the engine's simulation is clean. `DayReset.backToNormal()` never ends a pause or being sick.

## Before a workout · `StartQuestionsPage.swift`
- **Open `GuardedLiveSession(athlete:apiClient:planned:kind:resuming:)` instead of `LiveSessionView`, at every door** (same arguments). It asks the two
  questions once on a day without a check-in, rebuilds the workout after a yes, shows it, or says why nothing starts.

## Detail · `DetailLevel.swift`
- `DetailControl()` (last row of the body page) and `DetailControl(inSettings: true)`. `@AppStorage(DetailLevel.key)`; `DetailLevel.current()`.
- `HowRow { … }` = "How this works": closed in Short, open in Full, a tap counts for this visit. Not for safety text.

## Help that ends · `Hints.swift`, `Adaptation.swift`, `AdaptationBuilder.swift`
- `Hints.mayShow(.firstReps, regular: adaptation.trainsRegularly, showing: other)` → draw `HintLine(hint:text:action:onClose:)` inside the element.
  Call `Hints.done(.x)` when the athlete did it.
- `AdaptationBuilder.current(athlete)` → `finishedWorkouts`, `newToWorkouts` ("8 times"), `longPainLabel` / `painLabel`, `trainsRegularly`, `known`.
  Never count these yourself; never use age or days since install.
- **Setup must call at its very first page** (not signed in): `Hints.settle(hasHistory: false, known: true)` and `FirstOpen.markSeen()`; otherwise the
  first workout at the end of setup makes a newcomer look like an old athlete.

## Bars and routes · `TabBar.swift`, `RouteGate.swift`, `ProfileButton.swift`
- `WordTabBar` (in `MainTabView`). Pages need nothing: a tap on the open tab pops to the first page, then scrolls the page's outermost
  vertical scroll view to the top (`TabTop.goUp()`). Room under the page is reserved by `FloatingTabBarSpace` (70 pt); add 24 pt of your own.
- `TabTopBar(name:title:)`: the line under the name comes by itself for the body page and Campus. The chip shows only Sick, Travel, Holiday, Paused.
- A tab that presents sheets: `.closesForRoutes { close them }`. Before taking an `IntentRoute`: `guard await RouteGate.clear()`.

## Small views · `CanonViews.swift`, `PainPage.swift`
`DayPills(paused:onHurts:onChange:)` · `PainLine(facts:onUpdate:onHead:)` · `RowGroup { PlainRow(title:value:mark:opens:) }` · `QuietLink` ·
`FitRow` (equal columns or below each other, never cut) · `ChoicePill` · `QuestionLabel` · `PageWithButton` · `EmergencyCallButton`.

## Pain notes to the team · `HealthOutbox.swift`, `HealthOutboxSender.swift`
Kept until they arrive, in order, with their day, at most a week. Active once `HealthShare.send` calls `HealthOutboxSender.add` (hook, team).

## Stored keys, all new and additive
`detail.level` · `tip.hint.*`, `tip.hintDay`, `tip.hintsSettled` · `ui.putOffToday`, `ui.startQuestionsDay`, `ui.movedWorkout`, `ui.backupRead` ·
`healthOutbox.v1` · `teamsCache.sharing`. Nothing old is renamed or read differently. `ui.winterIcon` missing now means off, unless the winter icon is worn.
