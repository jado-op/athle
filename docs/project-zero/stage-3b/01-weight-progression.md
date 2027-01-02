# The weight rule, corrected (finding T13)

Project Zero stage 3B, part 1. Requested by Dominik on 2026-12-23. **iPhone build and tests green ([run](https://github.com/jado-op/athle/actions/runs/51380971541)). Awaiting review and Jacob's confirmation; not on master.**

## What a qualifying workout is

The rule was always meant to be *two good workouts, then one step* (`docs/GYM-ALGORITHM-RESEARCH.md`, rule 11). A workout
qualifies when all of this is true:

1. Every logged set reached the target reps.
2. At most one planned set is missing. *(unchanged)*
3. It wasn't rated above 8 of 10. *(unchanged)*
4. All but one of the planned sets were done **at that day's working weight**, the heaviest weight of the day. *(new)*

Two qualifying workouts **on different days, at the same working weight**, earn one step. *(new)* Everything that holds a weight
back still comes first: open pain, the ten days after pain, short sleep, a taper or easier day, a lighter week and the first
workout after it, a break, and keeping strength in season.

One shortcut stays as it was: two or more reps past the target on the last set steps up at once (not for new lifters). It now
needs that last set to be at the working weight.

## Before and after

Full list: [`before-after.txt`](../experiments/training/weight-rule/before-after.txt). Same invented workouts, both versions of the code.

| Workouts | Before | After |
|---|---|---|
| Goblet squat, all done | 20 20 22.5 25 27.5 30 32.5 35 | 20 20 22.5 22.5 25 25 27.5 27.5 |
| Squat 4×5, reps missed in workouts 4 and 5 | 80 80 82.5 85✗ 85✗ 85 85 87.5 | 80 80 82.5 82.5✗ 82.5✗ 82.5 82.5 85 |
| Row in pounds | 50 50 55 60 65 70 | 50 50 55 55 60 60 |
| Two warm-ups logged, one real set | 40 40 42.5 45 47.5 | 40 40 40 40 40 |
| Last set clearly easy (10 of 8) | 60 62.5 65 67.5 | 60 62.5 65 67.5 |

## What was checked

| Question | Answer |
|---|---|
| Same exercise | Yes. History is read per exercise; a swapped-in exercise starts without a target. |
| Same weight | **Was wrong, corrected.** |
| One workout counted twice | **Was possible, corrected.** A restored copy, or a workout closed and started again the same day, is one workout. |
| Warm-up sets | **Could qualify, corrected.** The app has no "warm-up" mark, so this reads the weights. |
| Missing effort rating | Unchanged: a new lifter needs own ratings both times; with experience an unrated workout counts (decision L2). |
| Incomplete workout | Unchanged: one of three sets doesn't qualify. Two halves on the same day now count as one whole workout. |
| Barbell, dumbbell, machine | Separate exercises in the catalogue. None of the 1,022 allows a barbell *and* a dumbbell. |
| Dumbbells: per hand or both? | **The app never says.** Someone who logs both ways gets a false jump. New finding T15, not changed. |
| kg and lb | **Could differ through rounding, corrected.** Within 0.25 kg is the same weight; the smallest real step is 0.5 kg. |
| A set without a weight | Unknown, never "the same weight". |
| Workout edited or deleted later | Read fresh from the store each time. Tested. |
| Pain, break, age, experience, competition | Each still holds the weight after two qualifying workouts. Tested one by one. |

## Tests

- The tests were written first: 13 tests, 14 failures on the old code (commit "T13: failing tests…").
- Eight deliberate breaks of the new code: seven were caught at once. The eighth showed a missing test, which was added; it is caught now.
- Four more tests on the app's real store (edited, removed, swapped, copied). They run only on a Mac.
- Full engine suite: no failures. Simulator: all 113 scenarios and the checker's own self-test pass.
- In those 113 scenarios (24 weeks at most) the prescribed weight goes up less often, as intended, and on about 2 % of days another exercise
  or dose is chosen.

## Side effects to know about

- **"Stalled" shows slightly more often** (625 → 666 of about 1,695 simulated gym days). The stall check wants a new best in the last three
  workouts, and progress now takes two per step. This is finding T4; the correction didn't cause it, but makes it more visible.
- **Bodyweight reps and holds still step up after every good workout** once two have been good. It is the same pattern as T13, but outside
  the approved correction. New finding T14, decision needed.
- A new lifter who never rates still reads "one more steady session, then a step up", which never comes (T2, unchanged).
