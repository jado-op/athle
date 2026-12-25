# The first 100 days, and the second year

Part 4. A plan to test. No athlete has been observed; what athletes want at each point is our assumption and is marked so in the test kit.
Numbers about today's app: master, counted on simulator pictures ([stage 4](../stage-4/01-findings.md)).

## The answer in short

- **Today** the first workout sits behind **27 pages and about 1,350 words**. Reading alone takes five to seven minutes at a normal pace.
- **Jacob's new setup asks five questions on seven pages** and ends at the first workout. That is the right shape. We suggest removing or moving nothing from it, only two additions below.
- **ATHLE needs four things to build a safe first workout**: birthday, sport, equipment, lifting experience, plus one question before the first *start*: does anything hurt, are you ill?
- **Everything else can wait for the moment it helps.** Then the athlete also sees why it is asked.
- **It works without a watch, without a profile and without history**, but its strongest promise, reacting to you, needs one answer. So the first proof should be: *say one thing, see today change.*

## Under 90 seconds: a possible path

The seconds are a target to measure with a stopwatch, not a result.

| Step | Asks | Why now | About |
|---|---|---|---|
| 1 | Birthday | Law and training limits by age. Under 16 in the EU a parent's yes, but **only before data leaves the phone**, so it doesn't block the first workout | 10 s |
| 2 | Sport | Everything depends on it | 10 s |
| 3 | Where do you train: gym, home, no equipment | Decides the exercises | 5 s |
| 4 | Lifting: new, some, years, not sure | Decides sets and weights. "Not sure" starts carefully | 5 s |
| 5 | Practice or a game today or tomorrow? | The first plan is wrong without it | 10 s |
| 6 | **Your first workout**, with the reason, and one line: "Something different today? Say it" | First value | 20 s |
| 7 | On Start: does anything hurt, are you ill? | Safety, at the moment it matters | 10 s |

**Two additions to Jacob's setup:** the line in step 6, so the first minute already shows that ATHLE reacts, and the wording "why we ask" behind each question.
**An account isn't needed for this.** Today a page offers one before the setup, with "Continue on this phone" as a way around it. Jacob's setup asks only once there is something to save. That is better.

## Every question today, challenged

| Question | Used for | Verdict |
|---|---|---|
| Birthday | Law, age limits, landing caps | **Keep, first** |
| Gender | **Nothing.** The answer isn't even saved (*read*: `OnboardingView.swift`) | **Remove** |
| Sport | Everything | **Keep** |
| Position | Position drills | Later: before the first sport drill. A goalkeeper sees at once why |
| Goal | "This won't change your training plan" | **Remove**, or make it count. Asked later: "What do you want this season?" |
| Why it matters | Nothing | **Remove** |
| Season dates | Phase, sets, weekly gym days | Later that week, with our guess shown: "We think your season runs until March. Right?" |
| Equipment | Exercises | **Keep**, one tap; the full list later |
| Experience | Sets, weights, jumps | **Keep** |
| Watch or ring | Sleep, heart, workouts | Later: when it first helps ("Skip typing your sleep?") |
| Light or dark | Taste | Remove. It's in settings |
| Morning reminder | One message | Day two, after the first check-in was useful |
| Practice days | Whole week | **Add** (today never asked): one now, the week on day two or three |
| Injury history | **Nothing** (N19) | Remove from Me, or use it after a professional says how |

## Period by period

*Wants* is an assumption to test. *Optional* is always allowed to stay empty, without a reminder and without a worse tone.

| | Wants | ATHLE must know | Gets | Gets better by | Risk | Comes back because | Optional |
|---|---|---|---|---|---|---|---|
| **30 seconds** | "Is this for me?" | Nothing | One real screen with the promise | – | Three screens of claims | – | All |
| **90 seconds** | "Show me" | Steps 1 to 5 | A workout for their sport and place | – | Another form page | – | Position, season, watch |
| **5 minutes** | "Can I trust it?" | Nothing hurts, not ill | Can change it, sees why | One thing said, one thing changed | Words they don't know (RPE, Strain) | – | Account |
| **First workout** | "What do I do now?" | Weights, as they go | Clear next step, "too heavy" works | Second time it knows the weight | 24 to 27 controls in a set; no weight to start from | "It knows my weights" | Rating effort |
| **Day two** | "And now?" | How do you feel? Practice days | A second day that fits the first | Practice weekdays in | Check-in with 15 taps | Today is different, and says why | Reminder, watch |
| **First week** | A week that fits school | Real practice and game days | The first full week | Fewer questions: the usual is known after 3 answers | Skipped day feels like failure | Moving a day takes one tap | Evening questions |
| **First month** | "Does it work?" | Two to four workouts a week, or not | First honest comparison: same exercise, then and now | First patterns after 10 to 14 answers | Early conclusions from few days. The app must say "still learning" | A step up they can see | Sleep, Campus |
| **First competition** | To be ready | Date, time, how important, one or two days | Short preparation, legs fresh, afterwards three questions | It knows how the days before went | Two-day events break today (C4) | The next one | Rating yourself |
| **Day 60** | Not to be bored | What got too easy or too hard | Some new exercises, steady main lifts | Knows what you swap and skip | "Same weight" for weeks without a word (T1) | One new understanding of their own | All reviews |
| **Day 100** | "What have I got from this?" | Nothing new | A letter: what you did, what changed, what you told us, what we still don't know | – | Praise without proof | It reads like someone was listening | Sharing. Never by default |
| **First season done** | To let go, then look back | Is it over? What's next? | A season on one page, a rest on purpose | Season against own answers | Next season isn't offered (T6, corrected on our branch) | "Let's plan the next one" | The review |
| **Second year** | Not to start again | What changed: age, team, sport, gear | Starts from last year: weights, patterns, what worked for you | Same time last year, side by side | Same easy lifts again; numbers from an old body | It is now *their* record | Everything old |

## What earns the next day

Not streaks, badges or guilt. ATHLE keeps no "days missed", and rest stays rest. Three honest reasons to come back:

1. Today is different from yesterday, for a reason the athlete gave.
2. It asks less over time. If the number of questions grows, something is wrong.
3. Once in a while it can tell something true that the athlete didn't know, and shows the days behind it.

**Good leaving.** An athlete who understands training better and opens ATHLE twice a week instead of daily is a success. So "time in app" and "days in a row" are not our measures.

## How we would know

| Question | How, without collecting health data |
|---|---|
| Does it take under 90 seconds? | Stopwatch with 5 to 8 athletes, all steps, one with large text |
| Do they notice that it reacted? | "What just changed, and why?" in their own words |
| Which question makes them stop? | Watch where they hesitate |
| Who is still there after a month, and why did others stop? | Ask the TestFlight athletes directly. **There is no use data in the app today, on purpose.** Counting anything is a privacy decision (P2), not ours |

## Limits

One study our competitor research found: of 186 pupils aged 12 to 15, 44 % stopped using a health app in week one and 96 % by week 12, with "it changed nothing" among the common reasons ([source S11](../competition-research/sources.md)). It wasn't a sports app and doesn't predict ATHLE. It does say that the first week decides.
