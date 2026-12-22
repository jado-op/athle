# Stage 2 · What ATHLE knows, and what the Twin should become

For Dominik and Jacob, 2026-12-22. **Reading this for a decision? Start with the [founder report](09-founder-report.md).** Baseline master `a17ef04`. Nothing here is on master, in a build or on the server.

## In one page

**ATHLE's decision making is better than its self-description.** One function decides each day's workout; pain and head injury come first; the athlete is only compared with themselves. The trouble sits on both sides of it:
facts are gathered in several places that can disagree, and results are shown with more certainty than they have.

1. **Recovery % should not stay as it is.** An athlete who slept three hours less and feels awful can read "68 %, Recovered". A perfectly usual day reads "Moderate". We found no validation of any such score in teenagers.
2. **Strain and muscle readiness describe records, not the body.** Unrated training gets an invented effort. One easy set and ten hard sets give the same muscle score. No record is called "Rested".
3. **Personal patterns are mixed.** On data without any relation, 219 of 400 invented athletes saw at least one pattern within half a year. The famous one, "your best games", found a strong real link in only 23 of 400.
4. **Most contradictions have one cause:** no shared list of today's facts. We found 31 questions that the app can answer in more than one way.
5. **The space nobody fills** in the products we compared: a team athlete's week with practice, games and exams, and an honest receipt when the plan changes.

**Recommendation:** make the Twin the place where an athlete sees *why* the plan looks as it does and can correct the facts behind it. First build the shared facts, then the page.
Replace the scores with plain words and named sources. [Try the four concepts](twin-concepts/index.html).

**Not proven here:** that any of this makes athletes better, safer or happier. That needs athletes, and professionals.

## Where to find the twenty deliverables

| # | Deliverable | Where |
|---|---|---|
| 1 | Executive summary | This page |
| 2 | Athlete-model inventory | [01](01-athlete-model.md) |
| 3, 4 | Decision architecture, contradiction register | [02](02-decision-architecture.md) |
| 5, 6, 7 | Recovery with experiments, load, body | [03](03-recovery-load-muscles.md) |
| 8, 9, 12 | Patterns, time, missing data | [04](04-patterns-and-time.md) |
| 10 | Tell benchmark | [tell/](tell/README.md) |
| 11 | Evidence, competitors | [07](07-evidence-register.md), [08](08-competitors.md) |
| 13 | Twin concepts | [05](05-twin-concepts.md), [prototype](twin-concepts/index.html) |
| 14–20 | Architecture, improvements, features, dependencies, reviews, experiments, decisions | Below |

## What ATHLE currently claims to know that it cannot reliably know.

| Claim | Why not | Honest version |
|---|---|---|
| "Your recovery is 72 %" | Unvalidated mix; the same number stands for opposite days | "Around your usual. You said you feel good." |
| "Recovered", with a usual day at 66 % | Borrowed limits | Below, around, above *your* usual |
| "Legs 1, ready" | Counts days since a logged session | "Heavy legs again from Thursday" |
| "Rested" on a part without a record | Not logged is not rested | "Nothing recorded" |
| "Strain 4.1" for an unrated hour | The effort is invented | "60 min, not rated" |
| "Training load up 40 %" | A ratio our own rule forbids; alarms after a holiday | "Three hard days in five" |
| "On active days you fall asleep earlier" | Appears by chance for almost half the athletes over half a year | Remove |
| "After short nights you rated practice lower" | One in eight sees it by chance | "So far, in 20 practices …" |
| "It goes with playing well", from 10 games | Too few games | "Too early to be sure" |
| "The exercise that measurably lowers" injury | Proven for some sports and ages only | "Used to help prevent …" |
| "Block", "as your training age grows" | No such planning exists | Leave out until it does |
| "You said" for a preset or copied answer | Corrected for effort and experience, still open for the Watch check-in | Say it only when they did |

## What ATHLE could know responsibly that it does not use today.

Already on the phone, without a new permission. Full list in [01](01-athlete-model.md).

| Could know | Use |
|---|---|
| Which exercises get swapped again and again | "Use split squats from now on?" |
| Which weekday never works | "Plan without Thursdays?" |
| How long workouts really take | Plans that fit |
| Months of logged training | "Is 'some experience' still right?" |
| Tired muscles told after practice | Spare them, or stop asking |
| Minutes played | "Three games in eight days", without a warning about injury |
| Whether the watch was worn | "No sleep recorded since Sunday" |
| Where each value came from | "You said", "your watch", "your schedule" |
| This season against the last | The athlete's own story, declines included |

Not even if possible: illness hints, injury risk, result predictions, conclusions about the menstrual cycle, comparison with others.

## Recommended architecture

```
what was told, measured, scheduled  →  today's facts, each with its source  →  one decision  →  every screen
                                                    ↑                                 ↓
                                              corrections  ←  "why, what changed, what is not known"
```

| Option | For | Against |
|---|---|---|
| Keep it and add tests | Quick | Contradictions stay until each is found |
| **One set of facts per day (`DayFacts`), no new database** | Same answer everywhere; safety facts can't be skipped; corrections and "what if" become possible | Several weeks of careful moving, screen by screen |
| Store every event and replay | Full history | Large, makes real deletion harder, solves a problem ATHLE doesn't have |

