# Project Zero, stage 6 · Competitions and seasons

For Dominik, Jacob and the product strategist. 2026-12-25. All athletes are invented. Nothing here changes the app, and nothing is on master.

**Labels.** *Run*: the app's own code did it. *Computed*: counted from those runs. *Read*: seen in the code, not run on a phone.

## The answer in one page

**ATHLE handles a changed game well. It doesn't yet understand a season.** We gave five kinds of athletes a difficult calendar and let the real engine plan every day.

**What works (run)**

- A race cancelled for weather and moved to Wednesday: the training around it changed on four days, without a contradiction.
- A double weekend: a primer the day before, both days free, Monday off.
- An exam week: gym stays short and the rest is left out.
- When a championship is removed, the lighter weeks before it disappear.

**What doesn't**

1. **The phone's time zone can move an event.** A race without a time, entered in Berlin, is on the day before when the phone is back in New York. An exam week entered in one zone isn't found in the other.
2. **A training camp can't be told.** "Training camp from January 18 to January 26" is offered as "Pre-season training from January 18".
3. **An event is one day and one word.** A three-day tournament entered once gives "recovery" on day two. A swimmer whose meets are all "meets" gets 67 sets of main lifts in 11 weeks. With the small ones entered as races: 103.
4. **Calendar events lose their identity** when the coach moves them by half an hour or the athlete flies. What the athlete changed or removed is forgotten.
5. **Moves are often silent.** A race moved from 9 am to 2 pm is never announced.

**We recommend** four optional fields on today's competition: last day, importance, status and time zone. Camps and trips become date ranges beside it. The athlete decides what matters. ATHLE never guesses importance from a title. [Comparison](02-changes-and-model.md#four-ways-to-store-it).

## Findings

| # | Severity | What happens | Label | Fix | Alternative | How to check |
|---|---|---|---|---|---|---|
| **S6-1** | High | Dates move or vanish after a flight: race without a time, exam week, last day of a season | run | Store the calendar day, plus time and zone only when known | Warn after a zone change and ask | `facts.md`, time zone table; then one phone set to Berlin and back |
| **S6-2** | High | A calendar event gets a new identity when its start moves, or when the phone changes zone and the event is all-day or has no zone. A removed race can return, and the athlete's edits are lost | identity run, consequence read | Recognise the event by the calendar's own ID, not its start time | Match by title and day | Remove an imported race, move it 30 minutes in the calendar, refresh |
| **S6-3** | High | A camp becomes "pre-season". If confirmed in mid-season, the season start also moves eight weeks later. From a calendar, a nine-day camp counts as one practice | offer run, saving read | A date range "camp" that counts as practice each day | Until then: Tell says it can't store camps | The two sentences in `facts.md` |
| **S6-4** | Medium | Three normal ways to say "postponed" give three results. "Was cancelled and is now on Wednesday" removes Sunday and **drops Wednesday without a word** | run | Show every date Tell read but didn't use | Ask "When is the new date?" | `facts.md`, Tell table |
| **S6-5** | Medium | A moved race loses its opponent, home or away, and the athlete's chance. Tell removes every event on the old day | read | Change the date of the same event | Copy the details over | Move an away game with a note through Tell |
| **S6-6** | Medium | Multi-day events depend on the way in. Tell: up to four days work, seven days become one. Form and calendar: always one. Extends [C4](../finding-register.md) | run; form read | A last day | One entry for each day, linked | Journeys b1 and b2 |
| **S6-7** | Medium | Importance follows a word. "State Championship" is a *game* from a calendar and a *tournament* through Tell. Extends C5 and [J1](../stage-3b/README.md) | run | Importance chosen by the athlete | Treat all kinds alike (J1) | Journeys c1 and c2 |
| **S6-8** | Medium | Two sports, one season. With soccer active, 34 to 40-minute leg or full-body workouts appear on Sundays while basketball has a game on Tuesday. New games are stored under the active sport. Extends T10 | training run, storing read | Ask which sport an event belongs to. In season if either sport is | Ask to switch when one season ends | Journeys d1 and d2 |
| **S6-9** | Medium | Games are entered but the season dates are old: ATHLE trains for the off-season. 102 against 64 sets in six weeks. The new offer (T6) helps only when it is answered | run | Ask as soon as a game lies outside the season | Treat the days around games as in season | Journeys e1 and e2 |
| **S6-10** | Medium | Nobody is told when the time changes, a second race is added, or today's race is cancelled | run | Announce time changes and today | Mark the changed line on Home | `facts.md`, last table |
| **S6-11** | Medium | Reminders can be wrong. The evening note stays until the app is opened. Trip reminders are never removed when the trip is | read | Remove trip reminders with the trip | Let them expire with the app's plan | Tell a trip, delete it, look at the pending reminders |
| **S6-12** | Medium | A holiday week brings practice back. If the team removes the practices from its calendar, the days set by hand apply again | run | With a team calendar, an empty week asks "Practice this week?" | An empty week means none | `facts.md`, practice table |
| **S6-13** | Low | "Tentative" in a calendar and "if the weather is good" in Tell count as certain | run | A status: confirmed or not yet | Show "to be confirmed" only | `facts.md` |
| **S6-14** | Low | What the Twin knows isn't recalculated when a game only moves. It watches the number of games, not their dates | read | Add the dates to its check | – | Move a rated game |

## What we don't decide

- **Jet lag and time-zone training.** Nothing in the app adapts training to a flight across zones, and we propose no rule. The Tournament & travel page has general tips. What a young athlete should train after such a flight is a question for a professional.
- **How much lighter** before a main event, and what belongs beside a camp. Both go to the youth strength coach.

## Tried since: the proposed model

[A prototype beside the app's own code](../experiments/events/README.md) fixes dates, tournaments and camps, and most calendar cases (18 of 24 instead of 6). In 23 journeys without the new facts, not one set changed. **It doesn't fix importance (S6-7) or two sports (S6-8).** Three conditions came out of it: convert old races only while the phone is at home, keep the old ID on the entry, and store the new facts beside today's list so that an older version can't delete them.

## Order of work

1. S6-1, S6-2, S6-4: corrections without a training rule.
2. S6-3, S6-6: date ranges.
3. S6-7: importance, after the coach and J1.
4. S6-8, S6-9: seasons, together with D1 and J6.

## Questions

| Question | Who | We recommend |
|---|---|---|
| Four optional fields instead of a new event type? | Jacob | Yes |
| May a "not confirmed" event change training? | Dominik, coach | No. Show it, and ask a week before |
| Should Tell say "I can't store camps yet" now? | Both | Yes, better than "pre-season" |

## Files

- [Journeys and coverage](01-journeys-and-coverage.md)
- [Changing one event, and how to store events](02-changes-and-model.md)
- [Every simulated day](../experiments/season/journeys.md), [Tell, calendar and time zones](../experiments/season/facts.md), [how to run it](../experiments/season/run.sh)
