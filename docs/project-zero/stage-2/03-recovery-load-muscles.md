# Stage 2 · 03 — Recovery, Strain and the body

Numbers marked *run* come from the app's own code: `sh docs/project-zero/experiments/twin/run.sh <checkout> <empty folder>`, output in
[`results.txt`](../experiments/twin/results.txt). Sources: [evidence register](07-evidence-register.md). They show what the software does, not what a body does.

## 1. Recovery

### The calculation (`BodyScores.recovery`, `BodyScores.swift`)

| Part | Weight | One step down is | Freshness |
|---|---|---|---|
| HRV | 0.35 | 10 % under the usual | Mean of three complete days **up to yesterday**: last night is not in it |
| Resting heart rate | 0.20 | 3 bpm or 5 % over the usual | Latest value |
| Sleep | 0.20 | One hour under the usual | Last night, the watch before the athlete's word |
| Check-in | 0.25 | One step under the athlete's own answers | This morning |

Steps are limited to ±2.5, averaged over the parts that exist, less 0.3 for raised breathing and 0.3 for raised temperature (since C3 only beside another sign),
then put through a curve: 100 ÷ (1 + e^−(1.6 × steps + 0.66)). From 67 "Recovered", 34–66 "Moderate", up to 33 "Low". Illness or a head injury caps it at 33.
A usual is the median of 28 days and needs 14, compared on one device. A new watch starts again. Sleep alone gives no score.

**Where the weights come from:** the comments in the code call them our own choice and the bands WHOOP's split. We found no source for them, and no validation of any such score in teenagers.
Self-reported answers follow training load better than heart measures in the reviews we read, yet get 25 % against 55 %.

### What one change does (*run*)

| Only this changes | Watch and check-in | No watch | Check-in only | Watch, no check-in |
|---|---|---|---|---|
| Everything as usual | **66** | **66** | **66** | **66** |
| HRV 10 % lower / 20 % lower | 52 / 36 | – | – | 47 / 27 |
| HRV 10 % higher | 77 | – | – | 80 |
| Resting heart +3 / +6 | 58 / 50 | – | – | 56 / 45 |
| Slept 1 h less / 3 h less | 58 / 47 | 49 / 25 | no effect | 56 / 40 |
| Check-in one step worse / very bad | 56 / 42 | 44 / 17 | 28 / 3 | – |
| Check-in very good | 84 | 95 | 99 | – |
| HRV, sleep or check-in missing | 66 | 66 | 66 | 66 |

1. **A completely usual day is "Moderate".** One point more would be "Recovered".
2. **The same feeling gives 42, 17 or 3 %**, depending on what the athlete owns.
3. **Missing data changes nothing visible.** 66 % from four sources looks exactly like 66 % from one answer.
4. **Ordinary HRV noise alone** moves an unchanged athlete through all three bands (5th to 95th percentile 32–89 %, with the variation measured in teenage swimmers).

### The same number for different days (*run*)

| Athlete | Shows | Problem |
|---|---|---|
| Slept 3 h less than usual, feels awful, heart signs very good | **68 %, "Recovered"** | False reassurance |
| Everything as usual | 66 %, "Moderate" | – |
| Feels as bad as the check-in allows, heart signs good | **81 %, "Recovered"** | False reassurance |
| Feels great, slept well, HRV 20 % down, resting heart +4 | 55 % | Needless doubt on a good day |

The first and third rows are the strongest argument against the combined number: it averages away exactly the answer that should lead.

**Recovery and the workout.** Nothing in the plan reads the percentage. The plan uses the answers, sleep limits and the twin's signs directly. That is the right design,
but the app doesn't say it. Letting the number steer training would give an unproven formula power over a teenager's week.

Not measured: stress enters only through the check-in's average; soreness too. Several poor nights in a row count no more than one, although the twin's own rule (two of three nights) does react.

### Alternatives

| | Defensible | Understandable | Useful | Uncertainty | Teen wellbeing | Product |
|---|---|---|---|---|---|---|
| **A** Better percentage | Weak: any weights stay ours | Familiar, but read as a measurement | A number without an action | Hidden | A daily grade | Apple now gives one to everyone 13+ |
| **B** Words for one state | Better: no false precision | High | Little on its own | One "not enough data" state | Better; "low" is still a verdict | Plain |
| **C** Separate dimensions | Good: each with its own source | Good if few | Shows *what* differs | Per row | Good | More to read |
| **D** Trends and observations | Good, given enough days | Medium | Good over weeks, little today | Natural | Good | Little for new athletes |
| **E** Simple summary, detail below | As good as the summary | High | High | One line, more below | Depends on the words | Fits today's three depths |
| **F** Nothing combined | Strongest | – | Loses "how am I today?" | – | Safest | Removes a loved feature |
| **G** The athlete first, then signs in words | Good | High | Leads to today's plan | Named in the sentence | Best on the evidence: made-up feedback changes how people feel | New habit needed |

**Recommendation: G on top, C underneath (which is E with honest words).**

> You feel **below your usual**. Your watch agrees: an hour less sleep. *Based on your check-in and 26 nights.*
> You feel **fine**. Your watch saw a short night. That happens; your plan follows you and keeps the weights steady.

