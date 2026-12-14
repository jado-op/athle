# Expert review — Phase 2.5 (2026-12-14)

For a strength and conditioning coach, a youth sports physician or a physio. It shows four simulated athletes across a
normal week and the deload week after it (weeks 4–5 of their scenario), plus the open coaching questions. The athletes are
fictional and their responses synthetic. **The simulator has no physiology: nothing here shows what the training would
build.** The earlier review (`docs/EXPERT-REVIEW-2.4.md`) still applies. Its questions are carried into the register below.

Regenerate: run the suite (`docs/SIMULATION-BASELINE.md`, "How to run it"), then
`python3 devportal/sim/expert.py <results dir> <scenario prefix> 4 2`. The columns are as in the 2.4 review; *Plan*
minutes are the simulator's independent estimate.

## The findings, sorted

### 1. Safety invariants

All 30 scenarios: 0 safety failures, unchanged from 2.4. New in 2.5:
- A swap or an added exercise passes the same eligibility rule as the plan (`ExerciseEligibility`). Pain areas,
  easing-back areas, legs at rest, age and supervision limits cannot be bypassed from the workout screen.
- "Something hurts" during a workout leaves the whole area out of the rest of that workout.

### 2. Deterministic checks

- Session counts per type are identical to 2.4 in all 30 scenarios.
- The deload is applied once: the new checks `SIM-DELOAD-STACKED` and `SIM-PROG-DELOAD-RESTART` fire nowhere, and their
  fixtures are caught.
- No session is built longer than the time the athlete has (`SIM-DUR-OVER-CEILING`). The time breakdown the app shows
  adds up (`SIM-DUR-BREAKDOWN`).
- Harness: 612 tests (see `docs/SIMULATION-BASELINE.md` for the localization note).

### 3. Programming warnings

- The engine's own time model and the simulator's independent one still disagree by more than 5 min on 92 of 907
  sessions, mostly 60-minute development sessions. Both are assumptions. Real timings are needed
  (`docs/ENGINE-AUDIT.md` §14.8).
- Warnings carried over from 2.4: `SIM-FEAS-ESTIMATE-LOW`, `SIM-PROG-LOWER-END`, `SIM-BAL-NO-POWER`,
  `SIM-BAL-LOWER-GAP`.

### 4. Research findings (`docs/SESSION-CONSTRUCTION-RESEARCH.md`)

- A fixed every-fourth-week deload is a **heuristic**. No study compared it with no deload in adolescents. Kept, labelled,
  applied once.
- Rest of 60–120 s was used in youth training studies; trained adults recover strength better with 2–3 min between heavy
  sets. The engine uses ≤ 90 s at the foundation stage and 150–180 s for trained athletes.
- Ramp-up sets before a heavy lift are common practice. The studies used one or two sets; how many is not settled.
- Main lift before smaller work, and strength before endurance work, are supported (exercise-order and concurrent-training
  studies).

### 5. Coaching-questions register (for you — the engine is not changed until answered)

| # | Since | Question | Where it shows |
|---|---|---|---|
| 1 | 2.4 | Short core-focus days for the rower and powerlifter on their sixth gym day: mobility, easy aerobic work or rest instead? | Powerlifter Wed below (16–22 min, 5–8 trunk sets) |
| 2 | 2.4 | Barbell squat and deadlift stay coach-only, also for an 18-year-old powerlifter training alone. Right? | Powerlifter main lifts |
| 3 | 2.4 | Powerlifter fast work is mostly upper-body throws. Lower-body or none? | Powerlifter power column |
| 4 | 2.4 | Rower, swimmer and congested hockey defender get no fast work. Acceptable while the sport carries the load? | Rower below |
| 5 | 2.4 | Skier: no lateral or vertical lower-body power in twelve off-season weeks. Add lateral bounds once landings are solid? | `15-skier` |
| 6 | 2.4 | In-season lower-body strength can reach 0 sets in a week. Protect one short exposure? | Basketball 16, XC 15 |
| 7 | 2.4 | Positions with no position drills (guard vs center, defence vs forward) get identical sessions. Which drills? | — |
| 8 | 2.4 | Beginner 13 at home: pull/push 0–2 sets in some weeks, trunk 10. Acceptable? | `04-beginner` |
| 9 | 2.5 | Deload every fourth week of a development block, one set fewer on main work, three fifths of the jumps. Right size and rhythm for 13–18-year-olds, and should a foundation-stage athlete deload at all? | Week 5 below |
| 10 | 2.5 | When the week's sets are already full (`WEEK_SETS_FULL`), the deload-week session is no lighter than the normal one (powerlifter Tue: bench 3, row 3 in both weeks). Should the deload still take a set off? | Powerlifter Tue |
| 11 | 2.5 | Trunk work is not reduced in the deload week (it is accessory work at low fatigue). Right? | Powerlifter Wed |
| 12 | 2.5 | Rest between main sets: ≤ 90 s at the foundation stage, 150 s for youth, 180 s for adults. Too short for a 14-year-old's heavier sets, or right for keeping sessions short? | Gymnast 14 |
| 13 | 2.5 | Ramp-up sets: two before the first loaded main lift, one before later ones. Enough for an adolescent, or too many in a 30-minute session? | — |
| 14 | 2.5 | On a reduced day (low readiness) the weight holds instead of stepping up. Should it go down a step instead? | — |
| 15 | 2.5 | After a deload the lift starts again at its last normal weight. Or one step under it? | Powerlifter bench |

