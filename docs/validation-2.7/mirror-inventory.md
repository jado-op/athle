# Mirror inventory: app glue vs. simulator (Phase 2.7, Part D §13–15)

2026-12-14. Read-only audit, written by a review pass; each difference is a lead until checked against the code. The sim's illness event already ends in the five-day return, which since 2.7 the app's check-in path also starts (`IllnessCheckIn`). Production = `app/Shared/Sources/*` (SwiftData / UserDefaults glue).
Simulator = `devportal/engine/Sources/aos-engine/Simulation.swift` (the "sim") and `main.swift` (the portal's
single-day Scenario path). Everything else they call (`SessionPlanner`, `SessionBuilder`, `GymAdvisor`,
`PlanGenerator`, `WeekPlacement`, `TaperApplier`, `Deload`, `PainReturn`, `TwinAgent`, `ProgressionEngine`,
`OptionalSessions`, `TrainingStreak`, `WeekBalance`, `PlanningRules.evaluate`, `DailyLoop.readiness`) is shared
Foundation code from `tools/engine-sources.sh`.

Abbreviations: TE = `TodayEngine.swift`, GS = `GymStore.swift`, MTV = `MainTabView.swift`, KL = `KnowledgeLink.swift`,
SIM = `Simulation.swift`, MAIN = `main.swift`.

## Existing tests (all mirrors)

- No test compares a mirror with its production function. `TodayEngine`, `GymHistoryBuilder`, `WeeklyPlan`,
  `PlanStore` are `@MainActor` app code with no unit tests of their own (only `WeeklyProgrammingTests` /
  `ToldWorkoutTests` touch `demandingDay` and `workoutDone` indirectly).
- The sim has `devportal/sim/same.py` (same output under two hash seeds), `devportal/sim/selftest` (checkers catch
  planted faults) and `simulation.yml` (no safety violation). None of these detect mirror drift.
- The shared Foundation pieces are covered in the harness (`PainReturnTests`, `TwinAgentTests`,
  `WeeklyProgrammingTests`, `WeekBalanceTests`, `ProgressionEngineTests`, `SubstitutionTests`).

---

## 1. Day assembly — `TodayEngine.trainingDay`

Production TE:202–331. Sim SIM:588–672. Portal MAIN:108–149 (+ MAIN:212–226).
Purpose: turn the stores into the one `TrainingDay` the planner reads.

Field by field (app → sim):

