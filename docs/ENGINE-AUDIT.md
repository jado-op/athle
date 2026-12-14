# Workout engine audit (simulation lab, phase 1)

2026-12-11. Scope: everything that decides a training day, from the stores to the
built session, and what the developer portal's scenario lab could already test.
Companion: `docs/SIMULATION-BASELINE.md` (what the new long-term simulator found).

## 1. The decision path today

```
stores (check-in, pain, schedule, games, logged sets, Health, Tell)        ← app only (SwiftData, UserDefaults)
  └─ TodayEngine.trainingDay / kit / GymHistoryBuilder.history+request      ← app only, reads the stores
       └─ TrainingDay ──► PlanningRules.evaluate (safety gate)              ← Foundation (KnowledgeSystem.swift)
                      ──► GymAdvisor.advise → GymRequest                     ← Foundation
                      ──► SessionPlanner.decide → SessionDecision            ← Foundation (WorkoutEngine.swift)
                      ──► SessionBuilder.build → GeneratedSession            ← Foundation
       └─ TodayEngine.todaysPick: routing (sick/game/rest/busy → nothing; light → mobility;
          travel; practice day → after practice; customized slot; else the engine)
PlanStore.rebuild ─► WeeklyPlan.generate: PlanGenerator → PlanCustomizer → Deload → TaperApplier
                     → WeekPlacement.align (was WeeklyPlan.alignToSchedule) → BusyDays.moveOff
                     → each day rebuilt by TodayEngine.session → ExamWeek.fewer → Deload
```

"One brain" holds: Home, Workout, Watch and widgets only read `todaysPick` / `PlanStore`.

## 2. What was testable before this pass

- `tools/engine-harness.sh`: unit tests of the Foundation files (rules, builder, twin…).
- Dev portal lab (`aos-engine plan`): **one day**, inputs typed by hand (recent days, gym
  history, readiness). No memory between days, no week plan, no safety gate, no taper or
  deload, no progression. A plan could only be judged a day at a time.

## 3. Changes in this pass (implemented)

| Change | Why |
|---|---|
| `WeekPlacement.align` (new Foundation file, body moved verbatim from `WeeklyPlan.alignToSchedule`, which now calls it) and `ExamWeek` moved beside it | The week's gym-day placement was app-only; the simulator now runs the real one. Behaviour unchanged; existing tests call the old names. |
| `KnowledgeSystem`, `TaperCalculator`, `TaperApplier`, `PainLevel`/`PainReport` added to `tools/engine-sources.sh` | The safety gate, the taper and pain reports compile on Linux (harness + portal). Harness green. |
| `devportal/engine/Sources/aos-engine/Simulation.swift`: `aos-engine simulate` / `suite` | Day-by-day simulation over 1–24+ weeks on the real engine (see baseline doc). |
| `devportal/sim/make-scenarios.mjs` → 22 fictional athletes in `devportal/sim/scenarios/` | The athlete library. |
| `.github/workflows/simulation.yml` | Runs every scenario on each engine change; fails on any safety violation; results as an artifact. |
| **Bug fix** `SessionBuilder.pickAnchor` | When both top candidates for an anchor slot had stalled, the stall filter emptied the list and `% 0` crashed the app (found by the 24-week powerlifter). Now it keeps both. |

## 4. Findings about the engine's structure

1. **Day assembly lives in the app layer.** `TodayEngine.trainingDay`, `.kit`, `.load(of:)`
   and `GymHistoryBuilder` read SwiftData and UserDefaults directly, so no test can run them
   off the phone. The simulator mirrors them (each mirror names the function it copies).
   Risk: drift. Proposal: extract a Foundation `DayAssembly(facts) -> TrainingDay` that both
   call (the pattern `TrainingCalendar.items(Facts)` already uses).
2. **Dead second planner.** `WeekPlanner.gymSessions/gymDays` (WorkoutEngine.swift) is only
   used by tests. The live rule is `PlanGenerator.sessionsPerWeek` + `WeekPlacement`. They
   disagree (WeekPlanner caps beginners at 2 and counts practice days). Proposal: delete it
   or make it the one rule, after the owner decides which.
3. **The day doesn't know the week's volume.** On a day the week plan left free,
   `SessionPlanner` still picks `conditioning` when `conditioningRemaining ≥ 20` and an
   after-practice session on every practice day (`todaysPick` asks for it). Nothing caps the
   sessions in a week except `SCHED-REST-07` (seven days in a row), which then removes a
   *planned* gym day. See baseline finding B2.
4. **Deload on today's session (to verify).** `WeeklyPlan` applies `Deload` to planned
   sessions; `todaysPick` builds today fresh through the engine and no `Deload` call was
   found on that path (`LiveSessionView` applies it to progression targets only). If so, the
   deload week's volume cut never reaches the session the athlete does.
5. **Morning congestion rule.** `SCHED-CONGESTION-05` blocks any added training on a practice
   day before a game while the practice effort is unknown — which it always is in the
   morning. Conservative by design; worth an owner decision.
6. **Pain filter is muscle-based.** `PainFilter.loads` checks the item's muscles against an
   area's list. Shoulder lists deltoids/rotator cuff but not the lats, so hanging and overhead
   pulls (band-assisted pull-up: lats 0.8, biceps 0.5) pass with an open shoulder pain.
   Needs a review by a clinician/S&C coach before changing (baseline finding B1). **Phase 2.1:**
   joint rule added beside the muscle list (§7); the area tables still need that review.

## 5. Evidence audit (classification, no new citations)

The engine's sources are in `docs/TRAINING-RESEARCH.md`, `docs/GYM-ALGORITHM-RESEARCH.md`,
`docs/WEEK-BALANCE-RESEARCH.md` and the rule labels in `KnowledgeSystem.swift`. This pass
classified the rules the simulator exercises; nothing new was cited.

| Rule | Label in code / doc | Class |
|---|---|---|
| SAFE-CONCUSSION-01 (head = no training) | guidance (R30, R31) | Research-supported (consensus statements) |
| SAFE-ILLNESS-02, SAFE-PAIN-03/04 | guidance (R03) | Indirectly supported (general youth-sport guidance) |
| ELIG-SUPERVISION-03 | guidance (R05) | Indirectly supported |
| SCHED-REST-07 (≥1 day off in 7) | guidance (R03, R04) | Indirectly supported |
| SCHED-CONGESTION-05, SCHED-SCHOOL-10, SCHED-COMPETITION-06, RETURN-ILLNESS-08/09 | heuristic | Coaching heuristic |
| DATA-UNKNOWN-04 | product | Product rule |
| Pain return 1–3 / 4–7 / 8–10 day stages (`PainReturn`) | CLAUDE.md, no study | Coaching heuristic — **requires review** |
| Anchors fixed for 4-week blocks, stall → sibling | GYM-ALGORITHM-RESEARCH | Indirectly supported |
| Two steady sessions → step; APRE (`ProgressionEngine`) | GYM-ALGORITHM-RESEARCH A-rules | Research-supported (APRE), youth step sizes heuristic |
| Leg cardio holds (run ≥ 90 min at 6+ → 2 days) | WEEK-BALANCE-RESEARCH | Coaching heuristic |
| Weekly set ceilings (12/14/18, in season ≤ 12) | WEEK-BALANCE-RESEARCH | Indirectly supported |
| Pull ≥ push balance | TRAINING-RESEARCH | Indirectly supported |
| Weekly jump-contact caps by age | PlanGenerator | Coaching heuristic — **requires review** |
| Pain area ↔ muscle lists (`PainFilter`) | none | **Requires review** |

## 6. Remaining uncertainties

- The simulator's synthetic athlete does every session offered, reaches every rep, and its
  starting loads are invented. Progression results show the logic, never real adaptation.
- The realistic-duration model is a second opinion with stated assumptions, not a measurement.
- Twin insights (learned patterns) aren't simulated: only the sleep and flat-days steers.
- Not simulated yet: Tell parsing, practice kinds (dry land), customized plan slots, the
  readiness band applier, push-up counter load.

## 7. Phase 2.1 — the pain pipeline (2026-12-13)

Started from baseline finding B1 (open shoulder pain still got hanging pulls) and audited every
path pain takes, not only the muscle list. Three kinds of claim are kept apart here:
**software check** (code and tests prove the rule is applied as written), **evidence** (a study
supports the rule), **clinical review** (a qualified person agreed). Everything below is a
software check. None of it is evidence or a clinical review.

### Where pain comes in, and what each path does

