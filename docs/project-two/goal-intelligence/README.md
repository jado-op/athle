# Do goals change training? (Project 2B, part 7)

Measured on the joined engine at commit `1a1c628`, with invented athletes only. No engine code was changed.
Nothing here says whether a plan is good for an athlete. It only counts what the engine does when a goal changes.

## Short answer

**Goals reach the engine, but mostly as a nudge. Several goal questions promise more than the app delivers.**

- 4 of the 15 goals change nothing in the workouts, in any of 48 athletes, over 40 weeks: My sport's skills, recovery,
  confidence, focus.
- 2 pairs give the same plan as each other: Stronger = Strong for my size, and Power = Jump higher.
- "Top speed" never gave one set of top-speed running. In the app's gym sessions it cannot.
- "Stronger" promises more leg, push and pull strength. Legs went up; push and pull went **down**.
- The endurance goals do clearly change the season, except in sports where practice is already the endurance.
- The app often says a goal "gets its turn on another day". Nothing in the engine plans that day.

The earlier finding "goals changed 4 of 48 first workouts" was correct but narrow. Over a season goals change more, and the
main gaps are the ones above.

## What was compared

48 invented athletes: 8 sports (soccer, basketball, swimming, track and field, tennis, alpine skiing, powerlifting,
cross-country) × beginner, intermediate, experienced × full gym or no equipment. Each ran 280 days (12 weeks off-season,
8 pre-season, 16 in season, 4 after) once without a goal and once with each of the 15 goals. Everything else stayed the same.

A workout counts as **changed** when its kind, exercises, sets or minutes differ from the same day without a goal.

### How many workouts change

| Goal on screen | Week 1 | 4 weeks | 12 weeks | 40 weeks | Athletes with any change |
|---|---|---|---|---|---|
| Faster | 38 of 175 | 215 of 699 | 794 of 2,124 | 2,598 of 5,989 | 38 of 48 |
| Stronger / Strong for my size (identical) | 38 of 175 | 243 of 695 | 920 of 2,124 | 2,849 of 5,995 | 43 of 48 |
| Jump higher / Power (identical) | 64 of 175 | 338 of 698 | 1,188 of 2,139 | 3,569 of 6,089 | 45 of 48 |
| Last longer | 17 of 190 | 117 of 739 | 436 of 2,222 | 1,325 of 6,285 | 30 of 48 |
| Easy endurance | 21 of 190 | 149 of 737 | 543 of 2,220 | 1,832 of 6,298 | 36 of 48 |
| Move better | 184 of 213 | 726 of 837 | 2,175 of 2,510 | 5,652 of 6,463 | 47 of 48 |
| Better movement | 132 of 175 | 522 of 692 | 1,641 of 2,094 | 4,531 of 5,832 | 48 of 48 |
| Top speed | 17 of 175 | 148 of 695 | 637 of 2,123 | 2,283 of 5,964 | 38 of 48 |
| Quick turns | 26 of 175 | 88 of 692 | 238 of 2,080 | 688 of 5,818 | 25 of 48 |
| My sport's skills, recovery, confidence, focus | 0 | 0 | 0 | 0 of 5,808 | 0 of 48 |

### Is that a lot? The same count for other changes (40 weeks)

| What changed | Workouts changed | Sets in common |
|---|---|---|
| Nothing but the engine's exercise rotation (another random seed) | 11,698 of 11,936 | 128,883 of 142,306 |
| Another sport, same week | 962 of 965 | 8,298 of 15,612 |
| Full gym → no equipment | 3,054 of 3,054 | 8,782 of 37,173 |
| Beginner → intermediate | 1,959 of 1,992 | 10,895 of 18,458 |
| Intermediate → experienced | 2,163 of 2,472 | 20,488 of 23,366 |
| Naming a position | 2,725 of 4,631 | 59,107 of 66,074 |
| Goal "Stronger" | 2,849 of 5,995 | 65,274 of 71,153 |
| Goal "Jump higher" / "Power" (the most sets moved) | 3,569 of 6,089 | 64,121 of 71,153 |
| Three goals at once (stronger, faster, last longer) | 775 of 1,149 | 13,472 of 15,185 |
| Power + faster, the other one picked first | 45 of 1,039 | 15,317 of 15,413 |