- Take the check-in before showing any reading.
- Three words, with a wide middle: *below, around, above your usual*. If the signs disagree, say so; never average.
- Name what is missing.
- No percentage. If Jacob wants to keep it: show it one level down, count the check-in no less than the heart signs, give "usual" its own band, and print what it is made of.

This reverses a decision Jacob made on 8 December ("scores are allowed"), so it is his call (D1).

## 2. Strain and training load

**What it is:** minutes × effort for today, bent to 0–10 with 10 × (1 − e^(−load ÷ 450)). It is *internal* load, how hard it felt. Weight lifted, distance and jumps are not in it.

| Case (*run*) | Strain |
|---|---|
| 60 min at 9, rated → **the same, not rated** | 7.0 Hard → **4.1 Moderate** |
| 60 min walk, not rated | 4.1 Moderate |
| 30 min heavy strength at 8 | 4.1 Moderate |
| 20 min sprints at 10 | 3.6 Moderate |
| 120 min easy ride at 3 | 5.5 Moderate |
| 90 min practice at 5 / at 7 | 6.3 / 7.5 Hard |
| 4-hour swim meet, not rated (mostly waiting) | 8.8 Very hard |

- **Sound:** minutes × effort is a well-studied method, agrees with heart-rate load in adolescents (r = 0.74 in the study we read), and works across sports. Duplicates from Health and own logs are merged.
- **Not sound:** the curve and the 450 have no source. Heavy strength equals an unrated walk. Long events count waiting time. An unrated session gets a made-up 4.
- **Across athletes** the number means nothing; **within one athlete** it is only comparable for similar sessions, rated on the same day (error about 8 % after one day, 35 % after three).
- **Unrecorded training** is invisible. "0.0" used to look like rest; B4 now says "Nothing logged". Two sessions a day add up correctly. Interrupted ones were wrong until C8.

**A28 (never compute or show a load ratio) is broken in two places:** Trends says "up 40 % on your four-week average", and the twin removes hard conditioning when a week reaches 1.5 times the average of earlier weeks.
The ratio does not predict injury in a way that supports such a line, and after a holiday the average is low, so ordinary training looks like a jump.

| Alternative | Verdict |
|---|---|
| Keep 0–10 | Same trouble as the percentage |
| Show minutes × effort (e.g. 630) | Honest, but meaningless to a 15-year-old |
| **Plain week: hours, hard sessions, games, what is not rated** | **Recommended:** "4 h 20 min · 2 hard sessions · 1 game · Tuesday not rated" |
| Compared with own similar days | Later, from about 8 rated practices: "harder than most of your practices" |
| External load (distance, tonnage, jumps) | Only inside one exercise or run, never added together |

For unrated work: one answer everywhere, "not rated", and planning on the careful side. Sudden jumps can still ease the plan with plain counts ("three hard days in five"). The exact limit needs a coach's review.

## 3. The body

**What each part shows today**

| On screen | What it really is | What it suggests |
|---|---|---|
| Dot size and strength | Sets × effort in 7 days per muscle, in three steps (below 12, below 35, above). Our own limits | "Tired here" |
| Lemon dots | The top step: from about five hard sets a week, which is ordinary training | "Warning" |
| 1–4 for Legs, Core, Upper body | **Days since the last session**: legs 3 days, upper body 2 | A measured state of the muscle |
| Faint dots | **No record. The word is literally "Rested"** (`TrainingBodyView.swift:118`) | Rested, even if nothing was logged |

*Run*, one leg session: 4 → 4 → 3 → 1 over the next days. **One easy set and ten hard sets give the same row.** So yes: ATHLE presents time since training as physiological readiness.

- The timing rules come mostly from studies with adult men. Teenage and female athletes may recover differently.
- *Compound lifts* are split with fixed shares. *One-sided work* is not told apart. *Slow lowering, new exercises and heavy eccentric work*, the usual causes of soreness, count like any set.
- *Sport* counts for legs only through runs, rides and games. A pitcher's arm or a swimmer's shoulders stay "ready" after practice.
- *Soreness* is asked for the whole body, but at the top answer the engine takes it as sore **legs**.
- An unanswered Health workout lights a guessed area.

**Recommendation.** Keep the figure: it is ATHLE's most recognisable picture. Change what it says.

1. **Name it "What you trained".** Dots are recorded work. Filled small dots mean little work; **hollow dots mean nothing recorded**.
2. **Keep words apart:** *recorded work* (dots), *what you said* (a ring with the word "sore"), *when the plan loads it again* (a day).
3. **Replace 1–4 with the plan:** "Heavy legs again from Thursday. You did 8 hard sets on Monday." That is a rule the athlete can check, not a claim about tissue.
4. **Tap a part** for the exercises behind it, and "that's not right".
5. **Slide through the days**, front and back. Later a second view by movement: squat, hinge, push, pull, carry, jump, run.
6. **A list with the same content**, for VoiceOver and for everyone who can't tell the shades apart.

Only point 5 is new screen work. Points 1 to 4 use data the phone has.
