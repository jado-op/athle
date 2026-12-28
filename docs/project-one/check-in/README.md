# Three check-ins, tried on the same mornings

**A prototype, not in the app.** Open [index.html](index.html), pick a morning, answer as Sam would. Every workout on the page is real output of the engine on this branch (3,060 combinations of answers). Sam is invented.

**Recommendation: keep B, ask less in it, and don't ship C yet.** B already reaches the right workout in every morning we tried, with a third of the taps of A on a usual day. C is only as good as an athlete's habit of speaking up, which nobody has tested.

## The three

- **A, every question.** Eight questions each morning.
- **B, only what's different.** Pain and illness always, then "What's different this morning?". This is close to what the app does once it knows an athlete's usual (three check-ins in two weeks); before that it asks everything.
- **C, nothing asked.** The plan stands. Three doors are always open: something hurts, I might be ill, something else is different. If the watch saw a short night, it asks one question.

## Effort

Taps until the workout is right, counted by clicking through the prototype. "Next" and "Save" count.

| Morning | A | B | C | C, if Sam says nothing |
|---|---|---|---|---|
| Usual, with or without a watch | 16 | 5 | 0 | Right workout |
| Short night, watch saw it, feels fine | 16 | 8 | 1 | 27 instead of 12 minutes, until the question is answered |
| Short night, no watch | 16 | 8 | 5 | 27 instead of 12 minutes |
| Knee hurts quite a bit | 16 | 5 | 3 | **A full workout with squats** |
| Head hurts after a knock | 16 | 5 | 3 | **A full workout instead of none** |
| Not sure whether ill | 16 | 5 | 3 | 27 instead of 12 minutes |
| Short night and very stressed | 16 | 11 | 8 | 27 minutes instead of 8 easy ones |
| Practice is off, gym instead | 16 | 8 | 5 | Trains for a practice that isn't there |

## What silence costs, over all sports

The 435 made-up days of the [check-in experiment](../../project-zero/experiments/check-in-value/). 29 sports; 272 of the days have a workout on a usual morning. "Harder" = a workout appears or has more sets or minutes.

| True morning, nobody says it | Days where training differs | Of these harder |
|---|---|---|
| Usual | 0 of 272 | 0 |
| Short night, watch saw it | 243 of 272 | 195 |
| … if ATHLE took the watch's night without a check-in ([N24](../sleep-and-pain/)) | **0 of 272** | 0 |
| Short night, no watch, or the watch data comes late | 243 of 272 | 195 |
| Low energy, very stressed, or unsure whether ill | 243 of 272 | 195 |
| Very sore | 243 of 272 | 203 |
| Head hurts after a knock | 272 of 272 | 272 |
| Practice is off | 174 of 174 | not comparable, another kind of session |

These are counts of made-up days. They say how the engine reacts, not how often such mornings happen or whether an athlete is better off.

## What each question is for

| Question | Changes training? | Why it is asked |
|---|---|---|
| Pain | Yes, always first | Safety. Nothing else can know it. **Always one tap away in every design** |
| Ill | Yes | Safety. Heart data must never answer it |
| Sleep, how long | Yes, when short | A watch can answer it. Without one only the athlete can |
| Sleep, how well | Rarely | The athlete's own trend. Better asked only when sleep is "different" |
| Energy, soreness, mood | Only at the low end | Early sign of a hard phase; feeds the Twin. "Nothing different" must not be stored as an exact answer |
| Today's plan | Yes | Only the athlete knows that practice is off. Not a morning question: [Something different today?](../README.md) takes it all day |

Rarely changing the plan is no reason to drop a question. Energy and mood tell an athlete something about themselves that a workout never shows.

## When things aren't normal

- **No watch:** A and B lose nothing. C loses every short night.
- **Watch data arrives late:** B asked, so it knows. C plans the full day first and has to change it later, perhaps after the workout.
- **Correcting an answer:** all three let Sam go back; the plan follows.
- **Pain or illness later in the day:** none of the three replaces "Something hurts" in the workout.

## Before C could be real

1. Jacob and Dominik decide N24: does a short night from the watch count without a check-in? Until then a quiet check-in trains tired athletes harder.
2. The pain door stays on the first screen, and somebody watches real athletes to see whether they use it. **This can't be answered by a simulation.**
3. ATHLE shows "Unknown", never "Good", for whatever wasn't said.

No question, safety path or rule was changed. Design of the real screens belongs to Jacob's redesign.

## Run it again

```bash
sh docs/project-one/check-in/run.sh "$PWD" "$(mktemp -d)"
```

Takes under a minute with Docker (`swift:6.0`) and built content packs.
