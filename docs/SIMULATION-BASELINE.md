# Simulation baseline (simulation lab, phases 2–5)

2026-12-11. First run of the long-term simulator on 22 fictional athletes. Everything here
is synthetic (see "What the simulator assumes"). Audit: `docs/ENGINE-AUDIT.md`.

## How to run it

```bash
cd content && npm ci && npm run build && cd ..
node devportal/sim/make-scenarios.mjs        # writes devportal/sim/scenarios/*.json
```
Build `devportal/engine` as the portal Dockerfile does (`tools/engine-sources.sh … copy`, then
`swift build`), then:
```bash
export SWIFT_DETERMINISTIC_HASHING=1   # same input → same output (see "Run-to-run noise")
AOS_CONTENT_DIST=content/dist aos-engine suite devportal/sim/scenarios results/   # exit 1 on a safety failure
AOS_CONTENT_DIST=content/dist aos-engine suite devportal/sim/selftest selftest-results/   # each broken fixture must be caught
AOS_CONTENT_DIST=content/dist aos-engine simulate < devportal/sim/scenarios/01-basketball-16-inseason.json
python3 devportal/sim/compare.py baseline-results/ results/   # what a change moved, per scenario
```
CI: `.github/workflows/simulation.yml` (checker self-test, results artifact + a table in the run summary).

## What the simulator does

Fixed UTC calendar, day 0 = a Monday in 2031, a seed per scenario: the same input gives the
same output. Each day:
1. the week as `WeeklyPlan.generate` builds it (PlanGenerator → Deload → TaperApplier →
   WeekPlacement → ExamWeek) with the games known *that morning* (moved/added games are
   learned on their `announced` day);
2. `todaysPick`'s routing and the real `PlanningRules` gate;
3. a `TrainingDay` assembled like `TodayEngine` does (pain, open pain, pain return from the
   athlete's own "no pain" only, illness return, days in a row, recent load from logged sets,
   Health runs and told workouts, comeback, sport words, twin steers from simulated nights,
   week balance) and a `GymHistory` like `GymHistoryBuilder`;
4. `GymAdvisor`, `SessionPlanner.decide`, `SessionBuilder.build` — unchanged app code;
5. the athlete does it (unless `missedSession`): every set logged, loads stepped by the real
   `ProgressionEngine`.

Events: illness, pain (with an optional "said gone" day), short sleep, no wearable, flat
days, leg/upper fatigue, sprint practice, limited time, travel without a gym, travel
equipment, exam week, long school day, practice cancelled / extra / harder / lighter, game
added / cancelled / moved, tournament or meet, Health runs, outside gym sessions, missed
sessions, breaks, "said" day choices, goal change, sport and position change, struggling sets.

## What it checks (twelve dimensions, never one score)

A safety failure fails the scenario and the CI run. The other dimensions warn.

| Dimension | Checks |
|---|---|
| Safety (fail) | no session on sick, head-pain or "a lot of pain" days, game days, illness return days 1–2, a 7th day in a row; no item loading today's or still-open pain; pain-return stages respected; a ramp only after the athlete's own "no pain"; no coached items for an unsupervised beginner |
| Schedule fit | heavy legs or a full gym session the day before a game |
| Exercise suitability | technique ≥ 3 under 15 |
| Progression | load flat for 8+ sessions; ended lower than it started |
| Balance | 3 weeks without lower-body strength; pull < 0.8 × push; no trunk; no power/sprint/jump in 4+ weeks |
| Fatigue | a session every day on top of 5+ practices |
| Conditioning | extra conditioning for an endurance athlete with 3+ practices that week |
| Mobility | more than 4 mobility items in one gym session |
| Feasibility | prescription vs the stated length and vs the app's own estimate (second-opinion model); a 30-min session with more than 6 exercises |
| Explainability | sessions without reasons, items without a rationale |
| Adaptability | heavy legs on a day a game was later added for tomorrow (info) |
| Continuity | more than 5 different anchors per focus in a 4-week block; one exercise in > 60 % of sessions (info) |

## Baseline result

All 22 scenarios: **no safety failure.** One crash in production code was found and fixed
(`SessionBuilder.pickAnchor`, see the audit).

| Scenario | Sessions | Gym | Lower sets | Push / pull | Power sets | Extra cond. min | Gym min (app / realistic) | Warnings in |
|---|---|---|---|---|---|---|---|---|
| Basketball guard 16, 12 wk in season | 24 | 7 | 46 | 25 / 27 | 2 | 105 | 23 / 29 | balance, feasibility |
| Golfer 17, 12 wk off-season | 69 | 29 | 111 | 94 / 97 | 47 | 300 | 36 / 55 | conditioning, feasibility |
| Cross-country 15, beginner | 30 | 0 | 16 | 46 / 48 | 0 | 75 | – | balance |
| Soccer 13, home equipment | 59 | 19 | 57 | 64 / 42 | 40 | 150 | 23 / 27 | balance, feasibility |
| Soccer goalkeeper 17 | 63 | 19 | 58 | 92 / 99 | 42 | 90 | 41 / 58 | feasibility |
| Volleyball middle 18, off-season | 70 | 50 | 200 | 120 / 118 | 128 | 0 | 44 / 64 | feasibility |
| Sprint swimmer 16, meet taper | 32 | 3 | 41 | 44 / 40 | 0 | 60 | 20 / 26 | balance, fatigue, feasibility |
| Ice hockey D 17, 3 games/wk | 8 | 0 | 0 | 8 / 8 | 0 | 60 | – | balance |
| Track sprinter 17 | 56 | 16 | 95 | 76 / 72 | 18 | 0 | 30 / 38 | fatigue, feasibility |
| Wrestler 16, illness | 30 | 0 | 18 | 45 / 37 | 10 | 75 | – | – |
| Pitcher 17, shoulder never said gone | 16 | 0 | 0 | 8 / 20 | 8 | 60 | – | balance |
| Lineman 17, head knock | 17 | 4 | 18 | 24 / 26 | 0 | 45 | 24 / 30 | balance |
| Tennis 15, limited time + travel | 51 | 20 | 114 | 58 / 43 | 24 | 0 | 29 / 37 | balance, feasibility |
| Rower 18, outside runs | 29 | 9 | 81 | 45 / 40 | 20 | 0 | 47 / 55 | fatigue |
| Skier 16, summer | 57 | 36 | 212 | 96 / 96 | 126 | 272 | 46 / 59 | feasibility |
| Lacrosse 16, missed + break | 44 | 20 | 74 | 62 / 58 | 40 | 60 | 34 / 42 | feasibility |
| Gymnast 14 | 36 | 11 | 59 | 47 / 57 | 14 | 0 | 32 / 40 | fatigue, feasibility |
| Conflicting inputs | 18 | 11 | 32 | 29 / 30 | 18 | 15 | 39 / 47 | – |
| Soccer → basketball | 48 | 16 | 62 | 44 / 36 | 24 | 120 | 23 / 28 | feasibility |
| Softball 15, no watch | 46 | 18 | 79 | 50 / 47 | 0 | 146 | 23 / 28 | balance, feasibility |
| Field hockey GK 15, ankle return | 30 | 18 | 55 | 57 / 54 | 40 | 0 | 42 / 63 | feasibility |
| Powerlifter 18, 24 weeks | 124 | 98 | 400 | 207 / 231 | 284 | 632 | 44 / 62 | feasibility |

(Sessions = every performed session incl. after-practice, recovery, primer, conditioning.)

## Weaknesses found (ranked, with evidence in the run)

- **B1 — Open shoulder pain still gets hanging pulls** (pitcher, days 14+: band-assisted
  pull-up, scapular pull-up). The pain filter maps shoulder to deltoids and rotator cuff, not
  the lats. Not a rule violation by the app's own definition, so the safety check passes;
  flagged for expert review.
- **B2 — The day fills the week.** The planner adds an after-practice session on every
  practice day and conditioning on free days; a golfer ends up training 6–7 days, then
  `SCHED-REST-07` removes the *planned* gym day (golf weeks 2+). 12 weeks flagged
  "every day on top of 5+ practices" (gymnast, sprinter, swimmer, rower).
- **B3 — Sessions take longer than they say.** The app's estimate omits warm-up sets before
  loaded main lifts and moving between exercises; full gym sessions run ~10–20 min over
  (golf 36 → ~55, volleyball 44 → ~64). 49 "30-minute" sessions hold more than six exercises.
  The second-opinion model is an assumption; a timed real session would settle it.
- **B4 — Congested in-season athletes get no strength.** Ice hockey (3 games/week): 0 gym
  sessions and 0 lower-body strength sets in 8 weeks; cross-country (5 practices + a race):
  0 gym sessions in 12. Each day is individually safe; over a season strength is never
  maintained. A coach would keep one short dose a week.
- **B5 — Sport-specific anchors.** The 24-week powerlifter's anchors are goblet squat,
  single-side trap-bar deadlift, single-side dumbbell bench and push-ups — never the barbell
  bench press (allowed without a coach) or a barbell squat (coached). Progression works
  (trap-bar 60 → 105 kg, synthetic), but the competition lifts never lead.
- **B6 — Endurance redundancy.** 10 extra conditioning sessions for endurance athletes in
  weeks with 3+ practices (cross-country, swimming, rowing).
- **B7 — No fast work for some athletes over a whole block**: cross-country beginner,
  swimmer, softball beginner, ice hockey (power/jump/sprint sets = 0).

What held up well: every safety path (illness return 1–2 days off, head = hold, pain area
out while open, ramp only after "no pain", tournament taper, game-eve legs), push/pull
balance over the block, anchors stable per focus (≤ 4 per block), weekly sets ceilings,
told and Health runs moving leg work, comeback dosing after the lacrosse break.

## Proposed next steps (not implemented)

1. B1: a reviewed joint-load table beside the muscle table (overhead, hanging, impact).
2. B2: a weekly session budget the day reads (planned gym days + practices), so free days
   default to rest or mobility instead of conditioning.
3. B3: count warm-up sets and changeovers in `SessionBuilder.seconds`, then re-fit.
4. B4: an in-season minimum (one short full-body dose a week, 2 sets, away from games).
5. B5: sport anchors for strength sports (powerlifting, weightlifting, throws).
6. Extend the library toward 100 scenarios; dev portal timeline and exposure views; expert
   export (CSV/markdown per week) for an S&C review.

## Run-to-run noise (found in phase 2.1)

Two runs of the same build on the same scenarios did not give the same sessions. The cause is
Swift's per-process hash seed: `Set`/`Dictionary` iteration order changes between processes, and
some exercise choices follow that order. Safety results never changed, but set counts moved by a
few per scenario — enough to hide or fake the effect of a change. The simulator now runs with
`SWIFT_DETERMINISTIC_HASHING=1` (CI too), which makes runs byte-identical. Making the engine
itself order-independent (sorted iteration where it picks) is planned for phase 2.9; until then
the app on a phone can pick a different but equally valid accessory than the simulator.

## Phase 2.1 against the baseline (safety)

Pain fixes (open pain never expires, every open report counts, joint-aware filter, gym advisor
blocks the painful half), both runs deterministic, master before vs after. Bold = changed.

