# Changing one event, and how to store events

[Back to the summary](README.md). All code paths are in `app/Shared/Sources/`. This part is *read*, unless a row says *run*. It needs a check on a phone.

## Change one event

An event can change by hand, through Tell, in Edit week, or in a connected calendar. All four end in the same place: the plan is rebuilt, then the widgets, the Watch and the reminders are written (`MainTabView.swift:428`).

| Part | Updates? | Where, and what is missing |
|---|---|---|
| Home | Yes | Reads the events directly (`HomeView.swift:118`, `:254`) |
| Calendar | Yes | `ProgressTabView.swift:55` and following |
| Today's workout | Mostly | Events are part of its check (`TodayEngine.swift:428`). If the check-in said "game today", that answer stays when a calendar removes the game or the form moves it. Removing by hand is corrected (`CalendarSync.swift:91`). Rest of D4 |
| This week and next | Yes | `MainTabView.swift:546`. In the free version only the next game shapes the days before it (`ProGate.swift:177`) |
| Conditioning | Yes | Part of the same decision |
| Progression | Doesn't look at events | It knows lighter weeks only by calendar week and phase (`LiveSessionView.swift:1376`) |
| Competition preparation | Yes | The page reads the events. Result and chance belong to the old event and don't move with it |
| Twin, what it knows | **Not always** | It notices a new number of games, not a new date (`TwinKnowledgeStore.swift:27`) |
| Twin, insights | Yes | Uses the dates (`TodayEngine.swift:356`) |
| Recovery % | Not affected | Events aren't an input |
| Check-in | Yes for the question. The answer already given stays | See today's workout |
| Tell | Yes | Reads the events when it opens |
| Campus | Yes | Its suggestion reads the days to the next game (`HomeView.swift:273`) |
| Message about the change | **Often not** | Only for later days, up to a week ahead, and only when a kind of training appears or disappears (`PlanChanges.swift:47`) |
| Reminders | When the app is open | The evening note is written again on each rebuild. Trip reminders are never removed (`ReminderScheduler.swift:343`) |
| Widgets | When the app is open | `MainTabView.swift:431` |
| Watch | When the app is open | `PhoneWatchBridge.swift:45` |
| Parent page | After the next backup | `backend/src/routes/parent.js:151` |

**Three gaps matter most.**

1. **Nothing happens while the app is closed.** A connected calendar is read when the app opens, at most every three hours (`CalendarSync.swift:12`). If the coach cancels in the afternoon and the app stays closed, the phone still says "game tomorrow" at 20:00.
2. **A changed event is often a new event.** The identity of a calendar event contains its start in seconds. Undo in Edit week also creates a new event (`WeekBendView.swift:155`).
3. **What the athlete is told is narrow** (run):

| Change | Message |
|---|---|
| Race cancelled, tomorrow | "Tomorrow: Race → Rest day · race removed" |
| Race added in three days | "Monday: Legs → Race · race added" |
| Race moved from 9 am to 2 pm | Nothing |
| Second race on the same day | Nothing |
| Race cancelled today | Nothing |

## Time zones

The app stores most dates as a **moment**, and reads the day from the phone's current zone. No code reacts to a zone change.

| Stored as | Examples | After a flight |
|---|---|---|
| A calendar day ("2031-02-08") | Days without gym, busy days, extra practice, practice answers | Correct |
| A moment | Competitions, season start and end, days away | Flying west can move them to the day before |
| The exact second a week began | Exam weeks marked by hand | Not found in another zone, in either direction. Found again at home |

| Fact (run) | Entered in | Read in | Result |
|---|---|---|---|
| Race on 8 February, no time | New York | Berlin | 8 February, 06:00. The day is right, a time appears |
| Race on 8 February, no time | New York | Los Angeles | **7 February** |
| Race on 8 February, no time | Berlin | New York | **7 February** |
| Race in Austria at 09:30 | New York | Berlin | 15:30 |
| Exam week | either | the other | **Not an exam week** |
| Season's last day, 31 March | Berlin | New York | **Already post-season** |
| Away from 17 to 27 January | New York | Berlin | Correct |

