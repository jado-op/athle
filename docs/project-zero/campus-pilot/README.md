# Campus question pilot

*Part 6 of the final Project Zero investigation. Drafts only: nothing here is in the app, and no athlete or outside teacher has seen it.*

**In short.** In the app today, tapping the longest answer is right in 128 of 141 scored questions. We wrote 40 new activities on ten ideas to do better.

- **Round 1 failed.** All automatic checks passed. But two fresh readers (AI models) who saw only the answers still found 23 and 27 of 30. Chance is 10. Usually just one answer sounded sensible.
- **Round 2 is rewritten.** The three scored questions of an idea now share the same three answers, and each answer is right once. Only the situation decides.
- **Round 2 passed the blind test.** Two new readers who saw only the answers found 10 of 30, exactly chance. Today's questions: 29 and 30 of 30. Two others who saw the questions got 29 of 30. Both missed the same one, which was unclear. We rewrote it.
- **Round 3, eight questions reworded, passed too:** 7 and 9 of 30 from the answers alone, 30 and 30 with the questions. A reader also found a factual mistake about hand timing, [now corrected](quality.md#round-3-the-results).

None of this shows that anyone learns from the questions.

## What you can look at

| File | What it is |
|---|---|
| [try/index.html](try/index.html) | A page to try the questions, for athletes and for reviewers. Download it and open it in a browser. It saves and sends nothing |
| [activities.md](activities.md) | All 40 activities, readable, with answers and explanations |
| [quality.md](quality.md) | How we checked them, what failed, and what the checks can't see |
| [reviewer-package.md](reviewer-package.md) | 30 to 45 minutes of work for a teacher or sport psychologist (a Word copy made before the last rewording is out of date) |

## How it works for an athlete

Each idea has four activities: **Recognize** it, **Apply** it, find its **Limits**, and **Explain** it. The first three may be scored inside the app. Explain is voluntary and never scored. The three scored questions of an idea are meant for different days, because their answers are the same. "I'm not sure" is always there and brings a short explanation. At the end there is one calm sentence, with no grade, no percentage and no time.

## The ten ideas

All ten are published today, and none is held for a professional review. We left out pain, illness, injury, nutrition, supplements and substances completely.

| Idea | What many believe | Why this one |
|---|---|---|
| A few examples are a hint | Two examples predict the next one | Every sport with an opponent |
| One result is a snapshot | One best means I've improved | Athletes test themselves often |
| Tired is a cost, not a result | Exhaustion means progress | Leads to too much training |
| Rest is part of the plan | A day off costs fitness | Guilt about rest is common |
| Familiar isn't the same as known | Reading again is learning | Helps in school and with tactics |
| Two thinking jobs collide | Doing two things at once is free | Daily life with a phone |
| Start while nervous | Nerves must go first | Every competition |
| A big goal needs a small one | Small goals mean not caring | Works in every sport |
| Who was in the study? | A study means it applies to me | Protects against ads and videos |
| Turn a big word into an action | Asking the coach is rude | Every practice |

"Why this one" is our judgement, not a measurement.

## What has to happen next

1. Blind tests: done, three rounds.
2. The outside review. Dominik looks for the person.
3. A trial with five to eight athletes ([plan](quality.md#trying-them-with-real-athletes)).
4. Only then a decision about putting them in the app and writing more.

## For engineers

Everything is in `content/pilot/campus/`. Nothing in the app, the build or the published pack reads it, and a test checks that. `npm test` doesn't run it. From the repository's top folder:

```bash
node --test content/pilot/campus/pilot.test.mjs
```

```bash
node content/pilot/campus/report.mjs
```

After changing an activity, rewrite the readable files and the page:

```bash
node content/pilot/campus/render.mjs && node docs/project-zero/campus-pilot/try/build.mjs
```
