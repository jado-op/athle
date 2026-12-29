# What belongs on Home

Project 2B, part 6. The order, the reasons and eighteen moments. The rules are the app's own (`NowCard`, `HomeList`, `HomeMessage`); proposals are marked.

## The model

Home has four places. Each has one job.

| Place | Job | How many |
|---|---|---|
| **The card** | The one thing that is true and useful now, with at most one main button | 1 |
| **Today** | Everything that belongs to today, done things ticked | As many as are real, at most 2 optional |
| **Next** | Tomorrow, and the next competition | 2 lines |
| **A message** | Something changed, or something is missing | 1 at a time, at most one offer a day. Health always shows |

The question that went wrong before was: practice is today *and* the game is tomorrow. The app's Home had an answer in "Next", but the pictures of all the moments show "Next" below the visible part of the screen almost every time. **Corrected:** the evening before a game the card's first line says it ("Thu, Oct 8 · Game tomorrow"), whatever the card is about. No extra row, no second card.

## What the card shows first

1. Training is paused (head injury, illness, strong pain)
2. A workout that was left open
3. A game or practice that starts soon, is on, or just ended
4. The check-in, only while it can still change the day
5. A game or practice later today
6. Today's workout
7. The evening questions
8. Done, or a rest day

Safety always wins. After that the rule is: **what the athlete can act on now, before what they can act on later, before what is over.**

## Rules

- **One main button.** Everything else is a quiet link or a row.
- **One question, one place.** If the card asks how practice was, the list doesn't.
- **Done stays.** A finished workout is named until midnight, also when practice or the evening questions take the card.
- **Optional looks optional.** An open circle now means "part of today": practice, a game, a workout. Easy movement, lessons, the check-in and the evening questions have no circle. **Corrected**, before they looked like duties not done. Nothing says "0 of 3".
- **Missing is not wrong.** No watch, no answer, no time: Home works and says nothing about it, or offers one line to add it.
- **A new thing explains itself once.** Then it is quiet.
- **Nothing is on Home because it wants attention.** No streaks, no unread counts, no "you haven't".

## Eighteen moments

Try them in the prototype ("Home, eighteen moments"). Each is answered by the real planner.

| Moment | Main thing | Main button | One tap away | Left out on purpose | Why now |
|---|---|---|---|---|---|
| First opening after setup | The first workout | Start | Why, a change, the week | Check-in, body numbers, the evening question | Everything is new, so nothing is marked as new |
| First morning | How the body feels after day one | Check in | Today's plan without answering | Yesterday’s workout | Muscles have a reading now |
| Before an optional check-in | Today’s workout | Start, or say what is different | Pain and illness, always asked before Start | The eight-question list | Only what changed overnight |
| Ordinary training day | Today’s workout | Start | Exercises, a change, the week | Finished check-in | Nothing, so nothing is said |
| Practice changed | The new plan for the free afternoon | Start | The week, before and after | The practice row | Practice is off, so there is time |
| Limited time | A workout that fits | Start | What was left out | The original length | It fits 20 minutes |
| No gym | A workout without a gym | Start | Exercises | Everything that needs machines | The gym is out for today only |
| Competition tomorrow | Fresh legs for tomorrow | Easy movement, if wanted | Game-day briefing | Heavy work | The game is one day away |
| Competition today | The game | Warm up | Fuel briefing, how it went (afterwards) | All training suggestions | It is game day |
| Rest day | Rest is the plan | None needed | Easy movement | Start button, reminders | Yesterday’s game is behind them |
| Interrupted workout | The unfinished workout | Continue | End it here | Everything else on the card | The workout is waiting where it stopped |
| Workout done | Today is done | None | The finished workout | Start button, extra training | One item is ticked |
| Evening reflection | How today went | Answer | Tomorrow | Training suggestions | Practice is over |
| Travel | Training is optional | Start, if it suits | Back to normal | The usual week | Travel is on until they say otherwise |
| No watch data | Today’s workout | Start | Sleep, if they want to type it | Empty sleep and recovery tiles | Nothing. Missing data is not an error |
| Safety: knee still hurts | Protecting the knee | Start the workout that leaves it out | Who to show it to | Everything that loads the knee | What was left out, and why |
| Safety: a sore spot from before | How the knee is now | Check in, knee first | Skip it, something new hurts, a change | Later workouts as if they were certain | Every plan hangs on that answer |
| Safety: head injury | No training until a doctor says so | What to do now | Emergency signs | Every workout, every list item | It stays until a doctor clears it |

## What the app does today and what we propose

| | The rebuilt app | Proposal |
|---|---|---|
| Before the check-in | The check-in takes the card, the workout waits | **Today's workout leads** with "Anything different this morning?" below. Pain and illness are still asked before Start. *Policy question: today the check-in leads by rule; needs both founders* |
| Competition tomorrow | Practice or easy workout; the first line names the game (corrected) | The game becomes the headline, with why today is easy |
| Rest day | "Rest day" | Says why (played yesterday) and when the next workout is |
| First days | Home's cards | The Living Week stays under the card, small, on every day. Practice, games and workouts in one picture instead of three lists |
| Something still hurts | Later days show normal workouts with minutes | Today's workout leaves the sore part out, as now. Later workouts are shown as **"Workout?"**: they are planned again each morning from the answer |

## What we don't know

Whether athletes see the main thing in two seconds, whether the "Next" lines are noticed, and whether the week on Home helps after day three. The athlete comparison asks the first two. Nobody has used this yet.
