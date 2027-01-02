# Stage 3 · Training engine and long-term development

For Dominik, Jacob and the product strategist. 2026-12-22. **First part of stage 3.** Nothing here changes the app.
Numbers marked *run* come from the app's own code with invented athletes ([experiments](../experiments/training/)). They show what the software asks for, not what a body does.

## In one page

**ATHLE is good at the next workout and the next week. It has no idea of the next year.**

1. **The weekly plan holds up.** Over two simulated years: no week without training, at least two days a week without a workout or game (practice can fall on them), and in season a loaded leg day at least every seven days.
2. **Weights rise too fast.** The rule says: two steady workouts, then a step up. In fact, after the first step one is enough. Good workouts took a lift from **20 to 40 kg in ten workouts**.
3. **They never come down.** An athlete who misses the reps gets the same weight again, however often. In our model that meant up to 38 workouts in a row of missed reps, and never one step down.
4. **It says "stalled" to athletes who succeed.** An athlete who completed every single set was told on up to 198 of 288 gym days that something had stalled.
5. **Year two is year one again.** Same number of workouts, same amount, almost the same exercises. A beginner is still a beginner after two years.
6. **The season happens once.** After its last day the app stays in the off-season until someone types in new dates.
7. **Part of this was already decided, but never built.** Your own research ([rules 11 to 14](../../GYM-ALGORITHM-RESEARCH.md)) describes the two workouts, stepping down after missed reps, and limiting how big a step may be.

**Recommendation:** first fix the double counting (T13). Then make progression honest in both directions (T1 to T4), then give training a year (T5 to T7). A youth strength coach should judge everything after T13 before it is built.

## What works and should stay

| | Seen (*run*) |
|---|---|
| Gym bends around the sport | Three gym days off-season, two in season, short primers before games |
| Strength is kept in season | 18 loaded leg days in 17 weeks, never more than 7 days apart |
| Rest | At least two days a week without a workout or game |
| Main lifts stay, small ones change | The big four or five return all year |
| No step up after illness, pain, breaks, short sleep | Stage 1B and [1C](../03-safety-gate.md) |
| New lifters don't go up without saying how it felt | Works as designed, but see T2 |

## What we found

| ID | What the athlete gets | Cause | How sure |
|---|---|---|---|
| **T13** | One step up at almost every good workout: 20 → 40 kg in ten | The first good workout at the new weight is counted together with the last one at the old weight. Nothing checks that both used the same weight | Certain (*run*). From sign-up level "some experience"; new lifters must rate both workouts |
| **T1** | Misses the reps, gets the same weight again, week after week | `ProgressionEngine.next` can raise, hold, or lighten for one planned easy week. It has no step down | Certain (*run*) |
| **T2** | A new lifter who never rates workouts reads "One more steady session, then a step up", forever. The step never comes | Without ratings a beginner's weight is never raised, which is right. The sentence promises otherwise | Certain (*run*) |
| **T3** | From 7.5 to 10 kg in one step: a third more. From 80 to 82.5: 3 % | The step is always 2.5 kg. Our own research says at most 5 % for youth | Certain |
| **T4** | "Legs stalled, new angle on it" while every set was completed | "Stalled" means no new best in three workouts. ATHLE itself often holds the weight that long | Certain that it happens. How often is not: 15 to 198 of about 288 gym days, partly because our simulated athlete can't add bodyweight reps |
| **T5** | After two years still "new to lifting": the same 6 loaded lifts, 16 working sets a week | The level comes from one answer at sign-up. Nobody asks again, although it says "less than 6 months" | Certain (*run*) |
| **T6** | The second season never starts | One start and one end date (C6) | Certain (*run*) |
| **T7** | Nothing builds from year to year | No plan longer than two weeks; the four-week blocks have no aim and no look back | Certain (*run*) |
| **T8** | The rule would ask for a goblet squat of 197.5 kg | No link between lift and equipment: when a hand-held weight gets too heavy, no change to a barbell is offered | Certain for the rule. Nobody would really lift it |
| **T9** | An easier week every fifth week, also right after a holiday | Counted from the sign-up date, not from training done | Read in the code |
| **T10** | Volleyball and track at once: only one counts | One active sport gives season, position and phase | Read in the code |
| **T11** | In a very long run, one easy week was cut twice | Two reductions met on day 590 | Seen once in eight simulated years |
| **T12** | – | The simulator's athletes never trigger 17 of 71 planning reasons, dry-land days and very tired arms among them. 14 are named in ordinary tests. **Three are in neither**: "something hurt" in the reflection, the twin's speed focus, and the cap on landings | Certain (*run*) |

### T1 in numbers (*run*)

One lift, two workouts a week, 3 × 8, one year. Strength in the model grows 30 % and slows down. Middle values of 200 invented athletes, squat, "some experience":

| First weight | Rates workouts? | Workouts with missed reps, of 104 | Longest run of misses | Steps down |
|---|---|---|---|---|
| About right | Yes | 31 | 5 | **0** |
| About right | Never | **78** | 17 | **0** |
| Too heavy | Yes | 64 | 38 | **0** |
| Too heavy | Never | 91 | 38 | **0** |

