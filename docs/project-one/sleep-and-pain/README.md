# A short night nobody answered, and a workout that pain adds (N24, N25)

Both were found in Project Zero and are reproduced here on the app's own rules. **No rule was changed.** Numbers: [results.md](results.md),
435 made-up days (29 sports, 3 season phases). Run again: `sh run.sh <repo> <empty dir>`.

## N24: the watch saw a short night, the athlete didn't check in

**What happens.** The watch measures 5½ hours. If the athlete checks in and says "all fine", the day gets lighter. If the athlete doesn't check in,
the day stays as planned. On 243 of the 272 days with a workout the athlete who says nothing gets the harder plan, on a day with practice and gym
typically 15 minutes and 9 sets more; 40 free days keep a 26-minute conditioning session, 24 after-practice sessions keep drop squats.

**Exact conditions.** A watch or Fitbit measured the night; no check-in that day; and either last night was 5 to 6 hours, or last night was fine but the
recent average is under 6½ hours. Under 5 hours the day gets lighter either way. Without a watch nothing is known and nothing differs.

**Where.** `ReadinessRule.readiness`: the under-6-hours and the several-short-nights checks sit inside `if let answers`; only the under-5-hours check sits
outside. Everything that shows today reads it (`DailyLoop.readiness` → `TodayEngine.trainingDay` → Home, Workout, Watch, widget). The gym advisor's own
"no heavy legs under 6 hours" works without a check-in, so heavy legs are not the problem.

**What is already written down.** `docs/GYM-ALGORITHM-RESEARCH.md` rule 18: under 6 hours no heavy lower body, no power or sprint work; watch data counts more
than the athlete's guess. It makes no exception for a missing check-in. The app follows its own written rule only for athletes who answer.

| Alternative | Days that still differ | Remarks |
|---|---|---|
| Leave it | 243 (5½ h), 243 (short average) | Skipping the question gives the harder day |
| Read last night's 6-hour limit without answers | 0, 243 | Same limit, same step down as with a check-in. Only ever lighter |
| Read both limits without answers | 0, 0 | Also lightens a day after a good night, on the average alone |
| Ask the athlete before starting | – | Needs an answer; the plan on the Watch and widget stays the harder one until then |

**Recommendation.** The second or third row. It is a gap between a written rule and the code, not a new limit. It still changes training for athletes, so Jacob's
word is needed first. **Until then a shorter or silent check-in must not go to athletes**: the fewer people answer, the more of them land here.

## N25: "quite a bit" of pain puts a workout on a day that had none

**What happens.** On a day without a workout:

| The athlete says | Days without a workout | Days that now have one |
|---|---|---|
| Hurts a little | 134 | 0 |
| **Hurts quite a bit** | 134 | **134** (5 to 7 minutes of easy movement) |
| Hurts a lot | 134 | 0 |
| Head | 134 | 0 |

The middle answer is the only one that adds something. The same happens without any pain when two answers are low (low energy and very stressed).

**Exact conditions.** Pain today at "quite a bit", not the head; no game; no gym day planned; free day or practice only.

**Where.** "Quite a bit" makes the day's level "recovery". `SessionPlanner.decide` turns a recovery level into a recovery or mobility session (`mustRecover`) *before*
it asks whether the day had anything planned. "A lot" and head pain are stopped earlier by `PlanningRules`. Every screen shows it, since all read the same plan.

**One part was a real safety gap, and is already fixed elsewhere.** With knee pain, 99 of the 134 added sessions held a **deep squat hold**, because the exercise counts as a
"stretch for the adductors". Jacob's branch `claude/ux-fixes` has the fix (N074: `1bc1c5a`, a stretch on a bent leg counts as load on a sore knee; `024e431`, stretching, after-practice and travel workouts leave it out). Both are now on `claude/vigilant-hypatia-r1rwtg` as well, unchanged. They are not in master, so
today's app still does this. Those commits should come first.

**What is already written down.** "Pain = stop and get checked" and "nothing that loads a sore area". Nothing says pain should *start* a session, and nothing says it must not.

| Alternative | Who decides |
|---|---|
| Leave it | – |
| A free day stays free; the easy movement is offered, not planned | Product (Jacob, Dominik) |
| A free day stays free and nothing is offered while it hurts "quite a bit" | Product, with a physio's view |
| Which movements are fine with which pain | A physio or doctor, not us |

**Recommendation.** An answer about pain or tiredness should never put training on a day that had none. That is a statement about what the plan is, not medical advice. Which easy
movements are suitable is a professional question and stays open.

## Kept from now on

`SleepAndPainTests` holds both behaviours as they are today, so they can only change on purpose. When a decision is made, the test changes with it.
