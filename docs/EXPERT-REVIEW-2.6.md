# Expert review — Phase 2.6 (2026-12-14)

For a strength and conditioning coach, a youth sports physician or a physio. Phase 2.6 is about speed, power and athletic
movement: when fast work deserves a place, and when it doesn't. This review shows four simulated athletes for one week each,
and the open coaching questions. The athletes are fictional and their responses synthetic. **The simulator has no
physiology: nothing here shows what the training would build or how fast anyone would get.** The 2.4 and 2.5 reviews still
apply. Their questions are carried into the register below, now with the owner's decisions.

Evidence: `docs/SPEED-POWER-MOVEMENT-RESEARCH.md`. It uses abstracts only, and §7 gives each engine rule its evidence level.
Engine changes: `docs/ENGINE-AUDIT.md` §15. Numbers: `docs/SIMULATION-BASELINE.md`, "Phase 2.6 against Phase 2.5".

Regenerate: run the suite (`docs/SIMULATION-BASELINE.md`, "How to run it"), then
`python3 devportal/sim/expert.py <results dir> <scenario prefix> 3 1`. *Plan* minutes are the simulator's independent
estimate.

## The findings, sorted

### 1. Safety invariants

All 42 scenarios: 0 safety failures. The 12 new scenarios (31–42) put fast work next to pain return, travel, home kit, a
dry-land swimmer, foundation athletes and an in-season jumper. Four new independent checks:
- plyometrics beyond the athlete's stage;
- an item the day's kit can't run;
- jumps the day after 20+ landings;
- max-velocity sprints or fatiguing jumps the day before a game.

All 8 new fixtures are caught (27 of 27).

### 2. Deterministic checks

- Scenarios 1–30 keep their session counts exactly.
- A conditioning day with nothing safe in it (knee pain, scenario 35) used to be a 5-minute warm-up called conditioning. It is
  now easy movement with its own reason (`NO_SAFE_CONDITIONING`).
- The simulation now maps development goals the way the app does. Before, it silently dropped max speed, vertical jump, agility
  and aerobic fitness.

### 3. Programming warnings

- `SIM-FEAS-ESTIMATE-LOW` rose where a power block went: powerlifter 13 → 35, soccer goalkeeper 6 → 14, volleyball middle
  5 → 16. This is the existing setup-time gap between the two time models (engine audit §14.4). Real timings are needed (§14.8).
- `SIM-BAL-NO-POWER` fires once for the powerlifter without a power goal. That is intended (owner Q3).

### 4. Research findings (summary; details and evidence levels in the research doc)

- Youth strength training improves strength and jumping moderately. Sprint and agility improve less, and transfer to real
  sport performance is weakly evidenced (§3.2). Strength stays the base for speed and power, never traded for more jumps.
- Plyometrics transfer to short sprints and change of direction, not only to jumps; more jumps did not consistently give
  more benefit (source R4, §3.10).
- Pre-planned change-of-direction drills did not improve reactive agility; small-sided games did (§3.11). So the gym teaches
  landing, braking and planned cuts as movement skills, and leaves reactive agility to sport practice.
- Landing screening does not predict ACL injury (§3.11). The app makes no prevention or risk claim from its landing drills.
- No fixed age at which power or sprint work "starts", and no stage gate, comes from research (§3.1). The engine's stage
  limits are labelled heuristics (§7).

### 5. Coaching-questions register (for you — the engine is not changed until answered)

Owner decisions (2026-12-14) set product direction. They are not clinical or S&C approval.