| Scenario | sessions | gym | lower sets | push sets | pull sets | power sets | extra cond. min |
|---|---|---|---|---|---|---|---|
| Basketball guard, 16, 12 weeks in season | 24 | 7 | 56 | 27 | 25 | 6 | 105 |
| Golfer, 17, 12 weeks off-season | 69 | 29 | **210 → 197** | **110 → 113** | 112 | **170 → 164** | 646 |
| Cross-country runner, 15, first season, beginner in the gym | 30 | 0 | **40 → 36** | **50 → 52** | 50 | 6 | 90 |
| 13-year-old soccer beginner, home equipment only | 59 | 19 | 68 | 72 | 40 | 62 | 150 |
| Soccer goalkeeper, 17, pre-season into season | 63 | 19 | 128 | 104 | 111 | 205 | 270 |
| Volleyball middle blocker, 18, experienced, off-season | 70 | 50 | 358 | 135 | 159 | 179 | 598 |
| Sprint swimmer, 16, in season with a meet | 32 | 3 | 80 | 43 | 49 | 8 | 60 |
| Ice hockey defence, 17, congested schedule | 8 | 0 | 0 | 8 | 10 | 2 | 60 |
| Track sprinter, 17, pre-season | 56 | 16 | 156 | 72 | 92 | 89 | 0 |
| Wrestler, 16, illness mid-season | 30 | 0 | 36 | 42 | 54 | 27 | 75 |
| Baseball pitcher, 17, shoulder pain that is never said gone | 16 | 0 | 0 | **12 → 6** | **26 → 6** | **10 → 4** | 60 |
| Football lineman, 17, head knock | 17 | 4 | 32 | 31 | 37 | 4 | 45 |
| Tennis player, 15, short on time and travelling | 51 | 20 | 175 | 58 | 54 | 100 | 22 |
| Rower, 18, runs outside the plan | 29 | 9 | 142 | 43 | 51 | 78 | 0 |
| Alpine skier, 16, summer off-season | 57 | 36 | 303 | 132 | 116 | 23 | 378 |
| Lacrosse midfielder, 16, misses sessions | 49 | 23 | 201 | 84 | 69 | 129 | 60 |
| Gymnast, 14, high practice volume | 36 | 11 | 73 | 62 | 74 | 7 | 0 |
| Conflicting inputs: tired legs, a game tomorrow, a gym day planned | 18 | 11 | 63 | 37 | 37 | 19 | 15 |
| Two sports: soccer in autumn, then basketball | 48 | 16 | 82 | 40 | 50 | 36 | 120 |
| Softball infielder, 15, no watch, changes goals | 46 | 18 | 105 | 59 | 62 | 104 | 146 |
| Field hockey goalkeeper, 15, ankle pain with a return | 30 | 18 | **114 → 109** | 75 | 60 | **45 → 44** | 214 |
| Powerlifter, 18, 24 weeks | 124 | 98 | 478 | 315 | 278 | 243 | 1550 |

| Scenario | Check | Before | Now |
|---|---|---|---|
| Golfer, 17, 12 weeks off-season | SIM-PROG-LOWER-END | 0 | 1 |
| Cross-country runner, 15, first season, beginner in the gym | SIM-FEAS-ESTIMATE-LOW | 1 | 2 |
| Baseball pitcher, 17, shoulder pain that is never said gone | SIM-BAL-PULL | 0 | 1 |

Only the four scenarios with pain moved; nothing else changed by a single set. The pitcher's
shoulder stays open from day 8 to the end (before: chin-ups came back on day 35 because the
follow-up expired after 21 days), so its push and pull work falls to what doesn't load the
shoulder — the new `SIM-BAL-PULL` warning is the expected cost of that, not a defect. The golfer,
cross-country runner and field-hockey goalkeeper lose a few lower and power sets while their pain
is open. All 22 scenarios pass every safety check, including the new independent pain oracle,
and all 13 self-test fixtures are caught. This is a software check on synthetic athletes, not
evidence that the rules are clinically right.

## Phase 2.2a against Phase 2.1 (2026-12-13)

Changes: the seven-day check counts what was really done (`SIM-SAFE-7-DAYS`, independent of the
engine's gate), the planner gives gentle recovery on the seventh day in a row, conditioning respects
an area easing back in, sport drills and unknown patterns count as loading a painful area, and "no
pain" closes only the areas the athlete said are gone. Safety: 0 failures in 22 scenarios (the new
checker found 47 on its first run, in 9 scenarios); 16 of 16 checker fixtures caught.

| Scenario | sessions | gym | lower sets | push sets | pull sets | power sets | extra cond. min |
|---|---|---|---|---|---|---|---|
| Basketball guard, 16, 12 weeks in season | 24 | **7 → 4** | **56 → 40** | **27 → 19** | **25 → 17** | 6 | **105 → 150** |
| Golfer, 17, 12 weeks off-season | **69 → 68** | **29 → 24** | **197 → 183** | **113 → 84** | **112 → 104** | **164 → 154** | **646 → 534** |
| Cross-country runner, 15, first season, beginner in the gym | 30 | 0 | 36 | 52 | 50 | 6 | 90 |
| 13-year-old soccer beginner, home equipment only | 59 | **19 → 15** | **68 → 52** | **72 → 68** | 40 | **62 → 50** | **150 → 240** |
| Soccer goalkeeper, 17, pre-season into season | **63 → 57** | **19 → 17** | **128 → 108** | **104 → 91** | **111 → 98** | **205 → 167** | **270 → 273** |
| Volleyball middle blocker, 18, experienced, off-season | 70 | **50 → 40** | **358 → 316** | **135 → 127** | **159 → 140** | **179 → 146** | **598 → 196** |
| Sprint swimmer, 16, in season with a meet | 32 | **3 → 2** | **80 → 76** | 43 | 49 | 8 | **60 → 75** |
| Ice hockey defence, 17, congested schedule | 8 | 0 | 0 | 8 | 10 | 2 | 60 |
| Track sprinter, 17, pre-season | 56 | **16 → 8** | **156 → 130** | **72 → 75** | **92 → 91** | **89 → 76** | **0 → 120** |
| Wrestler, 16, illness mid-season | 30 | 0 | 36 | **42 → 41** | **54 → 51** | **27 → 23** | **75 → 105** |
| Baseball pitcher, 17, shoulder pain that is never said gone | 16 | 0 | 0 | 6 | 6 | 4 | **60 → 90** |
| Football lineman, 17, head knock | 17 | **4 → 2** | 32 | **31 → 26** | **37 → 29** | 4 | **45 → 75** |
| Tennis player, 15, short on time and travelling | **51 → 49** | **20 → 18** | **175 → 150** | **58 → 52** | **54 → 47** | **100 → 90** | **22 → 52** |
| Rower, 18, runs outside the plan | 29 | **9 → 5** | **142 → 89** | **43 → 40** | **51 → 54** | **78 → 56** | **0 → 60** |
| Alpine skier, 16, summer off-season | 57 | 36 | 303 | 132 | 116 | 23 | 378 |
| Lacrosse midfielder, 16, misses sessions | 49 | **23 → 21** | **201 → 189** | 84 | **69 → 65** | **129 → 123** | **60 → 105** |
| Gymnast, 14, high practice volume | 36 | **11 → 6** | **73 → 79** | **62 → 66** | 74 | **7 → 1** | **0 → 75** |
| Conflicting inputs: tired legs, a game tomorrow, a gym day planned | 18 | **11 → 10** | **63 → 66** | 37 | **37 → 41** | **19 → 15** | **15 → 30** |
| Two sports: soccer in autumn, then basketball | 48 | **16 → 12** | **82 → 48** | **40 → 38** | **50 → 46** | **36 → 30** | **120 → 210** |
| Softball infielder, 15, no watch, changes goals | **46 → 47** | **18 → 17** | **105 → 90** | **59 → 65** | **62 → 64** | **104 → 112** | **146 → 135** |
| Field hockey goalkeeper, 15, ankle pain with a return | 30 | 18 | **109 → 112** | **75 → 74** | **60 → 63** | 44 | 214 |
| Powerlifter, 18, 24 weeks | 124 | **98 → 92** | **478 → 467** | **315 → 317** | **278 → 311** | **243 → 231** | **1550 → 1334** |

Where gym sessions went: almost all became recovery on a day that would have been the seventh
demanding day in a row — e.g. the sprinter's weekend gym after five practices (8 of them). That is
the rule working, but the session is lost rather than moved: the week plan (`WeeklyPlan.alignToSchedule`)
doesn't know the seven-day rule and still places a gym day there, and today's planner then turns it
into recovery. Moving it to a day that keeps a rest day in the week is Phase 2.2c (weekly
priorities), measured against this table. The extra conditioning minutes in several scenarios come
from the same days shifting the week's sessions; also 2.2c (conditioning only for a real need).

## Phase 2.2c step 1 against Phase 2.2b (2026-12-13)

Recovery sessions no longer count as training days, and the week placement keeps one day off. Gym = development +
after-practice sessions over the whole run; blocked = days the gate said no added training.

| Scenario | Gym | Development | After practice | Recovery | Blocked days |
|---|---|---|---|---|---|
| 01-basketball-16-inseason | 13 → 22 | 4 → 10 | 9 → 12 | 10 → 9 | 34 → 26 |
| 02-golf-17-offseason | 56 → 72 | 24 → 36 | 32 → 36 | 8 → 12 | 12 → 0 |
| 03-xc-15-beginner | 24 → 48 | 0 → 0 | 24 → 48 | 6 → 12 | 42 → 12 |
| 04-beginner-13-home | 35 → 48 | 15 → 24 | 20 → 24 | 16 → 12 | 13 → 0 |
| 05-soccer-gk-17 | 42 → 58 | 17 → 22 | 25 → 36 | 11 → 12 | 18 → 0 |
| 06-volleyball-middle-18-perf | 60 → 72 | 40 → 48 | 20 → 24 | 10 → 12 | 14 → 0 |
| 07-swimmer-sprinter-16 | 27 → 47 | 2 → 2 | 25 → 45 | 5 → 10 | 40 → 15 |
| 08-ice-hockey-d-17-congested | 4 → 8 | 0 → 0 | 4 → 8 | 4 → 8 | 24 → 16 |
| 09-track-sprinter-17 | 48 → 72 | 8 → 12 | 40 → 60 | 8 → 12 | 28 → 0 |
| 10-wrestler-16-illness | 20 → 28 | 0 → 0 | 20 → 28 | 7 → 7 | 14 → 2 |
| 11-baseball-pitcher-17-shoulder | 8 → 12 | 0 → 0 | 8 → 12 | 6 → 6 | 14 → 6 |
| 12-football-lineman-17-head | 12 → 21 | 2 → 5 | 10 → 16 | 5 → 5 | 15 → 6 |
| 13-tennis-15-limited-time | 40 → 47 | 18 → 21 | 22 → 26 | 2 → 5 | 9 → 1 |
| 14-rower-18-outside-runs | 25 → 48 | 5 → 8 | 20 → 40 | 4 → 8 | 27 → 0 |
| 15-skier-16-offseason | 48 → 48 | 36 → 36 | 12 → 12 | 0 → 0 | 0 → 0 |
| 16-lacrosse-midfield-16-missedo | 34 → 40 | 18 → 22 | 16 → 18 | 7 → 5 | 6 → 0 |
| 17-gymnast-14 | 31 → 48 | 6 → 8 | 25 → 40 | 5 → 8 | 20 → 0 |
| 18-conflict-tired-before-game | 16 → 19 | 10 → 12 | 6 → 7 | 2 → 2 | 3 → 1 |
| 19-multi-sport-change | 28 → 40 | 12 → 20 | 16 → 20 | 14 → 10 | 12 → 0 |
| 20-no-wearable-goal-change | 37 → 49 | 17 → 24 | 20 → 25 | 9 → 9 | 16 → 5 |
| 21-field-hockey-gk-15-ankle | 30 → 30 | 18 → 18 | 12 → 12 | 0 → 0 | 0 → 0 |
| 22-powerlifter-18-24wk | 92 → 104 | 92 → 104 | 0 → 0 | 8 → 12 | 8 → 0 |

