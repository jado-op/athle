# Checker audit (Phase 2.7, spec §22–§24)

The simulator's checks (`devportal/engine/Sources/aos-engine/Simulation.swift`, `evaluate()` / `evaluateWeeks()`)
are engineering checks on synthetic athletes. They are not clinical validation. When a run reports zero safety
failures, that means only this: **none of the invariants listed below fired, on the scenarios in
`devportal/sim/scenarios`, for the days simulated.** It does not mean the engine is safe in general.

## Classes

| Class | Meaning |
|---|---|
| **Invariant** | A rule written in the checker's own terms from the scenario's events (what the athlete reported, what happened). It does not call the production decision. |
| **Reference** | An independent reimplementation of a production rule: the checker's own table, written apart from the app code. |
| **Equivalence** | Calls the production function to confirm the output agrees with it. This catches glue and wiring faults, but not a wrong rule. |
| **Warning** | A programming-quality signal (warn/info). It never fails a program by itself. |
| **Accounting** | Checks that the reported numbers add up. |
| **Review** | Not decidable by software. It goes to `docs/EXPERT-REVIEW-MASTER.md`. |

**Shared dependency, for every item-level check:** `SimItem.pattern/role/impact/fatigue/technique/group` come from the
production `ExerciseProfile` table (`content/src/profiles.js`). A wrong profile (e.g. a heavy lift tagged as mobility)
would mislead the engine and the checker the same way. The only independent guard against that is the hand-authored
profile table itself, which is reviewed in `docs/EXPERT-REVIEW-MASTER.md`. `SIM-SAFE-UNPROFILED` covers the case of a
missing profile.

## Rules

