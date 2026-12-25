# Results

Made by `run.sh`. Invented people, calendars and days. "Today" is the app's own code; what was replaced to run it here is in the [README](README.md).

## 1 · Time zones

Every pair of 12 zones (Honolulu, Los Angeles, New York, Santiago, Berlin, Cairo, Kathmandu, Tokyo, Sydney, Auckland, Kiritimati, Pago Pago) on 10 dates: an ordinary one, days on which the clocks change in five places, New Year's Eve, a leap day. Numbers are wrong answers.

| Fact | Today, same zone | Today, another zone | Prototype, same zone | Prototype, another zone |
|---|---|---|---|---|
| Race without a time: same day | 0 of 120 | **682 of 1320** | 0 of 120 | 0 of 1320 |
| Race at 09:30 where it was typed in: same day, same clock time | 0 of 120 | **1312 of 1320** | 0 of 120 | 0 of 1320 |
| Race at 19:30 where it was typed in: same day, same clock time | 0 of 120 | **1312 of 1320** | 0 of 120 | 0 of 1320 |
| Race at 09:30 at a place far away, typed in at home, read there | 0 of 120 | **1312 of 1320** | 0 of 120 | 0 of 1320 |
| Exam week marked by hand: Monday to Sunday are in it, the days beside it aren't | 0 of 120 | **1312 of 1320** | 0 of 120 | 0 of 1320 |
| Season's first and last day: still in season, the day after isn't | 0 of 120 | **684 of 1320** | 0 of 120 | 0 of 1320 |

Same zone, but the phone's week is changed from Monday to Sunday: is Tuesday still in the exam week? Today: **no**. Prototype: yes, the days don't depend on it.

### The same cases as in stage 6

| Fact | Entered in | Read in | Today | Prototype |
|---|---|---|---|---|
| Race on 8 February, no time | New York | Berlin | 02-08 06:00 | 02-08, no time |
| Race on 8 February, no time | New York | Los Angeles | 02-07 21:00 | 02-08, no time |
| Race on 8 February, no time | Berlin | New York | 02-07 18:00 | 02-08, no time |
| Race on 8 February, 09:30 in Vienna | New York | Berlin | 02-08 15:30 | 02-08 09:30 (Vienna) |
| Race on 8 February, 19:30 in New York | New York | Auckland | 02-09 13:30 | 02-08 19:30 (New York) |
| Race on 8 February, no time | Auckland | Honolulu | 02-07 01:00 | 02-08, no time |

### Where the prototype doesn't help

- **The first conversion.** Races stored today without a time, converted while the phone is in another zone: 682 of 1320 land on the wrong day for good, and 1277 get a time nobody entered. Converted at home: none.
- **Counting days before a flight over the date line.** A race in Auckland on 8 February at 09:00 starts when a phone still in Honolulu says 02-07 10:00. At that moment the prototype still says "in 1 day". It is right again after landing. The day that the flight skips is never planned as a day before the race, with either model.

## 2 · A calendar race that the athlete removed

The athlete removes it, then the calendar is read again. "Today" is the app's own `CalendarSync` and calendar reader. Bold = wrong.

| What happens in between | Today | Prototype: the calendar's own ID | ID, or else title and day |
|---|---|---|---|
| Nothing changed, read again | stays removed | stays removed | stays removed |
| Moved from 09:30 to 10:00 | **comes back** | stays removed | stays removed |
| Moved to the next day | **comes back** | stays removed | stays removed |
| All-day race, flight to Berlin | **comes back** | stays removed | stays removed |
| Time without a zone, flight | **comes back** | stays removed | stays removed |
| Zone name the phone doesn't know, flight | **comes back** | stays removed | stays removed |
| Time with its zone, flight | stays removed | stays removed | stays removed |
| Moved by 30 minutes and a flight | **comes back** | stays removed | stays removed |
| One race of a weekly series moved by 30 minutes | **comes back** | stays removed | stays removed |
| The same, the calendar names the date in UTC | **comes back** | stays removed | stays removed |
| The whole series moved by 30 minutes | **comes back** | stays removed | stays removed |
| The whole series moved from Saturday to Sunday | **comes back** | **comes back** | **comes back** |
| "This and all following" edited: the rest becomes a new series with a new ID | **comes back** | **comes back** | stays removed |
| The calendar gives new IDs on every download, nothing moved | **comes back** | **comes back** | stays removed |
| New IDs on every download, moved by 30 minutes | **comes back** | **comes back** | stays removed |
| New IDs on every download, moved to the next day | **comes back** | **comes back** | **comes back** |
| No ID in the file, moved by 30 minutes | **comes back** | stays removed | stays removed |
| No ID, all-day, flight | **comes back** | stays removed | stays removed |
| No ID, moved to the next day | **comes back** | **comes back** | **comes back** |
| No ID, title corrected | **comes back** | **comes back** | **comes back** |
| Cancelled by the coach, then on again | stays removed | stays removed | stays removed |
| Missing from one download, then back | stays removed | stays removed | stays removed |
| *Another* game: the removed one is deleted, a new one with the same title is added that day | appears | appears | **hidden** |
| *Another* game: two games without IDs, same title and day; the second is removed, then the coach deletes the first and adds one at 18:00 | appears | **hidden** | **hidden** |
| **Right** | 6 of 24 | 16 of 24 | 18 of 24 |