The rows cover different numbers of athletes (the last two and the sport row: 8 each), so compare within a row.

Two things follow. A different sport, kit or experience reshapes the plan; a goal adjusts it. And "workouts changed" alone
is weak evidence, because plain rotation changes almost every workout too. The next table asks the better question.

## What each goal promises, and what happened

"Without → with" is the total over 40 weeks for all 48 athletes. The last column counts athletes who got more / the same / less.

| Goal and its words in the app | Measured | Without → with | Athletes |
|---|---|---|---|
| **Faster**: "More first-step and short-sprint work." | short-sprint sets | 1,190 → 1,852 | 16 / 28 / 4 |
| **Stronger**: "More leg, push and pull strength." | leg sets | 20,177 → 22,145 | 33 / 9 / 6 |
| | push sets | 9,713 → **8,830** | 4 / 11 / 33 |
| | pull sets | 4,987 → **4,472** | 5 / 30 / 13 |
| **Strong for my size**: "single-leg work, pull-ups, push-ups" | single-leg sets | 4,867 → 5,255 | 27 / 11 / 10 |
| | push-up and pull-up sets | 10,207 → **9,371** | 7 / 11 / 30 |
| **Jump higher**: "More jumping, landing and leg strength." | jump sets | 215 → 545 | 5 / 42 / 1 |
| | landing sets | 2,702 → **2,538** | 6 / 27 / 15 |
| | leg sets | 20,177 → 22,044 | 29 / 10 / 9 |
| **Power**: "More jumps, throws and explosive lifts." | jump sets | 215 → 545 | 5 / 42 / 1 |
| | throw sets | 703 → 1,173 | 6 / 40 / 2 |
| | explosive-lift sets | 198 → 407 | 5 / 42 / 1 |
| | explosive push-up sets | 1,255 → 2,050 | 8 / 36 / 4 |
| **Top speed**: "More top-speed running and springy lower legs." | top-speed running sets | **0 → 0** | 0 / 48 / 0 |
| | springy lower-leg sets | 1,552 → 1,651 | 15 / 27 / 6 |
| **Quick turns**: "More braking, cutting and lateral power." | those sets | 2,017 → 2,035 | 3 / 42 / 3 |
| **Last longer**: "More work for repeated efforts." | repeated-effort minutes | 6,425 → 10,806 | 19 / 29 / 0 |
| | all endurance minutes | 20,332 → 36,416 | 32 / 16 / 0 |
| **Easy endurance**: "…when your sport doesn't give enough." | easy aerobic minutes | 12,377 → 36,112 | 36 / 12 / 0 |
| **Better movement**: "Longer daily mobility." | mobility exercises | 15,224 → 15,214 | 7 / 33 / 8 |
| | easy-movement minutes | 2,318 → 2,311 | 4 / 43 / 1 |
| **Move better**: "More single-leg control, landing and trunk work." | trunk sets | 11,058 → 15,062 | 37 / 7 / 4 |
| | single-leg sets | 4,867 → 5,356 | 33 / 8 / 7 |
| | landing sets | 2,702 → 2,580 | 10 / 25 / 13 |
| **My sport's skills**: "Skill plans for your sport, first in Workout." | sport-drill sets | 8,401 → 8,401 | 0 / 48 / 0 |
| **Recovery**: "Evening mobility and sleep habits." | easy-movement days | 237 → 237 | 0 / 48 / 0 |
| **Confidence**, **Focus**: game prep, short lessons | anything in the workouts | no difference | 0 / 48 / 0 |

Details that matter:

- **Stronger** mostly turns upper-body and full-body days into leg days. Swimming and cross-country account for 1,626 of the
  1,968 extra leg sets. In swimming, pull sets fell from 620 to 379.
- **Jump higher** brought jumps only to intermediate athletes with a gym. Beginners get landing practice first and experienced
  athletes get explosive lifts. Without equipment it gives explosive push-ups, an upper-body move, because the engine
  doesn't assume there is room to jump. An athlete who ticks "Room to jump" was not simulated and may get jumps.
