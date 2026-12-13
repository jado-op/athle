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