For our skier: exams or races entered during the camp in Austria are wrong at home. Stage 2 [suspected these effects](../stage-2/01-athlete-model.md) and asked for a test. This is the test.

## Four ways to store it

| | A. More words | B. Optional fields on the competition | C. A new "event" with parts | D. A list beside it |
|---|---|---|---|---|
| Shape | New kinds: championship, camp, qualifier | `lastDay`, `importance`, `status`, `timeZone` on today's competition | An event has days, rounds, travel and a place | Same fields, stored apart and linked by ID |
| Example: three-day state meet | Three entries, "championship" | One entry, three days, "main event" | One event with three days and its flight | One old entry plus one extra |
| Existing data | Stays | Stays. Empty means one day, normal, confirmed | Every competition must be converted | Stays |
| Older app versions | Turn an unknown kind into a game | Ignore the fields. **When they save, the fields are lost** | Can't read it. Needs both forms for a time | Keep it untouched |
| Server | Nothing | Nothing. The list is stored as one text it doesn't read into | New export and parent page | One new list |
| Screens | Longer choice | Two more rows, hidden until needed | New form, new calendar view | As B |
| Who decides | The word again | The athlete | The athlete | The athlete |
| Main weakness | Repeats today's mistake | Old versions | Large, touches every reader | Links break when an ID changes (S6-2) |

**We recommend B, and store the four fields like D in the backup** until no older version is in use. That avoids the one real weakness of B. The link is safe only after S6-2 is fixed, so S6-2 comes first.

The register says C4 changes the server. We don't find that: the server has no table for competitions (`backend/src/routes/parent.js:155` reads the synced list). Only the parent page would need the last day.

**Camps and trips aren't competitions.** They become a date range with a kind: *camp* or *trip*. A camp counts as practice each day. That adds no training rule, because extra practices already behave this way in journey A.

C is right later, if ATHLE should ever manage rounds, heats or a team's travel. Nothing in today's journeys needs it.

### The fields

| Field | Values | Rule |
|---|---|---|
| First and last day | Calendar days | Never a moment |
| Start time and zone | Optional | Shown as local time at the place |
| Importance | Normal, Matters, Main event | The athlete chooses, as in [stage 3B](../stage-3b/04-athlete-and-season.md). Always starts at Normal. Changes no training until the coach has given the amounts |
| Status | Confirmed, Not yet, Cancelled | A cancelled event stays visible with a line through it, and can be brought back |

## Confirmed, proposed, assumed

Today everything stored is certain. We propose three levels.

| Level | Comes from | Shown as | May change training? |
|---|---|---|---|
| **Confirmed** | Typed or told by the athlete. A calendar event without a mark | Normal | Yes |
| **Proposed** | "Tentative" or "TBD" in a calendar. "We might play Sunday". "If I qualify" | "Not confirmed yet" | No. A week before, one question: "Is Sunday's race on?" |
| **Assumed** | Weekly practice days. Next season's dates copied from last year. Dates filled in at sign-up | "Usually" or "Our guess" | Weekly practice: yes, as today. Season dates: only after a yes |

Rules that keep it honest:

- A guess never becomes a fact by waiting.
- A confirmed event beats a proposed one, and both beat an assumption.
- A team calendar with an empty week doesn't bring back the assumed practice without asking (S6-12).
- No message to the Lock Screen about an unconfirmed event.
- On the day itself the check-in still asks. If the answer is "I'm competing", that counts.

**One risk.** If a proposed race is real and nobody answers, training isn't eased before it. The alternative is to treat it as confirmed for the last two days. That trains less, never more. Dominik and the coach should choose.

## How to test a fix

1. The time zone table must show the same day in every zone.
2. A removed calendar race stays removed after a 30-minute move and after a flight.
3. Journeys b1 and b2 must give the same days.
4. Journeys without the new fields must not change by a single set.
5. An older version saves its list. The new fields are still there.
