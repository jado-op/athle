# A congested hockey athlete

Scenario `sim-hockey17` — Ice hockey defence, 17, congested schedule

- Athlete: 17 years, ice-hockey (defence), experienced, equipment fullGym.
- Goals: strength.
- Simulated: 8 weeks from 2031-01-06. Shown: week 1, 2.
- Findings over the whole block: 0 fail, 1 warn (SIM-BAL-NO-POWER).

Columns: the schedule is the synthetic athlete's sport calendar; readiness is the check-in's word; the plan's minutes are the app's estimate / the simulator's realistic estimate (warm-up ramps, transitions).

## Week 1 (in season)

| Day | Schedule | Readiness | Events | Plan | Minutes | Done |
|---|---|---|---|---|---|---|
| Mon 2031-01-06 | practice (normal) | normal | — | After practice — After-practice strength | 17 / 18 min | done |
| Tue 2031-01-07 | practice (normal) | normal | — | no extra training | — | — |
| Wed 2031-01-08 | game | normal | — | rest | — | — |
| Thu 2031-01-09 | practice (normal) | normal | — | no extra training | — | — |
| Fri 2031-01-10 | game | normal | — | rest | — | — |
| Sat 2031-01-11 | game | normal | — | rest | — | — |
| Sun 2031-01-12 | — | normal | — | no extra training | — | — |

Week totals (performed): sessions 1 after practice; 17 min, main-lift sets 4, lower-body strength sets 0, push / pull sets 2 / 2, fast-work sets 0, supplemental conditioning 0 min, practices 3, games 3.
Development priorities as planned on the week's first morning: aerobic: expected through sport; mobility: maintenance appropriate; movementControl: maintenance appropriate; power: maintenance appropriate; repeatedEffort: expected through sport; speed: maintenance appropriate; strength: maintenance appropriate.

**Mon 2031-01-06 — After practice** · intent: returning · purpose: developStrength · time there is: 27 min · app's estimate 17 min, realistic 18 min

| Block | Exercise | Dose | Sets planned / done | Rest | Why |
|---|---|---|---|---|---|
| Sport skill | Dryland Stickhandling With a Ball | 2 × 30 s | 2 / 2 | 45 s | One focused drill of your sport — a few clean reps, not more volume. |
| Main strength | Push-Up | 2 × 12 reps · bodyweight | 2 / 2 | 2:30 min | Practice rarely trains the upper body: this is where it gets strong. |
| Supporting strength | Pull-Up | 2 × 8 reps · bodyweight | 2 / 2 | 1:30 min | The opposite pattern keeps the shoulders balanced. |
| Accessory | Band Woodchop (band) | 2 × 10 reps · light band | 2 / 2 | 40 s | A trunk that resists movement passes force from legs to arms. |
| Accessory | Adductor Ball Squeeze | 2 × 8 reps · bodyweight | 2 / 2 | 45 s | Adductor strength for the groin: a few sets a week lowered groin problems in football by about 40%. |
| Cool-down | Couch Stretch | 45 s · bodyweight | 1 / 1 | 15 s | A couple of minutes of easy range to finish. |

Reasons: in season; stage performance; game within 48h; practice today; first sessions back; lower body trained recently; sport provides conditioning; in season keep intensity; sport injury risk.
Avoided: high volume lower body; hard conditioning; high impact; max sprinting.

## Week 2 (in season)

| Day | Schedule | Readiness | Events | Plan | Minutes | Done |
|---|---|---|---|---|---|---|
| Mon 2031-01-13 | practice (normal) | normal | — | After practice — After-practice strength | 22 / 26 min | done |
| Tue 2031-01-14 | practice (normal) | normal | — | no extra training | — | — |
| Wed 2031-01-15 | game | normal | — | rest | — | — |
| Thu 2031-01-16 | practice (normal) | normal | — | no extra training | — | — |
| Fri 2031-01-17 | game | normal | — | rest | — | — |
| Sat 2031-01-18 | game | normal | — | rest | — | — |
| Sun 2031-01-19 | — | normal | — | no extra training | — | — |

Week totals (performed): sessions 1 after practice; 22 min, main-lift sets 4, lower-body strength sets 2, push / pull sets 2 / 2, fast-work sets 0, supplemental conditioning 0 min, practices 3, games 3.
Development priorities as planned on the week's first morning: aerobic: expected through sport; mobility: maintenance appropriate; movementControl: maintenance appropriate; power: maintenance appropriate; repeatedEffort: expected through sport; speed: maintenance appropriate; strength: maintenance appropriate.

**Mon 2031-01-13 — After practice** · intent: returning · purpose: developStrength · time there is: 27 min · app's estimate 22 min, realistic 26 min

| Block | Exercise | Dose | Sets planned / done | Rest | Why |
|---|---|---|---|---|---|
| Sport skill | Dryland Stickhandling With a Ball | 2 × 30 s | 2 / 2 | 45 s | One focused drill of your sport — a few clean reps, not more volume. |
| Main strength | Goblet Squat | 2 × 6 reps · moderate | 2 / 2 | 2:30 min | The week's main leg strength: a few heavy sets, low volume, because practice already used your legs. |
| Main strength | Single-Arm Dumbbell Row | 2 × 6 reps · moderate | 2 / 2 | 2:30 min | Practice rarely trains the upper body: this is where it gets strong. |
| Supporting strength | Half-Kneeling Landmine Press | 2 × 8 reps · light | 2 / 2 | 1:30 min | The opposite pattern keeps the shoulders balanced. |
| Accessory | Plank Shoulder Tap | 2 × 15 reps · bodyweight | 2 / 2 | 40 s | A trunk that resists movement passes force from legs to arms. |
| Accessory | Adductor Ball Squeeze | 2 × 8 reps · bodyweight | 2 / 2 | 45 s | Adductor strength for the groin: a few sets a week lowered groin problems in football by about 40%. |

Reasons: in season; stage performance; game within 48h; practice today; first sessions back; weekly heavy legs; legs short two days out; development goal; sport provides conditioning; in season keep intensity; sport injury risk.
Avoided: high volume lower body; hard conditioning; high impact; max sprinting.

## Limitations

- Synthetic athlete: practices, check-ins, pain and skipped sets are scripted in the scenario, not observed.
- No physiology: the simulator never models adaptation; sets and minutes are software output, not training effect.
- Doses show what the app would prescribe; resistance is the app's suggestion (or 'bodyweight') before the athlete's own entry.
- Fast-work and sport-exposure words follow `docs/validation-2.7/metric-dictionary.md`.
- Coaching judgment is for the reviewer: this file shows what the engine did, not whether it was right.
