# Evidence index

Part 10. Where everything stands, in one place. The [finding register](../finding-register.md) stays the detailed list; this page sorts it by **what kind of certainty we have and who is next**.

## Confirmed faults still open

Seen happening, or computed with the app's own code.

| Theme | IDs | Who is next |
|---|---|---|
| Two screens, two answers for the same day | N9, D-list in [stage 2](../stage-2/02-decision-architecture.md) | Today's facts ([architecture](04-architecture.md)) |
| A reason is shown, nothing changed | H1, H2 | Jacob's card and our comparison |
| Time told isn't the time planned | N10, T17 | Small engine correction, then simulator |
| The past deletes the future; gym days depend on the game's weekday | N11, N13 | Small corrections |
| Events have one day, no end, no importance | C4, C5, S6 list | [Stage 6](../stage-6/README.md), J6 |
| Only one sport counts | T10 | After events |
| Jumps on two days in a row | T16 = N20 | J3 |
| One-sided exercises don't say so | C9, T15 | Content work |
| Large text breaks pages, half-translated sentences | X1, X7, X12 | Jacob's redesign |
| Campus questions can be guessed | K-1, K-2 | [Pilot](../campus-pilot/README.md) |
| Backup loses or exposes some values | N17, N21, `revisionSeen` (#25) | Jacob, server |

## Corrected on our branch, waiting for review and master

A1 to A8 (A1, A2, A5 partly), B1 to B5, B7 to B9, C3, C8, C10, N1 to N7, N22, N23, T1 (partly), T4, T6, T13, X3, X4. **None of this has reached a tester.** Jacob's session reviewed the safety part: right approach, fixes S1 to S5 required.

## Uncertain: we can't tell yet

| Question | Why open | What would settle it |
|---|---|---|
| Are lighter weeks cut twice (T11)? | Simulator alarms, cause unknown | A fairer long-run check |
| 17 planning reasons no invented athlete reached (T12) | Too few athletes | More scenarios |
| Do patterns in the Twin repeat (N16)? | Half of random athletes see one | Weeks 1 to 8 against 9 to 16 |
| Which fact wins when two disagree | No rule | Dominik and Jacob, D4 |
| How often is each feature used? | No use data, on purpose | Ask testers |

## Needs a professional

| Who | Topic | Prepared |
|---|---|---|
| Youth strength coach | Stepping down, weekly amounts, new levels, taper, weekly meets, light restart after a break | [Short package](../stage-3b/coach-review-short.md) |
| Physician or athletic trainer | Return after pain and illness, all emergency wording, head injury on game day | [Safety coverage](../stage-3b/08-safety-coverage.md) |
| Teacher or sport psychologist | Campus questions, pilot | [Package](../campus-pilot/reviewer-package.md) |
| Psychologist for teenagers | Daily body numbers from age 13 | Question only (D1) |
| Data protection lawyer | Minors, export, readable health facts already on the server | [Handover](../04-privacy-handover.md) |
| Native speakers | Pain and emergency text, six languages | Lists exist |

**An AI's research or passing tests replace none of them.**

## Needs a real device

Phone in a gym with sweaty hands, music on · VoiceOver and largest text · real Watch, both directions · flight mode · closing the app mid-workout · notification timing across time zones · an old iPhone's speed.

## Needs athletes

Everything about understanding, trust, first 90 seconds, Home, "You said → we changed", the word "Twin". [Test kit](../usability-test/README.md).

## What depends on what

| Before | must come |
|---|---|
| Any new Twin screen, "based on" line | Today's facts |
| Taper by importance, tournaments, season planning | Events with an end and importance (stored data on phone, server, Watch, old versions) |
| Stored Campus answers | Better questions, then privacy, deletion and sync (#24, #22, #34, #12) |
| New training amounts | The coach |
| New Home on master | Jacob's branch reviewed, our corrections first (his own order on [issue 40](https://github.com/jado-op/athle/issues/40)) |
| Next tester build | Green checks, independent review, lock |

## Jacob's work: don't duplicate

`claude/ux-fixes` (238 commits, last seen 23 December, paused until 28 December): Home card, word tab bar, short setup, first workout, a new Tell reader, large text, corrections S1 to S5. His `ux-audit` branch holds the walk-through. We write to neither.

## Where our own stages contradicted each other

| Earlier | Later | Now |
|---|---|---|
| Stage 4: "You said → we changed" can use the reasons the app already has | Stage 7: a reason isn't proof; 174 of 2,436 were empty | **Compare two plans.** Stage 4 corrected by this |
| Campus assessment of 21 December: store answers next | Stage 5: the questions measure little | **Questions first** (K1) |
| Stage 5 and pilot: fix length, position and giveaway words | Blind test: readers without the question still found most answers | **Automatic checks aren't enough.** A blind reading belongs to every new question |
| Stage 2: the Twin explains the plan. Jacob's branch: the page becomes "Body". U4: whole development | – | Explaining the plan moves to **Home and Workout**. The Twin shows **development**. Its name is tested with athletes. "Body" would be too narrow if U4 stays |
| Stage 2: remove Recovery %, Strain. P3: allowed by Jacob | – | **Still open (D1, D2).** Until decided: hide what isn't known, never let it look like the reason for the plan |
| Stage 2: one `DayFacts`. Jacob built another with the same name | – | One, grown from his |
| Stage 3B, concept C: a personal notebook of choices | "No new learning evidence before privacy" | C waits. A and B don't need it |
| Stage 1: setup should ask more (experience, practice) | First 100 days: ask less | Both: ask what decides today, move or drop the rest |
| "N5 is complete" | Jacob's review found tests without a gate | Partly, S1 to S5 open |
| Earlier competitor report: the teen niche looks open | December search: APXR, AthWay, GymPact, Volt | Age and sport aren't the difference. Listening and explaining could be |

## Decisions already made

P1 to P7, E1 to E4, R1, C1 in the [decision register](../../DECISIONS.md). D1 to D5 of 25 December are P5, U1 to U5 are P6, K1 to K5 are P7. *Careful: "D1" to "D10" in stage 2 are older, different questions and are still open.*
