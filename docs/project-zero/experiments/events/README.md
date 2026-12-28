# Would the proposed event model fix the faults?

A prototype of the model proposed in [stage 6](../../stage-6/02-changes-and-model.md), tried beside the app's own code. Everything is invented. All tables: [results.md](results.md).

## The answer

**Yes for dates, tournaments and camps. Mostly for calendars. Not for importance or two seasons.**

| Question | Today | Prototype |
|---|---|---|
| Race without a time, read in another time zone: wrong day | 682 of 1,320 | **0** |
| Exam week, read in another zone: wrong days | 1,312 of 1,320 | **0** |
| Last day of the season, read in another zone: wrong | 684 of 1,320 | **0** |
| Removed calendar race handled correctly, 24 cases | 6 | **16** with the calendar's ID, **18** with title and day as a fallback |
| Tournament entered once, compared with one entry a day | 9 of 28 days differ | **0** |
| Nine-day camp from a calendar | Counts as one practice | Practice on all nine days |
| 23 journeys without the new fields | – | Not one set changed |
| An older version saves: new fields left | 0 of 4 events, stored inside today's list | **4 of 4**, stored beside it |
| "Tentative" game | Counts as certain | Changes nothing until confirmed |
| Cancel a race, bring it back | Typed in again (read, not run) | The same event, nothing lost |

Dates and tournaments prove less than they seem to: a stored calendar day can't move, and a tournament turned into three days is the same input as three entries.

## Three details that decide it

1. **Convert at home.** Today's races must be converted once. Abroad, 682 of 1,320 would land on the wrong day for good.
2. **Keep the old ID on the row.** If calendar events get new IDs in today's list, an older version on a second phone deletes them and adds its own. The new fields should be linked by the calendar's own ID.
3. **"Cancelled" is separate from "maybe".** As one field, a restored maybe would come back as certain.

## Where the prototype loses

- **Calendars that renew their IDs.** By ID alone, the removed race comes back. The fallback, same title on the same day, helps unless the race also moved to another day. Its price: **a different game with the same title on that day stays hidden.** For removed games, ask instead of hiding. Not tried yet.
- **Series and missing IDs.** A removed race comes back if its weekly series moves to another day, or if it has no ID and its title or day changes.
- **A real game that nobody confirms.** The day before it, the soccer player gets a 20-minute leg workout with four main sets. As a certain game: a 19-minute primer with two. Dominik and the coach still have to choose.
- **One cancelled day in the middle** splits a tournament into two entries.
- **A camp has no "how hard".** As normal practice, two days differ from nine hard practices typed by hand. Marked hard, none do.
- **An older version** sees only the first day of a tournament, and no camps or maybes.

## What it doesn't fix

Old season dates (S6-9), and:

- **Importance changes no training here, on purpose.** All three levels gave identical days. The swimmer whose meets are all "meets" still gets 67 main sets instead of 103 (S6-7).
- **Two sports.** Each game keeps its own sport and survives when the other is deleted. Training stays the same (S6-8).

## Found on the way

- Exam weeks and season dates have the same time zone fault, and the four fields don't cover them.
- A calendar event that is one date of a series, without the series itself, is **dropped without a word** today. So does the prototype.
- One change to the proposal: "TBD" in a title isn't a maybe. In "Home Game vs. TBD" only the opponent is open.

## Can the tests fail?

Yes. We broke the prototype in six ways, one at a time. Failed checks, of 104: dates stored as moments 4, start time in the identity 14, last day ignored 5, importance steering the training 1, a maybe counted as certain 3, new fields inside today's list 4. Unbroken: none, but 14 of the 104 only record a known weakness.

## What was real, and what wasn't

**The app's code, copied:** engine, calendar reader and matching, competition list with saving and loading, settings backup, deletion of a sport.

**Replaced:** the database by plain lists, and the fingerprint function by a simpler one.

**Not compared:** the entry's name and the "key event" label. The label differs on 12 days, no session or reason does.

**Not tested:** a phone, any screen, the real database and sync, reminders, the Watch, the phone's own calendar app, and real team calendars. We don't know how often those renew their IDs.

## What we suggest

1. Stable identity first, with old removals carried over. That worked after a flight or a 30-minute move, not after a move to another day.
2. Calendar days for races, exam weeks and season dates together.
3. Then last day, camps, and "maybe". Importance last, with the coach.

## Run it again

`sh run.sh <repo> <empty folder>` needs Docker, Python and the built content. About three minutes the first time, then under two. Add `faults` to break it on purpose.
