# Home that adapts

Part 5 of the final investigation. A concept to test, not a second redesign: Jacob's card on `claude/ux-fixes` is the base.
We ran that card on 31 made-up days ([script](../experiments/home-states/HomeStatesTests.swift)) and planned 174 days twice, with and without one answer ([script and results](../experiments/you-said/README.md)).

## The answer in short

1. **Jacob's card is the right skeleton.** One place, one main button, a fixed order of what wins, and safety always first. It answers all 17 situations in the brief. We don't propose another card.
2. **It can't yet say what changed.** It speaks from the engine's *reasons*, and a reason isn't proof of a change. In 174 of 2,436 cases a reason was given and the workout was **exactly the same**. Example: exam week, "Shorter, school is busy", on 55 of 174 days nothing was different.
3. **The fix is simple and safe:** plan the day twice, with the answer and without it, and speak only about the difference. The engine gives the same result every time, so this is a fact, not a guess. It needs no new training rule.
4. **Three things are missing on the card:** what the plan is based on, what ATHLE doesn't know, and what happens when two facts disagree.

## Three ideas compared

| | **1 · One card** (Jacob) | **2 · The day as a line** | **3 · The week first** |
|---|---|---|---|
| What you see | One thing to do now. A few quiet rows below | Morning to evening in order: check-in, school, practice, workout, evening. "Now" is open | Seven days on top, today opened below |
| Best at | "What now?" in two seconds | Why today looks like this. How things connect | Full calendars, planning ahead |
| Weak at | The rest of the day is out of sight | Longer; much of it is not a task | Slowest answer to "what now?" |
| Moves controls? | No, only words change | Yes, "now" slides down through the day | No |
| Large text, small phone | Works | Gets long | Seven columns don't fit |
| New work | Little, mostly written | Medium | Medium, doubles the Workout tab |
| For whom | Everyone, every day | Curious athletes | Athletes with three or more fixed dates a week |

Today's Home (a swiped message and three doors) is the baseline. It hides the check-in's effect on a second screen and can state a recovery value before the athlete has checked in (X2).

**Recommendation: 1, with a small piece of 2 under it.** The card says what now. Below it, at most three rows tell the rest of the day ("4:00 PM Practice · Tonight: two questions"). Idea 3 stays where it belongs, in Workout.
**What speaks against it:** an athlete with nothing to do sees a nearly empty page. We think that is right on a rest day. The test with athletes should check it.

## The card, slot by slot

The places never move. Only the words change.

| Slot | Says | Rule |
|---|---|---|
| 1 Title | What matters now | From the fixed order of 19 states in `NowCard` |
| 2 Line | How long, what | One or two sentences |
| 3 **You said → we changed** | The last answer that really changed today | Only from comparing two plans. Otherwise empty, or once: "Your plan already fits" |
| 4 Button | One action | Always at the same height, for the thumb |
| 5 Quiet link | The second choice | At most one |
| 6 "What this is based on" | Opens: we know · we don't know · change it | Always there, also when everything is normal |

Jacob's card already waits until nobody has touched the page for ten seconds before the clock may change it. Keep that.

## All situations

*Card today* are the real words the branch prints (**run**). *Add* is our proposal.