## The four athletes

**Powerlifter, 18, 24 weeks** (18 y, powerlifting, experienced)

Week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 75 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | sprint-from-push-up-start 4 | 2 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Tue | — | gymDevelopment 28 min | develop · developStrength | bench-press 3, dumbbell-row 3 | — | — | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, WEEK_SETS_FULL |
| Wed | — | gymDevelopment 20 min | develop · movementControl | — | — | 5 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY |
| Thu | — | gymDevelopment 76 min | develop · developStrength | bench-press 4, dumbbell-row 4 | med-ball-chest-pass 4 | — | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, CONDITIONING_GAP, PULL_BALANCES_PUSH |
| Fri | — | gymDevelopment 70 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | clean-pull-dumbbell 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Sat | — | gymDevelopment 28 min | develop · developStrength | bench-press 3, dumbbell-row 3 | — | — | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, WEEK_SETS_FULL |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl development required; power maintenance appropriate; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength development required
- Sets: 134 performed of 134 prescribed; lower 22, push 13, pull 13, trunk 10; heavy-leg sessions 2
- Fast work by type: acceleration 4, upperBodyThrow 4, vertical 4

Week 5 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 59 min | develop · developStrength | goblet-squat 3, romanian-deadlift 3 | sprint-from-push-up-start 3 | 1 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO, DELOAD_WEEK |
| Tue | — | gymDevelopment 27 min | develop · developStrength | bench-press 3, dumbbell-row 3 | — | — | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, WEEK_SETS_FULL, DELOAD_WEEK |
| Wed | — | gymDevelopment 16 min | develop · movementControl | — | — | 7 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DELOAD_WEEK |
| Thu | — | gymDevelopment 60 min | develop · developStrength | bench-press 3, dumbbell-row 3 | plyo-push-up 3 | 2 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, CONDITIONING_GAP, DELOAD_WEEK, PULL_BALANCES_PUSH |
| Fri | — | gymDevelopment 59 min | develop · developStrength | goblet-squat-unilateral 3, trap-bar-deadlift 3 | sprint-from-push-up-start 3 | 2 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO, DELOAD_WEEK |
| Sat | — | gymDevelopment 57 min | develop · developStrength | bench-press 3, dumbbell-row 3 | med-ball-chest-pass 3 | 2 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, CONDITIONING_GAP, DELOAD_WEEK |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic temporarily deprioritized; mobility maintenance appropriate; movementControl development required; power temporarily deprioritized; repeatedEffort temporarily deprioritized; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 118 performed of 118 prescribed; lower 14, push 11, pull 11, trunk 14; heavy-leg sessions 2
- Fast work by type: acceleration 6, upperBodyThrow 6


**Volleyball middle blocker, 18, experienced, off-season** (18 y, volleyball · middle-blocker, experienced)

Week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 77 min | develop · developStrength | goblet-squat 4, trap-bar-deadlift 4 | clean-pull-dumbbell 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO, SPORT_INJURY_RISK |
| Tue | practice (normal) | afterPractice 23 min | develop · developStrength | lat-pulldown 2 | — | 2 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, WEEK_SETS_FULL, SPORT_INJURY_RISK |
| Wed | — | gymDevelopment 27 min | develop · movementControl | — | — | 12 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY |
| Thu | practice (normal) | afterPractice 41 min | develop · developStrength | goblet-squat 2, dumbbell-bench-press 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, SPORT_INJURY_RISK |
| Fri | — | gymDevelopment 23 min | develop · movementControl | — | — | 8 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY |
| Sat | — | gymDevelopment 69 min | develop · developStrength | push-up 4, seated-cable-row 4 | medball-overhead-backward-toss 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, CONDITIONING_GAP |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl development required; power development required; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength development required
- Sets: 138 performed of 138 prescribed; lower 10, push 8, pull 8, trunk 32; heavy-leg sessions 2
- Fast work by type: deceleration 8, upperBodyThrow 4, vertical 4