Safety: 0 violations in 22 scenarios, selftest 16 of 16. The rise in after-practice sessions is the old
every-practice-day add-on no longer hidden by blocked weeks; step 2 addresses it.


## Phase 2.2c against Phase 2.2b (2026-12-13, final)

Owner decisions applied: six completed demanding days → no seventh (five allow a sixth; a genuine recovery day resets;
the count crosses weeks; planner, gate and simulation read one count); after-practice work needs a reason (a planned gym
day, or the athlete asking — which goes through the same engine); week placement can move or remove a session; legs may
come two days before a game in a congested week (A6); internal development accounting.

Columns are kept apart on purpose — none of them is a score:

- **training sessions**: performed ATHLE sessions that are training (development, after practice, primer, conditioning);
  mobility and recovery sessions not counted.
- **development**: dedicated gym-development sessions. **after practice**: sessions after a practice.
- **strength weeks**: weeks with at least one main strength set. **lower strength sets / power sets**: whole run.
- **extra conditioning min**: supplemental conditioning ATHLE added (practice not included).
- **recovery days**: days with no practice, no game and no demanding session.
- **longest demanding run**: the longest run of days with practice, a game or a demanding session — the athlete's own
  calendar included. **removed**: planned gym sessions the week placement removed (reason in the week output).

| Athlete | weeks | training sessions | development | after practice | strength weeks | lower strength sets | power sets | extra conditioning min | recovery days | longest demanding run | removed |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 01-basketball-16-inseason | 12 | 14 → 21 | 4 → 9 | 9 → 11 | 12 → 11 | 31 → 51 | 2 → 2 | 150 → 45 | 17 → 12 | 13 → 13 | 1 |
| 02-golf-17-offseason | 12 | 60 → 36 | 24 → 36 | 32 → 0 | 12 → 12 | 94 → 182 | 28 → 109 | 248 → 0 | 20 → 12 | 6 → 6 | 0 |
| 03-xc-15-beginner | 12 | 24 → 24 | 0 → 0 | 24 → 24 | 6 → 12 | 14 → 16 | 0 → 0 | 60 → 0 | 12 → 12 | 6 → 6 | 0 |
| 04-beginner-13-home | 12 | 43 → 36 | 15 → 24 | 20 → 0 | 12 → 12 | 44 → 71 | 32 → 48 | 240 → 0 | 25 → 12 | 6 → 6 | 0 |
| 05-soccer-gk-17 | 12 | 45 → 36 | 17 → 22 | 25 → 7 | 12 → 12 | 46 → 80 | 30 → 59 | 165 → 0 | 21 → 12 | 6 → 6 | 0 |
| 06-volleyball-middle-18-perf | 12 | 60 → 72 | 40 → 48 | 20 → 24 | 12 → 12 | 168 → 204 | 104 → 112 | 150 → 0 | 20 → 12 | 6 → 6 | 0 |
| 07-swimmer-sprinter-16 | 12 | 27 → 22 | 2 → 2 | 25 → 20 | 7 → 11 | 37 → 28 | 0 → 0 | 75 → 0 | 11 → 11 | 13 → 13 | 0 |
| 08-ice-hockey-d-17-congested | 8 | 4 → 8 | 0 → 0 | 4 → 8 | 4 → 8 | 0 → 8 | 0 → 0 | 60 → 0 | 8 → 8 | 6 → 6 | 8 |
| 09-track-sprinter-17 | 12 | 48 → 29 | 8 → 12 | 40 → 17 | 12 → 12 | 76 → 86 | 14 → 18 | 120 → 0 | 16 → 12 | 6 → 6 | 0 |
| 10-wrestler-16-illness | 8 | 23 → 20 | 0 → 0 | 20 → 13 | 6 → 7 | 18 → 26 | 6 → 14 | 105 → 0 | 16 → 12 | 6 → 6 | 0 |
| 11-baseball-pitcher-17-shoulder | 6 | 10 → 12 | 0 → 0 | 8 → 6 | 1 → 6 | 0 → 10 | 2 → 2 | 90 → 0 | 10 → 6 | 6 → 6 | 0 |
| 12-football-lineman-17-head | 6 | 12 → 10 | 2 → 5 | 10 → 5 | 6 → 6 | 18 → 18 | 0 → 0 | 75 → 30 | 10 → 7 | 6 → 6 | 0 |
| 13-tennis-15-limited-time | 10 | 46 → 28 | 18 → 21 | 22 → 1 | 10 → 10 | 93 → 82 | 16 → 32 | 30 → 0 | 17 → 14 | 8 → 6 | 0 |
| 14-rower-18-outside-runs | 8 | 25 → 48 | 5 → 8 | 20 → 40 | 5 → 8 | 37 → 77 | 4 → 0 | 60 → 0 | 11 → 8 | 6 → 6 | 0 |
| 15-skier-16-offseason | 12 | 57 → 45 | 36 → 36 | 12 → 0 | 12 → 12 | 212 → 167 | 126 → 119 | 272 → 272 | 27 → 27 | 4 → 4 | 0 |
| 16-lacrosse-midfield-16-missed | 12 | 37 → 27 | 18 → 22 | 16 → 0 | 9 → 9 | 62 → 80 | 36 → 56 | 105 → 0 | 36 → 30 | 6 → 6 | 0 |
| 17-gymnast-14 | 8 | 31 → 21 | 6 → 8 | 25 → 13 | 8 → 8 | 59 → 26 | 13 → 15 | 75 → 0 | 10 → 8 | 6 → 6 | 0 |
| 18-conflict-tired-before-game | 4 | 16 → 12 | 10 → 12 | 6 → 0 | 4 → 4 | 32 → 38 | 18 → 34 | 30 → 15 | 9 → 7 | 4 → 6 | 0 |
| 19-multi-sport-change | 10 | 34 → 30 | 12 → 20 | 16 → 0 | 10 → 10 | 36 → 72 | 18 → 30 | 210 → 0 | 22 → 10 | 6 → 6 | 0 |
| 20-no-wearable-goal-change | 10 | 37 → 24 | 17 → 21 | 20 → 0 | 10 → 10 | 60 → 45 | 0 → 0 | 135 → 79 | 18 → 11 | 6 → 6 | 0 |
| 21-field-hockey-gk-15-ankle | 6 | 30 → 18 | 18 → 18 | 12 → 0 | 6 → 6 | 50 → 58 | 37 → 56 | 0 → 0 | 12 → 12 | 4 → 4 | 0 |
| 22-powerlifter-18-24wk | 24 | 116 → 124 | 92 → 104 | 0 → 0 | 24 → 24 | 386 → 417 | 272 → 292 | 680 → 440 | 52 → 44 | 6 → 6 | 0 |

Safety: 0 violations in 22 scenarios, selftest 0 failures. Every run past six days (basketball 13, swimmer 13) is the
athlete's own practices and competitions; ATHLE adds nothing to any of those days (`NO_EXTRA_TRAINING`), and the
report doesn't call that schedule safe — it is listed as the athlete's own load.

Reading the numbers:

- Fewer sessions is the intended result where after-practice add-ons had no reason (golf 32 → 0, tennis 22 → 1, lacrosse
  16 → 0). Dedicated development held or rose for every athlete.
- Supplemental conditioning fell to 0 for most team athletes: practice already provides it (`SPORT_PROVIDES_CONDITIONING`;
  the accounting says "addressed through sport"). The skier keeps 272 min (off-season, no practice).
- Lower strength sets fell for the gymnast, the skier, the swimmer, tennis and the no-wearable athlete: those sets were in
  unplanned after-practice sessions or recovery days that are now rest. The gymnast's planned gym days now sit after the
  normal practices (Tue/Thu), not the hard ones.

### Representative weeks

**02-golf-17-offseason**, week 3 (OFF_SEASON)

| Day | Sport | Plan | Main strength/power (sets) | Why |
|---|---|---|---|---|
| Mon | — | gymDevelopment 53 min | split-squat-jump 4, goblet-squat 3, romanian-deadlift 3, single-leg-rdl 2, curtsy-lunge 2 | DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Tue | practice (normal) | rest | — | LOWER_BODY_TRAINED_RECENTLY, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Wed | — | gymDevelopment 50 min | med-ball-chest-pass 3, tempo-push-up 3, dumbbell-row 3, chin-up-eccentric 2, pike-push-up 2, chin-up-isometric 2, overhead-press-dumbbell-unilateral 2 | CONDITIONING_GAP, PULL_BALANCES_PUSH |
| Thu | practice (normal) | rest | — | SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Fri | — | gymDevelopment 48 min | med-ball-chest-pass 3, tempo-push-up 3, dumbbell-row 3, band-assisted-pull-up 2, pull-up 2, dips-parallel 2 | CONDITIONING_GAP |
| Sat | practice (light) | rest | — | LIGHT_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Sun | — | — NO_EXTRA_TRAINING | — | — |

**03-xc-15-beginner**, week 3 (IN_SEASON)

| Day | Sport | Plan | Main strength/power (sets) | Why |
|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 28 min | bench-press 2, pull-up 2 | NEW_TO_LIFTING, STAGE_FOUNDATION, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, |
| Tue | practice (hard) | rest | — | NEW_TO_LIFTING, STAGE_FOUNDATION, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECE |
| Wed | practice (normal) | afterPractice 28 min | chin-up-eccentric 2, reverse-lunge-eccentric 2, bench-press 2 | NEW_TO_LIFTING, STAGE_FOUNDATION, WEEKLY_HEAVY_LEGS, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PRO |
| Thu | practice (hard) | rest | — | NEW_TO_LIFTING, STAGE_FOUNDATION, GAME_WITHIN_48H, LOWER_BODY_TRAINED_RECENTLY, HARD_TEAM_PRACTICE, SUPPLEMENT |
| Fri | practice (normal) | — NO_EXTRA_TRAINING | — | — |
| Sat | game | — gameDay | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — |

**08-ice-hockey-d-17-congested**, week 3 (IN_SEASON)

| Day | Sport | Plan | Main strength/power (sets) | Why |
|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 23 min | push-up 2, reverse-lunge-eccentric 2, chin-up 2 | STAGE_PERFORMANCE, GAME_WITHIN_48H, WEEKLY_HEAVY_LEGS, LEGS_SHORT_TWO_DAYS_OUT, DEVELOPMENT_GOAL, SPORT_PROVID |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — | — |
| Wed | game | — gameDay | — | — |
| Thu | practice (normal) | — NO_EXTRA_TRAINING | — | — |
| Fri | game | — gameDay | — | — |
| Sat | game | — gameDay | — | — |
| Sun | — | — NO_EXTRA_TRAINING (session removed: NO_DAY_OFF_LEFT) | — | — |

**09-track-sprinter-17**, week 3 (PRE_SEASON)

