# Stage 2 · Founder report: what ATHLE knows, and what comes next

For Dominik, Jacob and the product strategist. 2026-12-22. No technical knowledge needed. The proposed Twin is **not built**.
Start here; everything is linked at the end. "Tested" means: run with the app's own code and invented athletes. It never means proven in real athletes.

## The answer first

ATHLE makes good, careful decisions and then describes them with more certainty than it has. **The strength is the plan. The weakness is the score.**
We recommend: stop grading the athlete's body, start explaining the plan, and let the athlete correct what it is based on.

## 1. What ATHLE knows about an athlete

About 90 kinds of information. What matters is where each comes from.

| Source | Examples | How far to trust it |
|---|---|---|
| The athlete said it | Pain, soreness, energy, stress, how hard it was, goals | Most. For feelings there is no better source |
| Logged while training | Sets, weights, tests | High for what was logged. Blind to the rest |
| Calendar and schedule | Practices, games, exams | High, if kept up to date |
| Watch | Sleep, resting heart rate, heart-rate variability, workouts | Useful against the athlete's own usual. Not exact |
| Worked out | "Heavy legs again Thursday" | As good as the rule behind it |
| **Assumed** | "Practice, 90 minutes, normal" | **Little, and the app often doesn't say it assumed** |

It does not know: technique, minutes played, growth, work outside the app that nobody mentions, what a coach planned. Full list: [01](01-athlete-model.md).

## 2. What it wrongly assumes

| Assumption | What came of it | Now |
|---|---|---|
| Never asked about experience = has a year of experience | A beginner got more than twice a beginner's sets | Corrected; older accounts still to be asked (D5) |
| Untouched effort = 6 of 10 | Invented ratings steered weights | Corrected |
| Not logged = rested | "Ready", "Rested" on day one | Partly corrected |
| Not rated = 4, 5, 7 or 8 | Different numbers on different screens | Open (D2) |
| No known practice = no practice | "Your sport isn't giving you enough …" | Corrected |
| Built before = still allowed | Full workouts on offer while ill | Corrected, [stage 1C](../03-safety-gate.md) |
| Strong before the pain = ready for more now | Heavier weights could come right after a return | Corrected, same place |
| Today's average is normal | Slowly worse sleep becomes "usual" | Open |

## 3. How intelligent is it really?

It is a **careful rule book, not a learning system**. That is mostly good: every decision can be explained and works offline.

| It does well | It does partly | It doesn't do |
|---|---|---|
| Fits gym around practice, games and exams | Learns the athlete's usual sleep and heart values | Learn from whether its plans worked |
| Stops for pain, head injury, illness | Adjusts leg rest to the athlete, only ever longer | Plan a season towards an event |
| Compares athletes only with themselves | Finds patterns, sometimes in pure chance | Notice that its own advice was wrong |
| Admits "still learning" | Understands sentences: 27 of 40 fresh ones fully right | Say how sure it is, everywhere |

## 4. Recovery: every major weakness

1. **It can reassure wrongly.** Slept three hours less, feels awful, good heart signs: **68 %, "Recovered"**.
2. **A completely usual day is "Moderate"** (66 %).
3. **The same feeling gives 42, 17 or 3 %**, depending on the devices owned.
4. **Missing data is invisible.** One answer and four sources look the same.
5. **Normal heart-rate noise** alone can move an unchanged athlete through all three bands.
6. **The recipe is ours.** We found no source for weights or limits, and no validation of any such score in teenagers.
7. **Feelings count least**, although studies find them more sensitive to training than heart readings.
8. **A score can change how someone feels**, even a made-up one.
9. **It steers nothing.** The plan never reads it, and the app doesn't say so.

## 5. Strain: every major weakness

1. **An unrated hour gets an invented effort.** The same training: 7.0 when rated 9, 4.1 when not rated.
2. **Heavy lifting equals a walk**: both 4.1.
3. **Waiting counts.** A four-hour swim meet reads "Very hard".
4. **The curve behind 0 to 10 has no source.**
5. **What isn't recorded doesn't exist**, and looks like an easy day.
6. **Its weekly cousins break Jacob's own rule** against load comparisons, and raise an alarm after every holiday.