| Field | App | Sim | Same? |
|---|---|---|---|
| date | `date` (clock time kept) | `dayDate(d)` = 00:00 UTC | value only |
| phase | `PhaseCalculator` (TE:245) | same (SIM:406) | yes |
| age | `ageInYears(now: date)` | same, sim calendar | yes |
| experience | `TrainingExperience.current` | scenario | yes |
| demands | `SportDemandsTable` | same | yes |
| goals | `goals()` = `Struggles` → `Capacity.fromGoal` (TE:15) | `fromGoal` at init, but `goalChange` uses `Capacity(rawValue:)` (SIM:683–688) | **partly** — goal words like `maxSpeed` are dropped after a `goalChange` |
| practice | `practiceIntensity` = `practiceRead` (TE:41–75): said-without-practice → nil, "didn't go" → nil, reflection / log / Tell / calendar title | `scheduledPractice` (SIM:397–404): schedule + events; `said` never removes it | **no** |
| gameToday | said wins over competitions (TE:240) | known games only (SIM:604) | **no** when `said` present |
| daysToNextGame / SinceLast | competitions | known games | yes |
| readiness | `DailyLoop.today` (TE:222): pain today (some/lot → low, little → belowNormal), open pain follow-up → belowNormal, hard Health workout (`WearableLoad`), watch night < 5 h, check-in answers (< 6 h, avg < 6.5 h, energy, soreness, stress), personal band, yesterday very hard; `ReadinessOverride` | events only: `lowReadiness` → low, `shortSleep`/`belowNormal` → belowNormal (SIM:593–596) | **no** (biggest gap) |
| soreLegs | check-in soreness ≥ 5 or told leg fatigue ≥ 2 (TE:228–229) | `soreLegs` event or leg fatigue ≥ 2 | yes (abstraction) |
| painAreas | `TodaysPain.areas` (today ∪ open follow-up), today only (TE:230) | same union (SIM:733) | yes |
| illnessReturnDay | `IllnessReturn.day` (day 1 = day after sick ends, 1…5) | same rule (SIM:355) | yes |
| painReturn | `PainFollowUp.returning` incl. `clearedSameDay` (DailyLoop.swift:168) | `PainReturn.days` without `clearedSameDay` (SIM:642) | **partly** |
| examOrLongDay | exam week or long school day (TE:258) | `examWeek` / `longSchoolDay` events | yes |
| daysTrainedInARow | `demandingDay` (TE:97): game, counting session, practice log, schedule unless skipped / sick | games, `practice(p)`, counting session (SIM:1174) | yes (abstraction) |
| availableMinutes | `custom.settings` | scenario | yes |
| recent | §3 | §3 | **partly** |
| reflection | yesterday's evening (TE:231–233) | always nil | **no** |
| plannedGymDay | week plan | week plan | see §4 |
| travelling | status travel/holiday (TE:264) | `travelNoGym` | yes (abstraction) |
| beforeSession / evening | `PrepMoment.at(date)` — clock time vs practice start (TE:241) | always false | **no** |
| twin | `TwinAgent` with insights, Health nights, `HeartSignals.flat` (TE:346–368); ignores `date`, uses `Date.now` | `TwinAgent` with no insights, scenario nights, `flatDays` event, none before day 14 (SIM:751–756) | **no** |
| said | `DayChoiceStore` engine choices | `said` events | yes |
| strengthAfterPractice | plannedGymDay && practice (TE:271) | same (SIM:634) | yes |
| daysToKeyEvent | competitions kind ≠ game | `keyEvent` events | yes |
| context | `AthleteContextStore.signals`: fatigue, sprinting, conditioningCovered, jumpedYesterday, equipment, minutes, legsFresh, light/hardPractice | fatigue lower/upper, recentSprinting, equipment, minutes only (SIM:597–602) | **partly** — `conditioningCovered`, `legsFresh`, `jumpedYesterday` never set |
| optionalPaused | `OptionalSessionStore.paused` → `OptionalSessions.pausedThrough` | `pausedThrough` with sim offers (SIM:637–641) | yes, but offers differ (§5) |
| gymComeback | today only; logged strength sets or Health/told non-cardio lower/upper (TE:289–296) | logged strength sets or any told session (SIM:644–650) | yes (abstraction) |
| event / events / eventPast / practiceWord | `SportLanguage.of` | same | yes |
| practiceCovers / practiceKindNoun | `PracticeSchedule.kind` (TE:303–307) | never set | **no** |
| practiceConfirmed | `practiceConfirmed` (TE:26) | never set | explanation only |
| legCardio / pullBehind / setsFull | from GymHistory (TE:311–316) | from sim history (SIM:656–658) | see §2 |
| pushUpsThisWeek | push-up counter | never set | explanation only |
| deloadWeek | `Deload.isDeloadWeek`, `Calendar.current` week, anchor `createdAt` (TE:317–319) | Monday week, anchor `simStart` (SIM:784) | **locale-dependent** |
| gym | `GymHistoryBuilder.request` + told minutes; "plenty of time" → `.full` (TE:321–329) | advisor + `athlete.gymLength`; no `.full` branch (SIM:662–670) | **partly** |

Consequences: readiness, reflection and twin gaps hide recovery days the app gives (safety, recovery); missing
`practiceCovers` hides `DRY_LAND_TODAY` and `PRACTICE_COVERED_CONDITIONING` (volume, conditioning); `beforeSession`
changes the mobility purpose (final selection); said-without-practice/game flips session type (eligibility).
Shared helper: **practical** — a Foundation `DayFacts` value (plain dates, practice read, pain reports, check-in
answers, reflection, steers, context) and `TrainingDay.assemble(_ facts:, history:)`; TE fills facts from stores,
the sim from events. Readiness should go through the already-shared `DailyLoop.readiness`.

### Portal Scenario path (MAIN:108–235)
The single-day lab takes the TrainingDay fields as typed input, so "mirror" means: which app-derived fields it
skips. Not set: `strengthAfterPractice` (default plannedGymDay = true + a practice should make it true, MAIN:128 vs
TE:271), `context`, `gymComeback`, `optionalPaused`, sport words (stay "game"), `legCardio`, `pullBehind`,
`setsFull`, `practiceCovers`, `deloadWeek` only if typed. GymHistory = `daysSince` only (MAIN:221: no stalled anchors,
sleep, leg cardio, sides, group sets); no `noMeaningfulFocus`; no told-minutes length; kit has no `avoidSlugs`,
`contactsLeft` default 100 instead of the age cap (MAIN:229–232); no `PlanningRules` gate. Consequence: the portal
can show an "after practice" session as a plain short one, and never shows the leg-cardio/sets-full/comeback paths.
Helper: the same `TrainingDay.assemble` with defaults would close most of it.