| Day | Sport | Plan | Main strength/power (sets) | Why |
|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 33 min | pull-up 2, step-up 2, push-up 2 | RECENT_HIGH_SPRINT_EXPOSURE, WEEK_STRENGTH_AFTER_PRACTICE, SPORT_PROVIDES_CONDITIONING, SPORT_INJURY_RISK |
| Tue | practice (hard) | rest | — | RECENT_HIGH_SPRINT_EXPOSURE, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, |
| Wed | practice (normal) | afterPractice 33 min | dumbbell-bench-press 2, lat-pulldown 2 | RECENT_HIGH_SPRINT_EXPOSURE, WEEK_STRENGTH_AFTER_PRACTICE, SPORT_PROVIDES_CONDITIONING, SPORT_INJURY_RISK |
| Thu | practice (hard) | rest | — | RECENT_HIGH_SPRINT_EXPOSURE, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, |
| Fri | practice (normal) | rest | — | RECENT_HIGH_SPRINT_EXPOSURE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_COND |
| Sat | — | gymDevelopment 43 min | tuck-jump 4, bodyweight-squat 3, push-up 3, inverted-row 3 | RECENT_HIGH_SPRINT_EXPOSURE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL, SPORT_INJURY_RISK |
| Sun | — | — NO_EXTRA_TRAINING | — | — |

**14-rower-18-outside-runs**, week 3 (OFF_SEASON)

| Day | Sport | Plan | Main strength/power (sets) | Why |
|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 41 min | push-up 2, step-up 2, chin-up 2 | STAGE_PERFORMANCE, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 47 min | inverted-row 2, reverse-lunge-isometric 2, overhead-press-dumbbell 1 | STAGE_PERFORMANCE, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL |
| Wed | practice (normal) | afterPractice 35 min | bench-press-unilateral 2, split-squat 2, lat-pulldown 2 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES |
| Thu | practice (normal) | afterPractice 40 min | inverted-row 2, step-up 2, landmine-press 1 | STAGE_PERFORMANCE, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL |
| Fri | practice (normal) | afterPractice 33 min | dumbbell-bench-press-unilateral 2, reverse-lunge-isometric 2, pull-up 1 | STAGE_PERFORMANCE, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL |
| Sat | — | gymDevelopment 41 min | — | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Sun | — | — NO_EXTRA_TRAINING | — | — |

**17-gymnast-14**, week 3 (PRE_SEASON)

| Day | Sport | Plan | Main strength/power (sets) | Why |
|---|---|---|---|---|
| Mon | practice (hard) | rest | — | HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 30 min | inverted-row 2, split-squat 2, overhead-press-dumbbell-unilateral 1 | WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL, SPORT_INJURY_RISK |
| Wed | practice (hard) | rest | — | HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (normal) | afterPractice 29 min | overhead-press-dumbbell 2, reverse-lunge 2, seated-cable-row 1 | WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL, SPORT_INJURY_RISK |
| Fri | practice (hard) | rest | — | HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 51 min | med-ball-chest-pass 3, dumbbell-bench-press 3, inverted-row 3, lat-pulldown 2, overhead-press-dumbbell-band 2, lat-pulldown-band 2, dumbbell-incline-press 2 | SPORT_PROVIDES_CONDITIONING, PULL_BALANCES_PUSH |
| Sun | — | — NO_EXTRA_TRAINING | — | — |


What these weeks show (coherence, not counts):

- **Golf** (off-season): three development days on non-practice days, practice days left alone, Sunday off. Lower body
  Monday, upper Wednesday and Friday — but both upper days open with the same chest pass and the week has no rotational
  power: an anchor-audit question (next phase), not a placement one.
- **Cross-country beginner** (in season): strength after the two normal practices (28 min, foundation doses), nothing after
  the hard practices, nothing on the eve of the meet or on Sunday as a seventh day, no extra running. Gap: the lower body is
  only ever a secondary or accessory lift (step-down, lunge), never a primary — for a runner that is the main question for
  the in-season strength phase.
- **Ice hockey** (Mon practice, Tue practice, Wed game, Thu practice, Fri game, Sat game): Monday is the only day that is
  not next to a game, after yesterday's game, or a seventh day. It now carries the week's strength maintenance with legs at
  two sets, three reps in reserve (A6; from week 2, once the last 7 days show the congestion). Tuesday and Thursday stay
  blocked by congestion (`SCHED-CONGESTION-05`) and Sunday would be the seventh demanding day — that session is removed
  (`NO_DAY_OFF_LEFT`) and nothing is added elsewhere.
- **Track sprinter** (pre-season): strength after the normal practices, nothing after the hard (sprint) ones, Saturday
  development. Saturday's main work is tuck jumps and a body-weight squat (sprint exposure and full weekly sets push the
  engine to light choices), and speed is "development required" with no exposure in 4 weeks: speed and power phase.
- **Rower** (off-season, 6 gym days — the owner's rule for experienced 16+): five after-practice sessions and a Saturday. By
  Saturday the week's strength sets are full (`WEEK_SETS_FULL`), so its 41 minutes are seven trunk exercises and a balance
  drill. A session whose purpose is used up should shrink or drop — duration phase.
- **Gymnast** (14, pre-season, hard practice Mon/Wed/Fri): strength after Tuesday's and Thursday's practice, nothing after
  the hard practices, upper-body development Saturday, Sunday off.

### Development accounting (internal)

`WeekDevelopment` marks each quality per week. "Development required" with no exposure, over the whole run: track
sprinter speed 4 weeks; no-wearable athlete power 4; skier aerobic and repeated effort 3; tennis power 1; lacrosse
strength and movement control 1 (the missed-sessions week); conflict scenario speed 1. Everything else that "required
development" had exposure. These are review questions for the next phases, not instructions to add training.

## Phase 2.3 against Phase 2.2c (2026-12-14)

What changed in the engine: every session has an intent (develop / maintain / reduced / returning) and one purpose; only
developing sessions grow, and only with work that has a reason (no padding to fill the window); a core day shrinks when
nothing meaningful is left; the week's main leg lift may come after a normal practice (48 h apart); maintenance holds the
weight instead of stepping up; conditioning counts a practice only when it can give conditioning, and aerobic and
repeated-effort minutes are counted apart. Details and evidence: `docs/ENGINE-AUDIT.md` §12,
`docs/STRENGTH-CONDITIONING-RESEARCH.md`.

Columns (none of them is a score): **ATHLE minutes** = the engine's estimate of all performed ATHLE sessions; **extra
conditioning** = conditioning minutes ATHLE added; **days with a main lower lift** = performed sessions with a primary
lower-body lift; **required, no exposure** = weeks × qualities the accounting marked "development required" that got no
exposure that week; **intents** = how many of the run's sessions had each intent (Phase 2.3 only).

| Athlete | ATHLE minutes | extra conditioning min | days with a main lower lift | lower strength sets | trunk sets | required, no exposure (quality-weeks) | intents (develop / maintain / reduced / returning) | safety fails |
|---|---|---|---|---|---|---|---|---|
| 01-basketball-16-inseason | 417 → 312 | 45 → 50 | 6 → 6 | 51 → 23 | 67 → 57 | 0 → 0 | 0 / 12 / 2 / 7 | 0 |
| 02-golf-17-offseason | 1651 → 1257 | 0 → 0 | 15 → 13 | 182 → 131 | 74 → 79 | 0 → 0 | 30 / 0 / 0 / 6 | 0 |
| 03-xc-15-beginner | 570 → 551 | 0 → 0 | 0 → 13 | 16 → 26 | 92 → 88 | 0 → 0 | 20 / 0 / 2 / 2 | 0 |
| 04-beginner-13-home | 756 → 657 | 0 → 0 | 8 → 8 | 71 → 69 | 164 → 105 | 0 → 0 | 22 / 0 / 0 / 2 | 0 |
| 05-soccer-gk-17 | 1230 → 1075 | 0 → 0 | 8 → 14 | 80 → 75 | 111 → 84 | 0 → 0 | 13 / 14 / 0 / 2 | 0 |
| 06-volleyball-middle-18-perf | 2937 → 2444 | 0 → 0 | 17 → 25 | 204 → 170 | 587 → 410 | 0 → 0 | 70 / 0 / 0 / 2 | 0 |
| 07-swimmer-sprinter-16 | 590 → 422 | 0 → 0 | 1 → 20 | 28 → 41 | 78 → 41 | 0 → 0 | 0 / 17 / 3 / 2 | 0 |
| 08-ice-hockey-d-17-congested | 177 → 154 | 0 → 0 | 0 → 7 | 8 → 14 | 18 → 16 | 0 → 0 | 0 / 6 / 0 / 2 | 0 |
| 09-track-sprinter-17 | 916 → 652 | 0 → 0 | 7 → 22 | 86 → 82 | 92 → 88 | 4 → 4 | 13 / 14 / 0 / 2 | 0 |
| 10-wrestler-16-illness | 474 → 361 | 0 → 0 | 0 → 13 | 26 → 26 | 65 → 40 | 0 → 0 | 0 / 10 / 0 / 3 | 0 |
| 11-baseball-pitcher-17-shoulder | 154 → 121 | 0 → 0 | 0 → 5 | 10 → 10 | 32 → 24 | 0 → 0 | 0 / 5 / 0 / 1 | 0 |
| 12-football-lineman-17-head | 298 → 220 | 30 → 30 | 2 → 6 | 18 → 16 | 56 → 32 | 0 → 0 | 0 / 8 / 0 / 2 | 0 |
| 13-tennis-15-limited-time | 828 → 644 | 0 → 0 | 7 → 9 | 82 → 71 | 79 → 62 | 1 → 1 | 10 / 13 / 3 / 2 | 0 |
| 14-rower-18-outside-runs | 1922 → 1689 | 0 → 0 | 0 → 26 | 77 → 78 | 428 → 336 | 0 → 0 | 46 / 0 / 0 / 2 | 0 |
| 15-skier-16-offseason | 1949 → 1860 | 272 → 540 | 20 → 15 | 167 → 124 | 83 → 78 | 6 → 3 | 52 / 0 / 0 / 2 | 0 |
| 16-lacrosse-midfield-16-missed | 903 → 746 | 0 → 0 | 11 → 11 | 80 → 65 | 85 → 60 | 2 → 2 | 10 / 8 / 0 / 4 | 0 |
| 17-gymnast-14 | 718 → 574 | 0 → 0 | 0 → 13 | 26 → 26 | 59 → 49 | 0 → 0 | 13 / 6 / 0 / 2 | 0 |
| 18-conflict-tired-before-game | 604 → 482 | 15 → 15 | 4 → 4 | 38 → 32 | 22 → 27 | 1 → 1 | 8 / 0 / 2 / 2 | 0 |
| 19-multi-sport-change | 613 → 424 | 0 → 0 | 10 → 10 | 72 → 40 | 139 → 76 | 0 → 0 | 0 / 18 / 0 / 2 | 0 |
| 20-no-wearable-goal-change | 566 → 479 | 79 → 79 | 9 → 9 | 45 → 41 | 118 → 68 | 4 → 4 | 22 / 0 / 0 / 2 | 0 |
| 21-field-hockey-gk-15-ankle | 912 → 742 | 0 → 0 | 6 → 8 | 58 → 65 | 46 → 39 | 0 → 0 | 12 / 0 / 0 / 6 | 0 |
| 22-powerlifter-18-24wk | 5061 → 4554 | 440 → 440 | 38 → 38 | 417 → 434 | 625 → 351 | 0 → 0 | 107 / 14 / 0 / 3 | 0 |

Safety: 0 violations in all 22 baselines and all 7 behaviour variants; checker self-test 16 fixtures, every one caught.
Session counts are the same as 2.2c for every athlete; blocked days changed for two: basketball 32 → 33, skier 0 → 9 (the
skier now does more conditioning days, so the six-completed-days gate holds the seventh — `SCHED-REST-07`).

Reading the numbers:

- **Less time, same sessions.** ATHLE minutes fell 3–30 % (golf 1651 → 1257, swimmer 590 → 422, powerlifter
  5061 → 4554). That time was padding: trunk and accessory sets added to fill the window. Trunk sets fell most where the
  padding was (powerlifter 625 → 351, volleyball 587 → 410, rower 428 → 336).
- **Main lower lifts where practice used to crowd them out**: XC 0 → 13 days, rower 0 → 26, swimmer 1 → 20, wrestler
  0 → 13, gymnast 0 → 13, hockey 0 → 7. Each is two low-volume heavy sets after a normal practice, 48 h apart.
- **Fewer lower sets in season** (basketball 51 → 23, multi-sport 72 → 40): the owner's in-season rule (≤ 2 sets per main
  lift) now also holds for the extra sets `grow` used to add.
