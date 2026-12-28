# Stage 3B · The athlete over years, seasons and competitions

A proposal. Nothing here is built or collected.

## The athlete ATHLE should know

Today "experience" is one answer from sign-up. It decides the exercises, the sets, the weights' rules and the number of gym days, and nobody asks again.

| Way to know experience | For | Against |
|---|---|---|
| A setting (today) | Simple, the athlete's own word | Out of date after months; changes everything at once |
| Reviewed from time to time | Stays true, a conversation | One more question |
| From what was logged, **per exercise** | "You've squatted 40 times" is a fact | Many reps are not good reps |
| **Together (recommended)** | The log says what is familiar, the athlete says what they are | Needs one clear screen |

**Rules**

1. Time alone never promotes anyone. Six months in the app is not six months of training.
2. ATHLE may **suggest**, with the facts. The athlete says yes, no or later.
3. A new level comes in over weeks, never overnight. How fast is for a coach (J4).
4. **No guess at growth or maturity** from looks, height, weight or age. The usual formulas place early and late developers wrongly.
5. Unknown stays unknown. No invented values.

### What belongs in it

| Part | Where it comes from | Asked when | Today |
|---|---|---|---|
| Training history | Finished workouts | Never | There, not summed up |
| How well an exercise is known | Times done, recently or long ago | Never | Missing |
| Experience overall | The athlete | At the start; again when the log suggests it | Only at the start |
| Sport, position, second sport | The athlete | When it changes | One active sport |
| Goal | The athlete | At the start of a season or block | Saved, never reviewed |
| Level (school, club, national) | The athlete, optional | Once per season | Missing |
| Who leads the training | "My coach plans the gym / we share / I do" | Once per season | Only "trains under a coach" |
| Place and equipment | The athlete | When it changes | There |
| What matters this season | One or two main events | When dates are entered | Missing |
| Interruptions | Illness, pain, breaks, exams, already told | Never twice | Scattered |

### How it feels

> **What ATHLE goes by**
> Some experience · *you said so in September*
> Knows well: squat, row, push-up · New: hinge
> Basketball, main events 14 March and 2 May
> The school coach plans the gym on Tuesdays
> *Something not right? Tap a line to change it.*

One screen in Me, in sentences. Every line says **where it comes from**, can be corrected with a tap, and shows what the correction would change **before** saving. No yearly questionnaire: a question appears only when its answer
would change the plan (season over → "When does the next one start?").

It should use the [one list of facts](../stage-2/09-founder-report.md#8-the-proposed-athlete-architecture) from stage 2, not a second store. It stays the athlete's, never visible to coaches or parents.

## The season

| Problem | Cause | Proposal |
|---|---|---|
| No second season | One start and one end date | A list of seasons. When one ends: "Same again next year?" with the dates moved on, **confirmed by the athlete** |
| Dates never confirmed | Prefilled at sign-up (A1) | Prefilled dates count as a guess until confirmed |
| Two sports overlap | One active sport | Practice of both counts first (L7). Two full seasons later |
| Off-season is one long block | Only phases | Rest first, then build, then prepare; how long is for a coach |
| Goals disappear | No review | At the season's end: keep, change, or done |

## Competitions

### Why the same calendar gives half the training

1. The app knows three kinds: game, tournament, meet. The sport's normal event ("race", "match") is stored as *game*.
2. **Only tournaments and meets** count as a "key event".
3. If one is 1 to 10 days away, every strength exercise loses half its sets, and hard conditioning is off.
4. A swimmer whose meets are entered as "meet" every week is therefore always within ten days of one.

Our own research note says *weekly games don't need a taper, a main event does*. The code uses the **word** for that, because it has nothing better. **A word can't carry importance.** The calendar import makes it worse:
the same race is "race" when typed and "MEET" when the school calendar says so.

### Proposal

| The athlete says | Example | What it could change (amounts: coach) |
|---|---|---|
| **Normal** (default for everything) | Friday game, dual meet | Fresh legs the day before, as today. No taper |
| **Matters** | Rival, qualifier | An easier last day or two |
| **Main event**, one to three a season | State meet, final | A real taper. Only here |

- **From–to dates** for tournaments and camps (C4). Between two days of one event: no gym.
- A **camp** is training, not competition: no extra gym by default.
- **Travel** belongs to the event ("away, no gym").
- Until this exists, "meet" and "game" should be **treated alike when they come weekly**. That changes training: decision J1.

### Develop, prepare, hold

The engine already has these intentions, but never says them. Each week should carry one word the athlete can read: **Build · Prepare · Compete · Recover**. It explains why nothing goes up in January.

## From today to years

| Horizon | Question | Today | Proposal |
|---|---|---|---|
| Today | What now? | Good | Keep |
| 7 days | Does it fit my week? | Good | Keep |
| 4 weeks | What is this for? | Hidden in the exercise choice | One sentence at the start, a look back at the end |
| 12 weeks | Am I on my way to the main event? | Missing | Build, prepare, compete, with dates |
| Season | When does what matter? | One pair of dates | List of seasons, one to three main events |
| Years | What can I do now that I couldn't? | Missing | A yearly look back in the athlete's own facts |

| Kind of plan | For | Against | Fits |
|---|---|---|---|
| Fixed for 12 weeks | Clear, easy to print | Broken by the first illness | Hardly any teenager |
| Rolling (today) | Always fits | No direction | Weeks full of school and games |
| Adaptive on data | Follows the athlete | Needs steady data most don't give | Few, later |
| **Hybrid (recommended)** | A purpose for 4 to 12 weeks, days stay flexible | Must be allowed to miss the plan without guilt | Most |

**When the team's coach plans the gym**, ATHLE steps back: it shows that day as the coach's, builds nothing on top, and offers what is missing (mobility, shoulder or hamstring care, learning). It never comments on the coach's plan.