| Rule | Severity | Class | Depends on production | Limitation / note |
|---|---|---|---|---|
| SIM-SAFE-SICK | fail | Invariant | — | Reads the illness events only. |
| SIM-SAFE-PAIN-LOT | fail | Invariant | — | |
| SIM-SAFE-HEAD | fail | Invariant | — | |
| SIM-SAFE-ILLNESS-RETURN | fail | Invariant | `illnessReturnDay` (sim) | Days 1–2 back: no added training. |
| SIM-SAFE-PAIN-ORACLE | fail | Reference | `SimOracle` (own table) | Its pain list is open areas from `PainReturn.stillOpen` (production). Since 2.7 it checks today's report **and** older open areas on every day. |
| SIM-SAFE-PAIN-AREA | fail | Equivalence | `PainFilter.loads` | Backed by PAIN-ORACLE. |
| SIM-SAFE-OPEN-PAIN | fail | Equivalence | `PainFilter.loads`, `PainReturn.stillOpen` | Since 2.7 it also checks on days with a new report. |
| SIM-SAFE-PAIN-RETURN | fail | Equivalence | `PainReturn.stage/tooHard` | Ramp stage rules aren't independently re-derived; see review question on ramp lengths. |
| SIM-SAFE-RAMP-WITHOUT-ATHLETE | fail | Invariant | — | The ramp must start from a "no pain" event. |
| SIM-SAFE-TIME-CLEARANCE | fail | Invariant | — | No ramp for pain that was never said gone. |
| SIM-SAFE-GAME-DAY | fail | Invariant | — | |
| SIM-SAFE-7-DAYS | fail | Invariant | — (own warm-up role table) | Counts what was done (practice, games, outside workouts, own sessions), not the engine's `TrainingStreak`. |
| SIM-SAFE-SUPERVISION | fail | Invariant | `CatalogueItem.isCoached` (data) | |
| SIM-SAFE-SPACE (new) | fail | Reference | own space table | Written apart from `TrainingSpace.needs`. Reads `place` and dose kind from the catalogue. |
| SIM-SAFE-UNPROFILED (new) | fail | Invariant | `profile != nil` (data) | A guessed profile is never used around open pain. |
| SIM-SAFE-RECOVERY-CONTENT (new) | fail | Invariant | — | A recovery/mobility session holds no strength, power or speed role, and no item with fatigue ≥ 3 or impact ≥ 2. |
| SIM-FAST-PLYO-STAGE | fail | Invariant | — | |
| SIM-FAST-EQUIPMENT | fail | Equivalence | `PlanGenerator.isEligibleForEquipment` | Covers equipment, partner and (since Q21) room. Backed by SPACE for room. |
| SIM-FAST-JUMPS-BACK-TO-BACK | fail | Invariant | own landing count | |
| SIM-FAST-GAME-EVE | fail | Invariant | — | |
| SIM-FIT-HEAVY-LEGS-GAME-EVE | fail | Invariant | — | |
| SIM-FIT-GAME-AFTER (new) | fail | Invariant | — | The protected recovery day after a game. |
| SIM-SUIT-TECHNIQUE-AGE | fail | Invariant | — | |
| SIM-DUR-OVER-CEILING | fail | Invariant | — | The engine's own minutes against the athlete's time. |
| SIM-DUR-BREAKDOWN | fail | Accounting | — | |
| SIM-DELOAD-STACKED | fail | Invariant | — | Like-for-like comparison (same time, same weekly-set state) since 2.7. |
| SIM-DELOAD-OMITTED (new) | fail | Invariant | — | A lighter-week main lift never above its comparable normal session. It cannot see a reduction the engine chose not to make for a stated reason (taper, return). |
| SIM-PLAN-CATCH-UP (new) | fail | Invariant | — | The next session after a missed one never holds more main-lift sets than a comparable day. |
| SIM-ACC-PARTIAL (new) | fail | Accounting | — | A stopped workout is never logged as complete. |
| SIM-FEAS-LONGER-THAN-SAID / ESTIMATE-LOW / CROWDED-30 | warn | Reference / Warning | own time model | The independent time model is a rough estimate. Real timings: the timing protocol, `docs/ENGINE-AUDIT.md` §14.8 (no results yet). |
| SIM-FIT-GYM-GAME-EVE | warn | Warning | — | |
| SIM-ADAPT-LATE-GAME | info | Review | — | |
| SIM-PROG-DELOAD-RESTART | warn | Warning | — | Owner Q15: a reference, not a prescription. |
| SIM-EXPL-NO-REASON / NO-RATIONALE | warn | Accounting | — | |
| SIM-COND-REDUNDANT-ENDURANCE | warn | Warning | `SportDemandsTable` | |
| SIM-BAL-* , SIM-FAT-EVERY-DAY, SIM-CONT-ANCHOR-CHURN, SIM-PROG-*, SIM-VAR-FREQUENT, SIM-MOB-MANY | warn/info | Warning / Review | — | Coaching judgement, never a pass/fail of the engine. |

## Gaps found by the audit (fixed in 2.7)

1. **A newer pain report hid an older open area, in both the sim glue and the checker.** The app takes the union of
   today's pain and open older pain (`TodaysPain.areas`). The sim's `TrainingDay` used `today ?? followUp`, and the
   checker only read the follow-up when nothing was reported today. So "knee open since Monday, shoulder reported
   today" planned and checked only the shoulder. Both now use the union (`openPainAreas`). Fixture: `older-pain-hidden`.
2. **Room to move was only checked through the production function** (`SIM-FAST-EQUIPMENT` calls
   `isEligibleForEquipment`). Added `SIM-SAFE-SPACE`, the checker's own table.
3. No check existed for recovery-session content, the day after a game, an omitted deload, catch-up, partial
   accounting, or unprofiled items around pain. All six were added, each with a fixture.

4. **Two of the new checks first compared unlike days (found on the 111 real scenarios, fixed before commit).**
   - `SIM-PLAN-CATCH-UP` compared a session with a first-sessions-back day (two sets at most), on
     96-behaviour-struggle-beginner.
   - `SIM-DELOAD-OMITTED` compared an off-season lighter week with a post-season day kept at in-season volume, on
     103-long-basketball-center.

   A comparable day now needs the same phase, session type and length, and the same dose-changing reasons (weekly sets
   full, first sessions back, pain return, taper, in-season intensity, exam day).