| # | Since | Question | Owner decision · what 2.6 did |
|---|---|---|---|
| 1 | 2.4 | Short core-focus days on a sixth gym day | No filler: keep a core day only with a real purpose, else rest or recovery, never unnecessary cardio. **Not implemented in 2.6.** The powerlifter still gets 19 core days in 24 weeks (scenario 22; verified in Phase 2.7 — the 8-week power-goal powerlifter, scenario 36, has 15) (the gym advisor's "Core today: legs and upper body resting"). Proposed rule for review: on a day where the advisor finds only core because legs and upper body are resting, plan it as a day off unless trunk is a goal or the week's trunk work is behind. |
| 2 | 2.4 | Barbell squat and deadlift coach-only, also for an 18-year-old powerlifter | Keep. Unchanged. |
| 3 | 2.4 | Powerlifter fast work | Only with a purpose. Done: no power goal → 0 fast sets (was 254); with a power goal → 120 (scenario 36). |
| 4 | 2.4 | Rower, swimmer, congested hockey defender get no fast work | Can be right. Kept at 0; the weekly status says why. |
| 5 | 2.4 | Skier: no lateral or vertical lower-body power | A priority investigation; eligibility stays authoritative. Investigated: skiing is a knee-risk sport, so at development stage the one power slot goes to landing skill first. Lateral hop-to-stick was picked 7 times in 12 weeks. A lateral *jump* would need a second slot. Skiing now names lateral power at 0.6, a heuristic (see question 17). |
| 6 | 2.4 | Weeks with 0 lower-body strength | No minimum. Unchanged; gaps stay visible in the weekly status. |
| 7 | 2.4 | Positions without position drills | Invent no differences. Unchanged. |
| 8 | 2.4 | Beginner 13 at home: low push/pull, high trunk | No unsafe pulling substitutes. Unchanged (push/pull still come from the kit). |
| 9 | 2.5 | Deload size and rhythm | A documented heuristic: four build weeks, then the fifth week lighter (the 2.5 text said "every fourth week"; that was wrong, engine audit §15.1). |
| 10 | 2.5 | Deload on top of an already-reduced session | No double reduction. Done: pain return, taper and first sessions back skip the deload's cut. |
| 11 | 2.5 | Trunk in the deload week | No exemption. The deload cuts trunk accessories like the rest. |
| 12 | 2.5 | Rest for foundation athletes | 90 s is a default, not a maximum; never cut rest to make a session short. Done: demanding lifts keep their rest, and after-practice, primer and travel sessions no longer cap rest at 90 s. A short session now drops a lower-priority exercise (the rower holds 756 → 666 working sets in the same sessions). |
| 13 | 2.5 | Ramp-up sets | Depend on the exercise. Done: 0 before a light, simple loaded move, 1 before a moderate one, 2 before the first demanding lift. A heuristic. |
| 14 | 2.5 | Weight on a reduced day | Don't hold it unconditionally. Done: "last time's weight at most — go lighter if it feels heavy". |
| 15 | 2.5 | Weight after a deload | A reference, not a prescription. Unchanged: the progression engine restarts from the last normal weight as a reference. |
| 16 | 2.6 | Fast work needs a purpose: the athlete's goal, the sport weighing it 0.5+, cutting or lateral weight 0.6+, the twin seeing strength rise without speed, or foundation stage. Are 0.5 and 0.6 the right lines? | `SessionPlanner.fastHasPurpose` |
| 17 | 2.6 | Skiing's lateral power is set at 0.6 (the sport's own turning skills weigh it 0.8). Right weight? Should a development-stage skier get a lateral jump after a block of clean landings? | `15-skier`, `35-skier` |
| 18 | 2.6 | Foundation athletes, beginners and athletes under 15 get the 30-minute "quick" gym session, which has no fast block. So landing and jumping skill never appears for them (scenarios 32, 38: 0 fast sets in 12 weeks). Should a quick session for a foundation athlete carry one landing or low-impact jump item? | `32-basketball`, `38-golfer` |
| 19 | 2.6 | Upper-body throws now lead an upper day only when the sport throws, swings, strikes or presses overhead, power is a goal, or the athlete is at the foundation stage. Right? | Soccer goalkeeper 90 → 76 fast sets |
| 20 | 2.6 | "Expected through sport" is said for speed or power when the sport weighs it and there are 2+ leg-heavy practices in pre-season or in season. It never takes gym work away. Is that the right threshold for saying it at all? | Basketball 16 in season |
| 21 | 2.6 | Sprint space: the catalogue doesn't know whether an item needs 20+ m to run, so a home or hotel athlete's sprint eligibility rests on equipment tags only. Is a "needs running space" fact worth adding? | Tennis 17 travel, soccer 16 home |

## The four athletes

**Track sprinter, 17, reports the sprint sessions at practice** (17 y, track-and-field · sprints, intermediate)