The option in the middle, starting with the tests of the first. Same recommendation from both investigations, which looked at it independently ([01](01-athlete-model.md) calls it a snapshot, [02](02-decision-architecture.md) `DayFacts`).

## Proposed improvements, in order

| Step | What the athlete notices | Depends on |
|---|---|---|
| 0 | The corrections of stage 1B | Independent review, a green Xcode run, the server for new exercise tags |
| 1 | Ill means no training on *any* screen (N5). No heavier weights on an area easing back in (N6) | [Corrected on this branch](../03-safety-gate.md), awaiting review |
| 2 | Plain words for load, body and missing data; the two ratio lines and the "active days" line go | D1, D2 |
| 3 | Every screen agrees about today | D4 |
| 4 | The Twin explains the plan and takes corrections | Step 3, D3 |
| 5 | Tell with controls, undo and follow-ups | D6 |
| 6 | Tournaments, events that matter, blocks with a purpose, next season | D8 |
| 7 | Body timeline, "what if" | Steps 3 and 6 |

## Preserve, simplify, replace, remove

| Preserve | Simplify | Replace | Remove |
|---|---|---|---|
| One decision per day · pain and head paths · comparison only with oneself · "still learning" · confirm before Tell changes anything · offline logging · use without an account · the dotted body and calm voice | Three boxes of rotating changes · patterns to a few questions · explanations into one receipt · questions nobody uses | Recovery % → words and signs · Strain → a plain week · muscle 1–4 → the plan's next day · preset values → "not known" | Ratio lines · "active days and sleep" · "Rested" without a record · steps ticked by a timer |

## Engineering dependencies

- [#24](../issue-24/PROPOSAL.md) comes before any move of Twin deletion. **Delete Twin has the same weakness as the Campus reset.** It also had a fault of its own, corrected here (N1).
- The backup drops some values (N17), `revisionSeen` among them. Fix it before storing sources for each value.
- New exercise tags and any cleaning of readable health facts on the server need the server session.
- `DayFacts` needs the simulator to use the app's own code instead of its copy.
- Tournaments need a new stored field on phone and server, readable for older builds.
- Campus: [#22, #34, #12](https://github.com/jado-op/athle/issues/39) wait for their independent reviews.

## Professional review needed

| Who | About |
|---|---|
| Sports physician or paediatrician | Return after pain and illness; when to send someone to a doctor |
| Youth strength coach | Restart after a break, load limits without supervision, tapers, rest days |
| Adolescent psychologist | Daily readings from age 13; when to switch them off |
| Statistician | When a pattern may be shown |
| Data protection lawyer | Health facts of minors, export, what is on the server now |
| Native speakers | Pain and emergency sentences in six languages |

## Validation experiments

| Question | How | We are wrong if |
|---|---|---|
| Do athletes understand why the plan changed? | 5 to 8 athletes, one changed day, "what changed and why?" without help | Most can't say it |
| Words or percentage? | Both shown to different athletes; what would you do today? How do you feel about it? | Words leave them less sure what to do |
| Does a reading change how they feel? | Check-in before and after seeing it, one week each | No difference: then the order doesn't matter |
| Do all screens agree? | 12 days × every reader, automatic | – |
| Are patterns repeatable? | Shown in weeks 1–8, checked in weeks 9–16 | Most don't hold: show fewer |
| Does Tell work for real people? | Sentences from a few athletes who have never seen it, with consent, nothing sent anywhere | Any safety sentence without an answer |

Under 18 only with a parent's consent. These tests show understanding and trust, not better performance.

## Decisions

| # | Question | We recommend | Who |
|---|---|---|---|
| D1 | Recovery % | Check-in first, then words and signs. This changes Jacob's decision of 8 December | Jacob, with Dominik |
| D2 | Strain, load comparisons, unrated training | A plain week, no ratios, one "not rated" | Jacob (his rule A28) |
| D3 | Direction of the Twin | Concept 3, in the language of 1, with the body of 2. Try 4 with a few athletes | Both |
| D4 | Shared facts before new Twin screens | Yes | Both; Claude does the work |
| D5 | Existing athletes never asked about experience | Ask once, keep today's plan until they answer | Dominik |
| D6 | Controls inside Tell | Yes, six: practice, game, time, place, body, away | Jacob |
| D7 | "Building your plan" ticks | Name only real steps | Jacob |
| D8 | End date and importance for competitions; next season; blocks | Yes, after D4 | Both, coach for tapers |
| D9 | Questions whose answers nobody uses | Remove gender, devices and tired muscles, or use them. Injury history: ask a professional first | Dominik |
| D10 | [#24](../issue-24/PROPOSAL.md), and Delete Twin after it | As proposed | Jacob |

## Limits

- The app was read and its engine run. Its screens were not used on a phone in this stage.
- Experiments use invented athletes. They show how the software behaves.
- The research is a targeted check, not a systematic review. Three sources were read only second-hand; much of the evidence comes from adults.
- Some competitors' pages could not be opened. Absence in our notes is not proof of absence.
- Fixes and tests were written by the same author. That is not an independent review.
