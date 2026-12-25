# Journeys and coverage

[Back to the summary](README.md). Every day is in [journeys.md](../experiments/season/journeys.md). Day 0 is Monday, 6 January 2031.

**Limits.** The simulator repeats the app's daily decision, but it has no screens, reminders or Watch. The athletes do every workout they are given. It shows how the software behaves, not how a body responds.

## A. Ski racer, 16

Flight to Europe on 17 January, camp from the 18th to the 26th, home on the 27th, exams from 3 to 7 February. Races on 8 and 9 February. Sunday is cancelled on Saturday and raced on Wednesday the 12th. Races again on the 15th and 16th.

| When | What ATHLE decides (run) | Our view |
|---|---|---|
| Fri 17 Jan, flight | A 20-minute travel workout | Fine, it is optional in the app |
| 18 to 26 Jan, camp | First day: nothing, or a 10-minute travel workout if the trip was told as "travelling". Then nothing, because no rest day was in sight | Sensible. But only because someone entered nine extra practices |
| 28 to 30 Jan, school | Practice, nothing added | Fine |
| Sat 1 Feb | Strength again, first as a "first session back" | Fine |
| Exam week | Two short strength sessions, then a primer on Friday | Fine |
| Sun 9 Feb, race cancelled | Nothing added | Fine |
| Mon 10 Feb | 16 minutes of legs, two days before the new race | Allowed by today's rules. A coach should confirm it |
| Tue 11 Feb | Nothing added | Fine |
| Wed 12 Feb | Race | Fine |

- **The weather change works.** Compared with a normal Sunday race, four days differ: 9, 10, 11 and 12 February.
- **One word changes the training.** With the races stored as "meet", 13 days are marked as taper and the main lifts drop from 46 to 35 sets. The form offers "Race", Tell and the calendar store "meet" (C5).
- **What can't be told:** the camp, the flight home, the training on snow in another time zone, and that the race in Austria starts at 09:30 *there*. Typed in at home, it shows as 15:30 in Austria.

## B. Soccer player, 15

Double weekend on 11 and 12 January. Tournament from Friday 24 to Sunday 26 January.

| Day | Tournament entered once | One entry a day |
|---|---|---|
| Fri 24 | Competition | Competition |
| Sat 25 | **Recovery, 5 min** | Competition |
| Sun 26 | **Nothing planned** | Competition |
| Mon 27 | Core, 15 min | Recovery, 5 min |
| Wed 29 | Nothing | Legs, 21 min |
| Fri 31 | Legs, 22 min | Nothing |

Eight days differ between the two. The mistake begins in the week before the tournament and lasts for a week after it. The double weekend itself is planned well.

## C. Swimmer, 16

Small meets on 11 and 25 January, 8 February and 1 March. Qualifier on 15 February. Championship from 14 to 16 March.

| How it was entered | Days marked as taper, of 77 | Sets of main lifts |
|---|---|---|
| Everything as "meet" | 45 | 67 |
| Only the qualifier and the championship | 16 | 103 |
| Not qualified, championship removed | 8 | 109 |

- All three have 26 days with main lifts. The difference is in the amount.
- Removing the championship works: the lighter days before it disappear.
- **What can't be told:** "If I qualify, the final is on March 1." Tell stores the qualifier and drops the final without saying so.

## D. Soccer and basketball, 15

The soccer season ends on 19 January. Basketball continues until 9 March.

| | What happens |
|---|---|
| Soccer stays active (run) | Post-season from 20 January. The basketball games are respected as games. But the four Sundays that follow bring 34 to 40 minutes of legs or full body, with jumps, three of them two days before a game |
| Switched to basketball on 20 January (run) | In season. No main lifts at all from then on. The days are full with four practices and two games |
| Practices of both (read) | Only one list of practice days exists. The athlete must merge both by hand, and it doesn't change with the season |
| Games (read) | A new game gets the sport that is active at that moment (`CompetitionViews.swift:663`, `CalendarSync.swift:56`). Deleting a sport deletes its games (`SportsViews.swift:289`) |

The two runs have different practice days, so their totals can't be compared.

## E. Second year, no confirmed dates

| | Old dates, new games | New dates confirmed |
|---|---|---|
| Phase | Off-season | In season |
| Sets of main lifts in six weeks | 102 | 64 |
| Sunday leg workout | 27 to 43 min | 13 to 15 min |
| Day before a game | Primer | Primer |

The days around a game are right in both. Everything between them is off-season training.

**The new offer** (T6, on this branch) appears a month after the season's end and shifts the dates by a year. If nobody answers, the app stays in the off-season, even on 15 November, the first day it proposed itself (run). It looks only at the active sport (`NextSeasonCard.swift:20`, read).

## Coverage: can ATHLE represent it?

| Situation | Can it? | What follows | Label |
|---|---|---|---|
| Practice, weekly | Yes | Planned around | run |
| Practice, one extra day | Yes | Counts as a practice day | run |
| Recurring event from a calendar | Daily and weekly rules. A monthly rule: first date only | Later dates are missing | run |
| Recurring practice through Tell | No, shown as not understood | Has to be set in Schedule | run |
| League game | Yes | Easier before, recovery after | run |
| Important competition | No. "Important race" is stored as a normal meet | Taper follows the word | run |
| Qualification | Only as a meet | No link to the event it leads to | run |
| Championship | As tournament or game, by the way in | Different training | run |
| Multi-day competition | Up to four days through Tell. Otherwise the first day | "Recovery" on day two | run |
| Double weekend | Yes, two entries | Planned well | run |
| Two games on one day | By hand. Tell doesn't understand it | Same as one | Tell run, rest read |
| Training camp | No | "Pre-season" or one practice | run |
| Travel | Days away, yes. A flight there and back: only the first day | Optional 10 to 20-minute workouts | run |
| International competition | Date yes. The place's time zone no | Wrong start time while away | run |
| Time zone change | Not noticed | [S6-1 and S6-2](README.md#findings) | run |
| Date or time change | By hand and calendar yes, Tell partly | [What updates](02-changes-and-model.md#change-one-event) | run, read |
| Weather cancellation | Yes | Works from the next plan | run |
| Rescheduled | With "moved to" or "postponed to" | Details are lost | run, read |
| Holidays | Yes by hand. School calendars: not read as holidays | Optional workouts | run, read |
| Exams | Whole weeks | Shorter gym | run |
| Several sports | Listed, but one is active | One season, one practice list | run, read |
| Changing sport | Yes, a switch | "I'm not playing soccer anymore" isn't understood | run |
| Off-season | Yes, as one block | More and longer strength work | run |
| Overlapping seasons | No | Only the active sport's season counts | run |
| New coach | No. Tell doesn't understand it | Only "trains under a coach", yes or no | run, read |
| Event not confirmed | No | "We might have a game" is refused, honestly. "Tentative" in a calendar is certain | run |
