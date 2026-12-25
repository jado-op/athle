# Zero to one: what ATHLE could be that nothing else is

For Dominik and Jacob. 2026-12-25. The investigation asked for in the [vision](../../VISION.md). All athletes are invented. **Ideas and drawings, no change to the app.**

## The answer in one page

**Our hypothesis: a young athlete's biggest problem isn't a missing workout. Life keeps changing, everybody knows a part of it, and nobody holds it together.** The coach knows practice, school knows the exams, the physio knows the knee, parents know the trip. The athlete is the only link, and carries it in their head.

Every app we read about asks the athlete to do that work: type it in, answer, log. **So the zero-to-one step isn't more intelligence about the body. It is to carry the athlete's life for them, and let them see and decide what follows.**

> ### The defining experience
> **Tell ATHLE once. See what changes. Try it before you decide.**

It extends "it listens" from the [founder report](../stage-7/README.md): listening includes the coach's message and the physio's rule, and answering includes "what if".

**The five strongest ideas** of 19. [Step by step](walkthroughs.md)

| | Idea | In one line | How solid is the ground? |
|---|---|---|---|
| 1 | **Rules from people you trust** | "My physio said no jumping", and every plan obeys | Problem well documented for serious injuries. We found nobody who does it with a source and a date. Needs a clinician |
| 2 | **Try it first** | See your week with the extra game before you say yes | Problem documented, idea untested. A cycling app does something close |
| 3 | **Bring the message** | Share the coach's message, and the week is right | **No study found that shows the problem.** Reading messages exists already; changing the training from them we didn't find. Ask athletes first |
| 4 | **You plan, it checks** | ATHLE hands over the planning, step by step | The skill matters. Nobody has shown that an app can teach it |
| 5 | **Then and now** | Your own development, in what you did and what you wrote | Exists for data lovers. Not found in an athlete's own words |

**And one idea to test before all others, because it could prove us wrong:** *Quiet by default*. In the best study we found, athletes left alone with a daily tool kept it up 28 % of the time, in team sports 8 %. With a coach behind it, 84 %. ATHLE's athletes are mostly alone.

**[Try the first three](prototype/index.html)** (open the file in a browser) · [All 19 ideas](concepts.md) · [Evidence](evidence.md) · [What the engine can already do](../experiments/zero-to-one/README.md)

## What our engine can already do

We tried the first three with the app's own code and invented people. [Method and results](../experiments/zero-to-one/README.md)

| Idea | Result | Honest reading |
|---|---|---|
| **Rules from people you trust** | Not with today's inputs. A test filter removed every labelled jump on 1,392 invented days | Possible. But some drills carry the wrong label, so a person has to check the exercises first |
| **Try it first** | Works. Five of six changes alter the week, worked out in under half a second on our computer | Buildable. It also **exposed the plan**: exams change nothing in this week, and an extra practice *adds* gym time. Settle that first, with a coach |
| **Bring the message** | 40 messages: 13 right, 7 partly, 11 missed, **9 wrong** | Not ready. The wrong ones look believable, for example the arrival time as kickoff |

**One fault affects today's app.** Tell already reads such sentences. "Das Spiel am 25.01. ist abgesagt" (the game is off) offers to *add* the game, and "Saturday the 18th" becomes the 11th. Athletes still have to confirm. **Jacob's branch already corrects both:** the same 40 messages give 22 right instead of 13. Still wrong there: "Das Training … entfällt" (practice is off) offers the practice, a departure time taken as kickoff, and a date read as a time.

## The fifteen questions

**1 · Which problems are poorly solved today?** **Well documented:** not saying that something is wrong, returning too early, daily questions nobody keeps answering, school against sport. **Our guess so far:** plans that change by message, advice from several adults that doesn't fit, history lost with a new coach. Products exist for parts of each; none we found connects them. [Evidence](evidence.md)

**2 · What is done by hand that we could take away?** Typing schedules. Moving workouts after every change. Remembering what the physio said. Explaining themselves again to each new coach.

**3 · What becomes more useful when connected?** Practice + exams + trips: free time that really exists. A professional's rule + the exercise list: a workout one can trust. Own words + own numbers over years: a story instead of a chart.