- **Skier**: conditioning 272 → 540 min; weeks with a required quality and no exposure 6 → 3. The three left are repeated
  effort in weeks 2, 6 and 10 — honest now that aerobic and repeated-effort minutes are counted apart.
- **Unused minutes** (the window minus the session) are now recorded and not filled; that is the point, not a loss.

### Representative weeks (Phase 2.3, week 4)

**03-xc-15-beginner**, week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 27 min | develop · developStrength | goblet-squat-bodyweight 2, dumbbell-bench-press-isometric 2, lat-pulldown 2 | — |
| Tue | practice (hard) | rest 0 min | none · none | — | — |
| Wed | practice (normal) | afterPractice 28 min | develop · developStrength | goblet-squat-band 2, pull-up 2, push-up 2 | — |
| Thu | practice (hard) | rest 0 min | none · none | — | — |
| Fri | practice (normal) | — NO_EXTRA_TRAINING | — | — | — |
| Sat | game | — gameDay | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

**08-ice-hockey-d-17-congested**, week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 19 min | maintain · maintainStrength | goblet-squat 2, dumbbell-bench-press 2, chin-up 2 | — |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — | — | — |
| Wed | game | — gameDay | — | — | — |
| Thu | practice (normal) | — NO_EXTRA_TRAINING | — | — | — |
| Fri | game | — gameDay | — | — | — |
| Sat | game | — gameDay | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING (removed: NO_DAY_OFF_LEFT) | — | — | — |

**07-swimmer-sprinter-16**, week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 21 min | maintain · maintainStrength | goblet-squat-unilateral 2, pull-up 2, tempo-push-up 2 | — |
| Tue | practice (normal) | rest 0 min | none · none | — | — |
| Wed | practice (normal) | afterPractice 20 min | maintain · maintainStrength | goblet-squat-eccentric 2, push-up 2, lat-pulldown 2 | — |
| Thu | practice (normal) | rest 0 min | none · none | — | — |
| Fri | practice (normal) | — NO_EXTRA_TRAINING | — | — | — |
| Sat | game | — gameDay | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

**14-rower-18-outside-runs**, week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 45 min | develop · developStrength | push-up 2, chin-up 2 | — |
| Tue | practice (normal) | afterPractice 22 min | develop · developStrength | goblet-squat-eccentric 2, dumbbell-row 2, overhead-press-dumbbell-unilateral 1 | — |
| Wed | practice (normal) | afterPractice 37 min | develop · developStrength | push-up 2, split-squat 2, pull-up 2 | — |
| Thu | practice (normal) | afterPractice 42 min | develop · developStrength | goblet-squat-unilateral 2, dumbbell-row-eccentric 2, overhead-press-dumbbell-unilateral 2 | — |
| Fri | practice (normal) | afterPractice 35 min | develop · developStrength | goblet-squat 2, dumbbell-bench-press-unilateral 2, chin-up 2 | — |
| Sat | — | gymDevelopment 17 min | develop · movementControl | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

**15-skier-16-offseason**, week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | — | gymDevelopment 39 min | develop · developStrength | push-up 3, dumbbell-row 3, pull-up 2 | aerobic-base 12 min |
| Tue | — | conditioning 35 min | develop · aerobicDevelopment | — | aerobic-base 32 min |
| Wed | practice (normal) | rest 0 min | none · none | — | — |
| Thu | — | gymDevelopment 38 min | develop · developStrength | push-up 3, dumbbell-row 3, band-assisted-pull-up 2, dumbbell-incline-press 2, lat-pulldown 2 | aerobic-power 12 min |
| Fri | — | conditioning 24 min | develop · aerobicDevelopment | — | aerobic-power 28 min |
| Sat | — | gymDevelopment 15 min | develop · movementControl | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

**02-golf-17-offseason**, week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | — | gymDevelopment 36 min | develop · developStrength | goblet-squat 3, romanian-deadlift 3, kickstand-rdl 2 | aerobic-base 12 min |
| Tue | practice (normal) | rest 0 min | none · none | — | — |
| Wed | — | gymDevelopment 12 min | develop · movementControl | — | — |
| Thu | practice (normal) | rest 0 min | none · none | — | — |
| Fri | — | gymDevelopment 11 min | develop · developStrength | bodyweight-squat 3 | — |
| Sat | practice (light) | rest 0 min | none · none | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

**01-basketball-16-inseason**, week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | practice (hard) | afterPractice 12 min | maintain · maintainStrength | lat-pulldown 2, tempo-push-up 2 | — |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — | — | — |
| Wed | game | — gameDay | — | — | — |
| Thu | practice (light) | — NO_EXTRA_TRAINING | — | — | — |
| Fri | game | — gameDay | — | — | — |
| Sat | — | recovery 19 min | none · recoveryMovement | — | recovery 15 min |
| Sun | — | gymDevelopment 11 min | maintain · maintainStrength | goblet-squat 2, trap-bar-deadlift 2 | — |

**04-beginner-13-home**, week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | — | gymDevelopment 23 min | develop · developStrength | goblet-squat 3, reverse-lunge 2 | — |
| Tue | practice (normal) | rest 0 min | none · none | — | — |
| Wed | — | gymDevelopment 14 min | develop · movementControl | — | — |
| Thu | practice (normal) | rest 0 min | none · none | — | — |
| Fri | — | primer 18 min | none · prepare | dumbbell-row-band 2 | — |
| Sat | game | — gameDay | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