| Situation | Card today | Add |
|---|---|---|
| New athlete | **Your first workout** · Full body, 25 min. No equipment. It starts light. | Based on: "Your age, soccer, no equipment. We don't know your practice days yet." |
| Before check-in | **How are you today?** · 8 short questions. Then your training fits you. | Nothing about the body before the answer |
| Before, usual known | **Feeling normal today?** · Only if nothing hurts and you're not sick. | – |
| After check-in, changed | **Lower body** · 30 min. Easier today, you slept less than usual. | **You said** you slept badly. **We changed** 45 to 30 min, 4 sets fewer. *Not right?* |
| After check-in, unchanged | **Lower body** · 45 min. | Once: "Nothing you said changes today's plan." |
| School day, exams | **Full body** · 25 min. Shorter, school is busy. | Only say "shorter" when it is |
| Practice day | **Practice at 4:00 PM** · That's your training today. | "Practice moved?" as the link |
| Gym day | **Lower body** · 45 min. | – |
| Competition day | **Game at 3:00 PM** · No workout today. Save your energy. | With several events: "1 of 2 today" |
| Day before | **Primer** · 20 min. Light, you have a game tomorrow. | – |
| Travel | **Training is optional** · 20 min, no equipment. | "Until Sunday. Change" (today travel has no end shown) |
| Rest day | **Rest day** · Nothing to do. Rest is part of training. | Leave it alone |
| Limited time | **Full body** · 20 min. Fits the time you have. | **You said** 20 minutes. **We kept** the two main lifts and left out five exercises |
| No equipment | **Full body** · 30 min. Fits your equipment. | "Your weights continue next time." |
| Interrupted workout | **Finish your workout** · Lower body, 3 of 7 exercises done. | After more than a day: offer to end it first |
| Finished workout | **Done for now** · Nothing else until tonight. | One line of what was new, if something was |
| Evening | **How was today?** · A few quick questions. Tomorrow's plan uses them. | After answering: what it changes tomorrow, or that it changes nothing |
| Health data missing | *The same card as always* | Based on: "Your watch hasn't sent last night. We used your answer." |
| Facts disagree | *The same card, no hint* | See below |
| Hurts a little | **Upper body** · 30 min. It leaves out what hurts. | Stays exactly so. **Pain never uses slot 3** |
| Chest pain | **No training today** · Chest pain needs checking. Tell an adult now. | – |
| Head injury | **Training is paused** · Until a doctor clears you. | On a game day it says the same and doesn't mention the game. Whether it should say "no game either" is a wording question for the clinician review |
| Sick | **Rest up** · No training until you feel better. … | – |

The numbers in the *Add* column are examples of form. The real ones come from the comparison.

### When two facts disagree

Rule for the words: **say both, say which one was used, offer the other.** Never decide in silence, never blame the athlete.

| Disagreement | Words |
|---|---|
| Calendar says practice, athlete said it's off | "Your calendar has practice at 4. You said it's off, so we planned a workout. *Practice is on*" |
| Watch says 5 h, athlete typed 8 h | "Your watch says 5 h, you said 8 h. We used your answer. *Use the watch*" |
| Athlete feels good, body signs say otherwise | "You feel good. Two readings from your watch are different from your usual. Go by how the warm-up feels." *This exists only as a check-in note today; which one leads is decision D1* |
| Two events at the same time | "Two events today at 3. Which one are you at?" |

Which fact wins is not decided here. Today it differs between screens ([31 cases](../stage-2/02-decision-architecture.md), D4).

## What we found in the card

For Jacob's branch, not corrected by us.

| ID | What the athlete would get | Evidence | Severity | Suggested fix |
|---|---|---|---|---|
| H1 | "Shorter, school is busy" or "Easier today, you feel lower than usual" above a workout that is the same as without the answer | **run**: 55 and 29 of 174 days. Mostly in season, where the workout is already short | High for trust | Sentence only when the comparison shows it |
| H2 | "Your plan fits as it is" although exercises were swapped, when the minutes stay equal | **read** (`afterCheckIn` compares minutes only); **run**: in 26 of 2,436 cases the workout changed and the minutes did not | High for trust | Compare the whole workout |
| H3 | In 13 cases the workout was different but not lighter. Baseball, 14, exam week: 30 min instead of 29, because two exercises filled the freed time | **run** | Medium | Don't fill time that an easing reason freed (engine, needs a simulation first) |
| H4 | 47 of 71 engine reasons have no sentence. Most don't need one ("in season"). A few do ease the day in silence, for example a very hard evening before, jumps yesterday, or a request made lighter for safety | **run**, choice of the few is ours | Medium | The comparison covers them without 47 new sentences |
| H5 | No sign of what is missing or contradictory | **run** | Medium | Slot 6 |

## How to check it

1. A test plans every day in a set twice and fails if a sentence claims a change that isn't there.
2. Athletes ([test kit](../usability-test/README.md)): *"Why is today shorter?"* Can they say it in their own words, and do they find *Not right?*
3. The same with the largest text and with VoiceOver on a real phone.
