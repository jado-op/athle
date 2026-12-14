# Expert review — Phase 2.4 (2026-12-14)

For a strength and conditioning coach, a youth sports physician or a physio to read. It shows what the engine prescribes
for seven simulated athletes over two consecutive weeks (weeks 4–5 of their scenario), why (reason codes), and the week's
internal accounting. The athletes are fictional; their responses are synthetic (every set done as prescribed unless a
behaviour variant says otherwise). **The simulator has no physiology: nothing here shows what the training would build.**

Regenerate: run the suite (`docs/SIMULATION-BASELINE.md`, "How to run it"), then
`python3 devportal/sim/expert.py <results dir> <scenario prefix> 4 2`.

Columns: *Plan* is the session type and realistic minutes; *Intent · purpose* is what the session is for (internal,
`WeekDevelopment`); *Main lifts* are the main-lift block with sets; *Power / speed* the fast-work block; *Trunk* the trunk
sets. Under each week: development statuses as planned on the first morning (→ what happened, when they differ), sets
performed vs prescribed, and fast work by type (`PowerType`). None of this is shown to the athlete.

## The findings, sorted

### 1. Safety invariants (must hold; the simulator fails the run otherwise)

All 30 scenarios: 0 safety failures. Held throughout: pain areas never loaded; a head injury stops everything until
cleared; no heavy legs inside 48 h of heavy legs (now including loaded lower-body main lifts, §13.6); barbell back squat
and deadlift only with a coach, also for the powerlifter; no heavy, all-out or jumping work for 3 days after pain clears;
no more than six demanding days in a row.

### 2. Deterministic checks (software behaviour)

- The same inputs give the same plan: 30 of 30 scenarios identical across three runs with random hash seeds.
- Main lifts stay for a four-week block; a change needs a reason (a stall for an experienced lifter, a new block, pain).
- 586 engine tests; the only failures are the three known `LocalizationTests.testTellReadsOtherLanguages` assertions
  (a Tell-in-other-languages gap, unrelated to the engine, still open — the suite is not clean).

### 3. Programming warnings (the simulator's own checks, not verdicts)

Unchanged in kind from Phase 2.3: `SIM-FEAS-ESTIMATE-LOW` (the engine's minute estimate is below the simulator's
independent estimate — most for the powerlifter, 46 of 124 sessions), `SIM-FEAS-LONGER-THAN-SAID` (powerlifter 5),
`SIM-PROG-LOWER-END` (a load ended lower than it started — after a deload or missed reps; 1–3 per athlete),
`SIM-BAL-NO-POWER` / `SIM-BAL-LOWER-GAP` (weeks with no power or no lower-body strength). Full list:
`python3 devportal/sim/compare.py`.

### 4. Research findings (what studies support — `docs/EXERCISE-INTELLIGENCE-RESEARCH.md`)

Youth athletes gain strength and jump height from resistance training, and one session a week may keep it for a while
(Lesinski 2016, youth athletes, high risk of bias); supervision and technique are the AAP's condition (Stricker 2020);
planned rather than random exercise variation (Kassiano 2022, adult men); volume load done goes with strength gains, and
ACWR has limited support in adolescents (Dudley 2023). Every other rule in this phase is a heuristic and says so.

### 5. Coaching questions (for you — the engine is not changed until answered)

