# How ATHLE understands time

Project 2B, part 4. What a practice, a game or a workout can be at any moment, where the app knows it from, and what each screen says. Read from the code of the foundation branch; the behaviour is held by tests (last section).

## The idea

An event moves through states. Most of them follow from three things the app already stores: **what was planned, what the athlete said, and what time it is**. So the state is worked out each time and never stored. One snapshot (`DayFacts`) does it for Home, Workout, Body and Learn, and they can't disagree about today.

Three rules hold everywhere:

1. The clock can make something *available* or *over*. It can never make it *done*. Only the athlete, a saved set or a watch recording can.
2. What is done stays said, whatever hour it is.
3. Nobody is blamed for an unknown. "We don't know how practice went" is a question once, never "missed".

## The states

| State | Means | Where it comes from | Stored? |
|---|---|---|---|
| Proposed | ATHLE suggests it; nothing depends on it yet | A workout day in the plan; a change being tried | No: planned again each time. A tried change lives in a copy of the day (`DaySandbox`) and is thrown away |
| Confirmed | The athlete said yes | "Use this plan", an answer in the setup, "Yes" to a practice weekday | Yes: the answer itself |
| Scheduled | It has a day, maybe a time | Practice weekdays, calendar, games | Yes |
| Available | It can be started now | Clock + schedule + safety gate | No |
| Happening | Started, not over | Clock for practice and games; an open session for a workout | Only the open session |
| Completed | It happened, and we know it | Finished session, practice answer, game result or rating | Yes |
| Skipped | Planned, and the athlete said they didn't | "Didn't go", "Can't train today" | Yes, for that day |
| Cancelled | It isn't taking place | Calendar, "No practice today" | Yes, for that day |
| Rescheduled | It moved | Calendar, "Moved to …" | Yes: the new date. The old day keeps nothing |
| Expired | The chance passed, nothing was said | Clock. Workouts are no longer offered after 21:00 | No |
| Optional | Offered, never asked for | Easy movement, lessons, travel workouts | No |
| Unknown | Time or outcome was never told | No time on a practice or game; no answer after it | No: it is the absence of an answer |

**No new storage was needed for any correction in this package.**

Two places still flatten a state:

- A **past game without a result** appears in the calendar as done with "Add result". A past practice is more careful: it says "from your schedule". Games should say the same. Small wording change, open.
- **Expired and Skipped** look the same on a past day: the calendar shows neither. That is deliberate. The past shows only what happened.

## Who reads what

| Screen | Practice | Game | Workout | Rest day |
|---|---|---|---|---|
| Home card | `DayFacts.practice`: ahead, on, over, answered | Soon, on, over, rated | From `TodayEngine.todaysPick`, once | When nothing else is true |
| Home list | Time, or "How was it?" once over | Same | Finished ones stay ticked | – |
| Home "Next" | – | The next one with its day | – | – |
| Workout page | Same card as Home | Same | Same card, plus the exercises | "Rest day" |
| Calendar, week | `TrainingCalendar`: done, planned, from schedule | Same | Same | Days off |
| Lock Screen | The saved plan, no body or health words | Same | Same | "Rest day" |
| Evening questions | Asked once, with what Home already knows filled in | Rating and effort once | Effort from the workout | "How was your week?" on Sunday |
| Planner | Load of the last days, and today's intensity | Days before and after | Last heavy day per region | Days off are never planned on |

Conditioning and mobility are workouts with their own type. Mobility never counts as the day's training. Whether an *easy run* does is a training question that is open; until it is decided the run counts and no strength work is added.

## The cases that go wrong

| Case | What happens now | Verdict |
|---|---|---|
| Practice ends early | Home said "Have a good one" until the planned end and hid Start. **Corrected:** "Practice is over? Start now" | Fixed here |
| Workout finished before practice | "Your workout is done. Only this is left today." In the evening the finished workout is still named | Fixed here (findings 3 and 5) |
| Workout planned after practice | No Start before practice is over. The setup's last page now says the same | Fixed here (finding 6) |
| Practice without a time | The card offers Start with "Do it after practice." The app can't know when that is, and "Add time" stands in the list | Honest. Keep |
| Game tomorrow | The workout gets lighter and says why. On a practice day the card itself doesn't name the game; "Next" below it does | Keep in the app. The prototype had no "Next" (finding 1); it now has one |
| Game over | "How was the game?" once; "Later" puts it off for the day | Good |
| Opened after midnight | Until 5:00 it is still last night: "Sleep well", and the evening questions belong to yesterday. No check-in, no training | Good |
| The day changes while the app is open | Home, Workout, Learn and push-ups all refresh at midnight | Good |
| A calendar event moves or is cancelled | The calendar's version wins, except where the athlete changed that game themselves | Good |
| One day differs in a repeating practice | Only that day changes; the weekday stays | Good |
| Workout interrupted | "Finish your workout" for the rest of the day, at most six hours. Then it closes with the sets that were done; without a set it disappears and never counts as training | Good |
| Flying across time zones | **Known limit.** A game without a time is stored as midnight where it was entered. Flying west it moves to the day before; flying east it gets a time nobody gave | Needs a decision, below |

## The one open storage decision

A game without a time should be stored as a *calendar day*, not as a moment. Two ways:

- **A.** Keep the date and add "no time given" beside it, on the phone and the server. Correct everywhere, needs a server change (Jacob's area).
- **B.** Store such games at noon instead of midnight. No server change, right for trips of up to about eleven hours, but noon must then never be shown as a time, and older games stay as they are.

Recommendation: A, together with the next server change to games. Until then the limit is written down as a test, so it can't be forgotten.

## Tests

`TemporalHomeTests` walks invented athletes through whole days: finished workout before practice and before a game, 17:29 against 17:30, evening questions, practice from morning to night, practice ending early, the setup's last page, 0:15 and 5:00, and the time zone limit. `NowCardTests`, `HomeListTests`, `TrainingCalendarTests`, `DayChangesTests` and `CalendarImportTests` hold the rest.

These are rule tests. They show the app decides right, not that it looks right or that an athlete understands it.