| Input | Before | Now |
|---|---|---|
| Morning check-in "pain" | report saved, area out today | unchanged |
| Morning check-in "no pain" | marks gone; a report from **the same day** (e.g. a Watch report that morning) was deleted — that area skipped the ten-day ramp | `PainStore.clearToday`: the report moves to a cleared list and still ramps (`PainReturn.days(clearedSameDay:)`) |
| Safety card "It's gone" | deleted today's report — no ramp | same fix (`clearToday`) |
| Evening "Something hurt" | joins the day's report | unchanged |
| Health workout check "hurt" | report; head → concussion steps | unchanged |
| Tell ATHLE | report; head knock → concussion steps | unchanged |
| Watch "Something hurts" | report saved, **head did not pause training** | head → concussion status + parent notice, like the phone |
| Live workout "Something hurts" / voice | report saved, **head did not pause training** | same fix |
| Live workout "It's fine, keep going" | nothing saved | unchanged on purpose: it is the escape for a voice false positive; the athlete said it isn't pain |

### Holes found in the rules

1. **Muscle list, not joint (B1).** `PainFilter.loads` compared an item's muscles with a list per
   area. A pull-up's lats aren't "shoulder", so it passed. Now an item also counts as loading an
   area by what the joint does (`PainFilter.loadsJoint`): pattern (push, pull, throw, carry…),
   region, held load (bar, dumbbell, cable…), resting on the arms (plank, push-up, crawl), impact,
   per area. Deliberately broad. Items without a profile are untouched, so the old tests hold.
2. **Time was clearance after 21 days.** `PainFollowUp.pending` only looked at the last 21 days:
   on day 22 a never-said-gone shoulder came back at full load. In the pitcher scenario this put
   chin-ups back from day 35. Now nothing expires (`PainReturn.stillOpen`).
3. **A newer report hid an older one.** Only the newest open report counted, so a knee never said
   gone was back in full once a shoulder was reported. Now every report after the last "no pain"
   stays open, joined (all areas, the higher level).
4. **The gym advisor could pick the painful half.** With knee pain it could still choose legs (the
   session builder then emptied it). Lower pain now blocks legs and full body; upper pain
   (shoulder, chest, arm, back, neck) blocks upper and full body, with the reason "Pain in your
   knee — it stays out until you say it's gone".
5. **Kept, needed an owner decision (done in §8):** a report older than 21 days that is said gone comes back
   without the ten-day ramp (`PainReturnTests.testReportsOlderThanTheFollowUpWindowDontRamp`
   pins it). Removing that window is safer; changing an existing test needs the owner's OK.

Readiness never clears pain: a "good" morning, Recovery %, or the ten days passing don't touch
any of it (`PainSafetyTests.testFeelingGreatDoesNotClearPain`).

### Making the checks prove themselves

The simulator's pain checks called the same `PainFilter.loads` they were checking — a filter
gap could never show up as a failure ("zero safety failures" meant nothing for pain). Now:

- `SimOracle` — a separate table of joints and movement patterns, written apart from
  `PainFilter`, checks every item on a pain day (`SIM-SAFE-PAIN-ORACLE`).
- `devportal/sim/selftest/` — 13 fixtures, each planting one fault in the engine's output
  (`inject`) and naming the checks that must catch it (`expect`): a session on a sick day, with
  a lot of pain, with head pain, on illness return day 1, pull-ups on shoulder-pain day,
  chin-ups four weeks after shoulder pain never said gone, box jumps on knee return day 2, a ramp
  nobody asked for, a ramp on time alone, training on a game day, a coached lift for a lone
  beginner, depth jumps at 13, back squats on a game eve. CI fails when any check stays silent.
- `SIM-SAFE-7-DAYS` read the engine's own gate result at this point; §8 gives it its own count.

### Tests

`app/ATHLETests/Sources/PainSafetyTests.swift` (harness): the pitcher's open shoulder over every
focus and length; every area × six sports × every focus; a muscle list isn't the whole joint;
feeling great doesn't clear; a ramp never relaxes open pain; the advisor avoids the painful half;
the ramp takes the joint broader; pain said gone the same day still ramps; open pain never
expires; a newer report never hides an older one.

## 8. Phase 2.2a — safety finish (2026-12-13)

Owner decisions (2026-12-13): no 21-day limit on unresolved pain; an older report said gone still
eases back in; the ten-day ramp is **a conservative programming restriction, not a validated
return-to-sport protocol** — it needs professional review before it is called anything else.

### Four things the app keeps apart

| | What it means | Who can say it | What the app does |
|---|---|---|---|
| **No pain** | the athlete says an area doesn't hurt at all now | the athlete, per area | starts the ten-day ramp for that area only |
| **Professional clearance** | a doctor, physio or athletic trainer says the athlete may train fully | a qualified person, outside the app | the app never records or implies it |
| **Gradual return** | the ten-day ramp: lighter, nothing all-out, then no max sprints or new bests | the app, after "no pain" | `PainReturn` (reason `PAIN_RETURN`, private) |
| **Full return** | no restriction left | only after the ramp, and never stated as cleared | the area is simply no longer eased |