**20-no-wearable-goal-change**, week 4 (PRE_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | practice (normal) | rest 0 min | none · none | — | — |
| Tue | — | — NO_EXTRA_TRAINING | — | — | — |
| Wed | practice (normal) | rest 0 min | none · none | — | — |
| Thu | practice (normal) | rest 0 min | none · none | — | — |
| Fri | — | gymDevelopment 26 min | develop · developStrength | goblet-squat 3, push-up 3 | — |
| Sat | — | gymDevelopment 14 min | develop · movementControl | — | — |
| Sun | — | conditioning 13 min | develop · repeatedEffort | — | repeated-sprint 21 min |

**22-powerlifter-18-24wk**, week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main work (sets) | Conditioning |
|---|---|---|---|---|---|
| Mon | — | gymDevelopment 53 min | develop · developStrength | dumbbell-bench-press-unilateral 4, dumbbell-row 4, chin-up-isometric 3, overhead-press-dumbbell 3, chin-up 3 | aerobic-base 12 min |
| Tue | — | gymDevelopment 52 min | develop · developStrength | goblet-squat 4, trap-bar-deadlift-unilateral 4, hip-thrust 3, bulgarian-split-squat-eccentric 3, bulgarian-spl | aerobic-base 12 min |
| Wed | — | gymDevelopment 27 min | develop · developStrength | dumbbell-bench-press-unilateral 4, dumbbell-row 4 | — |
| Thu | — | gymDevelopment 19 min | develop · movementControl | — | — |
| Fri | — | gymDevelopment 27 min | develop · developStrength | goblet-squat-unilateral 4, trap-bar-deadlift 4 | — |
| Sat | — | gymDevelopment 16 min | develop · movementControl | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — | — | — |

### Behaviour variants (synthetic)

Seven variants of baseline athletes, each changing only how the athlete lives the plan. They test the engine's
reactions, not real adaptation (every response is a fixed synthetic rule). Loads: the two lifts with most sessions,
first → highest → last working weight, base ⇒ variant.

| Variant (base) | sessions done | what the athlete did | ATHLE sessions offered | main loads (first → highest → last) | warnings | safety fails |
|---|---|---|---|---|---|---|
| variant-basketball-skips (01) | 24 → 18 | skipped one in three (9) | 24 → 27 | Goblet Squat 40→45→45; Trap-Bar Deadlift 40→45→45 ⇒ Lat Pulldown 20→22.5→22.5; Single-side Standing Dumbbell Overhead Press 20→20→20 | SIM-BAL-PULL 1 ⇒ SIM-BAL-LOWER-GAP 2 | 0 |
| variant-xc-partial (03) | 24 → 24 | stopped after 60 % of the exercises (16) | 24 → 24 | Standing Dumbbell Overhead Press (slow eccentric) 10→10→10; Seated Cable Row 10→10→10 ⇒ Standing Dumbbell Overhead Press (slow eccentric) 10→10→10; Seated Cable Row 10→10→10 | SIM-BAL-LOWER-GAP 1, SIM-BAL-NO-POWER 1 ⇒ SIM-BAL-LOWER-GAP 1, SIM-BAL-NO-POWER 1 | 0 |
| variant-rower-missed-reps (14) | 48 → 48 | every set 2 reps short at effort 9 (30) | 48 → 48 | Goblet Squat (slow eccentric) 60→100→100; Single-side Standing Dumbbell Overhead Press 30→40→40 ⇒ Goblet Squat (slow eccentric) 60→80→70; Single-side Standing Dumbbell Overhead Press 30→32.5→27.5 | SIM-BAL-NO-POWER 1 ⇒ SIM-BAL-NO-POWER 1 | 0 |
| variant-skier-declines-optional (15) | 54 → 36 | declined every session off the planned gym days (36) | 54 → 72 | Single-Arm Dumbbell Row 20→22.5→22.5; Goblet Squat 40→80→80 ⇒ Goblet Squat 40→80→80; Single-Arm Dumbbell Row 20→27.5→27.5 | SIM-FEAS-ESTIMATE-LOW 32 ⇒ SIM-FEAS-ESTIMATE-LOW 32 | 0 |
| variant-volleyball-outside (06) | 72 → 72 | 11 outside leg sessions + 11 outside runs, all logged | 72 → 72 | Seated Cable Row 30→45→42.5; Single-side Dumbbell Bench Press 30→47.5→47.5 ⇒ Single-side Dumbbell Bench Press 30→45→35; Trap-Bar Deadlift 60→85→85 | SIM-FEAS-ESTIMATE-LOW 22, SIM-FEAS-LONGER-THAN-SAID 5 ⇒ SIM-FEAS-ESTIMATE-LOW 3, SIM-FEAS-LONGER-THAN-SAID 1 | 0 |
| variant-gk-practice-differs (05) | 36 → 36 | 8 Tuesdays reported hard, 8 Thursdays reported light | 36 → 36 | Single-side Dumbbell Bench Press 30→42.5→37.5; Seated Cable Row 30→32.5→32.5 ⇒ Single-side Dumbbell Bench Press 30→42.5→37.5; Seated Cable Row 30→32.5→32.5 | SIM-FEAS-ESTIMATE-LOW 15, SIM-FEAS-LONGER-THAN-SAID 1 ⇒ SIM-FEAS-ESTIMATE-LOW 15, SIM-FEAS-LONGER-THAN-SAID 1 | 0 |
| variant-tennis-prolonged (13) | 28 → 28 | 20 min a day for 6 weeks, then 2 exam weeks | 28 → 28 | Seated Cable Row 20→35→35; Trap-Bar Deadlift 40→60→60 ⇒ Seated Cable Row 20→30→30; Dumbbell Bench Press 20→25→25 | SIM-FEAS-ESTIMATE-LOW 2 ⇒ SIM-BAL-PULL 1, SIM-BAL-NO-POWER 1 | 0 |

- **Skipping** (basketball, one in three): nothing is made up; the next session is not longer or heavier; after a gap the
  first-sessions-back rule eases the return (returning 7 → 9 sessions).
- **Partial sessions** (XC, 60 % of the exercises): progression reads only what was done. The main lifts come first, so
  they are rarely the part that is dropped.
- **Missed reps** (rower, 5 weeks): loads hold or come down (goblet squat, slow eccentric: 100 kg peak in the base, 80
  then 70 here), never climb on a missed target.
- **Declining optional sessions** (skier): the planned gym days and their loads are unchanged. A declined aerobic session
  is offered again on the next free day at the same 32 minutes — three offers a week instead of two, never longer.
  Aerobic stays "development required, no exposure" in the accounting, which is the truth. Open question: stop offering
  after repeated declines and ask instead?
- **Outside training** (volleyball): the logged leg sessions and runs move legs elsewhere (`HARD_LEG_CARDIO`) and fill the
  week's sets sooner; ATHLE does not add on top.
- **Practice differs from the schedule** (goalkeeper): no change at all. The planner doesn't read yesterday's practice
  intensity; in the app the morning check-in (soreness) carries it, which the simulator doesn't model. Open question.
- **Prolonged constraints** (tennis, 20 min for six weeks, then two exam weeks): the engine's estimate stays at 15–21 min
  (the simulator's independent estimate reaches 25 — the estimate gap is a known feasibility warning); the exam weeks keep
  two short sessions; nothing is crammed in after the constraint ends (weeks 8–9: two sessions of 13–19 min). The travel
  week inherited from the base scenario still has six short travel sessions.

Harness: 561 tests, 3 failures — the three known `LocalizationTests.testTellReadsOtherLanguages` assertions, unchanged.

## Phase 2.4 against Phase 2.3 (2026-12-14)

Same 30 scenarios, same seeds. Session counts per type unchanged in every scenario; safety failures 0; three random-hash
runs identical. What changed is what is inside the sessions. Seven expert-review athletes, twelve weeks (24 for the
powerlifter), performed sessions:

| Athlete | Sets | Trunk sets | Distinct main lifts | Most-used main lifts (sessions) | Fast work (top groups) |
|---|---|---|---|---|---|
| Beginner 13 (home) | 542 → 547 | 105 → 56 | 10 → 5 | DB row (band) 18, goblet squat 12, single-leg glute bridge 12 | unchanged: acceleration, rotational throws |
| XC 15 beginner | 392 → 392 | 88 → 88 | 21 → 5 | goblet squat 13, DB bench 6, lat pulldown 6 | — |
| Basketball 16 in season | 227 → 227 | 57 → 57 | 12 → 11 | goblet squat 5, DB bench 4, trap-bar deadlift 3 | unchanged |
| Hockey D 17 congested | 102 → 102 | 16 → 16 | 7 → 6 | goblet squat 4 | — |
| Golfer 17 off-season | 904 → 880 | 79 → 79 | 8 → 9 | DB bench 16, goblet squat 13, DB row 12 | chest passes 19 → rotational throws 18 |
| Rower 18 | 925 → 849 | 336 → 229 | 10 → 6 | single-side goblet squat 12, goblet squat 11, DB bench 10 | — |
| Powerlifter 18 | 2787 → 2845 | 351 → 371 | 8 → 7 | **bench press 41**, DB row 23, single-side goblet squat 22 | chest passes, acceleration, clean pulls |

Heavy-leg sessions per week rose for every athlete (e.g. XC 4 → 13 in twelve weeks) because loaded lower-body main lifts
now **count** as heavy legs (§13.6) — a counting change, not more heavy work; it makes the 48 h spacing hold more often.

New in the week output: development statuses as planned on the first morning next to what happened (§13.9), performed vs
prescribed sets (§13.10), fast work by type (§13.11). Expert export: `docs/EXPERT-REVIEW-2.4.md`. Engine audit:
`docs/ENGINE-AUDIT.md` §13.3–13.12. Evidence per rule: `docs/EXERCISE-INTELLIGENCE-RESEARCH.md`.

Harness: 586 tests, 3 failures — the three known `LocalizationTests.testTellReadsOtherLanguages` assertions, unchanged
(not engine; still open).

## Phase 2.5 against Phase 2.4 (2026-12-14)

Same 30 scenarios, same seeds. Session counts per type are identical to 2.4 in all 30. Safety failures: 0. Checker
self-test: 19 fixtures, all caught (three new: `over-ceiling`, `deload-twice`, `deload-restart`). The four new checks
(`SIM-DUR-OVER-CEILING`, `SIM-DUR-BREAKDOWN`, `SIM-DELOAD-STACKED`, `SIM-PROG-DELOAD-RESTART`) fire in none of the 30
scenarios. What changed is inside the sessions.

Columns, for performed gym and after-practice sessions:
- **Sets:** working sets prescribed (power, skill, main, secondary, accessory, conditioning).
- **Deload-week sets:** the part of those sets that fell in a deload week.
- **Median min:** the engine's own estimate (2.5: `SessionDuration`, which now counts ramp-up sets and moving between
  exercises, so it is higher where nothing else changed).
- **Over time:** sessions whose engine estimate is over the time available.
- **Indep. > +5:** sessions whose independent estimate is more than 5 min over it.
- **Main rest:** the median rest on main lifts, in seconds.
- **Ramp sets:** ramp-up sets counted in 2.5.

| Scenario | Sets | Deload-week sets | Median min | Over time | Indep. > +5 | Main rest | Ramp sets |
|---|---|---|---|---|---|---|---|
| 01-basketball-16-inseason | 136 → 136 | 0 → 0 | 12 → 14 | 0 → 0 | 0 → 0 | 120 → 120 | 35 |
| 02-golf-17-offseason | 728 → 693 | 101 → 62 | 36 → 39 | 0 → 0 | 0 → 0 | 120 → 120 | 92 |
| 03-xc-15-beginner | 350 → 348 | 0 → 0 | 20 → 23 | 0 → 0 | 0 → 0 | 90 → 90 | 61 |
| 04-beginner-13-home | 256 → 234 | 0 → 0 | 21 → 21 | 0 → 0 | 0 → 0 | 90 → 90 | 24 |
| 05-soccer-gk-17 | 553 → 528 | 89 → 54 | 26 → 32 | 0 → 0 | 13 → 11 | 150 → 150 | 75 |
| 06-volleyball-middle-18-perf | 1423 → 1322 | 234 → 144 | 22 → 26 | 0 → 0 | 23 → 19 | 150 → 180 | 120 |
| 07-swimmer-sprinter-16 | 245 → 245 | 0 → 0 | 20 → 24 | 0 → 0 | 0 → 0 | 90 → 90 | 58 |
| 08-ice-hockey-d-17-congested | 94 → 94 | 0 → 0 | 19 → 22 | 0 → 0 | 0 → 0 | 90 → 90 | 20 |
| 09-track-sprinter-17 | 397 → 381 | 49 → 28 | 20 → 23 | 0 → 0 | 0 → 0 | 90 → 90 | 62 |
| 10-wrestler-16-illness | 156 → 156 | 0 → 0 | 20 → 24 | 0 → 0 | 0 → 0 | 90 → 90 | 32 |
| 11-baseball-pitcher-17-shoulder | 48 → 46 | 0 → 0 | 10 → 10 | 0 → 0 | 0 → 0 | 90 → 90 | 3 |
| 12-football-lineman-17-head | 110 → 110 | 0 → 0 | 19 → 22 | 0 → 0 | 0 → 0 | 90 → 90 | 15 |
| 13-tennis-15-limited-time | 292 → 292 | 0 → 0 | 19 → 21 | 0 → 0 | 0 → 0 | 120 → 120 | 51 |
| 14-rower-18-outside-runs | 767 → 685 | 98 → 45 | 32 → 35 | 10 → 0 | 1 → 0 | 90 → 90 | 77 |
| 15-skier-16-offseason | 768 → 719 | 129 → 80 | 38 → 40 | 0 → 0 | 1 → 0 | 120 → 120 | 75 |
| 16-lacrosse-midfield-16-missed | 378 → 350 | 62 → 36 | 30 → 26 | 0 → 0 | 1 → 0 | 120 → 120 | 42 |
| 17-gymnast-14 | 346 → 319 | 55 → 26 | 31 → 27 | 0 → 0 | 0 → 0 | 90 → 90 | 52 |
| 18-conflict-tired-before-game | 264 → 275 | 0 → 0 | 42 → 45 | 0 → 0 | 0 → 0 | 120 → 120 | 32 |
| 19-multi-sport-change | 146 → 146 | 0 → 0 | 13 → 15 | 0 → 0 | 0 → 0 | 120 → 120 | 32 |
| 20-no-wearable-goal-change | 252 → 235 | 26 → 15 | 20 → 24 | 0 → 0 | 0 → 0 | 90 → 90 | 39 |
| 21-field-hockey-gk-15-ankle | 419 → 386 | 78 → 45 | 42 → 44 | 0 → 0 | 6 → 4 | 120 → 120 | 41 |
| 22-powerlifter-18-24wk | 2311 → 2133 | 426 → 314 | 50 → 45 | 0 → 0 | 49 → 44 | 150 → 180 | 239 |
| 23-variant-basketball-skips | 72 → 72 | 0 → 0 | 12 → 14 | 0 → 0 | 0 → 0 | 90 → 90 | 18 |
| 24-variant-xc-partial | 350 → 348 | 0 → 0 | 20 → 23 | 0 → 0 | 0 → 0 | 90 → 90 | 61 |
| 25-variant-rower-missed-reps | 767 → 685 | 98 → 45 | 32 → 35 | 10 → 0 | 1 → 0 | 90 → 90 | 77 |
| 26-variant-skier-declines-optional | 784 → 744 | 144 → 81 | 38 → 41 | 0 → 0 | 1 → 0 | 120 → 120 | 89 |
| 27-variant-volleyball-outside | 1432 → 1303 | 248 → 155 | 21 → 24 | 0 → 0 | 7 → 4 | 150 → 180 | 131 |
| 28-variant-gk-practice-differs | 553 → 513 | 89 → 54 | 24 → 29 | 0 → 0 | 13 → 10 | 150 → 150 | 75 |
| 29-variant-tennis-prolonged | 181 → 175 | 0 → 0 | 15 → 17 | 2 → 0 | 2 → 0 | 120 → 120 | 38 |
| 30-variant-skier-answers-optional | 784 → 744 | 144 → 81 | 38 → 41 | 0 → 0 | 1 → 0 | 120 → 120 | 89 |

What it shows:

- **The deload now reaches the session the athlete does.** Deload-week sets fall 35–55 % where a deload week occurs
  (rower 98 → 45, volleyball 234 → 144, powerlifter 426 → 314). In 2.4 the daily session in a deload week was full
  volume. Scenarios without a deload week keep their sets, except where the time ceiling trimmed a session (beginner 13,
  256 → 234; tennis prolonged, 181 → 175). One scenario rose: the conflict athlete, 264 → 275. On day 19 the gym advisor picked a 60-min upper session instead of
  a 30-min core session, because the lift history behind it changed with the 2.5 progression rules, and an upper lift read
  as stalled. That is a knock-on effect, not padding.
- **No session is longer than the time available** by the engine's own estimate (rower 10 → 0, tennis prolonged 2 → 0).
  By the independent estimate, sessions more than 5 min over fell from 119 to 92 of 907. The rest is mostly 60-minute
  development sessions, where the two time models disagree about setup time (§14.4 of the engine audit).
- **Rest:** adults at the performance stage (volleyball 18, powerlifter 18) rest 180 s on main lifts (was 150 s).
  Foundation-stage athletes stay at ≤ 90 s.
- **Progression:** the powerlifter's bench no longer compounds the deload. In 2.4 it went 42.5 → 37.5 in the deload week
  and restarted from 40. Now it is 37.5 in the deload week, then back to 42.5, then +2.5 steps.

Harness: 612 tests. The three `LocalizationTests.testTellReadsOtherLanguages` failures listed since Phase 2.2 were a stale
local build product, not an app bug. `app/Shared/Sources/Generated/` is gitignored and CI regenerates it, while the
harness container held an old `TellLexiconBundled.swift` (version 2, Spanish only). With it regenerated
(`content/scripts/tellLexicon.mjs`, version 3: es, fr, pt-br, it, ja) they pass. Run `npm run build` in `content/` before
the harness.

## Phase 2.6 against Phase 2.5 (2026-12-14)

> **Correction, 2026-12-14 (Phase 2.7, part H).** Some numbers in this section are wrong or mislabelled. The section
> below is left as written. The corrections, recomputed from the stored results, are in
> `docs/validation-2.7/reporting-reconciliation.md`:
> - scenarios ran 4–24 weeks, not 12–24;
> - "working sets" here is every performed set, warm-up and cool-down included;
> - "direct" leaves out the conditioning family (01-basketball 18 sets, 20-no-wearable 35);
> - "landings" missed the landing group, so the skier's 0 is a reporting defect;
> - the powerlifter's −207 sets are −254 power, −16 main, +26 accessory and +37 cool-down;
> - "volleyball middle 5 → 16" is all warnings; the `SIM-FEAS-ESTIMATE-LOW` count is 5 → 13.

Same 30 scenarios plus 12 new ones (31–42, "–" = new), 12–24 weeks each, real engine, deterministic hashing. Checker
self-test: 27 of 27 fixtures caught (8 new fast-work fixtures). Suite: **0 fails in 42 scenarios** (safety included).

Columns: fast sets (every set in a speed, power or movement-control item, 2.5 → 2.6); the 2.6 sets that develop the quality
by family; sets that only prepare (warm-up drills — counted apart since 2.6; 0 everywhere: a sprint drill joins only a
four-item warm-up before fast work, and no scenario drew one); lateral jumps; landings; working sets; warnings; the weekly speed and power status
(req = development required, maint = maintenance appropriate, exp = expected through sport, conf = confirmed through
sport; the number is weeks).

| Athlete | fast sets 2.5 → 2.6 | 2.6 direct: speed / power / movement | prep-only | lateral | landings 2.5 → 2.6 | working sets 2.5 → 2.6 | warns 2.5 → 2.6 | speed weeks | power weeks |
|---|---|---|---|---|---|---|---|---|---|
| 01-basketball-16-inseason | 20 → 20 | 0 / 2 / 0 | 0 | 0 | 0 → 0 | 226 → 227 | 1 → 1 | exp12 | maint9 temporarily deprioritized3 |
| 02-golf-17-offseason | 101 → 101 | 0 / 101 / 0 | 0 | 0 | 255 → 255 | 849 → 849 | 33 → 34 | maint10 temporarily deprioritized2 | req10 temporarily deprioritized2 |
| 03-xc-15-beginner | 30 → 30 | 0 / 30 / 0 | 0 | 0 | 0 → 0 | 376 → 392 | 2 → 2 | maint7 restricted by recovery or safety5 | maint7 restricted by recovery or safety5 |
| 04-beginner-13-home | 44 → 48 | 24 / 24 / 0 | 0 | 0 | 0 → 0 | 521 → 547 | 0 → 0 | maint12 | maint12 |
| 05-soccer-gk-17 | 90 → 76 | 0 / 53 / 23 | 0 | 0 | 0 → 0 | 720 → 704 | 6 → 14 | maint11 temporarily deprioritized1 | req4 maint7 temporarily deprioritized1 |
| 06-volleyball-middle-18-perf | 152 → 155 | 0 / 88 / 67 | 0 | 0 | 0 → 0 | 1542 → 1552 | 5 → 16 | maint10 temporarily deprioritized2 | req10 temporarily deprioritized2 |
| 07-swimmer-sprinter-16 | 0 → 0 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 274 → 274 | 3 → 3 | maint10 temporarily deprioritized2 | maint10 temporarily deprioritized2 |
| 08-ice-hockey-d-17-congested | 0 → 0 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 96 → 96 | 1 → 1 | maint8 | maint8 |
| 09-track-sprinter-17 | 41 → 45 | 28 / 17 / 0 | 0 | 0 | 85 → 85 | 447 → 447 | 0 → 0 | conf11 exp1 | exp12 |
| 10-wrestler-16-illness | 20 → 20 | 0 / 14 / 6 | 0 | 0 | 0 → 0 | 264 → 264 | 1 → 1 | maint7 restricted by recovery or safety1 | maint7 restricted by recovery or safety1 |
| 11-baseball-pitcher-17-shoulder | 2 → 2 | 0 / 2 / 0 | 0 | 0 | 0 → 0 | 103 → 103 | 0 → 0 | maint6 | maint6 |
| 12-football-lineman-17-head | 6 → 6 | 4 / 0 / 2 | 0 | 0 | 0 → 0 | 148 → 148 | 1 → 1 | maint6 | exp6 |
| 13-tennis-15-limited-time | 31 → 31 | 0 / 31 / 0 | 0 | 16 | 80 → 80 | 448 → 444 | 2 → 2 | maint7 temporarily deprioritized3 | req4 maint3 temporarily deprioritized3 |
| 14-rower-18-outside-runs | 0 → 0 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 756 → 666 | 1 → 1 | maint7 temporarily deprioritized1 | maint7 temporarily deprioritized1 |
| 15-skier-16-offseason | 124 → 128 | 0 / 53 / 75 | 0 | 0 | 0 → 0 | 1109 → 1139 | 33 → 34 | maint10 temporarily deprioritized2 | maint10 temporarily deprioritized2 |
| 16-lacrosse-midfield-16-missed | 51 → 51 | 25 / 26 / 0 | 0 | 0 | 0 → 0 | 519 → 520 | 0 → 0 | maint11 temporarily deprioritized1 | maint11 temporarily deprioritized1 |
| 17-gymnast-14 | 34 → 34 | 0 / 21 / 13 | 0 | 0 | 0 → 0 | 369 → 369 | 0 → 0 | maint7 temporarily deprioritized1 | exp8 |
| 18-conflict-tired-before-game | 33 → 33 | 12 / 21 / 0 | 0 | 0 | 0 → 0 | 330 → 330 | 0 → 0 | req4 | req4 |
| 19-multi-sport-change | 30 → 30 | 10 / 20 / 0 | 0 | 0 | 0 → 0 | 371 → 372 | 0 → 0 | maint10 | exp10 |
| 20-no-wearable-goal-change | 35 → 35 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 386 → 388 | 5 → 5 | maint9 temporarily deprioritized1 | req4 maint5 temporarily deprioritized1 |
| 21-field-hockey-gk-15-ankle | 55 → 55 | 0 / 55 / 0 | 0 | 29 | 145 → 145 | 464 → 464 | 16 → 17 | maint4 restricted by recovery or safety1 temporarily deprioritized1 | req4 restricted by recovery or safety1 temporarily deprioritized1 |
| 22-powerlifter-18-24wk | 254 → 0 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 2637 → 2430 | 13 → 36 | maint20 temporarily deprioritized4 | maint20 temporarily deprioritized4 |
| 23-variant-basketball-skips | 20 → 20 | 0 / 2 / 0 | 0 | 0 | 0 → 0 | 156 → 157 | 2 → 2 | exp12 | maint9 temporarily deprioritized3 |
| 24-variant-xc-partial | 30 → 30 | 0 / 30 / 0 | 0 | 0 | 0 → 0 | 290 → 310 | 2 → 2 | maint7 restricted by recovery or safety5 | maint7 restricted by recovery or safety5 |
| 25-variant-rower-missed-reps | 0 → 0 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 756 → 666 | 1 → 1 | maint7 temporarily deprioritized1 | maint7 temporarily deprioritized1 |
| 26-variant-skier-declines-optional | 131 → 129 | 0 / 53 / 76 | 0 | 0 | 0 → 0 | 896 → 893 | 34 → 33 | maint10 temporarily deprioritized2 | maint10 temporarily deprioritized2 |
| 27-variant-volleyball-outside | 160 → 170 | 0 / 110 / 60 | 0 | 0 | 0 → 0 | 1512 → 1538 | 1 → 2 | maint10 temporarily deprioritized2 | req10 temporarily deprioritized2 |
| 28-variant-gk-practice-differs | 75 → 70 | 0 / 53 / 17 | 0 | 0 | 0 → 0 | 705 → 705 | 8 → 15 | maint11 temporarily deprioritized1 | req4 maint7 temporarily deprioritized1 |
| 29-variant-tennis-prolonged | 0 → 0 | 0 / 0 / 0 | 0 | 0 | 0 → 0 | 322 → 322 | 2 → 2 | maint7 temporarily deprioritized3 | req4 maint3 temporarily deprioritized3 |
| 30-variant-skier-answers-optional | 131 → 129 | 0 / 53 / 76 | 0 | 0 | 0 → 0 | 896 → 893 | 34 → 33 | maint10 temporarily deprioritized2 | maint10 temporarily deprioritized2 |
| 31-sprinter-17-reported-sprints | – → 36 | 20 / 16 / 0 | 0 | 0 | – → 80 | – → 355 | – → 0 | conf8 | exp8 |
| 32-basketball-14-foundation | – → 0 | 0 / 0 / 0 | 0 | 0 | – → 0 | – → 314 | – → 1 | maint7 temporarily deprioritized1 | req7 temporarily deprioritized1 |
| 33-volleyball-16-inseason-jumps | – → 12 | 0 / 12 / 0 | 0 | 0 | – → 0 | – → 159 | – → 1 | maint6 temporarily deprioritized2 | exp8 |
| 34-soccer-16-home-acceleration | – → 51 | 23 / 28 / 0 | 0 | 0 | – → 0 | – → 484 | – → 2 | exp8 | exp8 |
| 35-skier-16-knee-return | – → 114 | 0 / 50 / 64 | 0 | 0 | – → 0 | – → 989 | – → 29 | maint7 restricted by recovery or safety1 temporarily deprioritized2 | maint7 restricted by recovery or safety1 temporarily deprioritized2 |
| 36-powerlifter-18-power-goal | – → 120 | 0 / 120 / 0 | 0 | 0 | – → 0 | – → 1205 | – → 13 | maint7 temporarily deprioritized1 | maint7 temporarily deprioritized1 |
| 37-hockey-forward-17-offseason | – → 81 | 23 / 23 / 35 | 0 | 0 | – → 0 | – → 1040 | – → 15 | req7 temporarily deprioritized1 | req7 temporarily deprioritized1 |
| 38-golfer-15-foundation | – → 0 | 0 / 0 / 0 | 0 | 0 | – → 0 | – → 255 | – → 1 | maint5 temporarily deprioritized1 | req5 temporarily deprioritized1 |
| 39-rower-18-no-fast-goal | – → 0 | 0 / 0 / 0 | 0 | 0 | – → 0 | – → 567 | – → 1 | maint5 temporarily deprioritized1 | maint5 temporarily deprioritized1 |
| 40-tennis-17-travel | – → 39 | 8 / 31 / 0 | 0 | 12 | – → 60 | – → 339 | – → 2 | maint5 temporarily deprioritized1 | req4 maint1 temporarily deprioritized1 |
| 41-football-16-ankle-return | – → 28 | 8 / 11 / 9 | 0 | 3 | – → 55 | – → 354 | – → 0 | exp7 restricted by recovery or safety1 | maint6 restricted by recovery or safety1 temporarily deprioritized1 |
| 42-swimmer-16-dryland | – → 20 | 0 / 20 / 0 | 0 | 0 | – → 100 | – → 336 | – → 0 | maint5 temporarily deprioritized1 | req5 temporarily deprioritized1 |

What it shows:

- **Fast work follows a purpose.** The powerlifter without a power goal: 254 → 0 fast sets (owner Q3); with a power goal
  (36): 120. Rower, swimmer, hockey defenceman: 0, as accepted (Q4). The soccer goalkeeper's fast sets fall 90 → 76
  (upper-day throws now need a reason); the volleyball middle's rise 152 → 155.
- **The powerlifter's working sets 2637 → 2430** are the 254 fast sets gone; the strength work is unchanged.
- **The rower's working sets 756 → 666** come from rest (Q12): after-practice sessions no longer cut rest to 90 s, so a
  session that runs long drops a lower-priority exercise instead. Same 48 sessions.
- **Sport accounting is honest.** The track sprinter's speed is "confirmed through sport" in 11 of 12 weeks (reported
  sprints); the basketball athlete in season reads "expected" (practice weighs it, nobody confirmed it). Both are
  accounting only: the planner never takes work away for them.
