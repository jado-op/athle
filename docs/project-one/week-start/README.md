# The same athlete gets a different plan when the phone's region changes (N26)

**What happens today.** ATHLE plans a week at a time, and that week starts on the phone's own first weekday: Monday in Germany or the UK, Sunday in the US, Brazil or Japan. The
calendar the athlete sees always runs Monday to Sunday. So changing a phone setting, or moving to another country, changes the training.

**How much.** 113 made-up athletes, 6,804 days, once with each week start, everything else the same:

| | Monday | Sunday |
|---|---|---|
| Gym workouts | 1,694 | 1,621 |
| Gym days directly after a gym day | 104 | 149 |
| Gym day the day before a game | 0 | 0 |
| Lighter week with the wrong number of sets | 0 | 3 |

- Only **7 of 113** athletes get exactly the same plan.
- On 2,086 days (31 %) the planned gym day is there with one start and not with the other. On 2,768 days (41 %) the workout is another one. Part of that is only a different pick of equal exercises, because the
  start of the week is also used to vary them.
- With a Sunday start, Saturday is almost never a gym day (33 times against 498) and Sunday often is (661 against 63).
- The three wrong lighter weeks are two made-up athletes: in one the reduction is missing, in the other it is applied twice.

**What this does not show.** That one of the two is better training. It shows that a phone setting decides, which nobody intended.

## For Jacob to decide

1. **One week start for everybody: Monday (suggested).** It matches the calendar the athlete sees and the week the engine was tested with. Athletes with a Sunday phone get a rebuilt plan once.
2. Keep the phone's week start and let the calendar follow it too. Then each region keeps its own plan, and every weekly rule has to be tested twice.

Nothing is changed in the app. The place is `WeeklyPlan.generate` in `MainTabView.swift` and the lighter-week count in `ProgressionEngine.swift`.

Run it again (about three minutes): `sh docs/project-one/week-start/run.sh <repo> <empty folder>`