Sound underneath: minutes × effort is a well-studied measure. The trouble is what is made of it.

## 6. Muscle readiness: every major weakness

1. **It is a calendar.** It counts days since the last session. Nothing measures the muscle.
2. **One easy set equals ten hard ones.**
3. **Sport hardly counts.** A pitcher's arm stays "ready" after practice.
4. **Sore anywhere is read as sore legs.**
5. **"Rested" where nothing was recorded.**
6. **The timings come mostly from adult men.**
7. **Ordinary training lights up like a warning.**

Calculations for 4 to 6: [03](03-recovery-load-muscles.md).

## 7. How the engines talk to each other

```
 schedule · answers · watch · log
        ↓  (each screen collects its own)
 safety rules → one daily decision → workout → live workout
        ↘ Home text   ↘ Twin   ↘ scores   ↘ calendar   ↘ Watch
```

The daily decision is made **once**, and that is right. But the facts before it and the words after it are gathered separately, so ATHLE can answer the same question in more than one way: we counted 31 such questions.
Stage 1C found the same shape in safety: rules asked in one place, missing in others. [02](02-decision-architecture.md)

## 8. The proposed athlete architecture

**One list of today's facts.** Each fact says where it comes from, when, and whether it was assumed. Every engine and every screen reads only this list.

- "Not known" becomes a real answer instead of a zero.
- The athlete corrects a fact once, and everything follows.
- Safety can't be forgotten by a new screen.
- "What if the game moves?" becomes possible: the same planner with a changed list.

No new database, no outside AI, nothing leaves the phone. Several weeks of careful work that athletes see little of at first. We recommend it before any new Twin screen.

## 9. The future Twin: the concepts

There are **four**; the fourth is the ambitious one. [Try them in the prototype](twin-concepts/index.html) · [comparison](05-twin-concepts.md)

| | The idea | It answers | For | Against |
|---|---|---|---|---|
| **1 · The plain reading** | Says what is known, by whom, and what isn't | How am I doing? | Honest from day one, no watch needed | Quiet; some will miss the number |
| **2 · The season tape** | The dotted body as a film through the season, gaps visible | What has changed? | Most beautiful; makes logging worthwhile | Empty for those who log little |
| **3 · The open workshop** | The reasons behind the plan, to be switched, corrected, tried out | Why this plan? | Solves trust at the root; not found in any compared product for team sport | Invisible work first |
| **4 · Your call first** | Asks for your judgement before showing anything | What do I notice myself? | Fits "develop independence" best | Asks effort; unproven |

**Our suggestion:** 3 as the core, in 1's words, with 2's body, and 4 tried with a few athletes. The choice is yours, with the strategist.

## 10. The evidence behind each proposal

| Proposal | What supports it | How strong | What we don't know |
|---|---|---|---|
| Words instead of a Recovery percentage | No validation in teenagers found; own and heart measures mostly disagree, so averaging hides things | Good reason against the number, less for any replacement | Whether athletes prefer or use words better |
| Ask before showing | False sleep or readiness feedback changed how adults felt | Limited, small, adult studies | Effect over months, in teenagers |
| A plain week instead of Strain | Minutes × effort agrees with heart-rate load in adolescents; load ratios are criticised strongly | Good for the measure, good against ratios | Which limit should ease a week |
| "What you trained" instead of readiness | Recovery depends on amount and closeness to failure, not only on time | Good | Timings for teenagers and girls |
| Fewer, repeated patterns | Our test: 219 of 400 athletes with random data saw a pattern; small samples are unstable | Strong for our own software | The right threshold (statistician) |
| One list of facts | Our own finding of 31 contradictions | Engineering reasoning | – |
| The Twin as an explanation | No product we read offers it for a team schedule | Market observation, not proof of benefit | Whether it builds understanding: must be tested |

Sources with links and limits: [07](07-evidence-register.md). A targeted check, not a systematic review.

## 11. Remove