- **Faster** worked mainly with a gym (468 → 1,183 sprint sets). Without equipment the total fell from 722 to 669: beginners in
  basketball and tennis gained 7 and 8 sets, three lost some, and intermediate and experienced athletes had none either way.
  Soccer went from 307 to 287 overall.
- **Last longer** and **Easy endurance** add nothing in swimming and cross-country, by design (practice covers it). The app
  says so for Easy endurance, not for Last longer.
- **Progression doesn't follow the goal.** Steps up in weight: 1,672 without a goal, 1,640 to 1,707 with one.
- **Goal order hardly matters**: see the power + faster row above.

## What the app tells the athlete

The workout's explanation says either "Your goal gets trained today: …" or "… gets its turn on another day."

- **The second sentence is not backed by a plan.** For Top speed and Quick turns it appeared in 240 of 240 single workouts
  tested, and over 40 weeks no workout of any of the 48 athletes was marked as training either goal.
- Last longer and Easy endurance: also 240 of 240 in the five workouts tested (none was an endurance day). Over 40 weeks,
  Last longer was marked in 58 of 6,215 workouts, and never for 42 of 48 athletes, although their endurance minutes rose.
- **The first sentence can be true without the goal having done anything.** For Stronger, 3,136 workouts were marked as training
  the goal; 1,632 of them were identical to the workout without a goal. On an in-season gym day all 48 athletes were told their
  goal gets trained; for 43 the workout was the same as without it.

## Where goals enter the code

Paths are in `app/Shared/Sources/` at `1a1c628`.

| Step | Place |
|---|---|
| The 15 goals and their promises | `ProgressModels.swift:384-476` |
| Goal → engine meaning; the last four become nothing | `SportDemands.swift:42-55`, `TodayEngine.swift:15-23` |
| Adds weight when choosing between power and short sprints | `WorkoutEngine.swift:1153`, `:1179`, `:1193-1210` |
| Leans the advisor to leg days (+0.3) | `GymFocus.swift:332` |
| Prefers matching exercises (+0.6) | `SessionBuilder.swift:255-256`, `ExerciseEligibility.swift:223` |
| Endurance goals: +20 min a week, and which kind | `WorkoutEngine.swift:1081-1092` |
| The goal sentence | `PlanExplanation.swift:96, 116, 330-333` |

**Main cause.** The engine has a fuller goal rule: it adds the goal itself as a target of the session (`WorkoutEngine.swift:1220`).
The app never uses its result, because every gym day has a focus (`TodayEngine.swift:383-398`), and the focus replaces those
targets (`WorkoutEngine.swift:957`). The replacement list knows only power and short sprints as fast work, so top-speed
running (`SessionBuilder.swift:473-474`) is out of reach, and the "For your balance goal" exercise (`:723-724`) is skipped.
The advisor also has a rule for an upper-body strength goal (`GymFocus.swift:340`), but no goal on offer triggers it.

**Goals do not enter:** the number of gym days, where they sit in the week, season phases, the lighter week, taper, session length,
weight progression, or how long mobility lasts. There is no goal plan across weeks.

"My sport's skills" says "first in Workout". Skill plans sit fifth of six rows under "Train something else"
(`WorkoutPage.swift`, `OtherTraining`), whatever the goal, and keeping more than the free number is Pro.

## Positions, disciplines and season

**Position** has more specific effect than most goals, unevenly:

| Compared with "position not said" | Workouts changed | Example |
|---|---|---|
| Soccer goalkeeper | 366 of 366 | sprint sets 227 → 27, endurance minutes 406 → 1,256 |
| Soccer defender / midfielder / forward | 270 of 367 / 131 of 368 / 91 of 367 | defender: jump and landing sets 107 → 210 |
| Basketball guard / forward / center | 163 of 306 / 114 of 306 / 181 of 305 | |
| Swimming sprinter / distance / diver | 119 of 324 / **0 of 324** / 325 of 330 | distance equals "not said" |
| Track sprints / distance / jumps / throws | 169 of 301 / 208 of 301 / 260 of 305 / 328 of 361 | see below |

Two results a coach should look at: **track sprinters** get the same totals per training quality as "not said" (65 sprint sets in
40 weeks across three athletes), and **track jumpers** get fewer jump and landing sets than "not said" (179 against 231).

