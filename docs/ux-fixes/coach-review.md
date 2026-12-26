# For a strength coach to read before it is switched on (#40)
Everything here is built. What stands under "OFF" does nothing in the app until the named constant is set to true. What stands under "ON, please check" only makes training shorter, lighter or safer than before, passed the simulation with fictional athletes, and still deserves a coach's eye. No athlete has tested any of it.

## OFF
| Constant | File | What it does | What we need to know |
|---|---|---|---|
| `StarterRules.noBarOverBodyAlone` | `StarterRules.swift` | At the starting level and without a coach: no bench press with the bar, no bar squat, no overhead press with the bar. The workout takes dumbbells, a machine or a push-up instead. Today the bench press with the bar is allowed alone from 14. | Is that the right list (`isBarOverBody`)? Does it also apply to "I know the basics"? Is hip thrust with a bar fine alone? |
| `WeightHelp.isApprovedByCoach` | `WeightHelp.swift` (group live) | First weight: "Take the lightest one. It should feel easy." Between sets: Too light · Just right · Too heavy. "Too light" goes one step up, at the starting level and under 14 once per exercise and workout, otherwise twice; "Too heavy" two steps down. | Is one step (2.5 kg / 5 lb) right for a small dumbbell? Is once per workout right for a beginner? |

Brakes on "Too light", the same function that sets the next workout's weight (`ProgressionEngine.next`): no step with open pain, an area easing back in after pain, just back from illness, short sleep, a lighter week, a taper, an easier day, or the first workouts after a break.

## ON, please check
| Rule | Value | Why this value |
|---|---|---|
| First two ATHLE workouts | 30 min at most, for everybody, whatever length was picked | We don't know the athlete yet. Decision 5 |
| New lifter's first three workouts | 2 sets, 5 exercises after the warm-up, no jumps or throws for power, no endurance finisher | Soreness comes from volume |
| "Right here", the first workout without a gym | 15 min: Bodyweight Squat, Push-Up, Glute Bridge, Dead Bug, Bird Dog, each 2 x 8, 45 s rest | Nothing to learn, nothing to set up |
| Under 14 | Starting level in every rule, whatever was answered; asked again from 14 | Decision 5 |
| Season not known | 2 gym days a week, 30 min | In season too much is worse than too little |
| "Ready for a bit more?" | new → basics after 26 weeks and 30 strength workouts; basics → regular after 2 years, 80 workouts, from 16 | Our judgement, no source |
| How hard | Starting level, easier day, after a break: 3 or 4 more possible. Basics, or under 16: 2 or 3. Regular at 16 or 17: 2. From 18, main lifts: 1 or 2 | Repetitions in reserve |
| Easy run, ride or swim before the workout | Effort 4 of 10 or less and under 75 min: the planned strength workout stays. Anything harder, longer or not rated ends the day | Decision 11. The rule for hard leg work after runs is unchanged |
| Legs nobody rated | count as hard, so they get the longer rest | Report change 16 |
| A lot of sore spots on a bent leg | deep squat hold, lunge stretches, pigeon, couch stretch and knee-to-wall count as load on a sore knee, also when stretching | N074 |

## From the simulation (2026-12-23, simulation-report.md)
- After two workouts of about 15 minutes the third takes the athlete's own length at once. Example: 17 years, knows the basics, 90-minute habit: 14, 15, then 72 minutes. Should there be a step between (for example 45 minutes)? Not built, nobody has recommended it yet.
- A 20-minute workout takes up to 25 with walking and setting up. Is that still "20 minutes" (`ChangeToday.twentyMinutesReady`, OFF)?
- Still open as before: more pushing than pulling for athletes without a band or bar (19 warnings), weeks without fast work (30).
