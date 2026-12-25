# What the app reads: Tell, calendar files, time zones

Made by `run.sh` from the app's own code. All sentences and events are invented.

## Tell (now = Friday 10 January 2031, New York)

Already in the app: races on Sunday 12, Saturday 18 and Sunday 19 January.

| Sentence | Changes offered | Shown as not understood |
|---|---|---|
| race on Saturday January 18 | meet 01-18 |  |
| races on January 18 and January 19 |  | yes |
| tournament Friday to Sunday | tournament 01-10; tournament 01-11; tournament 01-12 |  |
| tournament from January 20 to January 26 | tournament 01-20 |  |
| state championship on February 8 | tournament 02-08 |  |
| important race on February 8 | meet 02-08 |  |
| qualifier on February 8, and if I qualify the final is on March 1 | meet 02-08 |  |
| Sunday's race is cancelled because of the weather | remove competition 01-12 |  |
| Sunday's race got postponed |  | yes |
| the race on Sunday is moved to Wednesday | remove competition 01-12; meet 01-15 |  |
| the race on Sunday is postponed to Wednesday | remove competition 01-12; meet 01-15 |  |
| the race on Sunday was cancelled and is now on Wednesday | remove competition 01-12 |  |
| training camp from January 18 to January 26 | season pre 01-18 |  |
| ski camp in Austria from January 18 to January 26 |  | yes |
| I'm flying to Europe on January 17 and back on January 27 | travel 01-17 for 1 d |  |
| I'm travelling from January 17 to January 27 | travel 01-17 for 11 d |  |
| winter break until January 20 | holiday 01-10 for 11 d |  |
| exams from February 3 to February 7 | exam week of 02-03 |  |
| exams next week | exam week of 01-13 |  |
| practice every Monday and Wednesday from now on |  | yes |
| no practice next week | practice off 01-13 for 7 d |  |
| season starts on November 15 | season in 11-15 |  |
| my basketball season starts on February 1 | season in 02-01 |  |
| I'm not playing soccer anymore |  | yes |
| we have a new coach |  | yes |
| two games on Saturday |  | yes |
| we might have a game on Sunday |  | yes |
| race on Sunday if the weather is good | meet 01-12 |  |

## Calendar file

| Event in the file | ATHLE reads |
|---|---|
| Slalom Race, 18 Jan | game (meet) 2031-01-18 |
| Giant Slalom - FIS Oberstdorf, 18 Jan | other 2031-01-18 |
| State Championship, 14-16 March (one event) | game (game) 2031-03-14 |
| Winter Cup, 24-26 Jan (one event) | game (tournament) 2031-01-24 |
| Training Camp Austria, 18-26 Jan (one event) | practice 2031-01-18 |
| Race, status TENTATIVE | game (meet) 2031-01-18 |
| Race, status CANCELLED | game (meet) 2031-01-19, cancelled |
| Race postponed (in the title) | game (meet) 2031-01-19, cancelled |
| Game (TBD) | game (game) 2031-03-08 |
| Team flight to Munich | other 2031-01-17 |
| Practice monthly rule | practice 2031-01-06 |

## The same facts after the phone changes time zone

| Fact | Set in | Then read in | Before | After |
|---|---|---|---|---|
| Race without a time (midnight) | New York | Berlin | 2031-02-08 00:00 | 2031-02-08 06:00 |
| Race without a time (midnight) | New York | Los Angeles | 2031-02-08 00:00 | 2031-02-07 21:00 |
| Race without a time (midnight) | Berlin | New York | 2031-02-08 00:00 | 2031-02-07 18:00 |
| Race in Austria at 09:30, typed in at home | New York | Berlin | 2031-01-25 09:30 | 2031-01-25 15:30 |
| Exam week 3-9 Feb marked by hand: is Tuesday in it? | New York | Berlin | true | false |
| Exam week 3-9 Feb marked by hand: is Tuesday in it? | Berlin | New York | true | false |
| Travelling 17-27 January, told at home: which days count, at noon | New York | Berlin | 17 18 19 20 21 22 23 24 25 26 27 | 17 18 19 20 21 22 23 24 25 26 27 |
| Season 1 Feb - 31 March: phase on 31 March | Berlin | New York | IN_SEASON | POST_SEASON |

## A connected calendar while travelling: does an event keep its identity?

The athlete removed it or changed it by hand; that is remembered under the event's id.

| Event | Same id in Berlin as in New York? | Start in Berlin |
|---|---|---|
| All day | **no** | 2031-01-18 00:00 |
| 09:30 with no zone | **no** | 2031-01-18 09:30 |
| 09:30 with its zone (TZID=America/New_York) | yes | 2031-01-18 15:30 |
| In UTC | yes | 2031-01-18 15:30 |
| Same zone, start moved from 09:30 to 10:00 | **no** | |

## Practice from a calendar in a week without practice

Practice set by hand: Monday and Wednesday. nil = the days set by hand apply again.

| Week | Calendar says about Monday |
|---|---|
| Practice on Monday | true |
| Monday marked as cancelled | false |
| Winter break, practices taken out | **nil** |

## Next season (season stored: 15 Nov 2030 - 31 March 2031)

| Day | Phase | Offered on Home |
|---|---|---|
| 2031-03-31 | IN_SEASON | nothing |
| 2031-04-20 | POST_SEASON | nothing |
| 2031-05-01 | OFF_SEASON | 2031-11-15 to 2032-03-31 |
| 2031-09-20 | OFF_SEASON | 2031-11-15 to 2032-03-31 |
| 2031-11-15 | OFF_SEASON | 2031-11-15 to 2032-03-31 |
| 2032-01-10 | OFF_SEASON | 2031-11-15 to 2032-03-31 |

## What the athlete is told when the plan changes

| Change | Line |
|---|---|
| Race cancelled, tomorrow | Tomorrow: Race → Rest day · race removed |
| Race added on a gym day in 3 days | Monday: Legs → Race · race added |
| Race moved from 9 am to 2 pm | nothing |
| A second race the same day | nothing |
| Race cancelled today | nothing |
