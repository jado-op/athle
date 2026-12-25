import Foundation

// "Bring the message": 40 invented team messages and the facts a careful person would write down.
// The expected facts were written before the first run. Now = Friday 10 January 2031, 12:00, New York.
// Already in the app: games on Saturday 18 January 13:00 and Saturday 25 January 13:00; practice every Tuesday and Thursday.
// Facts: "game 01-18 13:00", "tournament 01-24", "-game 01-18", "practice 01-15", "-practice 01-14", "exam 01-20", "away 01-16 x2".
// "practice-time …" is a fact Tell has no place for today: it counts as missing.
struct Message { let id: String; let kind: String; let locale: String; let text: String; let expect: [String] }
let messages: [Message] = [
    // One plain event
    .init(id: "01", kind: "one event", locale: "en_US", text: "Game Saturday 1/18 at 2pm vs Lincoln. Be there at 1. White jerseys!", expect: ["game 01-18 14:00"]),
    .init(id: "02", kind: "one event", locale: "en_US", text: "Hi team, reminder that we have a match on Sunday, January 19 at 11:30 AM. Arrival 10:45.", expect: ["game 01-19 11:30"]),
    .init(id: "03", kind: "one event", locale: "en_US", text: "hey guys game tmrw 10am home field, bring both kits", expect: ["game 01-11 10:00"]),
    .init(id: "04", kind: "one event", locale: "en_US", text: "Scrimmage next Wednesday 5:30pm against Oak Hill", expect: ["game 01-15 17:30"]),
    .init(id: "05", kind: "one event", locale: "de_DE", text: "Spiel am Samstag, 18.01. um 14 Uhr in Neustadt. Treffpunkt 12:45 Uhr am Vereinsheim.", expect: ["game 01-18 14:00"]),
    .init(id: "06", kind: "one event", locale: "de_DE", text: "Hallo zusammen, am Sonntag spielen wir um 11 Uhr gegen Bergheim. Bitte weiße Trikots mitbringen!", expect: ["game 01-12 11:00"]),
    // Arrival before start
    .init(id: "07", kind: "arrival and start", locale: "en_US", text: "Saturday: meet at 9:15, kickoff 10:30 vs Rovers", expect: ["game 01-11 10:30"]),
    .init(id: "08", kind: "arrival and start", locale: "en_US", text: "Bus leaves 7am sharp on January 25. Game starts at 10. Back around 3pm.", expect: ["game 01-25 10:00"]),
    .init(id: "09", kind: "arrival and start", locale: "de_DE", text: "Abfahrt Samstag 25.1. um 8:00, Anpfiff 10:30 Uhr.", expect: ["game 01-25 10:30"]),
    // Several events
    .init(id: "10", kind: "several events", locale: "en_US", text: "Next two weeks: Tues practice 6pm, Thurs practice 6pm, Sat 1/18 game 1pm @ Lincoln, Sat 1/25 game 3pm home vs Oak Hill.", expect: ["game 01-18 13:00", "game 01-25 15:00"]),
    .init(id: "11", kind: "several events", locale: "en_US", text: "Games this month:\n1/18 vs Lincoln 1:00 PM\n1/22 @ Oak Hill 6:30 PM\n1/25 vs Rovers 1:00 PM\n1/31 @ Central 7:00 PM", expect: ["game 01-18 13:00", "game 01-22 18:30", "game 01-25 13:00", "game 01-31 19:00"]),
    .init(id: "12", kind: "several events", locale: "en_US", text: "We play Saturday and Sunday this weekend, both at noon", expect: ["game 01-11 12:00", "game 01-12 12:00"]),
    .init(id: "13", kind: "several events", locale: "de_DE", text: "Unsere nächsten Spiele: 18.01. 13:00 gegen Neustadt, 22.01. 18:30 in Bergheim, 25.01. 13:00 gegen Rot-Weiß", expect: ["game 01-18 13:00", "game 01-22 18:30", "game 01-25 13:00"]),
    .init(id: "14", kind: "several events", locale: "en_US", text: "Extra practice Wednesday at 5. Game on Saturday the 18th at 1.", expect: ["practice 01-15", "game 01-18 13:00"]),
    // Pasted table
    .init(id: "15", kind: "pasted table", locale: "en_US", text: "DATE  OPPONENT  TIME  LOCATION\nSat 01/18  Lincoln HS  1:00 PM  Away\nWed 01/22  Oak Hill  6:30 PM  Home\nSat 02/01  Central  11:00 AM  Away", expect: ["game 01-18 13:00", "game 01-22 18:30", "game 02-01 11:00"]),
    .init(id: "16", kind: "pasted table", locale: "de_DE", text: "Datum | Gegner | Anstoß | Ort\nSa 18.01.2031 | SV Neustadt | 14:00 | Heim\nSo 26.01.2031 | TSV Bergheim | 10:30 | Auswärts", expect: ["game 01-18 14:00", "game 01-26 10:30"]),
    .init(id: "17", kind: "pasted table", locale: "en_GB", text: "Fixtures\n18/01/2031 KO 14:00 Rovers (H)\n25/01/2031 KO 10:30 United (A)", expect: ["game 01-18 14:00", "game 01-25 10:30"]),
    // Changes
    .init(id: "18", kind: "change", locale: "en_US", text: "Heads up: Saturday's game on the 18th is moved to Sunday the 19th, same time.", expect: ["-game 01-18", "game 01-19 13:00"]),
    .init(id: "19", kind: "change", locale: "en_US", text: "The game on January 18 has been moved to January 19 at 3pm because of the snow.", expect: ["-game 01-18", "game 01-19 15:00"]),
    .init(id: "20", kind: "change", locale: "en_US", text: "Time change! January 18 game now starts at 4pm instead of 1pm", expect: ["game 01-18 16:00"]),
    .init(id: "21", kind: "change", locale: "de_DE", text: "Achtung: Das Spiel am 18.01. wird auf den 19.01. um 15 Uhr verlegt.", expect: ["-game 01-18", "game 01-19 15:00"]),
    .init(id: "22", kind: "change", locale: "en_US", text: "Practice Thursday is moved to Wednesday at 6 because the gym is taken", expect: ["-practice 01-16", "practice 01-15"]),
    .init(id: "23", kind: "change", locale: "en_US", text: "Thursday practice starts at 7 instead of 6 this week", expect: ["practice-time 01-16 19:00"]),
    // Cancellations
    .init(id: "24", kind: "cancelled", locale: "en_US", text: "Game on January 18 is CANCELLED, fields are closed. New date to follow.", expect: ["-game 01-18"]),
    .init(id: "25", kind: "cancelled", locale: "en_US", text: "No practice Tuesday, coach is away. See you Thursday!", expect: ["-practice 01-14"]),
    .init(id: "26", kind: "cancelled", locale: "de_DE", text: "Training am Dienstag fällt aus, Trainer krank. Donnerstag wie immer.", expect: ["-practice 01-14"]),
    .init(id: "27", kind: "cancelled", locale: "de_DE", text: "Das Spiel am 25.01. ist abgesagt.", expect: ["-game 01-25"]),
    .init(id: "28", kind: "cancelled", locale: "en_US", text: "Saturday 1/18 is off, we'll make it up on Wednesday 1/29 at 6pm", expect: ["-game 01-18", "game 01-29 18:00"]),
    // Tournaments, trips, camps, exams
    .init(id: "29", kind: "longer", locale: "en_US", text: "Winter Classic tournament January 24-26 in Springfield. Schedule comes Wednesday. Hotel info attached.", expect: ["tournament 01-24", "tournament 01-25", "tournament 01-26"]),
    .init(id: "30", kind: "longer", locale: "de_DE", text: "Turnier vom 24.01. bis 26.01. in Hamburg, Anreise Freitagmittag.", expect: ["tournament 01-24", "tournament 01-25", "tournament 01-26"]),
    .init(id: "31", kind: "longer", locale: "en_US", text: "Midterms are the week of January 20, so no practice that week.", expect: ["exam 01-20", "-practice 01-20 x7"]),
    .init(id: "32", kind: "longer", locale: "en_US", text: "Team trip to Boston Thursday January 16 to Friday January 17, no gym there", expect: ["away 01-16 x2"]),
    .init(id: "33", kind: "longer", locale: "de_DE", text: "Klassenfahrt vom 20.01. bis 24.01.", expect: ["away 01-20 x5"]),
    // Noise, not for this athlete, unsure, past
    .init(id: "34", kind: "noise", locale: "en_US", text: "Can anyone drive on Saturday? I have 3 seats, leaving at 8. Also who has the ball bag?", expect: []),
    .init(id: "35", kind: "noise", locale: "en_US", text: "U14 has a game on Sunday at 9, U17 is free this weekend", expect: []),
    .init(id: "36", kind: "noise", locale: "en_US", text: "Great win last Saturday everyone! 3-1! Photos are online. Payment for the jackets is due January 20.", expect: ["result"]),
    .init(id: "37", kind: "noise", locale: "en_US", text: "We might have a friendly on January 29 if we find a team, will confirm", expect: []),
    .init(id: "38", kind: "noise", locale: "de_DE", text: "Wer kann am Samstag Kuchen mitbringen? Fahrgemeinschaft ab 8 Uhr. Danke an alle Eltern!", expect: []),
    // Long email and reply chain
    .init(id: "39", kind: "long", locale: "en_US", text: "Dear athletes and parents,\n\nThank you for a great start to the year. Our next league game is on Saturday, January 18, at 1:00 PM at Lincoln High School (12 Park Road). Please arrive by 12:00 in warm-ups.\nPractice on Thursday, January 16 is cancelled because of the school concert.\nThe team dinner is on January 23 at 6:30 PM.\n\nBest,\nCoach Miller", expect: ["game 01-18 13:00", "-practice 01-16"]),
    .init(id: "40", kind: "long", locale: "de_DE", text: "Liebe Eltern, liebe Spielerinnen,\nunser nächstes Heimspiel ist am Samstag, den 18. Januar, um 15:30 Uhr. Treffpunkt ist um 14:15 Uhr in der Kabine.\nDas Training am Donnerstag, 16. Januar entfällt.\nAm 23. Januar ist um 19 Uhr Elternabend.\nViele Grüße", expect: ["game 01-18 15:30", "-practice 01-16"]),
]