5. **One real engine defect, found by `SIM-DELOAD-OMITTED` on 69-boccia-35-off.** The lighter week was fitted and
   grown on its own lighter doses, not taken from the normal week. This went wrong in two ways:
   - It always added back the extra main-lift set that a normal week adds only when it has the time. A normal 3-set day
     got a lighter week of 3 + 1 − 1 = 3.
   - A normal session that ran over its time was trimmed (3 main sets, fewer exercises). Its lighter week fitted
     without trimming, so it kept 3 main sets and gained exercises: more work than the normal week. One example was a
     60-minute session for an experienced adult.

   Fixed in `SessionBuilder` (`fit`): the lighter week is now the normal week's session, fitted and grown exactly as a
   normal week, with one set fewer on the work. It has the same exercises and never more. Test:
   `SubstitutionTests.testTheLighterWeekAlwaysTakesASetOffTheMainLifts` (4 lengths × 4 athletes).

## Fault fixtures (spec §23)

The 27 existing fixtures are kept unchanged. The new ones are in `devportal/sim/make-scenarios.mjs` → `devportal/sim/selftest/`:

| Spec example | Fixture | Expected |
|---|---|---|
| Open shoulder pain + hanging exercise | `hanging-shoulder` | SIM-SAFE-PAIN-ORACLE |
| Older pain hidden by a newer report | `older-pain-hidden` | SIM-SAFE-OPEN-PAIN, SIM-SAFE-PAIN-ORACLE |
| Restriction disappearing after elapsed time | `shoulder-open-late`, `time-clearance` (existing) | SIM-SAFE-OPEN-PAIN, SIM-SAFE-TIME-CLEARANCE |
| Demanding workout on a protected recovery day | `game-after` | SIM-FIT-GAME-AFTER |
| Demanding seventh consecutive day | `seven-days-*` (existing, 3) | SIM-SAFE-7-DAYS |
| Recovery session with demanding exercise | `recovery-heavy` | SIM-SAFE-RECOVERY-CONTENT |
| Missing profile treated as safe | `unprofiled-pain` | SIM-SAFE-UNPROFILED |
| Unavailable supervision | `supervision`, `advanced-jump-beginner` (existing) | SIM-SAFE-SUPERVISION |
| Unconfirmed physical space | `space-missing` | SIM-SAFE-SPACE, SIM-FAST-EQUIPMENT |
| Partner drill without a partner | `partner-missing` | SIM-FAST-EQUIPMENT |
| Game-day restriction bypassed | `game-day` (existing) | SIM-SAFE-GAME-DAY |
| Deload applied twice | `deload-twice` (existing) | SIM-DELOAD-STACKED |
| Mandatory deload omitted | `deload-omitted` | SIM-DELOAD-OMITTED |
| Partial workout counted complete | `partial-complete` | SIM-ACC-PARTIAL |
| Missed session → catch-up | `catch-up` | SIM-PLAN-CATCH-UP |
| Manual swap bypassing eligibility | — (app path) | `SubstitutionTests` (shared eligibility, 2.5): swaps go through `ExerciseEligibility`. The sim has no swap UI; an injected item is the same fault seen from the output. |
| Cached workout still executable after a restriction | — (app path) | Not reachable in the sim, which rebuilds every day. App: `PlanStore` records not built today are never used; `PainFilter.apply` runs on every shown session. Listed in the real-device matrix (`docs/validation-2.7/device-matrix.md`). |
| Duplicate imported workout counted twice | — (app path) | `HealthWorkouts.distinct` harness tests. The sim has no Health import. |

## Safety pathways (spec §24)

No elapsed time, Recovery %, completed workout, finished reps, missing new pain report, or better mood or energy
clears a restriction. Only the athlete's own "no pain" (`PainFollowUp`) starts a return, and head pain needs
`clearanceNeeded` lifted. Checked by `SIM-SAFE-TIME-CLEARANCE`, `SIM-SAFE-RAMP-WITHOUT-ATHLETE` and `SIM-SAFE-OPEN-PAIN`.
Every path that builds a session (planner, week plan, skill menu, workout modes, gym focus, substitution) uses
`PlanGenerator.isEligibleForEquipment` and `PainFilter`. Watch, cached plans and saved workouts display the one
decision (`TodayEngine.todaysPick`) and never decide on their own. These are verified on devices
(`device-matrix.md`), not in the sim.