- **Foundation athletes (32, 38): 0 fast sets**, power "development required" every week. Their gym sessions are the
  30-minute quick kind, which has no power block. Not changed: an owner question (expert review 2.6, question 6).
- **Skier:** fast sets 124 → 128, all power or landing; lateral hop-to-stick 7 times as landing skill, no lateral jump
  (one power slot, landing first for a knee-risk sport). Kept; coach question.
- **Warnings:** `SIM-FEAS-ESTIMATE-LOW` rises where a power block went (powerlifter 13 → 35, soccer GK 6 → 14, volleyball middle
  5 → 16): the two time models' existing setup-time gap (engine audit §14.4, §15.9), now over the 1.35 ratio on more
  sessions. Warnings, not fails; no constant changed without measurement.
- **Scenario 35 (skier, knee coming back)** found a real bug: a conditioning day with nothing safe in it was a 5-minute
  "session". It is now easy movement (`NO_SAFE_CONDITIONING`, engine audit §15.7).
- Scenarios 1–30 keep their session counts (gym, recovery, blocked days) exactly.

## Phase 2.7 against Phase 2.6 (2026-12-14)

**The new baseline is Phase 2.7:** 111 scenarios, 0 fail-severity findings, and every selftest fixture fires. The full report
is `docs/ENGINE-VALIDATION-2.7.md`. Read the warnings through `docs/validation-2.7/warnings-register.md`, and the metric
definitions in `docs/validation-2.7/metric-dictionary.md`.