Time, Recovery %, a good check-in or symptoms fading never count as "no pain", and nothing in the
app counts as clearance. The ramp's copy stays "easing back in", never "cleared" or "healed". The
head is not on this path: head pain pauses training and follows the concussion steps
(`trainingPausedAfterHeadInjury`), which need a healthcare provider's OK — the CDC HEADS UP
return-to-sport guidance (https://www.cdc.gov/heads-up/guidelines/returning-to-sports.html)
describes a stepwise return that starts only after a provider says so. Return to sport after
injury is described as a continuum (return to participation → return to sport → return to
performance), decided together with clinicians, not by a single date (Ardern et al. 2016, Bern
consensus, https://doi.org/10.1136/bjsports-2016-096278; population: athletes after musculoskeletal
injury; a consensus statement, not a trial). The app's ramp sits inside "participation" and is
not a substitute for that decision.

### What changed

1. **No window on open pain or on the ramp.** `PainReturn.days` no longer ignores reports older
   than 21 days; an old report said gone eases back in like a new one. The old test pinning the
   window was replaced (owner's OK) by `testAnOldReportSaidGoneStillEasesBackIn`.
2. **"No pain" is per area.** Before, any "no pain" answer closed every open area: knee on Monday,
   shoulder on Wednesday, "shoulder's better" on Friday closed the knee too. Now:
   - with open areas, the morning check-in first asks about each one on its own ("Still hurts" /
     "Gone", where Gone means not hurting at all, not just better), then "Any other pain?";
   - `PainFollowUp.markResolved(areas:)` keeps per-area gone days (`safety.painResolvedAreas`,
     sealed); the safety card's "It's gone" closes only today's areas;
   - a general "no pain" closes everything only when no area was open (nothing to confuse it with);
   - an area said gone *before* it hurt again doesn't close the newer report; an area reported again
     after its gone starts over.
   - The one-tap "Feeling normal" check-in isn't offered while any area is open.
3. **Today's report no longer hides older open areas** (`TodaysPain.areas` = today ∪ still open).
4. **Unknown is never safe.** Catalogue audit (1,022 items): every item has a profile, but 697 are
   sport skill drills with only a region (mostly "upper/trunk") and no joint breakdown — a
   pitching drill passed a painful knee. `PainFilter.loadsJoint` now treats any skill drill, any
   item without a profile and any pattern outside the known list as loading every area (head and
   "other" excepted). Patterns: skill 697, hinge 43, isolation 39, push 35, squat 26, pull 26,
   jump 23, unilateral-lower 22, conditioning 18, mobility 16, anti-rotation 15, throw 12, sprint
   11, change-of-direction 8, carry 8, locomotion 6, deceleration 6, balance 5, rotation 5,
   breathing 1. A test fails when an item has no profile or a new pattern appears. Cost: with any
   open pain, no sport drill in the gym session — the sport itself is practice's job, and the
   athlete with pain should show it to someone anyway.
5. **Conditioning skipped the ramp.** The conditioning pick had its own filter: today's pain, but
   not an area easing back in. The new rest checker's re-run surfaced an easy run on day 2 of a back
   coming back (golf). It now applies the same ramp check as every other item.

### Seven days in a row, checked independently

`SIM-SAFE-7-DAYS` read the engine's own gate result (`SCHED-REST-07`), so it could never fail on
its own. It now counts what the athlete actually did: practice that happened, games played,
outside and Health workouts, and ATHLE's own sessions — gentle recovery and mobility don't count.
ATHLE adding demanding work on the seventh demanding day in a row fails. Three planted fixtures
(six days of practice, six days of outside workouts, seven ATHLE sessions) must be caught.

On its first run it failed 9 of 22 scenarios (golf, volleyball, swimmer, sprinter, tennis, rower,
gymnast, no-wearable, powerlifter): the planner only forced recovery at **seven** days before
today (= the eighth day), and a performance athlete's six gym days plus a weekend practice filled
the week. The planner now gives gentle recovery when six days were trained before today
(`mustRecover`, reason `MANY_DAYS_IN_A_ROW`). The gate rule `SCHED-REST-07` still says
`daysTrainedInARow >= 7`, pinned by `PlanningRulesTests` — its explanation says "seven days";
aligning it to 6 needs the owner's OK to change that test. The planner check makes it moot in
practice. The engine's own count still includes recovery sessions, so it is stricter than the
checker (more rest, never less). After the fix: 0 safety failures in 22 scenarios; 16 of 16
checker fixtures caught.

### Still needs professional review

- The ten-day ramp's stages and what counts as "too hard" at each.
- Whether "Gone" in the check-in is the right question for every area, and how a recurring area
  (the twin's "show it to someone" line after two occasions in 8 weeks) should change the ramp.
- The joint table in `PainFilter.loadsJoint` and the simulator's `SimOracle`.

## 9. Phase 2.2b — the same plan on every launch (2026-12-13)

Swift seeds its hash function per process, so anything that walks a `Set` or `Dictionary` can come out in a
different order on the next launch. Three places let that order reach the plan:

| Where | What changed with the order | Fix |
|---|---|---|
| `SessionBuilder.relevance`, `PlanGenerator.sportRelevance` | float sums over an item's qualities — a different summing order rounds differently, and two near-tied exercises swap | sum over `qualities.keys.sorted()` |
| `TodayEngine` (recent sessions → slugs) | `Array(Set(slugs))` fed the recent-pattern reading, which decided whether today's upper session leans push or pull — the same athlete could get a different session after relaunching the app | first-appearance order (`seen.insert`) — mirrored in `Simulation.swift` |
| Simulation checkers (anchors, loads, exercise counts, bests) | only the order of reported findings | iterate sorted by key |

Check: the full suite run three times with random hash seeds and once with `SWIFT_DETERMINISTIC_HASHING=1` gives
identical results for 22 of 22 scenarios (`devportal/sim/same.py`). Before the fix 19 of 22 differed. CI guard:
`simulation.yml` runs the suite twice more without deterministic hashing and fails if any scenario differs from
the deterministic run or between the two.

## 10. Phase 2.2c, step 1 — the week keeps its day off (2026-12-13)

The simulator showed whole weeks without any ATHLE session. The chain:

1. Practice Monday–Friday plus a weekend gym day filled six days; the seventh became recovery (`MANY_DAYS_IN_A_ROW`).
2. That recovery session — foam roll, stretches, an easy bike flush, breathing — counted as a training day.
3. So the streak never broke, `SCHED-REST-07` (seven days in a row → no added training) fired every morning of the
   next week, and the athlete got nothing until a day with no practice came round.

Fixes:

| Change | Where |
|---|---|
| A session whose every set is prep, mobility or recovery work, or an easy flush (conditioning at fatigue 1, no impact), is part of resting and doesn't count toward days in a row. An unknown exercise, a Health or told workout without sets, practice and games still count. | `TrainingStreak` (WeekPlacement.swift); `TodayEngine.countsAsTraining`, the gate's context (KnowledgeLink), the simulator |
| When practice, games and the chosen gym days would fill all seven days, the latest free-day gym session moves after a practice that has none, so the week keeps one day off and loses no session. A cancelled practice's day is never moved. | `WeekPlacement.keepADayOff` |

The independent seven-day checker (`SIM-SAFE-7-DAYS`) already treated recovery and mobility as rest, so the safety
definition did not change: 0 violations before and after, selftest 16 of 16. Tests: `WeeklyProgrammingTests`.

What this exposes: on every practice day the planner adds an after-practice session whether or not the week plan put
a gym day there (`SessionPlanner.decide`, practice branch; Home asks for one on every practice day). The blocked weeks
had been hiding it. Step 2 gives after-practice work a reason (a planned gym day or the athlete asking) — held until
the owner agrees to change two existing tests (`PracticeKindPlanTests`, see below).

## 11. Phase 2.2c, steps 2–4 — reasons, the streak, weekly opportunities (2026-12-13)

Owner decisions: "Practice is already training. Additional work requires a reason."; five completed demanding days allow
a sixth, six mean no seventh; recovery is judged by content; the week may shorten, move or remove a session, never
compensate blindly elsewhere.

- **After practice needs a reason** (`SessionPlanner.decide`, practice branch): a planned gym day on that date, or the
  athlete asking (the request runs through the same engine and gate). Otherwise the day is the practice —
  `NO_EXTRA_TRAINING`, mobility at most.
- **Six days, no seventh** (one count for planner, gate and simulation): a day counts as demanding when it had practice,
  a game or a demanding session; mobility on a hard-practice day doesn't make it rest; a missing day is not rest; a low
  RPE doesn't make demanding content rest. The count crosses weeks. When the athlete's own schedule fills the seventh day,
  ATHLE adds nothing and says nothing is safe about it.
- **Placement** (`WeekPlacement.placed`): tiers free day away from games → easy practice → hard practice → next to a game.
  A session that can't keep the week's day off moves only to a non-hard practice day; with none, it is removed
  (`NO_DAY_OFF_LEFT`) and nothing replaces it. The app passes the practice intensity from the schedule.
- **Legs two days out in a congested week** (A6, `LEGS_SHORT_TWO_DAYS_OUT`): with two or more games in the last 7 days,
  heavy-leg maintenance may come two days before the next game — not the day after a game, not on a hard practice — at
  two sets with three reps in reserve. One game a week keeps the old rule.
- **Development accounting** (`WeekDevelopment.swift`, internal only, never shown): each week, each of seven qualities
  (strength, power, speed, aerobic, repeated effort, mobility, movement control) gets one of six statuses — development
  required, maintenance, addressed through sport, temporarily deprioritized, restricted by recovery or safety, insufficient
  information. Feeds the simulation report.

Changed assertions (documented, owner-approved decisions):

- `PlanningRulesTests`: the streak test is now `testSixCompletedTrainingDaysMeansNoSeventh` (six or seven completed → no
  extra; five → allowed). Was a seven-day rule.
- `PracticeKindPlanTests`: fixture sets `plannedGymDay: true` — after-practice strength now needs a planned gym day.
- `PainFilterTests`: fixtures carry exercise profiles (from 2.2a "an unprofiled item is never safe"); assertions unchanged,
  one added (an unprofiled item is never safe). The suite now runs in the harness too.

Open findings (next phases, not fixed here): golf's two upper days repeat the chest pass and have no rotational power
(anchor audit); the XC runner never gets a primary lower lift in season (in-season strength); the sprinter's speed has
no exposure for four weeks (speed and power); the rower's Saturday becomes 41 minutes of trunk work once the week's sets
are full — a used-up session should shrink or drop (duration). Results: `docs/SIMULATION-BASELINE.md`.

## 12. Phase 2.3 — strength development and conditioning intelligence (2026-12-14)

Principle (owner): every exercise has a reason, every session a purpose, every week a direction. Volume is not the goal;
a 60-minute window is a limit, not a target. Research: `docs/STRENGTH-CONDITIONING-RESEARCH.md` (rules R1–R10, each with
its evidence level and a "do not put in the engine" list). Results: `docs/SIMULATION-BASELINE.md`, "Phase 2.3".

### What 2.2c's accounting really steered (audit)

`WeekDevelopment` only fed the simulation report. Nothing in the planner read it, so a quality marked "development
required" never changed a session. Three causes were behind the open findings of 2.2c:

- **XC runner, no main lower lift in season.** The after-practice builder only ever chose a single-leg *secondary* for the
  legs, and every XC session is after practice. The runner's legs got accessory work only, for twelve weeks.
- **Rower's 41-minute Saturday of trunk work.** `SessionBuilder.grow` filled every session up to its length; once the
  week's leg and upper sets were full (`WEEK_SETS_FULL`), the only thing left to add was trunk work. The 30-minute
  "Steady-State Erg" skill block then crowded out even that.
- **Skier, aerobic "required" with no exposure.** Conditioning counted any practice as conditioning (the skier's one
  light practice a week counted as a full one), and the accounting called any conditioning minute "aerobic" — repeated
  sprints included.

### What changed

- **Every session has an intent and a purpose** (`TrainingIntent`, `SessionPurpose` in `WeekDevelopment.swift`, set once
  in `SessionPlanner.decide`). Intent: develop · maintain · reduced · returning · none. Purpose: develop strength,
  maintain strength, develop power, movement control, aerobic development, repeated effort, prepare, recovery movement.
  Returning (pain return, first sessions back, after illness) and reduced (readiness under normal, taper, the twin's
  short-sleep / flat / load steers, a lighter day the athlete chose, exam or long day) win over the season. A non-beginner
  in or after the season, or on a day the week rules hold legs short, maintains; a beginner always develops (R6: technique
  and basic patterns are the development, whatever the season).
- **No padding** (`SessionBuilder.grow`). Only a developing session grows towards its length, and only with work that has
  a reason. Maintain, reduced and returning sessions get at most a cool-down; a focused gym day gets at most one
  accessory (none on a core day); extra sets are development only; an after-practice session in a week whose sets are
  full gets nothing more. A session ends when its meaningful work ends (R3, R7).
- **Core days shrink first** (`SessionBuilder.fit`, `GymAdvisor.advise`): on a core focus the skill block goes first; when
  every region of the focus is full, or core is only the fallback because legs and upper are both held, the session is
  quick (the rower's Saturday: 41 → 15 min, four trunk exercises).
- **The week's main leg lift can come after practice** (`SessionBuilder.afterPractice`): on a planned strength-after-
  practice day, or a day the week rules give heavy legs, with 48 h since the last heavy lower session and a leg budget of
  two, the session gets one primary lower lift (other pattern as fallback), "a few heavy sets, low volume, because
  practice already used your legs" (R4: strength for runners is low-volume heavy work, not more endurance). XC: 0 → 13
  sessions with a main lower lift.
- **Maintenance progression differs from development** (`ProgressionEngine.next(..., maintain:)`): when the session
  maintains, a steady lift holds its weight ("Keeping strength this phase: same weight, clean reps") instead of stepping
  up; bodyweight reps and hold times don't grow. A clearly light set (APRE two reps past target) may still step up once;
  deload, pain and short sleep behave as before. In season this matches the owner's rule (≤ 2 sets per main lift,
  intensity kept, volume cut; R1: load kept, frequency 1–2 a week).
- **Conditioning by type, practice only when it can give it** (`RecentLoad.conditioningPracticeDays`,
  `SessionPlanner.conditioningRemaining`): a practice known to be light no longer counts as the sport's conditioning;
  unknown practice content stays the sport's expectation (never a measured minute). When the accounting says aerobic
  development is required and there are fewer than three practices, the weekly target is at least the sport's own
  no-practice minutes (R8). The simulation counts aerobic minutes (aerobic base, tempo, half of aerobic power) and
  repeated-effort minutes (repeated sprint, anaerobic, half of aerobic power) apart; recovery minutes count as neither.
  Types are never exchanged for each other.

### The hockey MD-2 rule (A6), classified

Mostly heuristic. Only "not the day after a game" has support (match fatigue is still measurable at 72 h, Silva 2018).
The trigger (two or more games in 7 days), the timing two days out, the two-set cap and three reps in reserve are our
own choices; priming studies (Harrison 2019, Tsoukos 2018) are indirect. Kept unchanged (it only ever keeps legs
shorter), listed for professional review.

### Behaviour variants (simulation only)

The simulator now runs plans the way people live them, as clearly synthetic variants of seven baseline athletes; the
22 baselines are unchanged. New event kinds: `skipEvery` (one in N sessions skipped), `partial` (only the first share of
the exercises done), `declineOptional` (everything off the planned gym days turned down), `practiceReported` (the
practice was harder or lighter than the schedule; the morning plan only knows the schedule, the days after read the
report). Existing kinds used: `struggle` (every set two reps short at effort 9), `outsideWorkout`, `healthRun`,
`limitedTime`, `examWeek`. Each day says what the athlete did (`behaviour`).

Found: nothing is made up after a skip (no longer session, no added sets, loads hold); missed reps hold or lower loads,
never raise them; a declined aerobic session is offered again on the next free day at the same dose (three offers a week
instead of two — never longer); outside training is counted as leg load and placement moves around it. **A practice
reported harder than scheduled changes nothing the next day**: the planner reads the count of practices and whether they
can give conditioning, not yesterday's intensity. In the app the morning check-in (soreness, legs follow-up) carries that
signal; the simulator has no check-in answers after a hard practice. Listed below.

### Tests

`StrengthDevelopmentTests` (15, harness): in-season maintenance (intent maintain, ≤ 2 sets, no conditioning), beginner
develops, a hard practice gets no strength, the runner's after-practice main lower lift without conditioning, no main
leg lift the day after heavy legs, bodyweight-only kit respected, core not padded, a lighter day is reduced with no extra
resilience work, conditioning not added to unused time, the skier's off-season aerobic target, missing practice details
stay unknown, maintain vs develop progression, determinism, illness return (no power, not develop), knee pain (no item
loads the knee). Harness: 561 tests, 3 failures — the three known `LocalizationTests.testTellReadsOtherLanguages`
assertions (lines 54–56), unchanged and visible. Simulation: 29 scenarios, 0 safety failures; checker self-test 16
fixtures, all caught.

### Limitations and questions for professional review

1. In-season maintenance: one to two sessions a week, ≤ 2 sets per main lift, load kept. Adult evidence (Rønnestad, n=14
   professionals); youth set counts have no evidence. Is this enough for a 15–17-year-old across a 12-week season?
2. The 48 h between heavy lower sessions uses the engine's own "heavy" (fatigue ≥ 4). Goblet variants are below it, so a
   rower can get lower primaries on four of five days. Should any loaded lower primary count?
3. After-practice main lifts for runners: is a heavy lower lift after a normal practice appropriate for a beginner 15-year-
   old, or should it wait for a dedicated day?
4. MD-2 legs in a congested week (A6): heuristic; see above.
5. Yesterday's practice intensity: should the planner read it directly, or is the check-in (soreness) the right signal?
6. A declined session offered again: should a repeatedly declined optional session stop being offered after a while, and
   ask the athlete instead?
7. Short sessions where the week's room is used up (golf Friday: 11 minutes, one exercise): worth doing, or should the
   day become rest?
8. Off-season aerobic work for youth skiers: no direct studies found; the target is the sport table's own minutes.

## 13. Phase 2.4 — exercise intelligence and context integration (2026-12-14)

Baseline: Phase 2.3 (`5a5f120`/`0bfdc4a`). Software behaviour only; nothing here claims an athletic-performance effect.

### 13.1 Yesterday's practice reaches today (context integration)

**Audit — what reached the planner before.** `TodayEngine.practiceIntensity` already read the evening reflection's
"how hard", the day's own answer, Tell ATHLE ("brutal", "barely ran") and the calendar title ("Scrimmage"). It reached
`RecentLoad.days[].practice`, but the planner only read it as counts (`practiceDays`, `conditioningPracticeDays`).
Yesterday's intensity changed nothing today unless the evening said "very hard" (→ below-normal readiness) or Tell had
created an exposure event (→ the check-in's legs question). Not read at all: the practice log's own effort (`rpe`,
`hard`), "Didn't go" in the evening (a skipped practice still counted as practice), a practice logged on a day with none
scheduled. The 2.3 variant `28-variant-gk-practice-differs` (Tuesdays reported hard) showed zero change.

| What ATHLE knows about a practice | Source | Kept as |
|---|---|---|
| planned | schedule, team calendar | `DayLoad.practice` (normal), `practiceReported` nil |
| expected demand | calendar title ("Scrimmage", "Walkthrough") | intensity, `practiceReported` false |
| completed | practice log, evening "went", Health workout saved as practice | practice present; "Didn't go" = none |
| reported effort | evening hardness, log `rpe` (0–10) / `hard` (1–5), Tell | intensity, `practiceReported` true |
| observed duration | Health workout minutes, log minutes | log only (not yet a planner input) |
| unknown | nothing said | normal, never a made-up effort |

**Change.**
- `TodayEngine.practiceRead` returns intensity *and* whether the athlete reported it; it reads the log's effort
  (`PracticeReport.intensity`: rpe 7+ hard, ≤ 3 light; else 1–5), drops a practice the evening said didn't happen, and
  counts a logged practice on an unscheduled day.
- `DayLoad.practiceReported` (optional, so stored values still decode); the simulator sets it for `practiceReported` events.
- Planner (`HARD_PRACTICE_YESTERDAY`): yesterday *reported* hard, the sport's practice loads the legs
  (`practiceLegLoad ≥ 2`), and no "legs fresh" this morning → no high leg volume, no extra jumping, leg budget ≤ 2. Heavy
  strength stays allowed at low volume, the session type doesn't change, and nothing happens for golf or swimming. A
  calendar title alone never triggers it.
- Builder: the same trim as a full week of leg sets (`setsFull.lower`): the main lift stays, leg accessories one set
  lighter, no leg work added to fill time.
- Check-in: after a reported hard practice (not already asked through Tell) one question, "Yesterday's practice was
  harder than usual." (only when the athlete's own usual is known: ≥ 6 rated practices, effort ≥ median + 2) or "You said
  yesterday's practice was hard.", then "How are your legs feeling?" (Fresh / A little tired / Very tired / Sore and heavy).
  Tired answers become an open legs fatigue event (the existing path: tired = light legs only, very tired = none); "Fresh"
  is saved as a resolved note and lifts the caution. A "fresh" answer never lifts an open fatigue or any safety floor.
- Light practices still never count as conditioning (`conditioningPracticeDays` skips them; a reported-light practice is light).

**Effect (simulator).** All 22 baselines are identical (none has reported practice). In the GK variant the eight
Wednesdays after a reported-hard Tuesday carry the reason; the one lower-body Wednesday drops from 34 to 20 sets (14 → 10
exercises), the upper-body Wednesdays are unchanged. The simulator does not model check-in answers, so it shows the
no-answer path.

**Heuristic, not evidence.** "Less leg volume the day after a reported hard practice" is a coaching heuristic in the same
family as the 48-hour spacing between jump blocks (A10); no study gives a recovery period for a youth practice of unknown
content. It is kept small on purpose and lifted by the athlete's answer.

### 13.2 Declined optional sessions

**Audit.** The only optional session the engine makes is extra conditioning on a free day that isn't a planned gym day
(`SessionPlanner.decide`, no-practice branch). Before 2.4 nothing remembered whether it was done: the declining skier
(variant 26) was offered conditioning on 36 days in twelve weeks and turned every one down. A planned gym day is the week's
plan; the extra conditioning is an offer, and the two are now kept apart.

**What ATHLE tells apart** (`OptionalSessions.Outcome`, from the logged sessions, the day's answer and what was told):
done (a workout finished), partial (started, not finished), trained elsewhere (a watch or told workout), no time (the athlete
said under 20 minutes), declined (the day's answer was rest), unknown (nothing said or logged). A missed *planned* gym day is
not an offer and is not counted here.

**Change.**
- Three offers in a row not done within 14 days → extra sessions pause for 14 days from the last one
  (`OptionalSessions.pausedThrough`; `TrainingDay.optionalPaused`; reason `OPTIONAL_PAUSED`). The free day stays free — no
  catch-up volume, no changed goal, planned gym days untouched (`testAPausedOfferLeavesTheFreeDayFreeWithoutCatchUp`).
- Once a pause starts on its own, Home asks once: "You've skipped the last few optional conditioning sessions. Is time the
  main issue, or would you prefer a different type of training?" — Not enough time / Already training outside ATHLE / Prefer
  another activity / Too tired / Not a priority right now / Something else / Skip (`OptionalSessionsCard`). At most once every
  six weeks; Skip counts as asked.
- The answer sets the pause: 4 weeks for time, outside training or another activity, 6 weeks for "not a priority", 2 weeks for
  tired or something else. Answers stay on the phone (`schedule.optionalAnswers`, no private words).
- The explanation is neutral: "Extra fitness sessions on free days are paused for now, so today stays free. Your planned gym
  days don't change, and nothing is added later to make up for it."

**Simulator** (`optionalOffers` / `optionalAnswers` mirror the store; new variant 30 answers "Not a priority right now"):

| Variant | Offers (2.3 → 2.4) | Paused free days | Planned gym sessions |
|---|---|---|---|
| 26 skier declines everything optional (never answers) | 36 → 16 | 20 | 36 → 36 |
| 30 skier declines and answers "not a priority" | — → 6 | 30 | 36 |
| every other scenario and variant | unchanged | 0 | unchanged |

In variant 26 the question would be shown after each run of three; the simulator models it as never answered, so offers come
back in runs of three every ~17 days. Variant 30 shows the answered path: one question, six weeks quiet, asked again only
after a new run of three.

**Heuristic, not evidence.** Three in a row, 14 days and the per-answer pauses are product choices to stop repeated prompting;
no study sets them. They only remove offers, never add load.

### 13.3 Exercise-selection audit (part B.6–B.7)

How a session's exercises are chosen today (`SessionBuilder`), first difference wins:

1. **Eligibility** (`fits`): sport/position, equipment, supervision (`isCoached` needs a coach), minimum age, experience,
   pain areas and the pain-return ramp, the day's leg budget and avoids (impact, max sprint, heavy legs, hard technique
   under 15). Safety is never a ranking input: what doesn't fit is gone.
2. **Group order**: hand-ordered group lists per slot; the first group with any eligible item wins.
3. **Relevance** (`relevance`): catalogue qualities × the sport's, position's and goals' quality weights, +0.2 the athlete's
   own sport, −0.6/−0.15 for a variant, −0.6 for yesterday's exercise.
4. **Draw**: a seeded random pick among the top 3 (5 at foundation) — for every block, the main lifts included.

The app always builds gym sessions through the focus path (`focusedGym` → `pickAnchor`, fixed anchor slots per focus,
top two per four-week block); `gymDay()` runs only without a gym request (tests, the sim's after-practice days take
`afterPractice()`).

Metadata **used** in selection: group, role, fatigue/impact/legLoad/technique (as filters), qualities (score), sport and
positions, equipment, surface/venue, minAge, supervision, variant axis (penalty). **Not used**: substitutes, regressions,
progressions, equipmentChain, constraintAxes, skills, energy, conditioning modality (`ConditioningEngine` keeps its own
lists), `SessionDecision.purpose`. Profiles: 697 of 1,022 items (every drill) are derived by rule in
`content/src/profiles.js`, not hand-authored; distance runs read as upper body. These are content gaps, listed for a later
content pass, not fixed here.

Findings that mattered: the main lift changed from session to session (random draw, yesterday's penalty); a beginner got
band, isometric and slow-eccentric variants as main lifts; a powerlifter never got the bench press (a push-up scored
higher); a golfer's upper-day power was a chest pass and plyo push-up; a stall swapped any lifter's anchor, a new lifter's
and an in-season one's included.

Known gaps not changed in this step: the customise and live-workout swaps don't filter by equipment, age, pain or experience
(UI pickers; the athlete chooses); an empty slot stays empty (the session is shorter, never padded — part A.5 holds).

### 13.4 Purpose classes (part B.8, internal)

`ExposureClass` (`ExerciseIntelligence.swift`): direct (the sport's competition lift or drill), supporting (its top
quality is one the sport weighs ≥ 0.5), general, competence (foundation stage), prep, maintenance (keeping strength),
recovery. Internal only — never shown, never a score. It names what an exercise is for, so the ranking and the reports
speak the same words.

### 13.5 Main-lift ranking, anchors and progression (parts B.9–B.12, C.14–C.16, A.4)

`PrimaryRanking` ranks the main lift of a slot after eligibility (rules 1–3 of the hierarchy: safety, equipment and
supervision, experience are `fits`):

0. a main lift (role primary) before a smaller exercise of the same group;
1. **competence** — foundation stage or a beginner: the plain base movement, then the least technique;
2. **the sport's competition lift** — powerlifting squat, bench, deadlift; weightlifting front and back squat;
3. plain before variant (tempo and constraint versions last);
4. relevance to sport, position and goals, with yesterday's penalty taken out (continuity);
5. the slug.

Choice: new lifters and competition lifts keep the top lift; others take the top two in turn, one per four-week block
(planned variation, Kassiano 2022 — not a daily draw). Used by `pickAnchor` (the app's path) and for every main-lift pick in
`afterPractice`/`gymDay`. A stall swaps the anchor only while building: never for a new lifter or while keeping strength.

Power groups follow the sport's quality weights within a kind (`PrimaryRanking.powerOrder`): throws among throws, jumps
among jumps; throws lead only where the sport weighs no jump quality but a throw (golf). A chest pass ranks behind any
throw the sport weighs.

Progression (`ProgressionEngine.next(learning:)`): for a beginner the app can't see technique, so reps alone never add load —
the "two reps past target" jump is off, and two steady sessions need the athlete's own effort answer for both.

Supervision stays authoritative: barbell back squat and deadlift are coached lifts, so an unsupervised powerlifter gets the
best eligible squat and hinge (goblet, trap-bar, RDL), not the competition lift.

Simulator, main lifts (distinct exercises / main-lift picks, before → after):

| Athlete | Before | After | What changed |
|---|---|---|---|
| 03 XC runner 15, beginner | 21 / 37 | 5 / 37 | band, isometric, eccentric goblet variants → goblet squat, DB bench, pulldown, row, DB press |
| 04 beginner 13, home | 10 / 38 | 5 / 52 | plain base movements first |
| 06 volleyball middle 18 | 16 / 85 | 11 / 83 | upper power: chest pass → overhead throws and slams |
| 14 rower 18 | 9 / 63 | 6 / 63 | fewer tempo variants |
| 22 powerlifter 18 | 8 / 164 | 7 / 159 | bench press is the press anchor (41 sessions); squat/deadlift stay unsupervised alternatives |
| 02 golfer 17 | power: plyo push-up, chest pass | rotational step-through, rotational throw, scoop toss | |

Session counts by type are unchanged in all 30 scenarios; no safety violation; 30 of 30 identical across hash seeds.
These are software-behaviour results. Whether the chosen lifts produce better athletes is an athletic claim the simulator
can't make; it goes to the expert review (§13.12).

### 13.6 Loaded lower primaries count toward heavy-leg spacing (part A.3)

Before: a lower-body day counted as "heavy legs" (the input to the 48 h spacing, `daysSinceHeavyLower`) only when an
exercise's profile fatigue was 4 or more (back squat, trap-bar deadlift, RDL, split squat). A goblet squat (fatigue 3)
done with real weight for several sets never counted, so a beginner could squat loaded on consecutive days.

Change: `RecentLoad.heavyLower` (one rule, read by `TodayEngine.load(of:)` and the simulator) also counts a lower-body
**primary** with **two or more sets logged with weight**. Bodyweight sets, a single loaded set and loaded accessories
don't count. It only ever adds spacing.

The 48 h is a **heuristic**, not a measured threshold: it follows common practice and the recovery time course in
trained adults; no youth study tests the exact spacing. It stays as a conservative default.

Simulator (30 scenarios vs step 2): session counts per type unchanged in all 30; more days carry
`LOWER_BODY_TRAINED_RECENTLY` (e.g. rower, volleyball middle, swimmer, goalkeeper), and on a few days the lower dose
shrinks (rower day 12: 19 → 16 sets). No safety violation.

### 13.7 Trunk work never fills time (parts A.5, C.17)

Before: an after-practice session could carry three trunk exercises (the trunk pick, the sport's lower-back staple, and
"a second trunk exercise" added by `grow()` when the session came out short), each at 3 sets while the main lifts had 2.
The 18-year-old rower did 327 trunk sets of 939 in eight weeks (35 %; the rower and its variant run 56 days).

Change: at most two trunk exercises a session (`pick`), and a trunk exercise never gets more sets than the session's main
lift (`planned()`); a core focus is exempt (the focus is the point). A session that comes out short stays short.

Simulator: rower 939 → 849 sets, trunk 327 → 229 (27 %), average gym session 40 → 38 min; volleyball middle trunk 411 → 378;
every other athlete unchanged; session counts unchanged in all 30 scenarios.

Not changed, for review: the rower's Saturday is a 21-minute core focus picked by the gym advisor (legs and upper body both
trained within their recovery after five practice days). It follows the owner's rule of six gym days off-season for
experienced athletes 16+, but its development value is low — a coaching question in §13.12.


### 13.8 Positions and events (part C.18)

Probe: a 17-year-old at standard length, full-body and legs focus, for one pair of positions per sport
(`testPositionsGetTheirOwnSession`).

| Sport | Pair | Same session? | What differs |
|---|---|---|---|
| Soccer | goalkeeper / midfielder | no | GK: lateral bound + set-and-shuffle; midfield: falling start + first-touch drill |
| Track and field | sprints / distance | no | the event drill |
| Baseball | pitcher / infield | no | pitcher: overhead med-ball throw, seated cable row; infield: lateral bound, dumbbell row |
| Volleyball | middle blocker / libero | no | middle: drop-landing drill; libero: pepper drill |
| Basketball | guard / center | **yes** | — |
| Ice hockey | defence / forward | **yes** | — |

Why basketball and hockey are the same: positions only change a session through the position's drill and the position's
quality weights. Basketball has no gym-floor position drill in the catalogue, and its power slot below the performance stage
is the landing-first rule for knee-risk sports (lateral hop to stick), which is right for both positions. Ice hockey has no
position drills at all; both get the dryland stickhandling drill. The quality weights of the two positions are close enough
that the same group order wins.

Not changed in the engine: inventing a difference the catalogue cannot back would be noise. A content gap, listed for review
in §13.12: a guard's deceleration/change-of-direction drill and a center's post-contact/rebounding drill; hockey defence
(backward crossovers, gap control) and forward (shooting, battle) dryland drills. Goaltenders already differ.

### 13.9 Development statuses ahead of the week (part D.19)

Each simulated week now carries its development accounting twice: `developmentPlanned` (what the week's first morning knew:
the schedule's practices, games and events already announced or started, the deload plan, a key event within the week, that
morning's pain and illness) and `development` (what happened, as before: a restriction counts at 4+ of its days). Where they
differ, `developmentChanged` lists "quality: planned → happened". Rule in `Simulator.plannedFacts`, sim only (the app plans
one day at a time; `WeekDevelopmentFacts(day:)` is unchanged).

Across the 30 scenarios the two disagree only where the week brought news: the wrestler's illness (week 3), the XC runner's
pain week (7), the basketball player's and swimmer's late taper (7, 9), the tennis player's exam week (6). The football
lineman's head injury is the other way round (restricted on Monday, fewer than 4 days in the week) — the two thresholds are
different questions, kept apart on purpose. Nothing in the engine changed.

### 13.10 Prescribed vs performed (part D.20)

A set is an exposure, not an adaptation. Every simulated item now carries `performedSets` (0 when skipped, declined or
stopped early) and `setsShortOfTarget` (the synthetic athlete's missed reps); the week keeps `prescribedSets` beside
`performedSets`, and every set count in the week (lower, push, pull, trunk, power…) is now performed sets. Unchanged in all
scenarios without a behaviour variant; the XC partial-session variant did 310 of 392 prescribed sets (the dropped items are
the session's last ones — mobility and cooldown — so its lower-body sets stay 26); the rower missed-reps variant did all 849
sets, 378 of them short of target, and the progression engine held the load (§13.5). Skipped sessions were already outside
the week's counts. No claim about what the sets built is made anywhere — the simulator has no physiology.

### 13.11 Power by type (part D.21)

`PowerType.of(profile)` (ExerciseIntelligence.swift, internal) names fast work: acceleration, max velocity, vertical,
horizontal, lateral, rotational, upper-body throw, reactive, deceleration (landing and braking), change of direction, repeated
effort. The week counts performed sets by type (`powerTypes`). Twelve weeks, selected athletes:

| Athlete | Power by type (performed sets) |
|---|---|
| Golfer 17 | rotational 53, vertical 48 |
| Track sprinter 17 | acceleration 20, reactive 12, vertical 6, max velocity 5 |
| Volleyball middle 18 | deceleration 73, vertical 48, upper-body throw 44 |
| Soccer goalkeeper 17 | rotational 38, change of direction 32, vertical 18, deceleration 2 |
| Tennis 15 | lateral 16, rotational 15 |
| Field hockey goalkeeper 15 | lateral 31, rotational 27 |
| XC runner 15 (beginner) | reactive 30 (the running-form drill, ankle stiffness — not a power block) |
| Beginner 13 | acceleration 24, rotational 24 |
| Skier 16 off-season | deceleration 73, upper-body throw 54 |
| Powerlifter 18 | upper-body throw 140, acceleration 48, vertical 44 |
| Rower 18, swimmer 16, hockey D 17 | none |

Software behaviour: the types follow the sport's quality weights (§13.5 power order) and the landing-first rule. Questions for
the expert review (§13.12), not changed: the skier gets no lateral or vertical lower-body power in twelve off-season weeks
(landing practice fills the slot below the performance stage, and the rest is throws); the powerlifter's power is mostly
upper-body throws; the rower, swimmer and congested hockey defender get no fast work at all (after-practice sessions and the
in-season maintenance path leave no power block). Whether each is right is a coaching call — the simulator only shows it.

### 13.12 Expert review (part F)

`docs/EXPERT-REVIEW-2.4.md`: seven athletes (13-year-old beginner, 15-year-old XC runner, 16-year-old basketball guard,
congested hockey defender, 17-year-old golfer, 18-year-old rower, 18-year-old powerlifter), two consecutive weeks each,
day by day (`devportal/sim/expert.py`), with the findings sorted into safety invariants, deterministic checks, programming
warnings, research findings and coaching questions. The coaching questions collect everything this audit left open
(§13.5 powerlifter squat/deadlift, §13.7 core-focus days, §13.8 positions, §13.11 power types). Evidence per rule:
`docs/EXERCISE-INTELLIGENCE-RESEARCH.md`.

## 14. Phase 2.5 — substitution, session construction, duration and deload (2026-12-14)

Baseline: Phase 2.4 (TestFlight 272), the same 30 scenarios and seeds. Evidence per rule:
`docs/SESSION-CONSTRUCTION-RESEARCH.md`. Numbers: `docs/SIMULATION-BASELINE.md`, "Phase 2.5 against Phase 2.4".

### 14.1 One eligibility rule (parts B–D)

`ExerciseEligibility` (Foundation, harness `SubstitutionTests`) is the one place that says whether an exercise may be in
today's session. The planner (`SessionBuilder.fits`/`relevance`), the live workout's swap list, the workout editor's
"Add" list and an exercise added by hand all ask it. A refused pick says why in one line (`SwapRefusal`: pain area, easing
area, legs resting, no landings or all-out sprints today, needs a coach, age, equipment, too technical for today, not the
athlete's sport, already in the workout, the week's sets for that area done). No second rule set in the UI.

### 14.2 The deload was applied twice, or not at all (part E)

Found: the week plan made deload-week sessions lighter (`Deload.apply`), but the session the athlete actually opened came
from the daily engine path, which never knew it was a deload week. In 2.4 that session was **full volume**, while the week
view showed the lighter one. A second path (`MainTabView.generate`) applied the reduction to sessions that were already
reduced. Fixed:

- `TrainingDay.deloadWeek`; the planner adds `DELOAD_WEEK` for development and maintenance sessions (never on top of a taper,
  a reduced day or a recovery day), and `SessionBuilder` applies `Deload.lighter` **once** (one set fewer on main work, a
  minimum of one; three fifths of the plyometric contacts). `Deload.apply` skips any session that carries an engine
  decision, and prep blocks are never reduced.
- Progression: the deload week's sessions are not a reference. `ProgressionReference` reads the last two **normal**
  sessions. The first session after a deload holds the last normal weight ("Back from the lighter week: your last normal
  weight.") and never restarts from the reduced one. A session stopped early is not "steady".
- Sim: `isDeloadWeek` feeds the same field; `SIM-DELOAD-STACKED` and `SIM-PROG-DELOAD-RESTART` check it (§14.7).

The every-fourth-week deload is a heuristic (research §1): kept, labelled, applied once.

### 14.3 Session-construction audit (part F)

Block order: prep → power → skill → primary → secondary → accessory → conditioning → mobility → cooldown. This matches the
evidence: fast work fresh (heuristic), main lift first (exercise-order studies, O2), strength before endurance work (O4).
Not changed.

### 14.4 Duration: one transparent model, the available time is a ceiling (parts G–I)

`SessionDuration` (Foundation, in `tools/engine-sources.sh`) is the one time model. It counts:

- **work:** 4 s per rep on main lifts, 3 s otherwise, both sides for single-side work, plus 10 s to switch sides;
- **rest:** sets − 1 rests at the prescribed rest;
- **warm-up** (the prep block) and **ramp-up sets** before loaded main lifts: two before the first, one before each later
  one, 75 s each;
- **moving between exercises:** 75 s before a main lift, 45 s before others, 15 s before warm-up and cool-down moves;
- **conditioning:** its own minutes.

The session carries the breakdown (`GeneratedSession.duration`); "Why this long?" ends with "Where the time goes: about
24 min of work, 9 min of rest between sets, …". `fit()` trims until the session fits the time the athlete has (a
ceiling; it was target + 4). It never pads: a session that is done is done. Every number is an assumption and labelled as
one; §14.8 is how to measure it.

Result over 907 gym and after-practice sessions:

| | 2.4 | 2.5 |
|---|---|---|
| Engine estimate over the time available | 22 | 0 |
| Simulator's independent estimate over the time available | 252 | 170 |
| … by more than 5 min | 119 | 92 |
| Median gap, independent − engine | 6 min | 3 min |

The rest of the gap is mostly 60-minute development sessions. The simulator's oracle assumes a full minute to set up every
exercise and 4 s per rep everywhere. Neither model has been measured.

### 14.5 Preparation and rest (parts J–K)

- **Ramp-up sets** are counted and shown. Before the first loaded main lift the live workout says "First, two lighter
  warm-up sets, the second close to your working weight." Before a later one it says "First, one lighter warm-up set."
  (`GeneratedPlannedItem.rampSets`). Bodyweight and time-based main work gets none.
- **Rest by stage:** foundation-stage athletes rest at most 90 s between main sets (75 s on secondary work). Youth studies
  used 60–120 s (research §2, §5). Trained adults rest 180 s on main lifts (youth 150 s). This is unchanged in kind and
  now explicit per stage.

### 14.6 Session intent through prescription and progression (part L)

A **reduced** day (`decision.intent == .reduced`) is easier in the dose. The progression engine now **holds** the weight
that day ("Lighter day: same weight as last time, no step up.") instead of stepping up on a day meant to be easier. The
app (`LiveSessionView`) and the sim pass the same flag.

### 14.7 Live adaptation (part M) and the sim's new checks (part N)

Live changes go through the engine:

- A swap lists only what `TodayEngine.substitutionCheck` allows and explains a refusal at the tap.
- "Something hurts" → "Skip this exercise" leaves the whole painful area out of the rest of the workout
  (`LivePain.leaveOut`), not just that exercise.
- Ramp lines and the progression targets come from the session the engine built.

New sim checks, each with a checker fixture that must catch its own fault (`devportal/sim/selftest`, 19 fixtures, all
caught):

| Check | Severity | Fixture |
|---|---|---|
| `SIM-DUR-OVER-CEILING` — built longer than the athlete has | fail | `over-ceiling` |
| `SIM-DUR-BREAKDOWN` — the shown breakdown doesn't add up to the minutes | fail | `over-ceiling` |
| `SIM-DELOAD-STACKED` — a main lift more than one set under its last normal session of the same type | fail | `deload-twice` |
| `SIM-PROG-DELOAD-RESTART` — a lift restarts below its last normal weight after the deload | warn | `deload-restart` |

All 30 scenarios: none of the four fire. The first version of `SIM-DELOAD-STACKED` compared an after-practice day
(normally 2 sets) with a full gym day (4 sets). It flagged 8 correct deload days, so it now compares sessions of the same
type only.

### 14.8 Real-world timing protocol (part O) — no results yet

None of the time constants above has been measured. To measure them, without inventing a result:

1. **Who:** at least 5 athletes per stage (foundation, development, performance) using the app normally, with the
   athlete's or parent's OK. No coaching changes during the measurement.
2. **What:** the app already saves each set's time (`SetLog.date`). Per finished session, the measurement computes:
   - work time: the first to the last rep of a set, from the timed sets, or reps × the athlete's own seconds per rep from a
     few filmed sets;
   - rest: from one set's save to the next set's start;
   - setup: from an exercise's last set to the next exercise's first set;
   - ramp-up: the time before the first working set of a loaded main lift;
   - total: from Start to Finish, against `SessionDuration.totalMinutes` and the available time.
3. **How many:** 30+ sessions per stage, at least 10 of them 60-minute sessions (where the models disagree most).
4. **Decision rule:** change a constant only when its median measured value differs from the model by more than 15 %
   in two stages. Report the median and middle half, never a single session.
5. **Privacy:** timings stay on the phone unless the athlete opts in. No names. Nothing is used to grade the athlete.

Until that exists, the model and the simulator's oracle are two labelled assumptions.

### 14.9 Not changed (part V)

No Phase 2.6 speed and power overhaul. The deload stays every fourth week of a development block (heuristic). No new
athlete-facing score.

## 15. Phase 2.6 — speed, power and athletic movement (2026-12-14)

Baseline: Phase 2.5 (TestFlight build 273, commit e963b1c). One engine, no separate speed engine, no new score. Evidence for
every rule below, with its level: `docs/SPEED-POWER-MOVEMENT-RESEARCH.md` §7. Coach questions: `docs/EXPERT-REVIEW-2.6.md`.

### 15.1 Corrections to the Phase 2.5 report (part A.4)

The 2.5 text stays as written. These corrections apply to it:

- **The conflict athlete (scenario 18), 264 → 275.** These are *working sets*, not conflicts, as the 2.5 summary
  to the owner called them. `SIMULATION-BASELINE.md` labelled the column correctly.
- **Deload-week sets.** The baseline says "fall 35–55 %". That is true for the rower (98 → 45) and the volleyball athlete
  (234 → 144). It is **not** true for the powerlifter: 426 → 314 is about 26 %.
- **Deload rhythm.** The code (`Deload.cycleWeeks = 5`, deload when `(weeks + 1) % 5 == 0`) runs four build weeks, then one
  lighter week: the fifth week of each block. §14.9 above and `EXPERT-REVIEW-2.5.md` say "every fourth week". That is wrong.
  `SESSION-CONSTRUCTION-RESEARCH.md` says "five-week rhythm", which is right. Nothing in the engine changed.

### 15.2 Bug: the simulation dropped four development goals

The simulation read a goal's name as a capacity (`Capacity(rawValue:)`). So `maxSpeed`, `verticalJump`, `agility` and
`aerobicFitness` silently became nothing, while the app mapped them. There is now one table, `Capacity.fromGoal`
(`SportDemands.swift`), read by `TodayEngine.goals()`, the simulation and the portal lab.

### 15.3 What fast work is (parts B–D)

- `PowerType` gains `landing` (stick and hold), `reactiveAgility` (a partner's cue) and `loadedPower` (loaded jumps,
  Olympic pulls). `reactive-mirror-drill` moves from change of direction to reactive agility in `profiles.js`.
- `FastFamily` (speed / power / movement) groups the types. `FastExposure.of(profile, block:)` says whether an item
  develops the quality (a power or skill block) or only prepares for it (warm-up drills). Accounting only: it is never
  shown to the athlete and never a score.
- The simulation's weekly record splits `powerTypesDirect` from `powerTypesPreparation` and counts `fastFamilies`. A
  warm-up skip no longer counts as speed work.

### 15.4 Fast work needs a purpose (parts E–G, owner Q3/Q4)

`SessionPlanner.fastHasPurpose` makes a capacity a fast target only for one of these reasons:

- it is the athlete's goal;
- the twin sees strength rising without speed;
- the sport weighs it 0.5 or more;
- (power only) the sport's cutting or lateral weight is 0.6 or more;
- (power only) the athlete is at the foundation stage.

On upper days, `SessionBuilder.upperPowerHasPurpose` leads with a throw only for one of these reasons:

- the sport throws, swings, strikes or presses overhead (weight 0.5 or more);
- power is a goal;
- the athlete is at the foundation stage.

Effects:

- The powerlifter's fast work falls from 254 sets to 0. With a power goal (scenario 36) it gets 120.
- The rower, swimmer and hockey defenceman get none, which the owner accepted (Q4).

The skier's qualities gain `'lateral-power': 0.6` (a heuristic for coach review).

### 15.5 Weekly accounting (part J)

| Speed / power status | When it applies |
|---|---|
| `expected through sport` (was "addressed through sport", which claimed more than was known) | The sport weighs the quality, there are 2+ leg-heavy practices this week, and it is pre-season or in season |
| `confirmed through sport` | The athlete reported sprints or jumps from practice this week |
| `no appropriate opportunity` | The quality matters, but no development session this week could train it |

The planner reads none of these. Nothing is taken out of a gym session because practice was assumed to cover it.

### 15.6 Session construction (owner Q10, Q12–Q14)

- **Q10, one reduction.** Work is never cut twice. Already-reduced work skips the deload reduction: a pain-return item, a
  taper, or the first sessions back.
- **Q12, rest.** 90 s is the foundation default, not a ceiling: a demanding lift (fatigue 4+) keeps its rest. After-practice,
  primer and travel sessions no longer cap rest at 90 s. A short session drops lower-priority exercises in `fit` instead. This
  is why the rower's same 48 sessions hold 756 → 666 working sets.
- **Q13, ramp sets.** Ramp-up sets follow the exercise: none before a light, simple loaded move (fatigue ≤ 2), one before a
  moderate one, two before the first demanding lift (fatigue 4+). This is a provisional heuristic.
- **Q14, reduced days.** A reduced day no longer holds the weight unconditionally. It says: "Lighter day: last time's weight at
  most — go lighter if it feels heavy."

### 15.7 Bug: conditioning with nothing safe in it (found by scenario 35)

Knee pain emptied the conditioning menu. The skier then got a 5-minute "conditioning" session of warm-up only. It counted as
training, so it caused SIM-SAFE-7-DAYS and SIM-DUR-BREAKDOWN.

Fix: `SessionBuilder.build` now turns a conditioning session with no conditioning item into targeted easy movement, with reason
`NO_SAFE_CONDITIONING`. The reason is private, so it never reaches the Lock Screen. It is translated into all languages and
added to the portal's `REASON`. The simulation reads the built session type, not the planner's.

### 15.8 New independent checks

| Check | Level | Self-test fixture |
|---|---|---|
| `SIM-FAST-PLYO-STAGE`: impact 3+ and technique 3+ for a beginner or an athlete under 15 | safety fail | `advanced-jump-beginner` |
| `SIM-FAST-EQUIPMENT`: an item the day's kit can't run (home, travel, no gym) | fail | `equipment-missing`, `environment-travel` |
| `SIM-FAST-JUMPS-BACK-TO-BACK`: landings the day after 20+ landings | fail | `jumps-after-jumps` |
| `SIM-FAST-GAME-EVE`: max-velocity sprints or fatiguing jumps the day before a known game | scheduleFit fail | `fast-work-game-eve` |

Existing checks catch the other three new fixtures (`sprint-knee-pain`, `jump-ankle-return`, `fast-work-sick-return`).
Self-test: 27 of 27 fixtures caught. Suite: 42 scenarios (12 new: 31–42), 0 fails.

### 15.9 Investigated, not changed

- **Skier lateral power (Q5).** Skiing is a knee-risk sport, so at development stage its one power slot goes to landing skill
  first (Lloyd & Oliver 2012; Petushek 2019). Lateral hop-to-stick is one of those landings, picked 7 times in 12 weeks. A
  lateral *jump* would need a second slot: a 90-minute session or a performance-stage athlete. `powerOrder` already ranks
  lateral jumps first for this sport. Eligibility stays authoritative (Q5), so nothing changed. This is a question for the
  coach review.
- **Foundation athletes get no fast block (scenarios 32, 38).** The gym advisor gives a foundation-stage athlete, a
  beginner or an athlete under 15 the 30-minute "quick" session: "the anchor lifts, nothing extra". Quick sessions have no
  power block, so `fastHasPurpose`'s foundation reason never reaches them. The weekly status shows the gap honestly
  ("development required"). Changing the quick session is an owner decision (expert review, question 18 — corrected 2026-12-14, was "question 6").
  A tried change was reverted because it changed nothing in any scenario: keep a primary-target power item over the last
  accessory when trimming to time.
- **More `SIM-FEAS-ESTIMATE-LOW` warnings** (powerlifter 13 → 35, soccer GK 6 → 14, volleyball middle 5 → 16). Removing a power
  block took about 10 min off the app's estimate but only about 9 min off the simulation's independent estimate. Sessions that
  were just inside the 1.35 ratio now fall outside it. The gap itself is the §14.4 setup-time disagreement between the two time
  models, which the timing protocol (§14.8) is meant to settle. These are warnings, not fails. No constant changed without
  measurement.
- **Sprint space (E5).** The catalogue has no item-level "needs 20+ m of running space" fact, so a home or hotel athlete's
  sprint eligibility rests on the equipment tags only (`SIM-FAST-EQUIPMENT` checks those). This is a known limitation.

### 15.10 Not changed (part V)

No speed engine, score, injury prediction or measured-speed claim. Pain overrides everything, as before. No Phase 2.7 work.
Content changes (`profiles.js`, `sports.js`) ship in the packs: the backend serves them after a redeploy on the server, and
the app build carries its own copy.

## 16. Phase 2.7 — validation, fidelity and evidence (2026-12-14)

The full report is `docs/ENGINE-VALIDATION-2.7.md` (30 sections and the engine-status register). This section is the short
version for this audit.

### 16.1 Engine changes (owner decisions)

- **Q1 (6af63b4):** rest instead of a purposeless core-only gym day. On the 42 Phase 2.6 scenarios core days went
  188 → 33.
- **Q18 (6af63b4):** one easy landing or start drill in quick foundation leg sessions.
- **Q19 (6af63b4):** the foundation stage alone no longer justifies throws.
- **Q21 (a2df6d1):** sprints, jumps and throws need confirmed room. Unknown counts as none (`TrainingSpace`).
- **Q20 and Q16 (5d482f0):** expected vs confirmed practice wording; the twin's speed steer reads only real speed data.
- **Q17:** left for the professional review.

### 16.2 Defects found and fixed

- **Deload (dc41f26):** the lighter week is now the normal session with one set fewer. Before, it was fitted on its own
  doses and could hold more work than the normal week.
- **Older open pain (c38d513):** an older open pain area was hidden by a newer report, in both the sim glue and the
  checker.
- **Context flow (921ed0f):**
  - the Watch check-in now reaches the phone (`WatchCheckInInbox`);
  - the first well morning after an ill one starts the illness return (`IllnessCheckIn.endsIllness`).

### 16.3 One rule for app and sim

- `ReadinessRule` (new Foundation file) holds the morning readiness rule and the pain follow-up reason. `DailyLoop`
  forwards to it.
- `ReadinessLevel.init(TodayReadiness?)` maps it to the engine level, for `TodayEngine` and the simulator alike.
- `ProgressionEngine.shortSleep` is the one short-sleep rule for the live workout and the simulator.
- The simulator now steps lower-body lifts by 2.5 kg, as the app does, and passes today's pain to progression.

The glue that is still mirrored, and the §15 equivalence fixtures that were not built, are listed in
`docs/validation-2.7/mirror-inventory.md`. Both are P1 in the validation report.

### 16.4 Checks

- **Checks and fixtures:** seven new checks and twelve new fault fixtures. Every check is classed (invariant / reference /
  equivalence / warning / accounting / review) in `docs/validation-2.7/checker-audit.md`.
- **Suite:** 111 scenarios and 0 fails. The selftest fires every fixture.
- **Warnings:** classified by hand in `docs/validation-2.7/warnings-register.md`.

### 16.5 Freeze

After 2.7 the engine is frozen for expansion (spec Part T). Next comes professional review (`docs/EXPERT-REVIEW-MASTER.md`),
the real-device matrix, measured timing and the real-athlete plan (`docs/REAL-ATHLETE-VALIDATION.md`). A change during the
freeze needs a defect, a safety finding or a review answer behind it.