The same, but the athlete *wrote a note* on the race instead of removing it. Note still there in: today 2, ID only 15, ID or title and day 18 of 22 cases (the last two rows left out).

### Evening game, 18 January 20:00 in New York, written in UTC

| File | Phone | Today | Prototype |
|---|---|---|---|
| No zone in the file | New York | 01-18 20:00 | 01-18 20:00 (New York) |
| No zone in the file | then Berlin | 01-19 02:00 | 01-18 20:00 (New York) |
| No zone in the file | connected for the first time in Berlin | 01-19 02:00 | 01-19 02:00 (Berlin) |
| Calendar names its zone (X-WR-TIMEZONE) | New York | 01-18 20:00 | 01-18 20:00 (New York) |
| Calendar names its zone (X-WR-TIMEZONE) | then Berlin | 01-19 02:00 | 01-18 20:00 (New York) |
| Calendar names its zone (X-WR-TIMEZONE) | connected for the first time in Berlin | 01-19 02:00 | 01-18 20:00 (New York) |

### What the prototype reads from a file

| Event in the file | Today | Prototype |
|---|---|---|
| State Championship, 14 to 16 March, all day | 03-14, certain | 03-14 to 03-16, confirmed |
| Winter Cup, Friday 18:00 to Sunday 16:00 | 01-24, certain | 01-24 to 01-26, confirmed |
| Home Game 19:00 to 00:30 | 01-24, certain | 01-24, confirmed |
| Race, status TENTATIVE | 01-18, certain | 01-18, proposed |
| Home Game vs. TBD (only the opponent is open) | 01-18, certain | 01-18, confirmed |
| One date of a series, without the series itself (as when only that date was shared) | **nothing** | **nothing**, same rule kept |

### Races already removed before the update

Today's list holds only fingerprints that include the old start. Is the race still recognised as removed at the update?

| Since it was removed | Same start only | Trying every quarter of an hour, 14 h either way |
|---|---|---|
| Nothing changed | yes | yes |
| Flight to Berlin | **no** | yes |
| Moved by 30 minutes | **no** | yes |
| Moved to the next day | **no** | **no** |

## 5 · An older version saves its list

| What the older version does | New fields inside today's list | New fields in a second list |
|---|---|---|
| Opens and saves, changes nothing | **0 of 4 left** | all 4 events unchanged |
| Changes the note | lost | note new, three days kept |
| Moves the race by a week | lost | 2031-03-21 to 2031-03-23, 10:00, place's zone forgotten |
| Deletes the race | gone | gone, the 3 others stay |

The older version sees 1 of the 4 events: the confirmed race, and only its first day. The cancelled one, the maybe and the camp are kept out of its list, because it would train as if they were on.

### Calendar events with an older version on a second phone

| The row's ID in today's list | After the older phone reads the calendar | Importance still found |
|---|---|---|
| The new, stable identity | **row deleted and added again under the old ID** | linked by the row: **no**; linked by the calendar's ID: yes |
| The old identity, kept only for the row | row untouched | linked by the row: yes; linked by the calendar's ID: yes |

## Cancel and bring back, two sports

| Test | Today | Prototype |
|---|---|---|
| Cancel a race, bring it back | Deleted. Typed in again as a new event, without its result, note or chance (read) | The same event, nothing lost. A "maybe" is still a "maybe" |
| Basketball game typed in while soccer is active | stored under **soccer** | stored under basketball, if the athlete is asked |
| Then soccer is deleted | 0 of 1 basketball games left | 1 of 1 left |