Week 3 (PRE_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | practice (normal) | afterPractice 31 min | develop · developStrength | goblet-squat 2, dumbbell-bench-press 2 | — | 2 | PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL, SPORT_INJURY_RISK |
| Tue | practice (hard) | rest — not done (skipped) | none · none | — | — | — | LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Wed | practice (normal) | afterPractice 29 min | develop · developStrength | goblet-squat 2, chin-up 2 | — | 2 | RECENT_HIGH_SPRINT_EXPOSURE, PRACTICE_TODAY, WEEK_STRENGTH_AFTER_PRACTICE, SPORT_PROVIDES_CONDITIONING, WEEK_SETS_FULL, SPORT_INJURY_RISK |
| Thu | practice (hard) | rest — not done (skipped) | none · none | — | — | — | LOWER_BODY_TRAINED_RECENTLY, PRACTICE_TODAY, HARD_TEAM_PRACTICE, SUPPLEMENTAL_SESSION_NOT_NEEDED, SPORT_PROVIDES_CONDITIONING |
| Fri | practice (normal) | rest — not done (skipped) | none · none | — | — | — | RECENT_HIGH_SPRINT_EXPOSURE, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Sat | — | gymDevelopment 49 min | develop · developStrength | goblet-squat-unilateral 3, romanian-deadlift 3 | explosive-wall-reach-jump 3 | 2 | NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, SPORT_PROVIDES_CONDITIONING |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic expected through sport; mobility maintenance appropriate; movementControl development required; power expected through sport; repeatedEffort expected through sport; speed expected through sport → confirmed through sport; strength development required
- Sets: 57 performed of 57 prescribed; lower 16, push 4, pull 4, trunk 6; heavy-leg sessions 3
- Fast work by type: maxVelocity 3, vertical 3

**Powerlifter, 18, asks for power** (18 y, powerlifting, experienced)

Week 3 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 72 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | clean-pull-dumbbell 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Tue | — | gymDevelopment 74 min | develop · developStrength | bench-press 4, dumbbell-row 4 | medball-overhead-backward-toss 4 | 3 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, CONDITIONING_GAP |
| Wed | — | gymDevelopment 20 min | develop · movementControl | — | — | 6 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY |
| Thu | — | gymDevelopment 70 min | develop · developStrength | goblet-squat 4, romanian-deadlift 4 | clean-pull-dumbbell 4 | 3 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Fri | — | gymDevelopment 74 min | develop · developStrength | bench-press 4, dumbbell-row 4 | medball-overhead-backward-toss 4 | 3 | STAGE_PERFORMANCE, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, CONDITIONING_GAP |
| Sat | — | gymDevelopment 20 min | develop · movementControl | — | — | 7 | STAGE_PERFORMANCE, NO_PRACTICE_TODAY |
| Sun | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl development required; power maintenance appropriate; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength development required
- Sets: 161 performed of 161 prescribed; lower 28, push 8, pull 17, trunk 25; heavy-leg sessions 2
- Fast work by type: loadedPower 8, upperBodyThrow 8

**Alpine skier, 16, off-season, knee pain mid-block** (16 y, skiing, intermediate)

Week 3 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 57 min | develop · developStrength | push-up 3, dumbbell-row 3 | medball-overhead-backward-toss 3 | 2 | LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, CONDITIONING_GAP, SPORT_INJURY_RISK |
| Tue | — | — NO_EXTRA_TRAINING | — · — | — | — | — | — |
| Wed | — | gymDevelopment 63 min | develop · developStrength | goblet-squat-unilateral 3, romanian-deadlift 3 | lateral-hop-to-stick 4 | 2 | NO_PRACTICE_TODAY, DEVELOPMENT_GOAL, CONDITIONING_GAP, STRENGTH_BEFORE_CARDIO |
| Thu | — | rest — not done (skipped) | none · none | — | — | — | LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, PLANNED_REST_DAY |
| Fri | — | gymDevelopment 59 min | develop · developStrength | push-up 3, dumbbell-row 3 | med-ball-slam 3 | 2 | NO_PRACTICE_TODAY, CONDITIONING_GAP, SPORT_INJURY_RISK |
| Sat | practice (normal) | rest — not done (skipped) | none · none | — | — | — | PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY |
| Sun | — | conditioning 36 min | develop · aerobicDevelopment | — | — | — | NO_PRACTICE_TODAY, CONDITIONING_GAP |

- Development (planned on Monday → happened): aerobic development required; mobility development required; movementControl development required; power maintenance appropriate; repeatedEffort development required; speed maintenance appropriate; strength development required
- Development required, no exposure: repeatedEffort
- Sets: 91 performed of 91 prescribed; lower 12, push 8, pull 12, trunk 6; heavy-leg sessions 1
- Fast work by type: landing 8, upperBodyThrow 6

**Basketball forward, 14, beginner, off-season** (14 y, basketball · forward, beginner)

Week 3 (OFF_SEASON)

| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |
|---|---|---|---|---|---|---|---|
| Mon | — | gymDevelopment 14 min | develop · movementControl | — | — | 6 | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY |
| Tue | practice (normal) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Wed | — | gymDevelopment 23 min | develop · developStrength | dumbbell-bench-press 3, dumbbell-row 3 | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY |
| Thu | practice (normal) | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, PRACTICE_TODAY, SUPPLEMENTAL_SESSION_NOT_NEEDED, LOWER_BODY_TRAINED_RECENTLY, SPORT_PROVIDES_CONDITIONING |
| Fri | — | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY, PLANNED_REST_DAY |
| Sat | — | gymDevelopment 24 min | develop · developStrength | goblet-squat 3, trap-bar-deadlift 3 | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, NO_PRACTICE_TODAY, DEVELOPMENT_GOAL |
| Sun | — | rest — not done (skipped) | none · none | — | — | — | NEW_TO_LIFTING, YOUNG_ATHLETE, STAGE_FOUNDATION, LOWER_BODY_TRAINED_RECENTLY, NO_PRACTICE_TODAY, PLANNED_REST_DAY |

- Development (planned on Monday → happened): aerobic maintenance appropriate; mobility maintenance appropriate; movementControl development required; power development required; repeatedEffort maintenance appropriate; speed maintenance appropriate; strength development required
- Development required, no exposure: power
- Sets: 37 performed of 37 prescribed; lower 6, push 3, pull 5, trunk 6; heavy-leg sessions 1
- Fast work by type: none