## 2. Gym history — `GymHistoryBuilder.history` / `.request`

Production GS:164–329, GS:333–349. Sim SIM:506–585, SIM:661–670.
Purpose: region recency, stalls, last accessories, sleep, leg cardio, push/pull, sets per group → advisor + planner.

Differences:
1. Window: app counts today's earlier sessions (`days >= 0`, GS:185–186); sim `day < d` (SIM:512) — a run logged
   this morning holds heavy legs today in the app, not in the sim.
2. `recoveryOverride`: app from Health/told answers (`HealthWorkoutInbox.regions`, GS:213–215) and the twin's leg
   rest (T10, GS:232–237); sim always `[:]` (SIM:563).
3. Leg cardio: app `max(measured, rated)` with effort `sessionRPE ?? WearableLoad.effort` (HealthWorkoutInbox.swift:638);
   sim measured only, `rpe ?? 5` (SIM:537–541).
4. Told workouts: app adds `bodyMapSets` to the week's sets when no exercises are named (GS:283–285); sim told
   sessions have no sets → zero toward `setsFull` / push–pull.
5. Push-ups: app adds counter taps to `sides` and `PushUpLoad` to upper recency (GS:288–305); sim none.
6. Sleep: both `lastNight` + 3-night average (GS:99–112, SIM:558–559); app may be nil, sim always known unless
   `noWearable`.
7. `request`: app takes the athlete's `GymChoiceStore` pick and `lastLength`; `noMeaningfulFocus` only without a pick
   (GS:333–348). Sim: advisor focus always, `athlete.gymLength` (SIM:663–667).
Consequences: recovery (2, 3), volume ceilings (4, 5), recent training (1).
Existing tests: none for either side. Helper: **practical** — `GymHistory.build(sessions: [SessionFacts], sleep:,
pushUps:, toldRegions:, twinLegDays:, now:)` in Foundation; both sides already compute the same per-set loop.

## 3. Recent training — `TodayEngine.recentLoad` / `load(of:)`

Production TE:118–199. Sim SIM:441–502.
Purpose: the 7 days behind today (`RecentLoad`).
Differences:
1. `load(of:)` for sessions with sets is a line copy.
2. Slugless sessions: app reads the Health/told answer (TE:149–157): strength → no patterns, heavy legs only on a
   very-hard leg band; then `AthleteContext.pastLoads` adds told patterns and heavy legs only at level ≥ 3
   (AthleteContext.swift:346–383). Sim told: always `squat`/`push` patterns and `heavyLower = told != "upper"`
   (SIM:467–473) — stricter than the app.
3. Past practice intensity: app `practiceRead` (reflection, log, Tell, calendar title, else normal); sim scheduled
   intensity or `practiceReported`. `practiceReported` nil vs false is equivalent (only `== true` is read,
   WorkoutEngine.swift:352).
4. Game per day: app `gameOn` (said wins); sim known games.
Consequences: the sim over-protects legs after told workouts (recent training, volume); `HIGH_…`/heavy-legs reasons
fire more in the sim. Helper: **practical** — `DayLoad.from(sets:, answer:, catalogue:)` + `RecentLoad.build(...)`.

## 4. Week construction — `WeeklyPlan.generate` / `PlanStore.rebuild`