**Discipline** has no effect of its own. A format only filters drills and changes words. Alpine skiing (slalom, downhill…), tennis,
cross-country, powerlifting, cycling and rowing offer neither positions nor formats, so there was nothing to compare.

**Season** is the real long-term planner today: it sets gym days, length, sets, endurance type and taper.

| Long-term objective | Supported today? |
|---|---|
| Strength | Partly: more leg work, less upper-body work |
| Power | Partly: depends on level and equipment |
| Speed | Short sprints partly, top speed no |
| Endurance | Yes, as extra minutes, where the sport leaves room |
| General athletic development | No goal; it is what the engine does without one |
| Competition preparation | Through season dates and calendar, not as a goal |
| Maintaining performance | Through shorter in-season sessions, not as a goal |

## Do goal questions create expectations the app doesn't meet?

**Yes, for most goals.** Clearest: the four without effect, Top speed, Quick turns, Better movement ("longer"), and the push, pull and
pull-up part of the two strength goals. Largely kept: Last longer and Easy endurance in sports with room for them, and Move
better except landing work.

## Options for Project 3

Options only; none is built or recommended as training advice. **Every one needs a decision by Jacob and Dominik. Those marked
[P] also need a qualified strength and conditioning professional, and for athletes under 18 one with youth experience.**

1. **Make the words true.** Change goal texts and the "another day" sentence to what happens today. No training change.
2. **Show fewer goals.** Merge the identical pairs, and hide or move the four without effect.
3. **Connect the non-gym goals** to things that exist: skill plans, evening mobility, game preparation, Campus lessons.
4. **Let gym days see the goal again**, by bringing the existing rule at `WorkoutEngine.swift:1220` into the focus path. [P]
5. **Give upper-body strength a goal**, using the existing advisor rule. [P]
6. **Decide on top-speed running**: make it reachable with conditions, or stop offering the goal. [P]
7. **Ask one follow-up when it matters**, such as "Do you have room to jump?" after Jump higher.
8. **Plan a goal across weeks**, so "another day" is a real day and the athlete can see it. The largest option; how much, how
   often and in which phase is a professional's question. [P]
9. **Disciplines**: decide which sports need them, starting with alpine skiing, and get demands from a coach of that sport. [P]
10. **Keep goals as a light nudge** (sport first) and say so openly. Needs option 1.

## Limits

- A simulation of the engine, not the app: no screen was run. The app code was read for the texts and rows.
- The lab mirrors the app's glue code. One known gap: the app also gives goals to its older plan skeleton, whose exercises the
  engine replaces; the lab leaves that out.
- One schedule per sport, one age per level, one main random seed, and athletes who do every planned session. Real counts will differ.
- "No equipment" means a wall and no confirmed room to jump or run.
- Counting sets does not show that a workout is right, safe or effective.
- The lab's own check flagged landing drills on the day after 20 or more landings: 8 times without a goal, 21 with Jump
  higher / Power, 4 to 11 with the others. It exists without goals, so it is a separate engine question. Not changed here.

## Run it again

Needs a checkout of `1a1c628` with built content (`npm run build` in `content/`), Docker and Python 3. `REPO` is that checkout,
`WORK` an empty folder.

```bash
cp -r "$REPO/devportal/engine" "$WORK/engine"
```

```bash
cd "$REPO" && AOS_REPO="$REPO" sh tools/engine-sources.sh "$WORK/engine/Sources/aos-engine" copy
```

```bash
docker run --rm -v "$WORK":/w -w /w/engine swift:6.0 swift build -c release -j 2 --static-swift-stdlib
```

```bash
JOBS=3 python3 run.py "$WORK/engine/.build/release/aos-engine" "$REPO/content/dist" "$WORK/out"
```

```bash
python3 one_workout.py "$WORK/engine/.build/release/aos-engine" "$REPO/content/dist" "$WORK/one_workout.json"
```

```bash
python3 analyze.py "$WORK/out" "$WORK/one_workout.json" results.json
```

There are 940 season runs of about 5 seconds each; a stopped run continues where it was. The same request gave the same answer twice.

Files: `matrix.py` (the athletes), `run.py`, `one_workout.py`, `analyze.py`, `results.json` (every number above and more).
