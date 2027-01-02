# How a changed plan is shown: three ways to do it

Four made-up athletes, 77 workouts, all from the app's real planner. Open `index.html` and tap: all three phones follow. Large text, dark and reduced motion are switches on the page.
Rebuild (needs Docker): `sh run.sh <repo> <empty folder>`.

Basketball player, 17: practice is off, 25 minutes, no gym.

| | A. One calm card | B. The plan changes in front of you | C. Before and after |
|---|---|---|---|
| Words on the page | **30** | 76 | 65 |
| Page length (100 % = no scrolling) | **100 %** | 130 % | 103 % |
| Movement ends after, at most | 0.49 s | 0.68 s | **0.35 s** |
| Taps to see every exercise | 1 | **0** | **0** |
| Shows how the workout fits the time you have | No | **Yes: a mark on a strip of time** | No |
| Shows the old plan next to the new one | No | Only while it moves | **Yes** |
| Large text | **Good** | Long | Lists of names turn into paragraphs |
| Reduced motion | Same page, nothing moves | Same page; "New" and "Left out" say what the movement said | Same page |

**What each gets wrong.** A is quiet, but "19 min" before and "20 min" after looks like nothing happened, though every exercise is another one. B explains itself, but the movement is gone after a
second and then nothing shows the old plan. C is exact and reads like a receipt.

**Chosen: A's card with B's strip of time, and C's "before" as a pale bar behind it.** One picture answers three questions without a sentence: how long is it, does it fit, how long was it.
The exercises stay under the answers, where the app already lists them. It is built in the app (`PlanStrip` in `DayChangeView.swift`).

**Left out on purpose:** flying exercise names, colours for good and bad, a sound, a celebration. Losing ten minutes of training is not good or bad news.

**What this can't show:** whether athletes understand it. The counts come from the page, the choice is a judgement, and nobody but its makers has tried it yet. The minutes are the planner's estimates.
