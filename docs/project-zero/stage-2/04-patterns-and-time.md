# Stage 2 · 04 — Personal patterns, missing data, time

## 1. Can ATHLE tell a pattern from a coincidence?

**Experiment** (*run*, app's own code): 400 invented athletes, 26 weeks, daily check-ins, a game and three practices a week. In the first group **nothing is related to anything**, so every
pattern is a coincidence. In the second, an hour of sleep is worth 0.6 points in how games and practices are rated, a strong link. ATHLE looks every second week.
Reproduce: [`experiments/twin/`](../experiments/twin/), [results](../experiments/twin/results.txt).

| Line | Pure coincidence: shown at some point | Real link: shown at some point |
|---|---|---|
| "Your best games came after more sleep" | 1 of 400 | **23 of 400** |
| Best games with soreness, nerves, practice, legs | 0–1 of 400 each | – |
| "After short nights you rated practice lower" | 49 of 400 | 360 of 400 |
| "On active days you fall asleep earlier / later" | **189 of 400** | (no link simulated) |
| Any of these | **219 of 400** | 380 of 400 |

1. **"Best games" is honest and nearly blind.** It practically never invents something, but a strong real link reaches 23 of 400 athletes in half a year. "Still learning: 4 of 10 games" promises an answer most will never get.
2. **"Active days and sleep" is close to a coin toss over a season.** At any one look 30 of 400 see it; because ATHLE looks again and again, almost half do at some time. It should go, or need far more.
3. **"Short nights and practice" is the useful one.** Finds the real link in nine of ten, but one in eight sees it by chance.
4. **Lines disappear silently.** 49 saw the practice line at some point, 3 still in the last week. Nobody tells the athlete it no longer holds.

Real athletes answer less often and their days are related to each other, which usually makes false patterns *more* likely. These counts are a lower limit, not a forecast.

**What is told apart today**

| Question | Today |
|---|---|
| Passing fluctuation | Yes for heart and sleep (two nights, three-day means) |
| Repeating association | Partly: two halves must agree |
| Stable personal tendency | No. "Held twice" is treated as knowledge |
| A changed normal | No. A 28-day median slides along: a slowly worsening sleep becomes "usual" |
| Not enough evidence | Yes, done well ("still learning"), better than the products we compared |
| Exams, travel, illness | Left out for sleep and practice only |
| Season phase, new coach, new watch | Only the watch |

**Proposed life of an observation**

| Stage | Needs | Words |
|---|---|---|
| Nothing yet | – | Say nothing. No countdown for things that rarely come |
| Seen so far | Holds in both halves | "So far, in 12 practices …" |
| Seen again | Holds in *new* data after it was first noticed | "This has held for two months" |
| Retired | Fails in new data, 8 weeks without data, or a new season or watch | **"This no longer holds"**, once |
| Corrected | The athlete says it is wrong | Gone, and out of the plan. Not offered again from the same data |

Also: test a small number of questions, better **chosen by the athlete**, count how often we look, and never let an association change a plan by itself. The thresholds need a statistician.
Leg recovery (4 cases) is the only personal pattern that changes training. It can only add rest, which makes an error cheap, so it may stay.

## 2. Missing data and uncertainty

One vocabulary for the whole app:

| Origin | Example | May steer training? |
|---|---|---|
| **You said** | "Legs heavy, 7:12" | Yes, first |
| **Measured** | "6 h 50 min, your watch" | Only to make a day easier |
| **From your schedule** | "Practice at 17:00" | Yes, until you say otherwise |
| **Worked out** | "Heavy legs again Thursday" | Yes, with the rule one tap away |
| **Assumed** | "A normal practice, 90 minutes" | Only on the careful side, always named |
| **Not known** | "Nothing recorded Sunday" | Never read as zero, rested or fine |

Rules:

1. Unknown is its own value, in storage and on screen.
2. Every reading carries its origin and age. Old readings leave: a night after one day, a check-in after the same day.
3. Missing data never raises load and never improves a reading.
4. When sources disagree, show both. The athlete's word wins for feelings. For sleep, ask once.
5. Ask only if the answer can change something today. Otherwise live with not knowing.
6. No confidence percentages. Say what is missing.

| Situation | Today | Should say |
|---|---|---|
| No watch for three nights | The number continues from what is left | "No sleep recorded since Sunday" |
| Game not logged | Week looks light | "Saturday's game isn't counted yet" |
| Practice not rated | 4, 5 or 90 minutes, by screen | "Practice, not rated" |
| New watch | 14 quiet days | "Learning your usual on this watch: 5 of 14 nights" |

## 3. Time

| Horizon | What really exists | Only looks like it |
|---|---|---|
| Today, last 24 h | Strong | – |
| This and next week | One plan, rebuilt when facts change | Next week can look like a promise |
| Four weeks | Own usuals, fixed main lifts | "Block": changes on calendar dates, has no goal and no review |
| Competition | Two days around a game; ten before a meet or tournament | One date only, no importance |
| Season phase | Four phases from two dates | What a phase is *for* is never shown |
| Several seasons | – | The season review changes nothing |
| Long term | – | "More as your training age grows" |

**A small coherent system**, each level answering one question:

| Level | Holds | Changes when |
|---|---|---|
| Season | Start, end, two or three events that matter (with an end date) | The athlete edits it; asked once when a season ends |
| Block, about 4 weeks | One purpose in a sentence: "Keep strength while you play twice a week" | Phase or event changes |
| Week | Practices and games fixed, gym bends | Any fact changes; a receipt says what moved |
| Day | One decision | The athlete's word |

At the end of a block: what was planned, what happened, what the next one does differently. In facts, without a grade.

**What-if.** The planner is a pure function, so "What if the game moves to Sunday?" can run on a copy of the facts and show both weeks. That answers with *plans*, not with predictions of recovery, injury or performance.
It needs the shared facts first (`DayFacts`, [02](02-decision-architecture.md)); Edit week already does a small version.