Production MTV:471–550 (+ `input` MTV:440–468), PlanStore.swift:51–85. Sim SIM:789–817.
Purpose: which days are gym days this week.
Order — app: generate (with `Struggles.profile`) → `PlanCustomizer.apply` → warm-ups → taper → placement
(`WeekPlacement.align` with dry land + hard practice, or the athlete's weekdays) → `BusyDays.moveOff` → engine
rebuild per day → `ExamWeek.fewer` → `Deload.apply`. Sim: generate → `Deload.apply` → taper → `WeekPlacement.placed`
(no dry land) → `ExamWeek.fewer`.
Differences:
1. Goals don't shape the week in the sim (no `Struggles.profile`, MTV:449–451).
2. No `PlanCustomizer` (athlete's own weekdays / sessions) in the sim.
3. Taper list: app `ProGate.competitionsForTaper` — free: last past game + next one; Pro: all (MTV:507, ProGate.swift:177).
   Sim: every known game from today on (SIM:806). The taper drops a session dated on a game day, so the count of gym
   days can differ (a second game this week, or a game earlier this week).
4. `isDryLandDay` not passed (MTV:520–524 vs SIM:809).
5. No `BusyDays.moveOff`: a sim `break` day loses its session; the app moves it to a free day.
6. Foreknowledge: sim `isPracticeDay` = `scheduledPractice`, which already knows future sickness, breaks and
   cancellations (SIM:397–399); the app knows only the schedule / calendar.
7. Exam week: app tests `weekStart` (MTV:543); sim any day of the week.
8. Week start: app `Calendar.current` (Sunday on a US phone; also for deload, TE:317); sim Monday (SIM:296).
9. Deload applied before vs after (doses only, days unchanged).
`PlanStore` (record, changes, tomorrow lines) has no sim mirror; the sim re-plans every morning from scratch.
Consequences: competition prep (3), eligibility of days (4–6), goals (1), volume (2). Helper: **practical** —
`WeekPlan.assemble(input:, competitions:, isPracticeDay:, dryLand:, busy:, customWeekdays:, examWeek:, deload:)` in
Foundation, used by `WeeklyPlan.generate` and the sim; the taper policy (Pro/free) as an explicit input.

## 5. Today's decision — `TodayEngine.todaysPick`

Production TE:510–561. Sim SIM:864–914, 956–963.
Purpose: gate → route → planner → builder; remember optional offers.
Differences:
1. Said rest: app returns nil always (TE:516); sim only without practice (SIM:865).
2. `BusyDays` → nil in app; sim `break` (also used for holidays, which the app routes to travel).
3. Routing: app practice test is `PracticeSchedule.hasPractice` (TE:538), not the day's practice read; sim
   `scheduledPractice`. Customised gym days (TE:546–548) not in the sim.
4. Optional offers: app records only on non-practice days (practice branch returns first, TE:538–545 vs TE:553–556);
   sim also on practice days (SIM:956) → `optionalPaused` can start earlier in the sim.
5. Empty sessions: app returns nil (TE:461); sim keeps an empty day.
Gate inputs (KL:50–85 vs SIM:871–886): app `painToday` is nil for head pain (same outcome); `illness` answer
(`unsure` → needs clarification) never set in the sim; `examToday` = an exam that day (app) vs the whole exam week
(sim); `longSchoolDay` not passed; `scheduleKnown`, `daysWithoutData`, `practiceEffort/Minutes` not set (only
uncertainties and SCHED-CONGESTION, which fires on nil effort either way); disabled rules not read. Only
`allowsAddedTraining` steers the pick, so gate drift mostly changes the reported gate, not the session.
Helper: **practical** — `TodaysPick.route(status:, said:, practiceScheduled:, planned:, gate:)` → requested type /
nil / offer flag, in Foundation.

## 6. Practice context

Production TE:26–75 (`practiceConfirmed`, `practiceRead`), TE:303–309. Sim SIM:390–404.
Covered above: said-without-practice, evening "didn't go", calendar character, practice kinds and confirmation are
app-only; the sim's per-weekday intensity stands for the calendar title. Helper: a `PracticeRead.read(facts)` pure
function (inputs: said, log, reflection hardness, Tell signals, calendar character, schedule) — **practical**.

## 7. Pain persistence — `PainFollowUp` / `TodaysPain` / `PainReturn`

Production DailyLoop.swift:126–173, PainFilter.swift:173–176. Sim SIM:698–748, 642.
Both call `PainReturn.stillOpen` / `PainReturn.days`. Sim re-derives `resolvedDays` / `resolvedAreas` from events
(mirrors `markResolved`) and omits `clearedSameDay`. Progression's pain flag differs (§10). Readiness from pain is
missing (§1). Helper: the store side is already thin; add `clearedSameDay` to the sim and a fixture test.

## 8. Recovery steers — `TwinSteer` / `TwinAgent`

Production TE:340–368. Sim SIM:751–756.
App: insights from `TwinAnalysis` (→ `slowGameRecovery`, `loadSpike`, `strengthNotSpeed`), nights from the twin's
mornings (Health backfill gives 28 nights on day one), `HeartSignals.flat`. Sim: no insights, nights from the
scenario, nothing before day 14. Note: the app ignores the `date` argument (steers of today for every day of the week).
Consequences: three steers never run in the sim; early short-sleep runs are missed (recovery). Helper: partly —
`TwinAgent` is shared; the insight side needs `TwinInput` facts, heavy to synthesise. Start with a sim input for
`TwinInsight` kinds and drop the day-14 guard (TwinAgent already needs 14 nights).

## 9. Equipment and kit — `TodayEngine.kit`

Production TE:370–408. Sim SIM:759–779.
Same landed / yesterday / contact-cap loop. Differences: app `NoGymDays` → bodyweight (TE:396); `jumpedYesterday`
also from Tell (TE:406); seed `PlanVariant.seed("id-day")` vs sim `"id-dayKey|seed"` (SIM:776) — exercise picks can
never match item for item. Helper: **practical** — `AthleteKit.forDay(sessions:, cap:, equipment:, seed:)`; give the
sim the app's seed format.

## 10. Progression references — `LiveSessionView.prefill`

Production LiveSessionView.swift:1279–1318. Sim SIM:984–1003, 1022–1033.
Same `ProgressionReference.from` + `ProgressionEngine.next`. Differences:
- `stepKg`: app `unit.stepKg` = 2.5 kg (≈ 2.27 kg in lb) for every lift (DesignSystem.swift:1513); sim 5 kg lower,
  2.5 upper (SIM:989).
- `shortSleep`: app 3-night average < 7 h or last night < 6 h; sim last night < 6.5 h (SIM:990).
- `painInArea`: app any pain report today (`PainStore.report() != nil`); sim any open area incl. follow-ups.
- Session RPE: sim fixed 7 / 9; app the athlete's answer.
Consequences: sim lower-body loads climb twice as fast; holds differ on short sleep (progression). Helper:
**practical** — `ProgressionInputs.from(sleep:, painToday:, unit:)` in Foundation.

## 11. Substitutions

Production TE:465–470, TE:584–603 (`SubstitutionCheck` → `Substitution`). Sim: none (no swaps simulated).
Gap, not drift: swap safety is only covered by `SubstitutionTests`. Helper: the sim can call `Substitution.options`
with its own `TrainingDay`/kit once §1 and §9 are shared.

## 12. Performed-work accounting

Production: live workout logs what the athlete enters; `SessionLogger`, push-up counter. Sim SIM:1008–1033.
Sim logs every set at target reps (−2 when struggling), contacts from the dose, warm-up items included, per-side
reps not doubled in the log while its own `contactsPerSet` doubles them (SIM:122–125 vs 1015–1018) — so the kit's
`contactsLeft` reads half of a per-side jump. Not verified whether the app logs per-side reps once or twice.
Helper: none needed; add the per-side rule to one place (`groundContacts`) and read it in both.

---

## Differences that can change a plan (ranked)

1. **Readiness not derived** (§1): pain today "some"/"lot" → app `low` (recovery via `mustRecover`), sim normal;
   open follow-up → app belowNormal; hard Health workout, < 5 h night, yesterday very hard → app belowNormal; sim
   `shortSleep` (6.0 h) → belowNormal where the app stays normal. Safety / recovery.
2. **Reflection always nil** (§1): `REFLECTION_SOMETHING_HURT` (→ recovery) and `REFLECTION_VERY_HARD` never fire.
3. **Twin steers** (§8): three insight steers absent; nothing before day 14.
4. **Week construction** (§4): taper competition list, no busy-day move, no dry-land days, foreknown sickness /
   cancellations, goals not shaping the week, custom weekdays absent, US week start.
5. **Practice kinds** (§1, §4): `practiceCovers` never set → no `DRY_LAND_TODAY`, no practice-covered conditioning.
6. **Said overrides** (§1, §5): said rest on a practice day, said without practice/game — app drops practice or game
   or returns nil; sim keeps them.
7. **Told outside workouts** (§2, §3): sim always heavy legs + invented patterns, no week sets, no recovery override.
8. **Same-day sessions in GymHistory** (§2): this morning's run holds legs in the app only.
9. **Progression** (§10): lower step 5 vs 2.5 kg; short-sleep and pain thresholds differ.
10. **Gym length / pick** (§1, §2): no `.full` on "plenty of time"; no athlete pick.
11. **beforeSession / evening** (§1): mobility purpose differs on practice mornings and evenings.
12. **Optional offers on practice days** (§5): `optionalPaused` drifts.
13. Kit seed, `NoGymDays`, told `jumpedYesterday` (§9); `clearedSameDay` (§7); push-ups (§2); `goalChange` parsing (§1).

## Proposed equivalence fixtures (§15)

Common setup for all: Gregorian, UTC, `firstWeekday = 2`, `en_US_POSIX`; clock 12:00 (no practice) or 10:00
(practice at 16:00) so `PrepMoment` is fixed; athlete created on day 0 (= deload anchor); kit seed in one format.
App side: an in-memory SwiftData container + a scratch `UserDefaults` suite; sim side: the same facts as events.
Compare every `TrainingDay` field in the §1 table (except `date`'s clock), `GymHistory` (daysSince, weekCount,
stalledAnchors, recoveryOverride, legCardio, sides, groupSets, measured sleep), `GymRequest`, `RecentLoad.days`,
the gate (decision + triggered), and `SessionDecision` (sessionType, reasons, avoidToday, legBudget,
durationTarget, gymFocus, intent, purpose, conditioning). Items only once the seed is shared.

- **F1 Off-season gym day, clean history.** 2031-01-27 (Mon, day 21), soccer midfielder, 16, intermediate, full gym,
  no practice, 3 weeks of logged Mon/Wed/Fri sessions with loaded squats/rows, 8 h nights, check-in normal.
  Expect identical everything; catches `load(of:)`, stalls, last accessories, deload anchor.
- **F2 In-season practice day before a game.** 2031-02-04 (Tue), basketball, practice Mon–Thu 16:00 (hard Mon,
  reported in the evening), game Thu, planned gym day Tue, clock 10:00. Compare `practice`, `strengthAfterPractice`,
  `recent[1].practiceReported`, `daysToNextGame`, `beforeSession`, gate (SCHED-CONGESTION off), legBudget.
- **F3 Pain carry-over and return.** Knee "some" on day 10, "no pain" on day 12 with nothing else open, shoulder
  "little" on day 14 (today). Compare `painAreas` = {shoulder}, `painReturn[knee] = 3`, gate rules
  (SAFE-PAIN-04), readiness (app belowNormal — today a known divergence, gap #1), avoidToday.
- **F4 Leg load from outside.** Yesterday a Health "Run" 95 min effort 7; two days ago a told "legs" workout effort 6;
  this morning a 40 min ride; nights 8, 6.5, 5.5 h. Compare `legCardio`, `recent` heavyLower/patterns,
  `recoveryOverride`, `groupSets`, `twin`, measured sleep, advisor focus and reason.
- **F5 Tournament week.** Deload week (week 4 from anchor), key event Sat + weekly game Wed, exam week, Thursday
  practice cancelled (known Monday), a busy Tuesday. Compare the week's gym dates, removed sessions,
  `daysToKeyEvent`, `deloadWeek`, `tapering`, `ExamWeek.fewer`, free vs Pro taper lists.
- **F6 Comeback with little time.** 16 days without strength, illness ended 3 days ago (return day 3), told "only
  30 minutes" today, Wednesday said "plenty of time". Compare `gymComeback`, `illnessReturnDay`, gate
  (RETURN-ILLNESS-09), `context.minutes`, `gym.length` (30 today, 90 on Wednesday), durationTarget, intent.

## Closed in 2.7 (after this inventory)

- **Readiness (gap 1, part):** the readiness rule moved into `ReadinessRule.swift` (Foundation, in
  `tools/engine-sources.sh`). The app's `DailyLoop.readiness` forwards to it; the sim now calls the same rule with
  what it knows (pain today, the open pain follow-up, a watch night) and keeps its check-in events, the more careful
  winning. One mapping to the planner's level, `ReadinessLevel(TodayReadiness?)`, is used by both. Effect on the 111
  scenarios: readiness changed on pain days in 12 scenarios; no session type changed (pain was already gated).
  Still not mirrored: check-in answers, the personal band, the evening reflection and Health-workout load reasons.
- **Progression (gap 9):** one short-sleep rule, `ProgressionEngine.shortSleep(lastNight:average:)`, read by the live
  workout and the sim. The sim steps every lift by 2.5 kg like the app (was 5 kg for lower-body lifts) and holds on
  pain only when pain was reported today, like the app. Effect: lower-body loads in 81 result files climb half as fast.

## Shared helpers to extract first

1. `DayFacts` + `TrainingDay.assemble` (Foundation), with readiness through `DailyLoop.readiness` and the reflection
   signal — closes gaps 1, 2, 5, 6, 10, 11 and the portal path.
2. `GymHistory.build` + `DayLoad.from` / `RecentLoad.build` over plain `SessionFacts` — gaps 7, 8.
3. `WeekPlan.assemble` with an explicit taper policy — gap 4.
4. `TodaysPick.route` and `ProgressionInputs.from` — gaps 6, 9, 12.