- Recovery % as the leading number · Strain 0 to 10 · muscle readiness 1 to 4 (D1, D2)
- "Training load up 40 %" and the hidden ratio behind an eased week (D2)
- "On active days you fall asleep earlier": shown to almost half of athletes with random data
- "Rested" without a record
- Steps that tick on a timer while "building your plan" (D7)
- Questions nobody uses (D9)

## 12. Retain

- One decision a day, with reasons
- Pain, head-injury and illness rules
- Comparing athletes only with themselves
- "Still learning", and saying nothing when there is nothing to say
- Asking before Tell changes anything
- Works offline and without an account
- The dotted body, the calm voice, no streak pressure
- Nothing private for coaches or parents

## 13. Rebuild from the ground up

1. **How today's facts are collected** (section 8). Everything else rests on it.
2. **The Twin page**: from rotating readings to one explanation that can be corrected.
3. **The backup of settings**: loses some values, sends some readable ([handover](../04-privacy-handover.md)).
4. **Time beyond this week**: seasons, tournaments, blocks with a purpose. Hardly exists; stage 3 looks at it.

Not to be rebuilt: the planner itself.

## 14. The most ambitious responsible opportunities

1. **The honest receipt.** "Thursday was legs, now upper body, because a match was added. Your tired answer did not change this."
2. **"What if?"** Move a game, see both weeks. Shows plans, never predictions.
3. **Tournament mode.** Several games, unclear later rounds, a calm restart.
4. **The season as a film.** What you did, with its gaps.
5. **The athlete's own question.** "Do I play better after a nap?" Chosen by them, answered honestly, often with "too early to say".
6. **An app that needs you less.** Athletes who learn to judge for themselves. Nobody measures that today; it would be ATHLE's most valuable proof.

Not even if possible: injury risk, illness warnings, result predictions, a "body age", comparing athletes, conclusions about the menstrual cycle, a chat companion.

## 15. Decisions

| # | Question | We recommend | Who |
|---|---|---|---|
| D1 | Recovery % | Own answer first, then words. Reverses Jacob's decision of 8 December | Jacob, with Dominik |
| D2 | Strain, load comparisons, unrated training | A plain week, "not rated" as an answer | Jacob |
| D3 | Direction of the Twin | 3, in 1's words, with 2's body; try 4 | Both, with the strategist |
| D4 | One list of facts before new Twin screens | Yes | Both |
| D5 | Ask existing athletes about their experience | Once | Dominik |
| D6 | Buttons inside Tell | Six: practice, game, time, place, body, away | Jacob |
| D7 | "Building your plan" ticks | Only real steps | Jacob |
| D8 | End date and importance of events, next season, blocks | Yes, after D4 | Both, coach for tapers |
| D9 | Unused questions | Remove, or use. Injury history: ask a professional | Dominik |
| D10 | [Campus reset, #24](../issue-24/PROPOSAL.md), then Delete Twin | As proposed | Jacob |
| S1–S6 | Safety questions from stage 1C | [List](../03-safety-gate.md#decisions-not-made-here) | See there |
| P1–P3 | Privacy | [Handover](../04-privacy-handover.md#6-decisions) | Jacob; P3 a lawyer |

**Most urgent:** P1 to P3, the independent review of the corrections, then D4.

## Everything linked

| | |
|---|---|
| Documents | [Stage 2 summary](00-stage-2-report.md) · [athlete model](01-athlete-model.md) · [decisions and contradictions](02-decision-architecture.md) · [recovery, load, muscles](03-recovery-load-muscles.md) · [patterns and time](04-patterns-and-time.md) · [concepts](05-twin-concepts.md) · [evidence](07-evidence-register.md) · [other products](08-competitors.md) |
| Experiments and calculations | [Scores and patterns](../experiments/twin/): code and [results](../experiments/twin/results.txt) · [Tell benchmark](tell/README.md) |
| Visual | [Prototype of all four concepts](twin-concepts/index.html) |
| Corrections | [Finding register](../finding-register.md) · [safety, stage 1C](../03-safety-gate.md) · [privacy handover](../04-privacy-handover.md) |

## Limits

Invented athletes, no user test, screens not seen on a phone in this stage, no outside professional yet. Some sources only second-hand, many from adults. None of this shows that ATHLE makes anyone better or safer.