## 3 · A tournament entered once

24 to 26 January, soccer player, 15.

| Day | Today, entered once | Today, one entry a day | Prototype, entered once |
|---|---|---|---|
| Mon 20.01. | lower, 13 min, 2 main sets | lower, 13 min, 2 main sets | lower, 13 min, 2 main sets |
| Tue 21.01. | practice | practice + afterPractice, 13 min, 3 main sets | practice + afterPractice, 13 min, 3 main sets |
| Wed 22.01. | upper, 10 min, 2 main sets | nothing | nothing |
| Thu 23.01. | practice | practice | practice |
| Fri 24.01. | competition | competition | competition |
| Sat 25.01. | recovery, 5 min | competition | competition |
| Sun 26.01. | nothing | competition | competition |
| Mon 27.01. | core, 15 min | recovery, 5 min | recovery, 5 min |
| Tue 28.01. | practice | practice | practice |
| Wed 29.01. | nothing | lower, 21 min, 4 main sets | lower, 21 min, 4 main sets |
| Thu 30.01. | practice | practice | practice |
| Fri 31.01. | lower, 22 min, 4 main sets | nothing | nothing |

Days that differ from "one entry a day", every detail compared: today 9 (days 15, 16, 19, 20, 21, 23, 24, 25, 26), prototype 0.

**A tournament of seven days**, 20 to 26 January. Told to ATHLE, today only the first day is kept.

| Day | Today | Prototype |
|---|---|---|
| Sun 19.01. | recovery, 5 min | recovery, 5 min |
| Mon 20.01. | competition | competition |
| Tue 21.01. | practice | competition |
| Wed 22.01. | lower, 22 min, 4 main sets | competition |
| Thu 23.01. | practice | competition |
| Fri 24.01. | nothing | competition |
| Sat 25.01. | upper, 15 min, 4 main sets | competition |
| Sun 26.01. | nothing | competition |
| Mon 27.01. | core, 15 min | nothing |
| Tue 28.01. | practice | practice |

**The ski racer.** Camp entered as 18 to 26 January, both race weekends entered once, the first Sunday race moved to Wednesday. Compared with stage 6's journey a2, where someone typed nine hard practices and every race day by hand.

| Day | Today: camp from a calendar | Prototype: camp | By hand: nine hard practices |
|---|---|---|---|
| Fri 17.01. | travel, 20 min, 4 main sets | travel, 20 min, 4 main sets | travel, 20 min, 2 main sets |
| Sat 18.01. | practice | practice | practice |
| Sun 19.01. | nothing | practice | practice |
| Mon 20.01. | core, 16 min | practice | practice |
| Tue 21.01. | practice | practice | practice |
| Wed 22.01. | practice | practice | practice |
| Thu 23.01. | practice | practice | practice |
| Fri 24.01. | mobility, 10 min | practice | practice |
| Sat 25.01. | lower, 13 min, 4 main sets | practice | practice |
| Sun 26.01. | mobility, 10 min | practice | practice |
| Mon 27.01. | travel, 20 min, 6 main sets | nothing | nothing |
| Tue 28.01. | practice | practice | practice |
| Wed 29.01. | practice | practice | practice |

| Version | Days that differ from "by hand" | Sets of main lifts, whole journey |
|---|---|---|
| Camp not stored | 10, 11, 12, 13, 14, 18, 19, 20, 21, 26, 28, 29 | 48 |
| Today, camp from a calendar | 10, 11, 13, 14, 18, 19, 20, 21, 26, 28, 29 | 48 |
| Prototype, camp | 10, 11 | 42 |
| Prototype, camp marked hard | none | 46 |
| By hand | none | 46 |

## 4 · Journeys without new fields