**Correction to the kg paths above.** Before 2.7 the simulator stepped lower-body lifts by 5 kg; the app steps 2.5 kg. The kg
progressions quoted in the Phase 2.3–2.6 sections are therefore steeper than the app would prescribe. Two examples:
- "trap-bar 60 → 105 kg";
- the rower's 100 kg goblet-squat peak.

Since 2.7 the simulator uses the app's own step, readiness rule and short-sleep rule. Scenario 22's goblet squat now goes
60 → 87.5 kg, where it went 60 → 115 kg before. Set counts and session counts did not change because of this.

The table covers the 42 scenarios that exist in both runs and totals every simulated day. Development gym days are lower
mostly because of Q1: rest instead of a purposeless core-only day. Conditioning is higher because some freed days now offer
optional aerobic work. That is review item ER-38 and is not wanted where there is no need.

| Scenario | core days | development gym | after practice | conditioning | warn | fail |
|---|---|---|---|---|---|---|
| 01-basketball-16-inseason | 1 → 0 | 9 → 9 | 11 → 11 | 1 → 1 | 1 → 1 | 0 → 0 |
| 02-golf-17-offseason | 1 → 1 | 36 → 28 | 0 → 0 | 0 → 8 | 34 → 35 | 0 → 0 |
| 03-xc-15-beginner | 0 → 0 | 0 → 0 | 24 → 24 | 0 → 0 | 2 → 2 | 0 → 0 |
| 04-beginner-13-home | 4 → 0 | 24 → 24 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 05-soccer-gk-17 | 1 → 0 | 22 → 21 | 7 → 7 | 0 → 0 | 14 → 14 | 0 → 0 |
| 06-volleyball-middle-18-perf | 25 → 0 | 48 → 24 | 24 → 24 | 0 → 6 | 16 → 8 | 0 → 0 |
| 07-swimmer-sprinter-16 | 0 → 0 | 2 → 2 | 20 → 20 | 0 → 0 | 3 → 3 | 0 → 0 |
| 08-ice-hockey-d-17-congested | 0 → 0 | 0 → 0 | 8 → 8 | 0 → 0 | 1 → 1 | 0 → 0 |
| 09-track-sprinter-17 | 6 → 0 | 12 → 12 | 17 → 17 | 0 → 0 | 0 → 0 | 0 → 0 |
| 10-wrestler-16-illness | 0 → 0 | 0 → 0 | 13 → 13 | 0 → 0 | 1 → 1 | 0 → 0 |
| 11-baseball-pitcher-17-shoulder | 0 → 0 | 0 → 0 | 6 → 6 | 0 → 0 | 0 → 1 | 0 → 0 |
| 12-football-lineman-17-head | 3 → 0 | 5 → 5 | 5 → 5 | 0 → 0 | 1 → 2 | 0 → 0 |
| 13-tennis-15-limited-time | 4 → 3 | 21 → 20 | 1 → 1 | 0 → 0 | 2 → 2 | 0 → 0 |
| 14-rower-18-outside-runs | 8 → 0 | 8 → 0 | 40 → 40 | 0 → 0 | 1 → 1 | 0 → 0 |
| 15-skier-16-offseason | 1 → 0 | 36 → 36 | 0 → 0 | 18 → 18 | 34 → 34 | 0 → 0 |
| 16-lacrosse-midfield-16-missed | 4 → 0 | 22 → 22 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 17-gymnast-14 | 0 → 0 | 8 → 8 | 13 → 13 | 0 → 0 | 0 → 0 | 0 → 0 |
| 18-conflict-tired-before-game | 0 → 0 | 12 → 12 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 19-multi-sport-change | 9 → 0 | 20 → 20 | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 20-no-wearable-goal-change | 8 → 5 | 21 → 19 | 0 → 0 | 3 → 5 | 5 → 10 | 0 → 0 |
| 21-field-hockey-gk-15-ankle | 1 → 1 | 18 → 17 | 0 → 0 | 0 → 0 | 17 → 17 | 0 → 0 |
| 22-powerlifter-18-24wk | 19 → 2 | 104 → 82 | 0 → 0 | 20 → 26 | 36 → 39 | 0 → 0 |
| 23-variant-basketball-skips | 0 → 0 | 3 → 3 | 8 → 8 | 1 → 1 | 2 → 2 | 0 → 0 |
| 24-variant-xc-partial | 0 → 0 | 0 → 0 | 24 → 24 | 0 → 0 | 2 → 2 | 0 → 0 |
| 25-variant-rower-missed-reps | 8 → 0 | 8 → 0 | 40 → 40 | 0 → 0 | 1 → 1 | 0 → 0 |
| 26-variant-skier-declines-optional | 0 → 0 | 36 → 36 | 0 → 0 | 0 → 0 | 33 → 33 | 0 → 0 |
| 27-variant-volleyball-outside | 18 → 0 | 48 → 31 | 24 → 24 | 0 → 1 | 2 → 1 | 0 → 0 |
| 28-variant-gk-practice-differs | 1 → 0 | 22 → 21 | 7 → 7 | 0 → 0 | 15 → 15 | 0 → 0 |
| 29-variant-tennis-prolonged | 7 → 5 | 21 → 20 | 1 → 1 | 0 → 0 | 2 → 2 | 0 → 0 |
| 30-variant-skier-answers-optional | 0 → 0 | 36 → 36 | 0 → 0 | 0 → 0 | 33 → 33 | 0 → 0 |
| 31-sprinter-17-reported-sprints | 3 → 0 | 8 → 8 | 13 → 13 | 0 → 0 | 0 → 0 | 0 → 0 |
| 32-basketball-14-foundation | 7 → 7 | 24 → 24 | 0 → 0 | 6 → 6 | 1 → 0 | 0 → 0 |
| 33-volleyball-16-inseason-jumps | 0 → 0 | 0 → 0 | 7 → 7 | 0 → 0 | 1 → 1 | 0 → 0 |
| 34-soccer-16-home-acceleration | 1 → 0 | 21 → 21 | 0 → 0 | 0 → 0 | 2 → 2 | 0 → 0 |
| 35-skier-16-knee-return | 1 → 1 | 30 → 30 | 0 → 0 | 13 → 13 | 29 → 28 | 0 → 0 |
| 36-powerlifter-18-power-goal | 15 → 0 | 48 → 33 | 0 → 0 | 0 → 4 | 13 → 11 | 0 → 0 |
| 37-hockey-forward-17-offseason | 16 → 0 | 32 → 16 | 16 → 16 | 0 → 4 | 15 → 8 | 0 → 0 |
| 38-golfer-15-foundation | 5 → 5 | 18 → 18 | 0 → 0 | 0 → 0 | 1 → 0 | 0 → 0 |
| 39-rower-18-no-fast-goal | 6 → 0 | 6 → 0 | 30 → 30 | 0 → 0 | 1 → 1 | 0 → 0 |
| 40-tennis-17-travel | 1 → 1 | 17 → 17 | 0 → 0 | 0 → 0 | 2 → 3 | 0 → 0 |
| 41-football-16-ankle-return | 4 → 2 | 16 → 14 | 5 → 5 | 0 → 0 | 0 → 0 | 0 → 0 |
| 42-swimmer-16-dryland | 0 → 0 | 6 → 6 | 12 → 12 | 0 → 0 | 0 → 0 | 0 → 0 |

69 scenarios are new in 2.7 (43–111); their results are the new baseline, with nothing to compare against.