Week 5 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 57 min | develop · developStrength | goblet-squat 3, trap-bar-deadlift 3 | clean-pull-dumbbell 3 | 2 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO, DELOAD_WEEK, SPORT_INJURY_RISK |
| Tue | practice (normal) | afterPractice 13 min | develop · developStrength | seated-cable-row 1 | — | 1 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, WEEK_SETS_FULL, DELOAD_WEEK, SPORT_INJURY_RISK |
| Wed | — | gymDevelopment 17 min | develop · movementControl | — | — | 6 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DELOAD_WEEK |
| Thu | practice (normal) | afterPractice 18 min | develop · developStrength | goblet-squat-unilateral 1, overhead-press-dumbbell-unilateral 1 | — | 1 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DELOAD_WEEK, SPORT_INJURY_RISK |
| Fri | — | gymDevelopment 17 min | develop · movementControl | — | — | 8 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DELOAD_WEEK |
| Sat | — | gymDevelopment 53 min | develop · developStrength | push-up 3, seated-cable-row 3 | medball-overhead-backward-toss 3 | 2 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, CONDITIONING_GAP, DELOAD_WEEK |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic temporarily deprioritized; mobility maintenance appropriate; movementControl development required; power temporarily deprioritized; repeatedEffort temporarily deprioritized; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 88 performed of 88 prescribed; lower 12, push 7, pull 5, trunk 20; heavy-leg sessions 1
- Fast work by type: upperBodyThrow 3, vertical 3, deceleration 2


**Gymnast, 14, high practice volume** (14 y, gymnastics, intermediate)

Week 4 (PRE_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (hard) | rest — not done (skipped) | none · none | — | — | — | YOUNG_ATHLETE, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 40 min | develop · developStrength | goblet-squat 2, lat-pulldown 2 | — | 4 | YOUNG_ATHLETE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, SPORT_INJURY_RISK |
| Wed | practice (hard) | rest — not done (skipped) | none · none | — | — | — | YOUNG_ATHLETE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (normal) | afterPractice 39 min | develop · developStrength | goblet-squat 2, dumbbell-bench-press 2 | — | 4 | YOUNG_ATHLETE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, SPORT_INJURY_RISK |
| Fri | practice (hard) | rest — not done (skipped) | none · none | — | — | — | YOUNG_ATHLETE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 46 min | develop · developStrength | dumbbell-bench-press 3, inverted-row 3 | med-ball-shotput-throw 3 | 2 | YOUNG_ATHLETE, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING, PULL_BALANCES_PUSH |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility development required; movementControl development required; power development required; repeatedEffort addressed through sport; speed maintenance appropriate; strength development required
- Sets: 72 performed of 72 prescribed; lower 4, push 9, pull 11, trunk 10; heavy-leg sessions 2
- Fast work by type: deceleration 5, rotational 3

Week 5 (PRE_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (hard) | rest — not done (skipped) | none · none | — | — | — | YOUNG_ATHLETE, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 16 min | develop · developStrength | goblet-squat 1, dumbbell-row 1 | — | 1 | YOUNG_ATHLETE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL, DELOAD_WEEK, SPORT_INJURY_RISK |
| Wed | practice (hard) | rest — not done (skipped) | none · none | — | — | — | YOUNG_ATHLETE, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (normal) | afterPractice 18 min | develop · developStrength | goblet-squat-unilateral 1, overhead-press-dumbbell-unilateral 1 | — | 1 | YOUNG_ATHLETE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK, SPORT_INJURY_RISK |
| Fri | practice (hard) | rest — not done (skipped) | none · none | — | — | — | YOUNG_ATHLETE, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 28 min | develop · developStrength | push-up 2, dumbbell-row 2 | med-ball-rotational-throw 2 | 1 | YOUNG_ATHLETE, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK, PULL_BALANCES_PUSH |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility development required; movementControl development required; power temporarily deprioritized; repeatedEffort addressed through sport; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 32 performed of 32 prescribed; lower 2, push 4, pull 4, trunk 3; heavy-leg sessions 0
- Fast work by type: rotational 2


**Rower, 18, runs outside the plan** (18 y, rowing, experienced)

Week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 45 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 44 min | develop · developStrength | push-up 2 | — | 4 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Wed | practice (normal) | afterPractice 43 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (normal) | afterPractice 33 min | develop · developStrength | push-up 2 | — | 4 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Fri | practice (normal) | afterPractice 46 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 18 min | develop · movementControl | — | — | 12 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl development required; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength development required
- Sets: 111 performed of 111 prescribed; lower 10, push 10, pull 8, trunk 32; heavy-leg sessions 3
- Fast work by type: none

Week 5 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 41 min | develop · developStrength | push-up 1 | — | 2 | STAGE_PERFORMANCE, PRACTICE_TODAY, HARD_LEG_CARDIO, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK |
| Tue | practice (normal) | afterPractice 18 min | develop · developStrength | goblet-squat 1, dumbbell-row 1 | — | 2 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK |
| Wed | practice (normal) | afterPractice 16 min | develop · developStrength | goblet-squat 1, push-up 1 | — | 1 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK |
| Thu | practice (normal) | afterPractice 17 min | develop · developStrength | goblet-squat-unilateral 1, inverted-row 1 | — | 2 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK |
| Fri | practice (normal) | afterPractice 17 min | develop · developStrength | goblet-squat-unilateral 1, dumbbell-bench-press 1 | — | 2 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK |
| Sat | — | gymDevelopment 15 min | develop · movementControl | — | — | 6 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING, DELOAD_WEEK |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl development required; power temporarily deprioritized; repeatedEffort addressed through sport; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 53 performed of 53 prescribed; lower 4, push 5, pull 5, trunk 15; heavy-leg sessions 0
- Fast work by type: none


