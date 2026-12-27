# Does a workout fit the time an athlete says they have?

**Before: not always. On this branch: from 10 to 90 minutes, always; at 5 minutes the app says when it can't.** Made-up athletes, the app's real planner. The minutes are the app's own **estimate**
(warm-up, every set, both sides, rests, changing exercise, cool-down). Nobody has measured a real workout with a watch yet, so "fits" means "fits by the app's own estimate".

17,010 workouts: 1,890 made-up days (sport, season, age, equipment, practice or not) with nine times each.

| Said | Longer than said, before | Longer than said, now |
|---|---|---|
| 5 min | 91 % (up to 23 min) | 10 % (up to 8 min), and the app says so |
| 10 min | 13 % | 0 |
| 15 min | 5 % (up to 23 min) | 0 |
| 20 min | 2 % | 0 |
| 25 min | 1 % | 0 |
| 30 min | 3 workouts | 0 |
| 45 min | 0 | 0 |
| 60 min | 2 workouts, by seconds | 0 |
| 90 min | 0 | 0 |

- **A time the athlete says is a limit.** The usual free time in the settings stays a preference.
- Extras go first, then sets, then the number of main exercises. **The warm-up is never shortened.** What is left when nothing more can go is the shortest useful version, and the app names its minutes
  instead of showing a plan that can't work.
- **A more careful estimate is longer.** The simulation has its own second estimate (slower repetitions, a full minute to change exercise). It says the same gym workouts take about 16 % longer than the
  app says, one in ten 23 % or more. So 40 minutes in the app could be 46 to 49 in a real gym. A few workouts done with a stopwatch would settle which is right; until then the app says "about".
- Run it again: `sh docs/project-one/time/run.sh <repo> <empty folder>`.

## Needs Jacob before master

This changes how workouts are put together, so it is a training decision, not only a repair.

1. A said time is a hard limit, and what gives way first (above).
2. 45 said minutes on a gym day give the 30-minute gym workout, because gym workouts come in 30, 60 and 90. Honest, but it leaves 15 minutes unused. Saying 60 never makes a short day longer.
3. The usual free time in the settings is not read on gym days (seen in the code, not yet shown by a test).
4. Editing a workout counts its minutes with a second, simpler formula, so the number can jump after swapping one exercise. One formula would be better.
5. An athlete's own saved workout is never shortened. It is theirs; the app could say that it is longer than the time.