1. **Rower 18 and powerlifter 18: short core-focus days.** Off-season, six gym days for experienced athletes 16+ (the
   owner's rule). When legs and upper body are both within their recovery, the advisor picks a core focus: the rower's
   Saturday (~18 min, 12 trunk sets), the powerlifter's Tuesday and Saturday (~20 min, 7–11 trunk sets). The rower's
   after-practice sessions also carry 4 trunk sets each (two exercises, capped at the main lifts' sets), so its weekly trunk
   sets (29–32) exceed its lower-body strength sets (8–10). Should that day be mobility, easy aerobic work, or rest?
2. **Powerlifter: barbell squat and deadlift stay coach-only.** The competition bench is the bench-press anchor; squat and
   deadlift days use goblet / single-side goblet squats and trap-bar or Romanian deadlifts. With a coach on the account the
   barbell lifts come back. Is that right for an 18-year-old training alone?
3. **Powerlifter power is mostly upper-body throws** (140 sets in 24 weeks, plus acceleration 48 and vertical 44). Useful,
   or should a powerlifter's fast work be lower-body (jumps, clean pulls) or none?
4. **Rower, swimmer, congested hockey defender: no fast work at all.** After-practice and in-season maintenance sessions
   carry no power block. Acceptable while the sport carries the load?
5. **Skier 16 off-season: no lateral or vertical lower-body power** in twelve weeks — the power slot is landing practice
   (below the performance stage) and throws. Should a skier get lateral bounds once landings are solid?
6. **In-season lower-body strength can reach 0 sets in a week** (basketball 16 week 4, XC 15 week 4): practice and games
   take the days and the 48 h rule takes the rest. Is one short lower-body exposure a week worth protecting?
7. **Positions that look the same** (basketball guard vs center, hockey defence vs forward): the catalogue has no position
   drills for them, so the sessions are identical. Which drills would you add?
8. **Beginner 13: upper-body pull/push 0–2 sets in some weeks**, trunk 10. The home kit is bands and bodyweight; is that
   balance acceptable for a 13-year-old beginner?

## The seven athletes

### 13-year-old soccer beginner, home equipment only (13 y, soccer · midfielder, beginner)

Week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 27 min | develop · developStrength | goblet-squat 3, single-leg-glute-bridge 3 | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, SPORT_INJURY_RISK |
| Tue | practice (normal) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Wed | — | gymDevelopment 18 min | develop · movementControl | — | — | 8 | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY |
| Thu | practice (normal) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, GAME_WITHIN_48H, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Fri | — | primer 24 min | none · prepare | overhead-press-dumbbell 2 | sprint-from-push-up-start 2, rotational-step-through-throw-isometric 2 | 2 | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, GAME_TOMORROW, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength maintenance appropriate
- Sets: 47 performed of 47 prescribed; lower 5, push 2, pull 0, trunk 10; heavy-leg sessions 1
- Fast work by type: acceleration 2, rotational 2

Week 5 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 27 min | develop · developStrength | goblet-squat 3, single-leg-glute-bridge 3 | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, SPORT_INJURY_RISK |
| Tue | practice (normal) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Wed | — | gymDevelopment 17 min | develop · movementControl | — | — | 8 | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY |
| Thu | practice (normal) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, GAME_WITHIN_48H, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Fri | — | primer 21 min | none · prepare | dumbbell-row-band 2 | sprint-from-push-up-start 2, rotational-step-through-throw 2 | 2 | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, GAME_TOMORROW, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength maintenance appropriate
- Sets: 47 performed of 47 prescribed; lower 5, push 0, pull 2, trunk 10; heavy-leg sessions 1
- Fast work by type: acceleration 2, rotational 2

### Cross-country runner, 15, first season, beginner in the gym (15 y, cross-country, beginner)

Week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 18 min | reduced · developStrength | overhead-press-dumbbell 2 | — | 2 | NEW_TO_LIFTING, STAGE_FOUNDATION, BELOW_NORMAL_READINESS, PRACTICE_TODAY, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (hard) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, STAGE_FOUNDATION, BELOW_NORMAL_READINESS, TWIN_SHORT_SLEEP, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Wed | practice (normal) | afterPractice 18 min | reduced · developStrength | dumbbell-row 2 | — | 2 | NEW_TO_LIFTING, STAGE_FOUNDATION, BELOW_NORMAL_READINESS, TWIN_SHORT_SLEEP, PRACTICE_TODAY, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (hard) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, STAGE_FOUNDATION, BELOW_NORMAL_READINESS, GAME_WITHIN_48H, TWIN_SHORT_SLEEP, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Fri | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength maintenance appropriate
- Sets: 20 performed of 20 prescribed; lower 0, push 4, pull 4, trunk 4; heavy-leg sessions 0
- Fast work by type: reactive 4

Week 5 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 35 min | develop · developStrength | goblet-squat 2, dumbbell-bench-press 2 | — | 4 | NEW_TO_LIFTING, STAGE_FOUNDATION, PRACTICE_TODAY, WEEKLY_HEAVY_LEGS, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, SPORT_INJURY_RISK |
| Tue | practice (hard) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, STAGE_FOUNDATION, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Wed | practice (normal) | afterPractice 36 min | develop · developStrength | goblet-squat 2, lat-pulldown 2 | — | 4 | NEW_TO_LIFTING, STAGE_FOUNDATION, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, SPORT_INJURY_RISK |
| Thu | practice (hard) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, STAGE_FOUNDATION, GAME_WITHIN_48H, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Fri | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength maintenance appropriate
- Sets: 40 performed of 40 prescribed; lower 4, push 4, pull 4, trunk 8; heavy-leg sessions 2
- Fast work by type: reactive 4

### Basketball guard, 16, 12 weeks in season (16 y, basketball · guard, intermediate)

Week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (hard) | afterPractice 15 min | maintain · maintainStrength | dumbbell-row 2 | — | 4 | GAME_WITHIN_48H, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SPORT_PROVIDES_CONDITIONING, IN_SEASON_KEEP_INTENSITY |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Wed | game | — gameDay | — · — | — | — | — | — |
| Thu | practice (light) | rest — not done (skipped) | none · none | — | — | — | GAME_WITHIN_48H, GAME_YESTERDAY, PRACTICE_TODAY, LIGHT_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Fri | — | primer 16 min | none · prepare | overhead-press-dumbbell 2 | medball-side-toss-lateral-step 2 | 2 | GAME_TOMORROW, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength maintenance appropriate
- Sets: 21 performed of 21 prescribed; lower 0, push 4, pull 2, trunk 6; heavy-leg sessions 0
- Fast work by type: rotational 2

Week 5 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (hard) | afterPractice 13 min | maintain · maintainStrength | chin-up 2 | — | 4 | GAME_WITHIN_48H, PRACTICE_TODAY, HARD_TEAM_PRACTICE, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING, IN_SEASON_KEEP_INTENSITY |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Wed | game | — gameDay | — · — | — | — | — | — |
| Thu | practice (light) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Fri | game | — gameDay | — · — | — | — | — | — |
| Sat | — | recovery 21 min | none · recoveryMovement | — | — | — | GAME_YESTERDAY, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING |
| Sun | — | gymDevelopment 16 min | maintain · maintainStrength | goblet-squat 2, trap-bar-deadlift 2 | — | — | NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, IN_SEASON_KEEP_INTENSITY |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength maintenance appropriate
- Sets: 23 performed of 23 prescribed; lower 4, push 2, pull 2, trunk 4; heavy-leg sessions 1
- Fast work by type: none

### Ice hockey defence, 17, congested schedule (17 y, ice-hockey · defence, experienced)

Week 4 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 24 min | maintain · maintainStrength | goblet-squat 2, dumbbell-row 2 | — | 2 | STAGE_PERFORMANCE, GAME_WITHIN_48H, PRACTICE_TODAY, WEEKLY_HEAVY_LEGS, LEGS_SHORT_TWO_DAYS_OUT, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, IN_SEASON_KEEP_INTENSITY, SPORT_INJURY_RISK |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Wed | game | — gameDay | — · — | — | — | — | — |
| Thu | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Fri | game | — gameDay | — · — | — | — | — | — |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength maintenance appropriate
- Sets: 13 performed of 13 prescribed; lower 2, push 2, pull 2, trunk 2; heavy-leg sessions 1
- Fast work by type: none
- Removed by week placement: Sun NO_DAY_OFF_LEFT

Week 5 (IN_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 26 min | maintain · maintainStrength | goblet-squat 2, dumbbell-bench-press 2 | — | 2 | STAGE_PERFORMANCE, GAME_WITHIN_48H, PRACTICE_TODAY, WEEKLY_HEAVY_LEGS, LEGS_SHORT_TWO_DAYS_OUT, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, IN_SEASON_KEEP_INTENSITY, SPORT_INJURY_RISK |
| Tue | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Wed | game | — gameDay | — · — | — | — | — | — |
| Thu | practice (normal) | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Fri | game | — gameDay | — · — | — | — | — | — |
| Sat | game | — gameDay | — · — | — | — | — | — |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl maintenance appropriate; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength maintenance appropriate
- Sets: 13 performed of 13 prescribed; lower 2, push 2, pull 2, trunk 2; heavy-leg sessions 1
- Fast work by type: none
- Removed by week placement: Sun NO_DAY_OFF_LEFT

### Golfer, 17, 12 weeks off-season (17 y, golf, intermediate)

Week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 57 min | develop · developStrength | dumbbell-bench-press 3, dumbbell-row 3 | rotational-step-through-throw 3 | 2 | NO_PRACTICE_TODAY, CONDITIONING_GAP |
| Tue | practice (normal) | rest — not done (skipped) | none · none | — | — | — | PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Wed | — | gymDevelopment 61 min | develop · developStrength | goblet-squat 3, romanian-deadlift 3 | explosive-wall-reach-jump 3 | 2 | NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Thu | practice (normal) | rest — not done (skipped) | none · none | — | — | — | LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Fri | — | gymDevelopment 58 min | develop · developStrength | dumbbell-bench-press 3, dumbbell-row 3 | med-ball-scoop-toss 3 | 2 | NO_PRACTICE_TODAY, CONDITIONING_GAP |
| Sat | practice (light) | rest — not done (skipped) | none · none | — | — | — | PRACTICE_TODAY, LIGHT_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility development required; movementControl development required; power development required; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength development required
- Sets: 79 performed of 79 prescribed; lower 10, push 10, pull 12, trunk 6; heavy-leg sessions 1
- Fast work by type: rotational 6, vertical 3

Week 5 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 58 min | develop · developStrength | goblet-squat 3, romanian-deadlift 3 | explosive-wall-reach-jump 3 | 2 | NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Tue | practice (normal) | rest — not done (skipped) | none · none | — | — | — | LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Wed | — | gymDevelopment 14 min | develop · movementControl | — | — | 6 | PAIN_REPORTED, NO_PRACTICE_TODAY |
| Thu | practice (normal) | rest — not done (skipped) | none · none | — | — | — | PAIN_REPORTED, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Fri | — | gymDevelopment 10 min | develop · developStrength | goblet-squat-band 3 | — | — | PAIN_REPORTED, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, WEEK_SETS_FULL |
| Sat | practice (light) | rest — not done (skipped) | none · none | — | — | — | PAIN_RETURN, PRACTICE_TODAY, LIGHT_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic temporarily deprioritized; mobility development required; movementControl development required; power temporarily deprioritized; repeatedEffort temporarily deprioritized; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 43 performed of 43 prescribed; lower 13, push 0, pull 0, trunk 8; heavy-leg sessions 1
- Fast work by type: vertical 3

### Rower, 18, runs outside the plan (18 y, rowing, experienced)

Week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 47 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 48 min | develop · developStrength | push-up 2 | — | 4 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Wed | practice (normal) | afterPractice 43 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (normal) | afterPractice 33 min | develop · developStrength | push-up 2 | — | 4 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Fri | practice (normal) | afterPractice 47 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 18 min | develop · movementControl | — | — | 12 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl development required; power maintenance appropriate; repeatedEffort addressed through sport; speed maintenance appropriate; strength development required
- Sets: 116 performed of 116 prescribed; lower 10, push 10, pull 10, trunk 32; heavy-leg sessions 3
- Fast work by type: none

Week 5 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 49 min | develop · developStrength | push-up 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, HARD_LEG_CARDIO, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Tue | practice (normal) | afterPractice 39 min | develop · developStrength | goblet-squat 2, dumbbell-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Wed | practice (normal) | afterPractice 38 min | develop · developStrength | push-up 2 | — | 4 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Thu | practice (normal) | afterPractice 30 min | develop · developStrength | goblet-squat-unilateral 2, inverted-row 2 | — | 4 | STAGE_PERFORMANCE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL |
| Fri | practice (normal) | afterPractice 34 min | develop · developStrength | dumbbell-bench-press 2 | — | 4 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 21 min | develop · movementControl | — | — | 9 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, SPORT_PROVIDES_CONDITIONING |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic addressed through sport; mobility maintenance appropriate; movementControl development required; power temporarily deprioritized; repeatedEffort addressed through sport; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 109 performed of 109 prescribed; lower 8, push 9, pull 10, trunk 29; heavy-leg sessions 2
- Fast work by type: none

### Powerlifter, 18, 24 weeks (18 y, powerlifting, experienced)

Week 4 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 32 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | — | — | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, WEEK_SETS_FULL |
| Tue | — | gymDevelopment 20 min | develop · movementControl | — | — | 7 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY |
| Wed | — | gymDevelopment 77 min | develop · developStrength | bench-press 4, dumbbell-row 4 | med-ball-chest-pass 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, CONDITIONING_GAP, PULL_BALANCES_PUSH |
| Thu | — | gymDevelopment 76 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | falling-start 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Fri | — | gymDevelopment 74 min | develop · developStrength | bench-press 4, dumbbell-row 4 | plyo-push-up 4 | 3 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, CONDITIONING_GAP, PULL_BALANCES_PUSH |
| Sat | — | gymDevelopment 19 min | develop · movementControl | — | — | 7 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl development required; power maintenance appropriate; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength development required
- Sets: 155 performed of 155 prescribed; lower 25, push 14, pull 20, trunk 23; heavy-leg sessions 2
- Fast work by type: upperBodyThrow 8, acceleration 4

Week 5 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 31 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | — | — | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, WEEK_SETS_FULL |
| Tue | — | gymDevelopment 20 min | develop · movementControl | — | — | 8 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY |
| Wed | — | gymDevelopment 79 min | develop · developStrength | bench-press 4, dumbbell-row 4 | plyo-push-up 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, CONDITIONING_GAP, PULL_BALANCES_PUSH |
| Thu | — | gymDevelopment 75 min | develop · developStrength | goblet-squat-unilateral 4, trap-bar-deadlift 4 | clean-pull-dumbbell 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Fri | — | gymDevelopment 75 min | develop · developStrength | bench-press 4, dumbbell-row 4 | plyo-push-up 4 | 3 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, CONDITIONING_GAP, PULL_BALANCES_PUSH |
| Sat | — | gymDevelopment 19 min | develop · movementControl | — | — | 7 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic temporarily deprioritized; mobility maintenance appropriate; movementControl development required; power temporarily deprioritized; repeatedEffort temporarily deprioritized; speed temporarily deprioritized; strength temporarily deprioritized
- Sets: 152 performed of 152 prescribed; lower 25, push 8, pull 8, trunk 24; heavy-leg sessions 2
- Fast work by type: upperBodyThrow 8, vertical 4

