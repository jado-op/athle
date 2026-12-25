# The same 40 messages, read by the redesign branch

`claude/ux-fixes` at `4971bba`, only read, never changed. Same messages, same counting as in [results.md](results.md).

| Kind of message | right | partly | missed | WRONG |
|---|---|---|---|---|
| one event | 5 | 0 | 1 | 0 |
| arrival and start | 0 | 0 | 1 | 2 |
| several events | 2 | 1 | 1 | 1 |
| pasted table | 1 | 0 | 1 | 1 |
| change | 3 | 1 | 0 | 2 |
| cancelled | 4 | 0 | 1 | 0 |
| longer | 3 | 1 | 0 | 1 |
| noise | 3 | 0 | 1 | 1 |
| long | 1 | 0 | 0 | 1 |
| **All** | 22 | 3 | 6 | 9 |

| # | Message | Facts in it | What Tell offered | Says something wasn't used | |
|---|---|---|---|---|---|
| 01 | Game Saturday 1/18 at 2pm vs Lincoln. Be there at 1. White jerseys! | game 01-18 14:00 | game 01-18 14:00 | yes | right |
| 02 | Hi team, reminder that we have a match on Sunday, January 19 at 11:30 AM. Arrival 10:45. | game 01-19 11:30 | game 01-19 11:30 | yes | right |
| 03 | hey guys game tmrw 10am home field, bring both kits | game 01-11 10:00 | game 01-11 10:00 |  | right |
| 04 | Scrimmage next Wednesday 5:30pm against Oak Hill | game 01-15 17:30 | game 01-15 17:30 |  | right |
| 05 | Spiel am Samstag, 18.01. um 14 Uhr in Neustadt. Treffpunkt 12:45 Uhr am Vereinsheim. | game 01-18 14:00 | game 01-18 14:00 | yes | right |
| 06 | Hallo zusammen, am Sonntag spielen wir um 11 Uhr gegen Bergheim. Bitte weiße Trikots mitbringen! | game 01-12 11:00 | nothing | yes | missed |
| 07 | Saturday: meet at 9:15, kickoff 10:30 vs Rovers | game 01-11 10:30 | game 01-11 09:15 |  | WRONG |
| 08 | Bus leaves 7am sharp on January 25. Game starts at 10. Back around 3pm. | game 01-25 10:00 | nothing | yes | missed |
| 09 | Abfahrt Samstag 25.1. um 8:00, Anpfiff 10:30 Uhr. | game 01-25 10:30 | game 01-25 08:00 |  | WRONG |
| 10 | Next two weeks: Tues practice 6pm, Thurs practice 6pm, Sat 1/18 game 1pm @ Lincoln, Sat 1/25 game 3pm home vs Oak Hill. | game 01-18 13:00; game 01-25 15:00 | practice 01-14; game 01-18 13:00; game 01-25 15:00 | yes | WRONG |
| 11 | Games this month: ⏎ 1/18 vs Lincoln 1:00 PM ⏎ 1/22 @ Oak Hill 6:30 PM ⏎ 1/25 vs Rovers 1:00 PM ⏎ 1/31 @ Central 7:00 PM | game 01-18 13:00; game 01-22 18:30; game 01-25 13:00; game 01-31 19:00 | nothing | yes | missed |
| 12 | We play Saturday and Sunday this weekend, both at noon | game 01-11 12:00; game 01-12 12:00 | game 01-11 12:00; game 01-12 12:00 |  | right |
| 13 | Unsere nächsten Spiele: 18.01. 13:00 gegen Neustadt, 22.01. 18:30 in Bergheim, 25.01. 13:00 gegen Rot-Weiß | game 01-18 13:00; game 01-22 18:30; game 01-25 13:00 | game 01-18 13:00 |  | partly |
| 14 | Extra practice Wednesday at 5. Game on Saturday the 18th at 1. | practice 01-15; game 01-18 13:00 | practice 01-15; game 01-18 13:00 |  | right |
| 15 | DATE  OPPONENT  TIME  LOCATION ⏎ Sat 01/18  Lincoln HS  1:00 PM  Away ⏎ Wed 01/22  Oak Hill  6:30 PM  Home ⏎ Sat 02/01  Central  11:00 AM  Away | game 01-18 13:00; game 01-22 18:30; game 02-01 11:00 | away 01-10 x7 | yes | WRONG |
| 16 | Datum / Gegner / Anstoß / Ort ⏎ Sa 18.01.2031 / SV Neustadt / 14:00 / Heim ⏎ So 26.01.2031 / TSV Bergheim / 10:30 / Auswärts | game 01-18 14:00; game 01-26 10:30 | nothing | yes | missed |
| 17 | Fixtures ⏎ 18/01/2031 KO 14:00 Rovers (H) ⏎ 25/01/2031 KO 10:30 United (A) | game 01-18 14:00; game 01-25 10:30 | game 01-18 14:00; game 01-25 10:30 | yes | right |
| 18 | Heads up: Saturday's game on the 18th is moved to Sunday the 19th, same time. | -game 01-18; game 01-19 13:00 | -game 01-18; game 01-19 |  | partly |
| 19 | The game on January 18 has been moved to January 19 at 3pm because of the snow. | -game 01-18; game 01-19 15:00 | -game 01-18; game 01-19 15:00 |  | right |
| 20 | Time change! January 18 game now starts at 4pm instead of 1pm | game 01-18 16:00 | game 01-18 16:00 | yes | right |
| 21 | Achtung: Das Spiel am 18.01. wird auf den 19.01. um 15 Uhr verlegt. | -game 01-18; game 01-19 15:00 | -game 01-18; game 01-19 19:01 |  | WRONG |
| 22 | Practice Thursday is moved to Wednesday at 6 because the gym is taken | -practice 01-16; practice 01-15 | -practice 01-16; practice 01-15 | yes | right |
| 23 | Thursday practice starts at 7 instead of 6 this week | practice-time 01-16 19:00 | practice 01-16 |  | WRONG |
| 24 | Game on January 18 is CANCELLED, fields are closed. New date to follow. | -game 01-18 | -game 01-18 | yes | right |
| 25 | No practice Tuesday, coach is away. See you Thursday! | -practice 01-14 | -practice 01-14 | yes | right |
| 26 | Training am Dienstag fällt aus, Trainer krank. Donnerstag wie immer. | -practice 01-14 | -practice 01-14 | yes | right |
| 27 | Das Spiel am 25.01. ist abgesagt. | -game 01-25 | -game 01-25 |  | right |
| 28 | Saturday 1/18 is off, we'll make it up on Wednesday 1/29 at 6pm | -game 01-18; game 01-29 18:00 | nothing | yes | missed |
| 29 | Winter Classic tournament January 24-26 in Springfield. Schedule comes Wednesday. Hotel info attached. | tournament 01-24; tournament 01-25; tournament 01-26 | tournament 01-24; tournament 01-25; tournament 01-26 | yes | right |
| 30 | Turnier vom 24.01. bis 26.01. in Hamburg, Anreise Freitagmittag. | tournament 01-24; tournament 01-25; tournament 01-26 | tournament 01-24; tournament 01-25; tournament 01-26 |  | right |
| 31 | Midterms are the week of January 20, so no practice that week. | exam 01-20; -practice 01-20 x7 | exam 01-20; -practice 01-20 |  | partly |
| 32 | Team trip to Boston Thursday January 16 to Friday January 17, no gym there | away 01-16 x2 | away 01-16 x2; noGym(from: 2031-01-16 05:00:00 +0000, days: 1) |  | WRONG |
| 33 | Klassenfahrt vom 20.01. bis 24.01. | away 01-20 x5 | away 01-20 x5 |  | right |
| 34 | Can anyone drive on Saturday? I have 3 seats, leaving at 8. Also who has the ball bag? | nothing | nothing | yes | right |
| 35 | U14 has a game on Sunday at 9, U17 is free this weekend | nothing | game 01-11 09:00 |  | WRONG |
| 36 | Great win last Saturday everyone! 3-1! Photos are online. Payment for the jackets is due January 20. | result | nothing | yes | missed |
| 37 | We might have a friendly on January 29 if we find a team, will confirm | nothing | nothing | yes | right |
| 38 | Wer kann am Samstag Kuchen mitbringen? Fahrgemeinschaft ab 8 Uhr. Danke an alle Eltern! | nothing | nothing | yes | right |
| 39 | Dear athletes and parents, ⏎  ⏎ Thank you for a great start to the year. Our next league game is on Saturday, January 18, at 1:00 PM at Lincoln High School (12 Park Road). Please arrive by 12:00 in warm-ups. ⏎ Practice on Thursday, January 16 is cancelled because of the school concert. ⏎ The team dinner is on January 23 at 6:30 PM. ⏎  ⏎ Best, ⏎ Coach Miller | game 01-18 13:00; -practice 01-16 | game 01-18 13:00; -practice 01-16 | yes | right |
| 40 | Liebe Eltern, liebe Spielerinnen, ⏎ unser nächstes Heimspiel ist am Samstag, den 18. Januar, um 15:30 Uhr. Treffpunkt ist um 14:15 Uhr in der Kabine. ⏎ Das Training am Donnerstag, 16. Januar entfällt. ⏎ Am 23. Januar ist um 19 Uhr Elternabend. ⏎ Viele Grüße | game 01-18 15:30; -practice 01-16 | game 01-18 15:30; practice 01-16 | yes | WRONG |