Two lessons. **Rating helps a lot**: without a rating ATHLE assumes "fine" and climbs until the reps fail, although it promises never to train to failure.
And **nobody is caught when it was too much.** A real athlete would lower the weight alone, and ATHLE would then follow. It never suggests it. After a stall it changes the exercise, which hides the problem rather than solving it.

### T5 and T7 in numbers (*run*)

| Athlete | Working sets a week, off-season, year 1 → 2 | Same exercises a year later |
|---|---|---|
| Beginner, 14 | 16 → 16 | 40 of 43 |
| Some experience, 16 | 44 → 47 | 73 of 81 |
| Experienced, 17 | 53 → 53 | 85 of 91 |

Repeating exercises is not bad in itself. What is missing is a reason: nothing says what this year is for, or what the last one showed.

## What long-term development could look like

Four questions, each answered once at the right moment. No scores, no levels to unlock.

| Time | The question | What ATHLE does with it |
|---|---|---|
| **Workout** | Was that weight right? | Up, stay **or down**, and says why |
| **Block**, about four weeks | What is this for? What happened? | One purpose in a sentence. At the end: planned, done, what changes next |
| **Season** | When does it start and end, what matters most? | Asks for the next dates when a season ends |
| **Year** | What can I do now that I couldn't? Am I still a beginner? | Asks again about experience, from what was really logged. **The athlete decides**, never the app alone |

**Example, end of a block:**
> You planned 11 workouts and did 9. Your squat went from 40 to 50 kg with reps to spare. The two you missed were Thursdays. Next four weeks: keep strength while the games start. Plan without Thursdays?

It fits "develop independence": the athlete slowly learns to answer these questions alone.

### Options

| | For | Against |
|---|---|---|
| A · Correct progression only (T1–T4) | Small, helps every athlete at once | Year two stays year one |
| **B · A, then blocks and seasons with a purpose, step by step** | Uses what exists; each step is useful alone | Needs the [one list of facts](../stage-2/09-founder-report.md#8-the-proposed-athlete-architecture) and tapers from a coach |
| C · A full yearly planner | Looks impressive | Promises a certainty nobody has; school and team plans change weekly |

**We recommend B.**

## What research says

[49 studies, all looked up again](01-evidence.md). Most are small or about adults; few follow teenagers for years.

| Question | What is known | For ATHLE |
|---|---|---|
| Are there "windows" that close? | **No good evidence.** Young people improve at every stage | Never tell an athlete they missed something |
| Should we estimate maturity? | The usual formulas matched **none** of 17 young footballers | Don't. At most ask, voluntarily, about recent growth |
| How fast does strength grow? | Academy rugby players: squat +22.5 % from under 16 to 17, +4.8 % from under 18 to 19, with big differences | The same step in year one and year four doesn't fit. Slower progress is normal, not a stall |
| An easier week every fifth week? | Coaches do it. **We found no study showing it helps.** A full week off cost a little strength in one study with adults | Tie it to games, exams and hard weeks, and stop explaining a benefit nobody has shown |
| Which kind of plan is best? | Some planning beats none, for strength. In 47 teenage players two kinds did equally well | A purpose matters more than a clever scheme |
| One sport all year? | Goes with more injuries in most studies, not all | Show time off as a normal part of the year. No personal risk number |
| What keeps young people in sport? | Feeling capable, belonging, having a say (7,110 Danish athletes). Pressure goes with dropping out | Free editing, honest reasons and no guilt are the right path |

Not found: a tested step size, a tested weekly limit of sets for teenagers, or long-term data for girls and ordinary school athletes. **Our 12, 14 and 18 sets are our own judgement.**

## Decisions

| # | Question | We recommend | Who |
|---|---|---|---|
| **L0** | Must both steady workouts be at the **same weight**? | **Yes, first of all.** It is what the app's own sentence and your research say. It makes ATHLE more careful, never bolder | Jacob |
| L1 | May ATHLE suggest a lighter weight after missed reps? How soon, how much? | Yes. Your research names 10 % after three workouts without progress, marked there as our own estimate: a coach should confirm | Jacob, youth strength coach |
| L2 | Unrated workouts: may the weight rise? | Hold it, and ask for the rating. Beginners already work this way | Jacob |
| L3 | Smaller steps for light weights | Yes, limited in percent as your research says, where the equipment allows | Jacob, coach |
| L4 | "Stalled" | Say it only after missed reps, not after weeks ATHLE held the weight | Dominik |
| L5 | Ask about experience again | Once, after about six months of logged training | Dominik |
| L6 | Ask for the next season when one ends | Yes | Dominik |
| L7 | Two sports or teams at once | Not yet. First count the practice of both | Both |

T2 is a wrong promise in one sentence. It needs no decision and is the next small correction.

L0 to L3 change how training progresses, so they wait for approval, as you asked.

## What was not looked at yet

- Speed, jumps and conditioning over a year, girls and boys, growth, return after long injuries
- Whether coaches would call these plans good. **No simulation can answer that**
- The 54 other planning reasons: does each one's fault get noticed?

## Next in stage 3

1. Simulated athletes for the 17 reasons nobody reaches, then break each rule on purpose.
2. Four years with changing seasons, exams, missed weeks and an honest strength model.
3. Five typical weeks and one block, printed for a youth strength coach to judge.
