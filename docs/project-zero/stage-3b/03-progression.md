# Stage 3B · Getting stronger, and stepping back

Simulated numbers come from [four invented years](02-four-years.md). Nothing here is built, apart from the [approved correction](01-weight-progression.md).

## Straight answers

**Why can someone miss 38 workouts in a row without the app reconsidering?**
Because the rule has only three answers: up, same, or the planned lighter week. After missed reps it says "Same weight: aim for 8 on every set", every time. It looks at the last two workouts and never counts misses.
In four years the longest run was 42. Someone who lowers the weight alone never gets beyond about six, and ATHLE follows them down correctly.

**Why are successful athletes called stalled?**
"Stalled" compares the best of the last three workouts with the best before. ATHLE holds a weight for at least two workouts, in season for months, so good athletes "stall" by design. After T13, a little more often.

**What does the engine tell apart?**

| Situation | Can ATHLE tell? | What it does |
|---|---|---|
| One bad day | No | Same weight again. Right for one bad day |
| Weight really too heavy | **No** | The same as for a bad day |
| Athlete lowers it on purpose | Partly | Follows the lower weight. Doesn't know why |
| Missed workout | Yes | Nothing changes. After 14 days, "first sessions back" |
| Done, but not fully written down | **No** | Fewer sets logged looks like stopped early: no step up |
| Different technique | **No** | Nobody asks |
| Different equipment | Partly | A dumbbell version is another exercise and starts from zero |
| Holding strength in season | Only for experienced athletes | Others may still step up. The "stalled" label ignores it for everyone |

The core gap: **ATHLE sees that reps are missing, but never asks why.**

## What can go up or down

| | Up today | Down today | Gap |
|---|---|---|---|
| Weight | +2.5 kg after two good workouts at the same weight | Only in lighter weeks | No step down; 2.5 kg is a third at 7.5 kg and 3 % at 80 kg |
| Reps | Bodyweight only, one more per good workout (T14) | Lighter weeks | Not used for weights, although it gives smaller steps |
| Sets | By level, phase, minutes; not by progress | Season, taper, illness, first sessions back | A level change doubles them overnight |
| Harder version of an exercise | Not from progress | Not from failure | A push-up never becomes a harder push-up because it got easy |
| Exercise swap | "Stalled" lifts change for a relative | – | Can hide a weight that was simply too heavy |
| Familiarity | New lifters must rate both workouts | – | Counts for the person, not the exercise |

## The options, side by side

Same invented athlete, one lift, two workouts a week, one year, 300 repetitions of each case ([script](../experiments/four-years/progression-rules.py), [numbers](../experiments/four-years/progression-rules.txt)).
**It shows how a rule behaves. It can't show which makes people stronger**: here strength grows the same under every rule.

| Rule | Good start: workouts with missed reps, of 104 · longest run | Too heavy a start | Feels like |
|---|---|---|---|
| Today, after T13 | 74 · 18 | 92 · 35 | Climbs until it fails, then stays there |
| Today + 10 % down after two misses | 32 · 2 | 37 · 4 | Clear, but a saw-tooth: 12 steps down a year |
| Reps first (8 → 10), then weight; 10 % down after two misses | 25 · 2 | 32 · 4 | Calm: 4 steps down a year, small steps for light weights |
| Effort decides ("how many were left?") | 15 · 1, **48 · 4 if never rated** | 19 · 4 | Smoothest with honest answers, changes nearly every week |
| Reps first, and asks why after two misses | 28 · 2 | 35 · 5 | Same numbers, and the athlete is part of the decision |

*Here "today" is a simple copy of the rule without seasons and lighter weeks, so its numbers are higher than in the four-year runs.*

**What research says** ([assessment](05-evidence.md)): adding reps and adding weight worked about equally well in adults over 8 to 10 weeks (Plotkin 2022). Whether effort beats a fixed plan is open.
**No study was found on what to do after failed reps, for any age.** So "after two misses" and "10 %" would be coaching judgement, and ATHLE should say so.

**No single method fits everyone.** What follows from that, for a coach to judge:

| Athlete | A sensible default to test |
|---|---|
| New to lifting | Reps first, rating needed, never weight from numbers alone |
| Some experience | Reps first, then weight; asks why after repeated misses |
| Experienced, rates reliably | May choose effort-based |
| In season, near competitions, exams | Hold on purpose and **say so**: "Keeping strength" instead of "stalled" |
| Bodyweight only | Harder version after a rep goal, not endless reps |
| Back after weeks away | Starting weight chosen together with the athlete, below the old one. How far is for a professional |

**Quality.** ATHLE can't see technique. The most honest help is one optional question now and then ("Did the last reps still look like the first?"). It could stop a step up, never cause one.

## The moment we would design first

> **Rows, 20 kg: the reps were missing twice now.** What was it?
> *Too heavy · Bad day · Something hurt · Didn't write it all down*

- **Too heavy** → "17.5 kg next time?" The athlete decides.
- **Bad day** → same weight, asked again only after the next miss.
- **Something hurt** → the pain path that exists today, nothing new.
- **Didn't write it down** → fix the workout.

One tap, only after a repeated miss. It replaces "stalled", explains itself and teaches. **Not built**: decisions J2 and D2.