| Journey | Days | Sets today | Sets prototype | Days with any difference |
|---|---|---|---|---|
| lab-01-basketball-16-inseason | 84 | 221 | 221 | 0 |
| lab-07-swimmer-sprinter-16 | 84 | 274 | 274 | 0 |
| lab-106-long-wrestler-12wk-weight | 84 | 248 | 248 | 0 |
| lab-109-safety-pain-before-taper | 56 | 267 | 267 | 0 |
| lab-13-tennis-15-limited-time | 70 | 434 | 434 | 0 |
| lab-18-conflict-tired-before-game | 28 | 329 | 329 | 0 |
| lab-23-variant-basketball-skips | 84 | 229 | 229 | 0 |
| lab-29-variant-tennis-prolonged | 70 | 300 | 300 | 0 |
| lab-33-volleyball-16-inseason-jumps | 56 | 158 | 158 | 0 |
| lab-58-judo-16-in-weight | 56 | 164 | 164 | 0 |
| season-a1-camp-as-travel | 49 | 246 | 246 | 0 |
| season-a2-camp-as-practice | 49 | 239 | 239 | 0 |
| season-a3-races-as-meets | 49 | 195 | 195 | 0 |
| season-a4-no-weather | 49 | 255 | 255 | 0 |
| season-b1-tournament-one-entry | 28 | 114 | 114 | 0 |
| season-b2-tournament-each-day | 28 | 109 | 109 | 0 |
| season-c1-all-meets | 77 | 243 | 243 | 0 |
| season-c2-only-big-ones | 77 | 295 | 295 | 0 |
| season-c3-not-qualified | 77 | 328 | 328 | 0 |
| season-d1-soccer-stays-active | 42 | 265 | 265 | 0 |
| season-d2-switched | 42 | 50 | 50 | 0 |
| season-e1-old-dates | 42 | 302 | 302 | 0 |
| season-e2-confirmed | 42 | 197 | 197 | 0 |

Compared: every field of the day except two labels, the entry's name and "key event". The second one does differ, on 12 days in 9 journeys: the lab writes it only on the first day of an entry with several days, the prototype on each. No session, set or reason follows from it there.

103 of 113 journeys of the simulation lab have no entry in the competition list. The prototype doesn't touch them, so they weren't played.

## Importance, maybe, cancelled

| Version | Taper days | Main sets | Days that differ from |
|---|---|---|---|
| Swimmer, importance "normal" | 16 | 103 | c2 as today: none |
| Swimmer, importance "matters" | 16 | 103 | c2 as today: none |
| Swimmer, importance "main" | 16 | 103 | c2 as today: none |
| Swimmer, all entered as "meet" (c1), today | 45 | 67 | c2: 0, 1, 2, 3, 4, 9, 10, 11, 12, 14, 15, 16, 17, 18, 23, 24, 25, 26, 28, 29, 30, 44, 45, 46, 47, 49, 50, 51, 52, 53, 60, 61, 63, 64, 75 |
| The same, prototype | 45 | 67 | c1 as today: none |
| Championship stays a maybe | 8 | 109 | c3, no championship: none |
| Championship confirmed the day after the qualifier | 16 | 103 | c2, known from the start: none |

**"We might play on Tuesday 21 January."** Soccer player.

- Maybe, never answered: days that differ from "no game": none
- Our guess, never answered: days that differ from "no game": none
- Confirmed a week before: days that differ from "known from the start": none
- Confirmed on the day: days that differ from "known from the start": 13, 14, 18, 19, 21, 22, 25, 26
- Cancelled a week before, back a day later: days that differ from "never cancelled": none
- Cancelled two days before, back one day before: days that differ from "never cancelled": 13

| Day | No game | Today: "tentative" counts as certain | Prototype: maybe | Prototype: confirmed on the day |
|---|---|---|---|---|
| Sat 18.01. | competition | competition | competition | competition |
| Sun 19.01. | recovery, 5 min | recovery, 5 min | recovery, 5 min | recovery, 5 min |
| Mon 20.01. | lower, 20 min, 4 main sets | primer, 19 min, 2 main sets | lower, 20 min, 4 main sets | lower, 20 min, 4 main sets |
| Tue 21.01. | practice | competition | practice | competition |
| Wed 22.01. | nothing | recovery, 5 min | nothing | recovery, 5 min |
| Thu 23.01. | practice | practice | practice | practice |
| Fri 24.01. | core, 15 min | lower, 21 min, 4 main sets | core, 15 min | core, 15 min |
| Sat 25.01. | nothing | upper, 15 min, 4 main sets | nothing | upper, 15 min, 4 main sets |

**Two sports.** Soccer active, every game under its own sport, compared with today (d1): days that differ: none.

## Checks

104 of 104 checks hold. 14 of them check that a known weakness is still there (bold in table 2), so nobody mistakes it for a success.