**4 · Which decisions are hard without context?** "Can I play the extra game?" "What do I drop in the exam week?" "Two workouts missed, do I catch up?" "Do I need rest, or am I just unmotivated?" For the first three ATHLE can show consequences for the *plan*. The fourth it can only help to ask.

**5 · After 100 days, but not on day one?** Know the real week, not the planned one. Know which exercises this athlete keeps swapping. Show a first honest "then and now". Say which patterns it still *doesn't* see.

**6 · After four years?** Put 13 beside 17. Start every season where the last one ended. Hand the athlete a record that is theirs. And ideally: be needed less.

**7 · What would they miss tomorrow?** Today, honestly: a workout that fits, and not much that couldn't be replaced in a week. With these ideas: the one place that knows their whole week, and their own history.

**8 · What would they show a teammate?** Sharing the coach's message and watching the week rearrange itself. It takes ten seconds and everyone in that chat got the same message. (Our guess, not tested.)

**9 · What stays after they stop using it?** How to plan a week around a game. How to tell tired from hurt, and whom to ask. That one good day proves little. How to talk to a coach.

**10 · Which assumptions should we challenge?**

| Usual assumption | Our doubt |
|---|---|
| The athlete enters the data | The data already exists, in messages and calendars |
| More questions, better plan | Only a question that can change today is worth asking |
| A score is the product | A score judges. A change helps |
| The app knows best | The physio, the coach and often the athlete know better |
| Daily use is success | A good week with three openings is success |
| Keep users as long as possible | Teach them to plan without us. Our bet, unproven: they stay because they want to |
| Personal means knowing much | Personal means getting *this* week right |

**11 · Where can we remove an interaction?** The daily check-in on ordinary days (test it). Typing dates. "Log practice" when the calendar knows it. Opening the app to see today.

**12 · What does today's technology newly allow?** Reading text from a photo on the phone itself, offline. Planning a whole changed week in moments. Speech understood on the phone. None of it needs an outside AI or a server.

**13 · What could protect us in the long run?** Not the engine: rules can be copied. **Trust plus history.** The athlete's own years, corrections and words, and a promise kept that coaches and parents don't read them. Second, the hard, dull work of understanding how teams really write, in every sport and language.

**14 · What must ATHLE never become?** A tool that watches teenagers for coaches, parents or clubs · a ranking · a doctor · a forecast of injuries · a feed · a food or weight controller · a voice that makes people feel guilty · an app that pretends to know.

**15 · From a blank canvas, what would we do differently?**

- Begin with **the week**, not with the workout, the body or a profile.
- First question: "Share your team's plan", not "What is your goal?"
- One engine, one list of facts, from the first day.
- Every plan can be tried, changed and undone.
- Far fewer things: no scores at the start, no 1,000 exercises, no menu of extras. Five sports done fully, then more. *(We keep all sports. Removing one now would hurt athletes who rely on it.)*
- The Twin would begin as a diary that can count, and earn its pictures later.
- Test with six athletes before the second feature.

**What we'd build the same way:** training decided on the phone, pain first, comparing only with oneself, no outside AI, an honest "I don't know".

## Where these ideas argue with our own direction

- **Quiet by default** says the daily check-in may be wrong, with the best evidence on its side. U1's card "How are you today?" assumes it. Test both before polishing one.
- **ATHLE without opening ATHLE** says Home matters less than the Lock Screen and the calendar.
- **You plan, it checks** makes the daily decision, our core, smaller over time.
- **Rules from people you trust** puts another voice above the engine. We think that is right.
- Jacob ended "Downloads", "Train together" and other extras on purpose. None of the five brings one back. *Bring the message* must go **through Tell**, his one door for input, not beside it.

## The strongest objections

1. **"This is a calendar app."** Only if training doesn't change with it. The calendar is the input, not the product.
2. **"Apple or Google could read messages too."** Likely, and then it gets easier for us. They won't plan the training.
3. **"Is that even a problem?"** We don't know. Ask ten athletes: *Show me the last change to your plan. How did you hear about it?* If it's rare, the third idea drops out.
4. **"Fix the basics first."** Yes. That is the [roadmap](../stage-7/06-roadmap.md): these are experiments beside it until athletes have shown that they want them.
