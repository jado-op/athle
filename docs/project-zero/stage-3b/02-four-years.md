# Stage 3B · Four invented years

**Everything on this page is simulated.** The athletes, their lives and their strength are made up. The workouts are decided by the app's own engine.
It shows what ATHLE asks for over four years. It cannot show whether a real athlete would get stronger, faster or hurt.

## How it was done

- **12 athletes**, ages 13 to 17, 6 girls and 6 boys (the app doesn't use the label): alpine skier, football lineman, basketball guard, swimmer, distance runner,
  tennis player, hockey goalie, volleyball hitter, soccer + track, soccer without equipment, experienced lifter, field hockey without a watch.
- **1,456 days each**, 96 runs in all:
  - 48: every athlete in two different lives, once with season and experience **kept up to date** in the app, once **set only at the start**.
  - 48: three of them (guard, volleyball hitter, lifter) with eight ways of behaving, two lives each.
- **In every life**: new season dates each year, cancelled and moved games, a camp, exams, holidays, travel without a gym, illness, short nights, pain in some years,
  watch gaps, changed practice days, a new goal, less time from year three, equipment gained or lost.
- **Repeatable**: fixed random seeds. [`make.py`](../experiments/four-years/make.py) writes the athletes, [`analyse.py`](../experiments/four-years/analyse.py)
  counts, [`charts.py`](../experiments/four-years/charts.py) draws. All 96 rows: [`results.txt`](../experiments/four-years/results.txt).

### The behaviours

| | Comes to | Rates | First weight, share of what is possible | Also |
|---|---|---|---|---|
| Typical (all 12) | 88 % | 70 % | 75 % | |
| A · comes always, rates always | 100 % | 100 % | 65 % | |
| B · sometimes misses reps | 92 % | 80 % | 80 % | Strength varies more from day to day |
| C · started too heavy | 92 % | 80 % | **115 %** | Always lifts what the app asks |
| C2 · started too heavy | 92 % | 80 % | **115 %** | Takes 10 % off alone after three misses in a row |
| D · irregular | 50 % | 60 % | 75 % | |
| E · three long breaks | 88 % | 70 % | 75 % | 5, 8 and 12 weeks away |
| F · heavy team training | 88 % | 70 % | 75 % | Practice five days, three hard, plus a team lift |
| G · little data | 85 % | 15 % | 75 % | Writes half the weights down, no watch |

**What we assumed about strength.** Each lift has a hidden "most you can do". It rises slowly towards +80 % (beginner), +50 % or +25 % (experienced) with training and falls without it.
Repetitions follow a common formula (Epley). These are our numbers, not measurements. **Missed reps depend on them; what the app does after a miss doesn't.**

## What came out

### 1. The season must be typed in every year, or it is never season again

If the dates are entered once, **all of year four is "off-season"** for all twelve athletes, during their games too.
The experienced lifter then gets about **60 strength sets a week instead of 43**. The hockey goalie also gets more. The others get fewer, mainly because their level isn't updated either.

![Year four](charts/6-year-four.svg)

### 2. "Game" or "meet": same dates, half the strength work

![Games or meets](charts/4-games-or-meets.svg)

Everything else is identical. For any tournament or meet in the next ten days, the engine halves the sets. For a game it never does.
With a meet every week, the athlete tapers **all season** (120 of 120 training days). More in [season and competitions](04-athlete-and-season.md#competitions).

### 3. After a failed workout, almost nothing happens

In 9,108 cases a lift was missed in a normal week and came up again in a normal week. The app asked for **less in 29, more in 19, the same in the rest**.
Of 8,496 steps down in total, 8,376 were the planned lighter weeks. The [progression report](03-progression.md) goes through it.

![Longest run](charts/5-longest-run-of-misses.svg)
![Weight over time](charts/1-weight-over-time.svg)

### 4. Changing the level changes the plan overnight

A separate clean test: one setting changed after eight weeks of off-season, nothing else ([numbers](../experiments/four-years/levels.txt)).

| Change | Strength sets a week, before → after |
|---|---|
| Beginner → intermediate | 21–23 → **47–52** |
| Intermediate → experienced | 47–49 → **66–78** |
| 60 → **30 minutes** a session | 46–52 → 50–52, **no change at all**, still 34–41 minutes each |
| Nothing | 49–50 → 47–51 |

A teenager who taps "intermediate" gets twice the work from the next day. There is no step between. And the **30-minute setting is ignored on gym days**:
the gym planner's own length replaces it (part of N10, now measured).

### 5. Jumps on two days in a row, now explained (N20)

ATHLE's own rule: after 20 landings, no jumping the next day. The simulator found it broken **84 times, in 21 of the 96 runs**.
The engine counts landings correctly when it **picks** exercises, but when it **looks back** it only counts exercises filed under "jump".
**50 of the 60** exercises measured in landings are filed elsewhere: volleyball blocks, cheer jumps, skater bounds, hop-and-hold. The weekly limit misses them too.
**Tested:** with that one line changed in a throwaway copy, the two worst runs went from 26 alarms to 2, and those 2 are the checker's mistake (it counts 24 landings where 14 were done). So a few of the 84 are false alarms.
A real defect in the app (`TodayEngine.swift:395`), small to fix. **Not fixed**, because it changes what is prescribed: decision J3.

### 6. "Stalled" is the normal state

The most reliable athlete (A) was told on **70 %** of gym days that something had stalled. The word is tied to "no new best in three workouts", which ATHLE itself often causes by holding the weight.

### 7. After a long break: fewer sets, same weight

After 14+ days away, two sets at most and "3–4 reps left" work as designed. The **weight** starts where it was, or higher, in 327 of 407 cases (80 %), and in **all 11** lifts that came back after six weeks or more.
The note says "last time's weight at most, go lighter if it feels heavy". That leaves the choice to the athlete.

### 8. What holds up

- Phases follow the dates correctly, all four years, whenever dates are there.
- Training drops in season and returns after it. Holidays and illness are respected.
- Year two is no longer an exact copy of year one, but **only because someone changed the level**.
- No main rule on pain, illness or head injury was broken in 139,776 simulated days.

![Weeks](charts/3-weekly-volume.svg)
![Breaks](charts/8-breaks-and-changes.svg)

## Four athletes, year by year

"Sets" are strength sets done per week, "stalled" counts gym days that said so.

| Athlete | | Year 1 | Year 2 | Year 3 | Year 4 |
|---|---|---|---|---|---|
| **Basketball guard, 15** (kept up to date) | Workouts done / planned | 145 / 166 | 143 / 159 | 164 / 187 | 177 / 197 |
| | Sets | 27 | 25 | **41** (level raised) | 43 |
| | Stalled | 46 of 94 | 56 of 95 | 90 of 109 | 80 of 115 |
| **Volleyball hitter, 14**, new to lifting | Workouts | 147 / 165 | 161 / 180 | 154 / 175 | 145 / 159 |
| | Sets | 14 | 17 (level raised) | 28 | 29 |
| | Different strength exercises | 41 | 83 | 89 | 100 |
| **Soccer, no equipment, 13** | Workouts | 141 / 158 | 131 / 150 | 133 / 150 | 132 / 149 |
| | Sets | 16 | 18 (gets dumbbells) | 29 | 31 |
| **Experienced lifter, 17** (dates never updated) | Workouts | 188 / 215 | 215 / 243 | 211 / 240 | 241 / 271 |
| | Sets | 40 | **65** (no season any more) | 62 | 61 |

![Sessions](charts/2-sessions.svg)
![Exercises](charts/7-exercises.svg)

## What we don't take at face value

"If results look unrealistic, check the assumptions first." We did:

| Looks like | Really is |
|---|---|
| A 15-year-old does goblet squats with 95 kg | Our strength model allows it, and no real gym has that dumbbell. The app has no ceiling either (T8). Only the missing ceiling is a finding |
| 20 kg asked, one repetition done, 30 workouts in a row (C) | Nobody would carry on like that. **C2 is the realistic one**: people lower it alone, and then the longest run is about six. The finding is that ATHLE never suggests it |
| 105 "missed work was made up" alarms | The checker compared with a lighter day before (illness, exams). In 80 of 105 the plan was no bigger than the missed workout. The other 25 were not looked at one by one |
| 134 "lighter week missing" and 18 "reduced twice" alarms | Sampled only. In the samples the checker compares with a shorter or fuller day; the two reductions fit T11. **Not settled** |
| 22 "5 minutes shown, 2 in the breakdown" | The app shows at least 5 minutes. Cosmetic |

These checks were written for runs of a few weeks. For years they need fairer comparisons. The 113 standard scenarios stay without a failure.

## App and simulator compared

| Part | In the app | In the simulator | Same? |
|---|---|---|---|
| Choosing the day, building it, safety gate, progression rule, gym advisor, week plan | One engine | **The same source files** | Yes |
| Collecting the inputs from what is stored | `TodayEngine` | Rewritten by hand | **Checked now**: 54 inputs, 4 of them only in the app ([`parity.py`](../../../devportal/sim/parity.py)) |
| Onboarding | 10+ questions, prefilled season dates | Starts with finished answers | No: wrong prefilled dates (A1) can't show up |
| Experience | Changed only in Me, by the athlete | Changes on a set day | Generous: in real life most never change it |
| Competitions | One date, three kinds; also from calendars | Same three kinds | Yes, including the fault |
| Equipment | Saved setup plus "today" in Tell | Same, always told | Generous |
| Health data | Watch, gaps, several devices | Finished values (sleep, illness, pain) | Partly |
| Check-in | Often skipped | Mostly there | Generous |
| Swaps and stopped workouts | Free swaps, open workouts | Swaps rare, stops simple | Partly |
| Sets | No mark for warm-up sets | Working sets only | No |
| Watch, sync, second phone, no network | Real | Missing | No |

**What the simulator can say but the app can't collect:** multi-day competitions as one event, importance, travel days, a coach's own plan, two sports in season together, "too heavy" as a reason.

**New check.** `parity.py` fails when the app gives the engine an input the simulator doesn't know, or the other way round. It runs with the simulation checks.
It proves the same doors exist, not that the same values come through them.

**A passing safety suite means no known rule was broken. It doesn't mean the training works.**
