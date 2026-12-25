# Project Zero, stage 3B · Long-term athlete development

For Dominik, Jacob and the product strategist. 2026-12-23. Everything about athletes is **simulated**. Nothing is on master, in a build or on a server.

## The answer in one page

**Can ATHLE accompany an athlete for four years? Its days and weeks can. Its years can't yet.** We ran 12 invented athletes through four years with the app's real engine, 96 times.

**What holds:** training bends around games, exams, holidays and illness. No main rule on pain, illness or head injury was broken in almost 140,000 simulated days.

**What doesn't:**

1. **ATHLE hardly ever steps back.** 9,108 times a lift with missed reps came up again in a normal week. It asked for less 29 times.
2. **The second season doesn't exist** until someone types it in. Without it, one lifter trained 60 instead of 43 strength sets a week, through his competitions.
3. **One word halves the training.** The same weekly calendar gives 12 strength sets as "games" and 6 as "meets".
4. **One tap doubles it.** "Some experience" instead of "new" more than doubles the sets from the next day.
5. **"30 minutes" is ignored** on gym days.
6. **Jump days can follow each other**: the app overlooks 50 of its 60 landing exercises when it looks back.

**Corrected in this stage:** weights now rise only after two good workouts **at the same weight** (T13), as intended. 20 kg used to become 35 in eight workouts, now 27.5. iPhone tests are green; it waits for review and Jacob's yes.

**We recommend: "A with a voice, then B".** First honest progression that asks *why* when something fails. Then a year with a shape: Build, Prepare, Compete, Recover. A youth strength coach judges all amounts first. No study we found tells us what to do after failed reps, so nobody should pretend it does.

## The sixteen deliverables

| | |
|---|---|
| 1 Executive summary · 13 Recommendation · 14, 15 Decisions · 16 Preserve to remove | This page |
| 2 Method · 3 Results · 4 Timelines · 9 App and simulator | [Four invented years](02-four-years.md), with 8 charts |
| 5 Progression and regression | [Report](03-progression.md) and [the corrected weight rule](01-weight-progression.md) |
| 6 Defects | [Register](../finding-register.md#stage-3-and-3b), below in short |
| 7 Athlete model · 8 Seasons and competitions | [Proposal](04-athlete-and-season.md) |
| 10 Evidence | [Assessment](05-evidence.md) |
| 11 Review by a professional | [Package for a coach](06-coach-review.md), readable without the app |
| 12 Three concepts | [Concepts](07-three-concepts.md), one athlete, one season |
| Safety follow-up | [Coverage and what is open](08-safety-coverage.md) |

## Decisions for Dominik: all five taken on 2026-12-25

Built on this branch in `3ca5e95`, not on master: D2, D3, D4. Not built: smaller weights and season planning (D1), they wait for the coach and for J2 and J6.

| # | Question | Decided |
|---|---|---|
| **D1** | Which direction? | **Yes**: honest progression first, then intelligent season planning |
| **D2** | May ATHLE ask *why* after repeated misses (one tap)? | **Yes, in principle**: optional, short, not after every miss. Pain goes the existing safety way |
| **D3** | Replace "stalled"? | **Yes**. "Keeping strength" only when holding is really the aim |
| **D4** | May a finished season offer the next one, confirmed by the athlete? | **Yes**, with editable dates |
| **D5** | Who finds the youth strength coach, and when? | **Dominik**. [Package to send](coach-review-short.md) |

## To settle with Jacob

Under the [working agreement](../../WORKING-AGREEMENT.md) these stay coordinated, because they change training amounts (J0 to J5) or stored data (J6).

| # | Question | We recommend |
|---|---|---|
| **J0** | Confirm the corrected weight rule (T13)? | Yes |
| **J1** | Should weekly meets train like weekly games until importance exists? | Yes, with the coach's view. It raises training for these athletes |
| **J2** | May ATHLE suggest a lighter weight? How much? | Yes, the athlete decides. Amount: coach |
| **J3** | Count all landings when looking back, as your own rule says? | Yes. Small, and only ever less jumping |
| **J4** | Should a new level come in over weeks? | Yes. Pace: coach |
| **J5** | Should "30 minutes" count on gym days? | Yes |
| **J6** | Stored data: seasons as a list, events from–to with importance? | Yes, before B |

J1, J2, J4: nothing gets built before a coach has answered.

## Preserve, improve, replace, remove

| | |
|---|---|
| **Preserve** | The day and week engine · one brain for all screens · safety gate, pain and head-injury paths · free editing · holding strength in season · own-sport drills · steady main lifts · reasons in plain words |
| **Improve** | Progression (down, smaller steps, reps) · level changes · gym-day length · landing memory · second sport · the simulator's long-run checks |
| **Replace** | "Stalled" → holding or asking · taper by word → by importance · one season → a list · experience once → suggested from the log, decided by the athlete · easier week by calendar → after hard weeks |
| **Remove** | The promise "one more steady session" for new lifters who never rate (T2) · any wording that suggests proof for the fifth easy week |

## What this can't tell

- Whether the training **works**. No simulation can.
- Whether a coach would sign it. Nobody qualified has looked yet.
- How girls and boys of 13 to 18 do alone with an app: hardly studied.
- Real iPhone, real Watch: not tried.
- Two kinds of simulator alarms (lighter weeks) are not settled, see [the list](02-four-years.md#what-we-dont-take-at-face-value).
