# Warnings register (Phase 2.7, spec §26)

2026-12-14. These are every checker finding across the 111-scenario suite, after the Phase 2.7 engine changes. The counts
come from `python3 devportal/sim/warning_register.py RESULTS_DIR`. Each classification below is a judgment made by hand,
and none of them asks for more training. A warning is a reason to look closer, not a target to bring to zero.

## Counts

| Rule | Severity | Dimension | Findings | Scenarios | Most in | Example |
|---|---|---|---|---|---|---|
| SIM-FEAS-ESTIMATE-LOW | warn | feasibility | 487 | 40 | 22-powerlifter-18-24wk (38), 15-skier-16-offseason (34), 26-variant-skier-declines-optional (33) | 02-golf-17-offseason day 0: The app says 38 min; about 54 min is realistic. |
| SIM-VAR-FREQUENT | info | continuity | 127 | 93 | 03-xc-15-beginner (3), 04-beginner-13-home (3), 24-variant-xc-partial (3) | 02-golf-17-offseason day ?: Standing Hip Circles in 36 of 36 sessions. |
| SIM-BAL-NO-POWER | warn | balance | 26 | 26 | 03-xc-15-beginner (1), 07-swimmer-sprinter-16 (1), 08-ice-hockey-d-17-congested (1) | 03-xc-15-beginner day ?: No power, jump or sprint work in 12 weeks. |
| SIM-COND-REDUNDANT-ENDURANCE | warn | conditioning | 19 | 4 | 02-golf-17-offseason (8), 59-weightlifting-17-off (4), 62-climbing-19-off (4) | 02-golf-17-offseason day 34: Supplemental aerobic-base conditioning for an endurance athlete with 3 practices this week. |
| SIM-BAL-PULL | warn | balance | 15 | 15 | 01-basketball-16-inseason (1), 12-football-lineman-17-head (1), 20-no-wearable-goal-change (1) | 01-basketball-16-inseason day ?: Over the whole block 32 pushing sets to 23 pulling (pull ≥ push is the rule). |
| SIM-PROG-FLAT | warn | progression | 13 | 8 | 07-swimmer-sprinter-16 (2), 47-water-polo-16-in (2), 51-squash-22-in (2) | 07-swimmer-sprinter-16 day ?: Goblet Squat: 12 sessions at 40.0 kg — the progression never stepped up. |
| SIM-BAL-LOWER-GAP | warn | balance | 5 | 4 | 23-variant-basketball-skips (2), 03-xc-15-beginner (1), 24-variant-xc-partial (1) | 03-xc-15-beginner day 70: Three weeks in a row without lower-body strength sets (weeks 9–11). |
| SIM-FEAS-CROWDED-30 | warn | feasibility | 5 | 2 | 20-no-wearable-goal-change (4), 108-safety-head-then-illness (1) | 108-safety-head-then-illness day 41: A 30-minute session with 10 exercises. |
| SIM-PROG-LOWER-END | info | progression | 5 | 4 | 15-skier-16-offseason (2), 16-lacrosse-midfield-16-missed (1), 17-gymnast-14 (1) | 15-skier-16-offseason day ?: Romanian Deadlift: prescribed load ended lower (35.0 kg) than it started (40.0 kg). |
| SIM-FEAS-LONGER-THAN-SAID | warn | feasibility | 2 | 1 | 06-volleyball-middle-18-perf (2) | 06-volleyball-middle-18-perf day 19: Upper body is planned for 60 min; the prescription realistically takes about 80 min. |

## What each warning is

| Rule | Classification | Reading |
|---|---|---|
| SIM-FEAS-ESTIMATE-LOW | Software defect, contained | The app's minutes leave out ramp-up sets and transitions that the simulator's realistic model counts. Both are estimates, and real timing has not been measured yet (the timing protocol in `docs/ENGINE-AUDIT.md` §14.8). Athletes see a number that is too low. The fix waits for measured times, not another heuristic. |
| SIM-VAR-FREQUENT | Inappropriate evaluation metric (mostly) | The same warm-up items (hip circles) appear in almost every session. That is fine for preparation. The check counts prep alongside working exercises, so it is noisy. |
| SIM-BAL-NO-POWER | Legitimate result or missing information | There is no supplemental fast work when power has no development need, the sport already gives it, or the environment isn't confirmed (Q21). Zero is a valid answer. Review the cases where power is a stated goal: Q16 and Q17 in the expert review. |
| SIM-COND-REDUNDANT-ENDURANCE | Programming weakness, review question | Optional aerobic-base conditioning is offered to athletes who already practise endurance or have no aerobic goal (golf, weightlifting, climbing). The conditioning-gap rule doesn't read the week's aerobic development status. A related case this check doesn't catch: the powerlifter's optional aerobic days went from 20 to 26 over 24 weeks. Removing the core-only days (Q1) freed Sundays that the seventh-day rest rule used to block. For review, not changed automatically. |
| SIM-BAL-PULL | Programming weakness, minor | Over a whole block, a few more pushing sets than pulling sets. The weekly pull-balance rule acts within a week and misses small differences that add up over the block. |
| SIM-PROG-FLAT | Missing information or legitimate | The load stays the same because the synthetic athlete's reps never cleared the step-up rule, or the athlete was in season. This most likely comes from the scripted behaviour, not a progression defect. The cases have not been checked one by one yet. |
| SIM-BAL-LOWER-GAP | Legitimate scheduling limitation | Three weeks without lower-body strength while skipping sessions or completing them partly (scenario variants), or in an endurance athlete's congested block. |
| SIM-FEAS-CROWDED-30 | Programming weakness | A 30-minute session with 10 exercises, mostly prep and mobility on a head-injury return or a goal change. To be checked against real timing. |
| SIM-PROG-LOWER-END | Legitimate safety restriction | The load ended lower after a return from pain or a missed block: the engine steps down on purpose. |
| SIM-FEAS-LONGER-THAN-SAID | Software defect, minor | A 60-minute upper-body session for the volleyball performance athlete realistically runs about 80 minutes. The same cause as ESTIMATE-LOW. |

No `fail`-severity finding remains on real scenarios. `SIM-DELOAD-OMITTED` and `SIM-PLAN-CATCH-UP` fired during development:
two were checker comparability defects, and one was a real engine defect, now fixed (`checker-audit.md` items 4–5). They
now fire only on their planted fixtures.
