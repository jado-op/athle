# Home for every moment, and the first week: final design

Built from home-merged and home-attack, checked against the code and the recorded screens (demo-home 017, fresh-en 231: a real day-1 Home).
Nothing was built, run or tested with athletes. "Estimate" means not measured. The tab names Twin and Campus are used as today; the navigation design decides whether they change.

---

## 1. The result in 5 sentences

1. Home becomes one page that scrolls only up and down, and on top is always one card with the one thing to do now: a title, one line, at most one black button.
2. Under it, always in the same place, are two buttons for real life, **Something hurts** and **Change today**, and below them the day as a short list with ticks.
3. The dead "Check in" button cannot come back, because there is no second page any more and each button is built together with what it does.
4. A newcomer sees the first workout first; everything else appears during the first week, only after something was done and only when it has something true to say.
5. The attack was mostly right: the final version checks the open workout and the coach's workout against pain, keeps the pain question after a watch workout, and drops promises the app can't keep yet, such as practice times nobody can enter.

---

## 2. The screens, one by one

### 2.1 Home on a normal day
Maya, 14, soccer, no watch, has checked in. The practice time is not known.

```
 (M)  Home                                   (search)

 +------------------------------------------------+
 | Mon, Dec 21 · Hi Maya                          |
 |                                                |
 | Upper body                                     |
 | 16 min. Do it after practice.                  |
 |                                                |
 | [                 Start                     ]  |
 |               See exercises                    |
 +------------------------------------------------+

 ( Something hurts )      ( Change today )

 Today
  (v) Check-in                              Change
  ( ) Practice                            Add time
  ( ) How was today?                       Tonight

 Slept 7 to 8 h                                  >

 Next
      Tomorrow                         Rest day  >
      Next game                             Sat  >
 ==================================================
    Home       Twin       Campus      Workout
```

| Element | What it shows | What a tap does |
|---|---|---|
| Round button | First letter of the name, or a person symbol | Opens Me |
| Status chip | Only if the day isn't normal: Sick, Travel, Holiday, Paused | Opens Change today. "Paused" opens the head injury page and nothing else |
| Search | Magnifier | Opens search |
| Pain line | Only with known pain, above the card. See 2.5 | "Update" opens one row per area |
| Now card | The first state that is true, 2.2 | Only the button and the link react |
| Something hurts | Same words, same place, every day | Where, how much, Save. See 2.5 |
| Change today | Same words, same place | The sheet in 2.7 |
| Today | What is planned and done, 2.4 | Each row has one action |
| Body line | Last night and the recovery word, only real values | Opens the Twin |
| Tomorrow | The main thing from the saved plan, also "Rest day" | Opens Workout on that day |
| Next game | Day, or "Add" | Opens Games, or directly the form to add one |
| Message | At most one, 2.6 | Its own buttons |
| Tab bar | Icon and word on solid ground | Opens the tab. Tapping Home on Home goes to the top |

**Look (V9).** The card is the only colour: lemon for training, green for games, lilac for the morning, coral for the evening, plain glass for everything quiet. Title 32 pt, line 17 pt, button 52 pt high in charcoal. The two pills are quiet glass, 44 pt high, no red. They stand side by side if both texts fit, else one below the other; the text never shrinks. Red is only for known pain. Rows sit on one quiet surface; empty ring = open, check = done, leaf = rest.
**Large text.** No line limit at the accessibility sizes; the value moves under its label.
**Movement.** The card fades once when it changes, a check pops in once. Nothing loops. Reduce Motion: plain swap.
**Never under a finger.** The card changes after an answer or a finished workout at once. A change by the clock waits until the page wasn't touched for 10 seconds and VoiceOver isn't on the card.
**iPad.** Same column; Next and the message stand beside it.

### 2.2 Which card wins
First match from the top. The first day has no state of its own: it only changes the words (2.3).

| No | State | When |
|---|---|---|
| 1 | Training paused | Head injury status, **or the head in today's pain report** |
| 2 | Night | 0:00 to 4:59 |
| 3 | Sick, or told to rest | Status Sick, or Yes to illness today |
| 4 | A lot of pain, or chest pain, reported today | |
| 5 | Workout left open | Started today, not finished |
| 6 | Can't train, travel, holiday | As set in Change today |
| 7 | Game soon or on | From 60 min before to 2 h after. Meet, tournament, regatta: until 17:30. Without a known time never |
| 8 | Game over, not rated | No other game today and "Later" not tapped. Without a time: from 17:30 |
| 9 | Practice soon or on | Known time, from 60 min before to its end |
| 10 | Check-in due | Before 17:30, not skipped, not on day 1 |
| 11 | Game later today, or without a time | |
| 12 | Practice ahead, time known | |
| 13 | Practice over, not answered, workout after it | Known time: from its end. Unknown: from 17:30 |
| 14 | Light days, or no workout because of pain | Day 1 and 2 after illness, or the engine allows no added training because of pain |
| 15 | Coach's workout | Still open, before 21:00, after the pain check |
| 16 | ATHLE's workout | Not done, before 21:00. After a hard run, swim or ride: state 18 |
| 17 | Evening question | From 17:30, not answered, something happened today. Sunday always |
| 18 | Done | Something was done, nothing is due |
| 19 | Practice today without a workout, then rest day | |

- Home decides no training. It words what `TodayEngine.todaysPick` and the safety rules decided.
- If the exercises aren't loaded yet, no card says "Rest day" or offers Start. It says "Almost ready" (2.3).
- After 21:00 an open workout leaves the card without a word.
- A lesson is never the card. It is a row.
- "Something hurts" works in every state.

### 2.3 The cards: all texts
"Game" and "practice" are the sport's own words, as whole translated sentences for each word. Days, minutes and workout names are examples. Each card has at most one link.

**Morning**
| When | Title | Line | Button | Link |
|---|---|---|---|---|
| Check-in due | How are you today? | A few quick questions. Then your training fits you. | Check in | Skip for now |
| Usual day known | Feeling normal today? | Only if nothing hurts and you're not sick. | Normal, no pain, not sick | Something's different |
| Pain still open | How are you today? | First: how is the sore spot now? | Check in | Skip for now |
| Game today | How are you today? | Game at 3:00 PM. A quick check-in first. | Check in | Skip for now |

"A few quick questions" is only true with the 3-page check-in (F055). Until it ships, the line is: "8 short questions. Then your training fits you."

**Training**
| When | Title | Line | Button | Link |
|---|---|---|---|---|
| Workout | Upper body | 30 min. {reason, or nothing} | Start | See exercises |
| Practice today, time unknown | Upper body | 16 min. Do it after practice. | Start | See exercises |
| After practice | Upper body | 16 min, now that practice is done. | Start | See exercises |
| After an easy run from the watch | Upper body | 30 min. Your run is saved. Strength is still open. | Start | Enough for today |
| After a hard run, swim or ride | Done for today | That was a big one. Strength can wait. | none | I want to do more |
| Coach's workout | Speed and core | From your coach, Eagles U16. 5 exercises, about 15 min. | Start | See exercises |
| Coach's workout, part loads the pain | Speed and core | From your coach. Part of it loads the sore spot. | See what to leave out | none |
| Left open | Finish your workout | Upper body, 3 of 6 exercises done. | Continue | End it here |
| Left open, new pain since | Finish your workout | We took out what loads the sore spot. | Continue | End it here |
| Left open, nothing safe left | Stop here for today | What you did is saved. | Finish | When to get help |
| Practice ahead, workout after | Practice at 4:00 PM | Your 16-min workout comes after. | none | See exercises |
| Practice ahead, no workout | Practice at 4:00 PM | That's your training today. | none | No practice today? |
| Practice, time unknown, no workout | Practice today | That's your training today. | none | No practice today? |
| Practice on | Practice | Have a good one. | none | none |
| Practice over | How was practice? | One tap, so your plan knows. | Normal · Hard · Didn't go | Not yet |

**Game day**
| When | Title | Line | Button | Link |
|---|---|---|---|---|
| Later or soon | Game at 3:00 PM | No workout today. Save your energy. | Get ready, 2 min | none |
| No time given | Game day | No workout today. Save your energy. | Get ready, 2 min | Add the time |
| On | Game time | Good luck. | none | none |
| Another game follows | Next game at 5:00 PM | Rest a bit. Drink. Eat if you're hungry. | Get ready, 2 min | none |
| Over | How was the game? | A few quick questions. | Answer | Later |

**Quiet, sick, pain**
| When | Title | Line | Button | Link |
|---|---|---|---|---|
| Rest day | Rest day | Nothing to do. Rest is part of training. | none | Want to move a little? |
| Sick, or told to rest | Rest up | No training until you feel better. Told to rest? Wait until you're cleared. | I feel better | When to get help |
| Day 1 and 2 after illness | Take it slow | Light movement only. Fever or feeling worse? Stop and rest. | Easy movement, 9 min | When to get help |
| Head | Training is paused | Until a doctor clears you. | What to do now | none |
| A lot of pain | No training today | You reported a lot of pain. Tell a coach, athletic trainer or parent. | none | When to get help |
| Chest pain | No training today | Chest pain needs checking. Tell an adult now. | When to get help | none |
| Pain, workout possible | Upper body | 20 min. It leaves out what hurts. | Start | See exercises |
| Pain, no workout possible | No workout today | Give it time. | none | When to get help |
| "Not sure" if sick | Upper body | 15 min. Light today. Tell an adult how you feel. | Start | See exercises |
| Can't train today | No workout today | OK. Moved to Thursday: Legs. | none | I can train after all |
| Can't train, no free day left | No workout today | OK. Your week goes on tomorrow. | none | I can train after all |
| Travel | Training is optional | 15 min, no equipment. | Start | Travel tips |
| Holiday | Training is optional | 15 min, no equipment. Or just enjoy it. | Start | I'm back |
| Exercises missing | Almost ready | Your exercises load as soon as you're online. | Try again | none |

**Practice or game with pain or after illness.** The title stays, the line changes:
| Case | Line | Link |
|---|---|---|
| Pain today or still open | Tell your coach what hurts before you start. | When to get help |
| Day 1 or 2 after illness | Tell your coach you were sick. Go easy, or skip it. | When to get help |

**Evening, night, done**
| When | Title | Line | Button | Link |
|---|---|---|---|---|
| Evening | How was today? | A few quick questions. Tomorrow's plan uses them. | Answer | Not tonight |
| Sunday, nothing happened | How was your week? | One question about next week. | Answer | Not tonight |
| Done, evening still ahead | Done for now | Nothing else until tonight. | none | See what you trained |
| All done | Done for today | Tomorrow: Practice. | none | See what you trained |
| Night | Sleep well | Everything else can wait. | none | Answer about yesterday (only if open) |

**First day**
| What would win anyway | Title | Line | Button | Link |
|---|---|---|---|---|
| Workout, joined before 21:00 | Your first workout | Full body, 15 min. No equipment. It starts light. | Start | See exercises |
| Practice today | Practice today | That's your training. Your first workout is Thursday. | none | No practice today? |
| Game today | Game day | Save your energy. Your first workout is Thursday. | Get ready, 2 min | none |
| Nothing left today, or after 21:00 | You're all set | Your first workout is tomorrow: Full body, 15 min. | See my week | none |
| First workout finished | First workout done | Tomorrow: Practice. | none | See what you trained |

Name and minutes are always those of the saved plan, and "tomorrow" is the real weekday. Pain, illness and the head win on the first day exactly as on any other. The first day has no check-in card and no evening question.

**The reason, one at a time**
First true one, taken from the engine's own codes. No code, no sentence: the line is then just "30 min."

| Engine code | Line after the minutes |
|---|---|
| PAIN_RETURN | Easy start for the sore spot. |
| RETURN_AFTER_ILLNESS, days 3 to 5 | Easy start after being sick. |
| TWIN_FLAT_DAYS | Easier today. You've felt flat for a few days. |
| TWIN_SHORT_SLEEP | Easier today, you slept less than usual. |
| LOW_READINESS, BELOW_NORMAL_READINESS | Easier today, you feel lower than usual. |
| SORE_LEGS, leg fatigue codes | Your legs are tired, so they rest. |
| HIGH_UPPER_BODY_FATIGUE | Your arms and shoulders are tired, so they rest. |
| HARD_LEG_CARDIO | Your legs rest after yesterday's run. |
| GAME_TOMORROW | Light, you have a game tomorrow. |
| LEGS_SHORT_TWO_DAYS_OUT | Few leg sets, your game is in two days. |
| GAME_YESTERDAY | Easier, you played yesterday. |
| HARD_PRACTICE_YESTERDAY | Easier, practice was hard yesterday. |
| EXAM_OR_LONG_SCHOOL_DAY | Shorter, school is busy. |
| AVAILABLE_TIME_TODAY | Fits the time you have. |
| LIMITED_EQUIPMENT | Fits your equipment. |
| FIRST_SESSIONS_BACK | It starts light. |
| TAPER | Fewer sets, your tournament is close. |
| DELOAD_WEEK | A lighter week, on purpose. |
| WEEK_SETS_FULL | Fewer sets, your week was big. |
| WEEK_PULL_BEHIND | More pulling today, to balance your week. |
| DRY_LAND_TODAY | Easy, dry land was your strength work. |

After a check-in that changed the workout, once: "Changed: 20 min now." plus the reason. If nothing changed, once: "30 min. Your plan fits as it is." Lock Screen, widgets and notifications keep today's public reason and never show body, pain or illness words.

**What the buttons do**
| Label | Exactly this |
|---|---|
| Check in | Opens the check-in, first page |
| Normal, no pain, not sick | Saves the usual answers under the same conditions as today. The row "Check-in" gets its check and "Change" |
| Something's different | Opens the short check-in |
| Skip for now | The check-in becomes an open row, for today |
| Start | The live workout. Without a check-in today the page "Anything wrong today?" (2.5) comes first |
| See exercises | The preview: first the row "Upper body · 30 min, Change", then "Why this one?", the exercises, "Edit exercises", Start. "Train as planned instead" stays behind "Why this one?", never with pain, illness or a head injury |
| Continue | Reopens the workout with its own exercises, minus those today's pain rules out. Not offered with the head or a lot of pain |
| End it here | "Save what you did?" [Save] [Delete workout] [Go back] |
| Finish | Closes the open workout and saves it |
| Enough for today | Closes the strength part for today. Nothing counts as missed |
| I want to do more | Opens the preview of the planned workout |
| See what to leave out | The coach's workout in the preview; the affected exercises say "Leave out today", below: "Tell your coach." Start then runs without them |
| Normal, Hard, Didn't go | Saves the answer, ticks the row, the plan rebuilds. "Didn't go" removes the row without a comment |
| Not yet | The question becomes an open row; the workout stays offered |
| No practice today? | [No practice today] [Practice is on]. For this day only |
| Add the time | Time picker for this practice or game |
| Get ready, 2 min | The existing game preparation. Hidden with pain or after illness |
| Answer | The evening questions; after a game its page first. Same store as Games |
| Later, Not tonight | The question becomes an open row |
| I feel better | "Do you feel well again?" [Yes] [Not yet]. "Did a doctor, athletic trainer or coach tell you to rest?" [No] [Yes, and I'm cleared] [Yes, still resting]. Only Yes with No or "cleared" ends it, and always starts the easier days, also on the same day |
| When to get help | The existing Safety Center |
| What to do now | The existing head injury page. Only its doctor's clearance ends the pause |
| Try again | Loads the exercises. If it fails: "Still offline. Try again later." |
| Want to move a little?, Easy movement | Preview of the existing mobility session. Hidden if the engine offers none |
| Travel tips, I'm back, I can train after all | The tournament and travel page; back to a normal day; removes the busy day |
| See my week | Workout, This week |
| See what you trained | The finished workout |

### 2.4 Today, the list
In the order of the day. What the card offers with a button isn't repeated as an open row.

| Row | Right side | Tap |
|---|---|---|
| Check-in | Open, or Change | Check-in with today's answers |
| Practice | "Add time" or the time; later "How was it?"; then Normal or Hard | Before: Add the time, No practice today. After: the three answers open in the row |
| Game | Time or "Add time", then the result | Games |
| Upper body | 30 min, then the minutes done | Preview, or the finished workout |
| Run, from your watch | 40 min | The finished workout, with "Add details" for effort and muscles |
| ATHLE's workout | Optional today | Preview. Only on days with a coach's workout |
| Skill drills, Easy movement | 10 min | Preview |
| {Lesson title} | 2 min | Exactly this lesson |
| {Long read} | 8 min | Exactly this read |
| When do you practice? | Add | Practice days. Gone once answered, also with "No team practice" |
| Your season | 3 min | Season review. Never about a season before the athlete joined |
| How was today? | Tonight | Evening questions |

- Practice, game, workout, check-in and evening are always shown. Of the other rows at most two are visible, then "2 more", which opens in place. In the first week at most one.
- ATHLE ticks only what it knows. A practice whose time has passed stays open until the athlete answers.
- No "1 of 4", no "missed", no red. At midnight the list starts new.
- When everything is done, the checked rows stay visible.
- Hidden while sick or paused.

**Body line**
| What exists | Line |
|---|---|
| Nothing | No line |
| Hours tapped in the check-in | Slept 7 to 8 h |
| Measured night | Slept 7 h 40 min |
| Night and recovery | Slept 7 h 40 min · Recovery: low |

The words are the ones the app already has: low, moderate, recovered (then "Slept 7 h 40 min · Recovered"). If the navigation design renames them, Home changes in the same build. The percent is one tap away on the Twin.

### 2.5 Pain, from Home
**The line above the card**
| Case | Text | Tap |
|---|---|---|
| Told today | Hurts: Knee | Update |
| Open from before | Still hurts: Knee, Back | Update |
| Place "other" | Pain reported · only gentle mobility today (today's text) | Update |
| Head | Hit your head? Stop training and tell an adult. (today's text) | Head injury page |

The list of places stands alone after a colon, so it is right in every language.
**Update**
```
 How is it now?
 Knee      [ Still hurts ]   [ Gone ]
 Gone means no pain at all, not just better.
```
"Gone" closes this one area and starts its ten easier days. Other areas stay open. Time alone never closes pain.

**Something hurts**
"Where does it hurt?" (head first, then all places) and "How much?" (A little, Quite a bit, A lot), then Save. Then, because no workout is running:
```
 Saved.
 Today's workout leaves out what hurts.
 Pain means stop. Tell a coach, athletic trainer or parent,
 and get it checked if it doesn't go away.
 [ OK ]            When to get help
```
The third sentence is ATHLE's present text. The second is only shown if a workout is left. The head opens "Stop training now" as today, and the card shows "Training is paused". Pain told here is filled in at the check-in. Closing with something picked asks "Save the pain first?" [Save] [Don't save].

**Before a workout without a check-in**
```
 Anything wrong today?

 Does anything hurt?
 Not normal sore muscles.
 [ No ]   [ Yes ]

 Are you sick, or told to rest?
 [ No ]   [ Not sure ]   [ Yes ]

 [ Go to workout ]
```
- Nothing is preselected, it can't be skipped, the button is grey until both are answered. Once a day, before every workout from every door.
- If an old pain is still open, the first block is "How is it now?" with one row per area, then "Anything else that hurts?".
- After a Yes the plan is rebuilt first. "Go to workout" then opens the new preview, never the old workout. If nothing is allowed, Home shows the matching card.
- It saves pain and illness, not a check-in, because sleep and energy weren't asked.

### 2.6 One message at a time
Below Next. If more wait: "2 more", which opens in place. In this order:

| No | Message | Text | Buttons |
|---|---|---|---|
| 1 | After a watch workout, 24 hours | Your run, 40 min. Did anything hurt? | No · Yes |
| 1 | The same, if it could have been practice | Your swim, 60 min. Was it practice? (then: Did anything hurt?) | Yes · No |
| 2 | Low energy | Today's card, unchanged | Hide for a week |
| 3 | Coach's note | From your coach, Eagles U16: {the coach's own words} | Got it |
| 4 | Parent's answer | Texts of the onboarding design, unchanged | as there |
| 5 | Plan changed | Thursday: Legs → Match (as today) | See my week · Close |
| 6 | Yesterday's practice | How was practice yesterday? | Normal · Hard · Didn't go |
| 7 | First week, day 7 to 13 | See 2.8 | See more · Close |
| 8 | Week review | Your week in one look. | Open · Close |
| 9 | Something new | Your legs are ready again on Sunday. (example) | tap opens it · Close |
| 10 | Practice pattern | Practice every Tuesday and Thursday? | Add · Change days · No |
| 11 | Optional sessions | Fewer extra sessions for now? | today's answers |
| 12 | Reminder | Want a check-in reminder at 7:15 AM? | Yes · Change the time · No thanks |
| 13 | Watch | Do you wear a watch, band or ring? Your sleep can fill in by itself. | Connect · Not now |
| 14 | Account, season, move a workout | Texts of the onboarding design; "Wrong day? You can move a workout in your week." | Show me · Got it |

- 1 and 2 are about health. They always show, even together with one other message.
- Yes in message 1 opens "Where does it hurt?". Nothing opens by itself over Home.
- Of 12 to 14 at most one a day. "No thanks" and "Not now" are final here; Me keeps all of them.
- If iPhone blocks messages: "Messages are off for ATHLE." [Open Settings].

### 2.7 Change today, the sheet
Title: **What's different today?**

| Row | Does |
|---|---|
| Can't train today | The workout moves by the week's own rule and the card says where. With practice today it asks once: "Practice too?" [Skip practice] [Practice is still on] |
| Less time today | [20 min] [30 min]. Saved as told time for today; the engine picks what fits |
| Practice or game is different | Today's page "What's on today?", unchanged |
| I already trained | Tell ATHLE with "I did a workout: " written |
| I'm sick | [Just today] [3 days] [A week] [Until I change it] |
| Travel or holiday | The existing page with length |
| Something else | Tell ATHLE, empty |
| Another day | Edit week |

With a status set, the first row is "Back to normal"; from sick it runs the same questions as "I feel better". While training is paused the sheet doesn't open. "Less time" starts at 20, because it is not checked what the engine builds for 10 minutes.

### 2.8 The first week
Steps depend on what was **done**, not on the date. Who comes back on day 5 gets the next step, not five at once. Maya joins on a Tuesday, practice Monday and Wednesday, no times, no watch.

**Day 1, morning or afternoon.** Usually the first workout already starts at the end of setup. Whoever chose to look around sees this. No tour, no What's new, no Health page on top.
```
 (M)  Home                                   (search)
 +------------------------------------------------+
 | Tue, Dec 22 · Hi Maya                          |
 | Your first workout                             |
 | Full body, 15 min. No equipment.               |
 | It starts light.                               |
 | [                 Start                     ]  |
 |               See exercises                    |
 +------------------------------------------------+
 ( Something hurts )      ( Change today )
 Next
      Tomorrow                         Practice  >
      Next game                             Add  >
    Home       Twin       Campus      Workout
```
**Day 1, after the workout**
```
 | First workout done                             |
 | Tomorrow: Practice.                            |
 |            See what you trained                |
 ( Something hurts )      ( Change today )
 Today
  (v) Full body                             14 min
 Next ...
 | Want a check-in reminder at 7:15 AM?           |
 | [ Yes ]   [ Change the time ]    No thanks     |
```
**Day 1, evening.** Before 21:00 the same as above. After 21:00:
```
 | You're all set                                 |
 | Your first workout is Thursday: Full body,     |
 | 15 min.                                        |
 | [               See my week                 ]  |
```
**Day 2, a practice day**
```
 MORNING                                AFTER THE CHECK-IN
 | How are you today?           |       | Practice today               |
 | A few quick questions. Then  |       | That's your training today.  |
 | your training fits you.      |       |     No practice today?       |
 | [        Check in          ] |       Today
 |        Skip for now          |        (v) Check-in          Change
 Today                                   ( ) How was today?    Tonight
  ( ) Practice        Add time          Slept 7 to 8 h               >
  ( ) How was today?   Tonight          Next
                                             Tomorrow   Legs, 25 min >
```
Evening: "How was today?" asks about the practice. On a workout day the card shows the effect: "Changed: 20 min now. Your legs are tired, so they rest." or "25 min. Your plan fits as it is."

**Day 3.** One new row, never on a game day: "3 questions about you · 1 min". It opens the first three questions of the existing interview: "There are no right answers. Only you see this." Then: "Thanks. Picked for you:" {lesson}, {minutes} [Read] [Later].

**Days 4 to 6.** After three answered mornings: "Feeling normal today?", the first time with "New: a normal day is one tap now." After two finished workouts, the message about moving a workout. A day with nothing new is fine.

**Day 7 to 13, once**
```
 | Your first week                            x   |
 | 5 check-ins · 2 workouts · 2 practices         |
 | 3 more check-ins and you see your recovery.    |
 | [ See more ]                                   |
```
Only counts above zero; all zero, no card. The last line is something ATHLE already knows, else the engine's own count, else nothing. One-tap mornings don't count towards recovery today, so they aren't counted here. "See more" opens the existing first-week letter; closing the card doesn't close the letter.

| Day | Seen | Learned | Gained |
|---|---|---|---|
| 1 | One card, two buttons, Next | How a set works. ATHLE ticks what I did | A finished workout and the date of the next |
| 2 | Check-in, list, evening question | My answers reach the plan. Practice counts as training | A plan that reacted, or an honest "fits as it is" |
| 3 | Three questions, one lesson | Campus exists and is short | One lesson that fits the answers |
| 7 | Her own week in one line | ATHLE counts what I did, not what I left out | A first true sentence about herself, or how close it is |

After a break, only if the plan really is lighter: "Welcome back. Your first workouts are lighter."

### 2.9 The pager bug, gone by design
**Cause in the code:** `homeScreen` starts at 2, page 1 is on screen, the dots draw the wish, and "Check in" sets 2 again (HomeView 55, 580, 678). Same value, nothing moves. Seen in both recordings: first page, second dot.
**Why it can't return**
1. `homeScreen`, `homePager`, `bodyScreen`, the dots and the doors are deleted. No page, no page state.
2. One value, `NowCard`, holds title, line, button text and action together. A label without its action can't be built.
3. A Home button opens or saves something. One that only moves the view is a bug.
4. Test on a cold start for every state: tap without touching anything else, expect the promised page.

**Repair now, alone:** line 678 opens the check-in directly; line 55 starts at 1; the task that turns the page goes; the one-tap button moves onto the first card. Check on a real phone.
**If the owner keeps two pages:** page 1 is this design; page 2 holds only sleep and recovery, exists only with data, is switched by the words "Today" and "Body", and code never turns it.

---

## 3. Change list

There are no usage statistics on a server, only counts on the phone, and that stays so. "Better" is therefore seen in tests with people, automatic tests and support messages.

**1. Repair the dead button now** · Home, `HomeView.swift`
- Problem: the first button of the app does nothing. Evidence: B001, F013, both fresh recordings.
- Who: everyone, every morning. Solution: 2.9.
- Text: "Check in" stays "Check in". Effort small, risk low.
- Better if: the cold-start test passes in English and German.

**2. One card instead of pager and doors** · Home, `HomeView.swift`, `TodayPlan.swift`, new `NowCard.swift`
- Problem: three coloured doors repeat the tab bar and are louder than the one task (screenshots 017, 231). F014, F016.
- Who: most of all the 13- and 15-year-old. Solution: 2.1 to 2.3.
- Text before: "Your recovery is 11 %. Start with a 30-second check-in — today's plan is built from it." After: "How are you today? A few quick questions. Then your training fits you."
- Effort large: 19 states, about 100 texts, 7 languages. Risk: a clash of two states shows the wrong card; one test per pair.
- Better if: after 3 seconds all testers name the button.

**3. Safety holds in every card** · `NowCard.swift`, `CoachAssignments`, `LiveSessionView.swift`
- Problem: a head report from the check-in doesn't set the paused status (F248); the coach's workout is copied without a pain check; resuming doesn't check pain either.
- Who: anyone with pain. Solution: states 1, 3, 4 and 14; each open or coach exercise goes through `TodayEngine.substitutionCheck`.
- Text before: "Pick it up where you left off." After: "We took out what loads the sore spot."
- Effort medium. Risk: too much is left out; then "Stop here for today".
- Better if: tests pass for head and game, knee and coach's workout, knee and open workout.

**4. Something hurts, always visible** · Home, existing picker
- Problem: outside a workout pain takes about 16 taps through the check-in; pain that still hurts disappears from view (F246).
- Who: all. Solution: pill, pain line, Update for each area.
- Text before: "Pain reported". After: "Still hurts: Knee".
- Effort medium: today's report can only be cleared as a whole. Risk: the wording needs the owner's OK.
- Better if: 4 of 5 testers find it with the first tap.

**5. Safety page before a workout without a check-in** · new page, built with F055
- Problem: day 1 asks 8 pages right after setup. Solution: two questions at Start.
- Who: newcomers, and whoever skips the check-in.
- Text before: 8 pages. After: "Anything wrong today?" with two questions.
- Effort small to medium. Risk: skipping becomes a habit; the row stays open and one tap is enough from the fourth answered morning.
- Better if: every door to a workout shows it in the test, also "Try it now" (F334).

**6. The day as a list** · Home, `planPanel` (exists, unused)
- Problem: nobody sees what comes after the button; practice is ticked by the clock. F020.
- Who: all. Solution: 2.4.
- Text before: "Also today", "Why this plan?". After: "Today" with ticks.
- Effort medium. Risk: feels like homework; if two testers say so, only the checks stay and the open rings go.
- Better if: testers can say what is left today.

**7. Practice times and an answer that counts** · practice days page, `PracticeCards.swift`, `ReflectionSheet`
- Problem: no screen lets you enter a time; only the demo data and calendars have one. "Hard" is saved but not read, because `went` is 0 (`practiceRead`). The evening asks again.
- Who: every team athlete. Solution: "Add time" per day with a length of 60, 90 or 120 min; the one-tap answer saves an effort (proposal: Normal 5, Hard 8; the engine owner decides); the evening shows "Practice: hard · Change" and asks only what's missing.
- Text before: none. After: "Practice · Add time".
- Effort medium. Risk: harder days shorten more workouts than before; simulate first.
- Better if: the test "Hard changes the workout after practice" passes.

**8. Change today** · replaces the chip "Normal day"
- Problem: the chip looks like weather and nobody expects a menu; one Save there can lift a head injury pause (B150).
- Who: all. Solution: 2.7.
- Text before: "Normal day". After: "Change today".
- Effort small to medium. Risk: a second quiet button beside pain; the 3-second test decides.
- Better if: "You can't train today" is solved with the right first tap.

**9. A watch workout doesn't end the day, and pain is still asked** · `TodayEngine.workoutDone`, `HomeView`, `WorkoutCheckSheet`
- Problem: a morning swim shows "Training done" and the strength workout vanishes. The form that opens by itself covers Home, but holds the only pain question.
- Who: swimmer 17, runner 21. Solution: only strength, the plan's or the coach's workout counts as today's workout. The rest stays offered only after an activity with effort under 7 and under 75 min; unknown effort counts as hard. Pain becomes message 1.
- Text before: "Training done". After: "30 min. Your run is saved. Strength is still open."
- Effort medium. Risk: too much training on one day, above all under 16. Ship last, only after simulations with a hard swim plus upper body and a hard run plus legs.
- Better if: the simulation shows no safety violation, and testers understand why the workout is still there.

**10. The coach's workout has its place** · Home, preview
- Problem: it looks like a side note and the coach's message isn't shown (F257).
- Who: the invited 15-year-old. Solution: card after the pain check; the preview starts with "Your coach writes: {note}"; done when the workout started from it is finished.
- Text before: a small row. After: "From your coach, Eagles U16. 5 exercises, about 15 min." The minutes are ATHLE's estimate, hence "about".
- Effort medium. Risk: two workouts on one day; ATHLE's says "Optional today".
- Better if: the invited tester knows which one to do.

**11. One message at a time** · Home notices
- Problem: up to a dozen cards can pile up, and sheets open over Home. F021, F026.
- Who: all. Solution: 2.6. Text before: "When is practice? Your plan is built around it. Pick your team calendar on this phone and games, practices and cancellations come in by themselves." After: "When do you practice? · Add".
- Effort medium. Risk: something waits too long; health messages never wait.
- Better if: never more than one message besides health in the tests.

**12. First week** · planner, account date, rows, messages
- Problem: the plan doesn't know the joining day (F311); on a new phone the account's date is lost (F295), so a two-year athlete would read "Your first workout".
- Who: newcomers, and anyone with a new phone. Solution: fix F295 first, then 2.8.
- Text before: "Your season review, 3 min" on day 1. After: nothing about a time before joining.
- Effort medium. Risk: a promised day moves; the card reads the saved plan.
- Better if: a restored account never sees a first-week text.

**13. No dashes, no false values** · body line
- Problem: day 1 shows "–", "No night yet", "After your check-in"; "7 to 8 h" becomes "7 h 30 min" (B223).
- Who: newcomers without a watch. Solution: 2.4.
- Text before: "Sleep – No night yet". After: no line, or "Slept 7 to 8 h".
- Effort small, plus refreshing Health data on open (B224, B226). Risk low.
- Better if: no state prints a dash, a zero or "12:00 AM".

**Order of work**
| Step | What |
|---|---|
| 0 | Change 1. Also the German place "Back", which reads "Zurück" instead of "Rücken" in the pain picker; check all languages for the same clash |
| 1 | F295 account date, B074 open workout keeps its exercises (with the pain check), changes 3 and 7 |
| 2 | `NowCard` with tests for all states and clashes; add it to `tools/engine-sources.sh` |
| 3 | Short check-in (F055) and safety page together |
| 4 | Home page, pills, list, messages, Change today, tab words, all languages, in one build |
| 5 | First week |
| 6 | Change 9, only after the simulations |

Until step 6 a watch workout still ends the day, as now, but the pain question is already message 1.

---

## 4. Moved functions

| On Home today | New place |
|---|---|
| Message sentence, greeting, date | Now card |
| Second page: check-in, one-tap button | Now card, then the row Check-in |
| "Checked in at", Change | Row Check-in, "Change" |
| Sleep and recovery bars, percent | Twin; sleep and the word in the body line |
| Doors Twin, Campus, Workout | Tab bar with words |
| Lesson or read | Row in Today; Campus |
| Sport switch | In the card behind the date, only with 2 or more sports; Me |
| Season word | Twin header, Me |
| Chip "Normal day" on every tab | Change today on Home; the navigation design puts the same pill on Workout |
| "What's on today?", day status | Change today |
| Why this plan?, readiness word, Train as planned | See exercises, "Why this one?" |
| Why on rest days | Row Tomorrow opens the week; "How ATHLE decides" in Me |
| "Change" on gym days (focus, length) | First row of See exercises |
| Coach's workout | Now card, else row |
| Coach's note with a workout (shown nowhere today) | Top of its preview |
| Skill drills, easy movement, season review | Rows in Today |
| Travel tips | Link on the travel card; Games |
| Game preparation | Button on game days; Games |
| Meet your twin, interview | Row "3 questions about you"; whole interview in Twin and Campus |
| Unfinished workout | Now card, state 5 |
| Pain note | Pain line |
| "When is practice?" card | Row "When do you practice?" |
| Watch workout form | Pain and practice: message. Effort and muscles: "Add details" on its row |
| Yesterday's practice, pattern, optional sessions, reminder, week review, plan change, low energy, what ATHLE learned | One message, same functions |
| Tomorrow, next game | Next, now with "Rest day" and "Add" |
| Tutorial, What's new on first launch | Me, Help. What's new shows from the first real update on |
| Health page on first launch | Message Watch, sleep question in the check-in, Me |

---

## 5. Decisions for the owner

All are **NEEDS OWNER OK**. Rule for each: what confuses newcomers, what I recommend, and what happens on a no.

| # | Decision | Earlier decision | Why it confuses | I recommend | On a no |
|---|---|---|---|---|---|
| 1 | One page, no swiping, no doors | V10, 2026-12-08 | The check-in sits on a page nobody knows; doors repeat the tabs | Yes | Two pages as in 2.9 |
| 2 | Home shows the recovery word, the percent only on the Twin | V10: "your recovery is 72 %" | "11 %" reads like a bad mark before you have done anything | Yes | Percent at the end of the body line, never on the card |
| 3 | Day 1 starts with the workout, pain and illness asked at Start | Check-in leads the day | A second questionnaire right after setup | Yes | Check-in first, "Skip for now" stays |
| 4 | Two safety questions on one page | One question at a time, 2026-11-28 | It doesn't confuse, it delays the first workout | Yes | Two pages, one tap more |
| 5 | An easy run, swim or ride no longer ends the day | Health workouts show "Training done", 2026-11-20 | The plan vanishes after a warm-up run | Yes, after the simulations | "Done for today", link "I want to do more" |
| 6 | After a watch workout pain and practice are asked in a message, the rest waits | Form at the next app open, 2026-11-20 | A form over Home after nearly every run | Yes | Keep the form, but not over another page |
| 7 | The coach's workout leads on its day | Home shows ATHLE's own pick, 2026-11-26 | An invited athlete can't tell which one to do | Yes, after the pain check. Finding F257 sees it the other way: own plan first, coach second | Coach's workout as the first row |
| 8 | New lines for practice and games with pain or after illness | Pain texts are fixed | "That's your training today" is wrong with a sore knee | Yes, read by a clinician first | Title only, no line; the pain line stands above |
| 9 | "A lot of pain" and chest pain get their own card; pain line names the place; ending of "Something hurts"; two questions behind "I feel better" | Pain texts are fixed | "Pain reported" doesn't say which; "Give it time" is wrong for the chest | Yes, read by a clinician first | Today's wording, chest treated as "a lot of pain" |
| 10 | A lesson or read never leads the day | Next step can be the coach's read, 2026-11-18 | Practice disappears behind it | Yes | Lesson leads only on rest days |
| 11 | On rest days the evening question is a row, on Sundays it leads | Evening leads every evening | A question about a day on which nothing happened | Yes | It leads every evening from day 2 |
| 12 | Tell ATHLE also from Home, inside Change today | V10 moved it to the Twin | News about the day happens on Home | Yes | Leave out "Something else"; "I already trained" opens the log |
| 13 | 3 questions first, first-week card on Home | Interview first; letter in the Twin, 2026-11-27 | Nobody knows the Twin in week one | Yes | Both stay only in the Twin |
| 14 | Nothing opens over the first Home: no tour, What's new or Health page; reminder after the first finished thing | 2026-12-15, 2026-12-16 | Up to three things before the first action | Yes | Tour offered after the first workout |

**Open, no recommendation without a test:** two practices a day can't be entered at all today. That needs its own change to the data and is not solved here.

**Not touched:** age gate, parental consent, pain, head and emergency paths, privacy, prices, free safety, one plan decision, rest without guilt, no nutrition tracking.

---

## 6. Numbers

Old values from the recorded screens or findings. New values counted on the wireframes, not on a phone.

| | Old | New |
|---|---|---|
| Words on Home, day 1, first screen | 61 | 35 |
| Words on Home, day 1, whole page | 81 | 35 |
| Words on Home, normal day | 64 (first page, whole length) | 47 |
| Things to tap on day 1, whole page, without the tab bar | 13 | 8 |
| Things to tap in and around the card on day 1 | 8 (Me, chip, search, button, sport, 3 doors) | 6 (Me, search, Start, See exercises, 2 pills) |
| Coloured cards on day 1 | 4 | 1 |
| Sideways pages | 2 | 0 |
| Taps from Home to the first exercise on day 1 | about 20 (F055: check-in about 16, plus the way there and Start) | 4: Start, No, No, Go to workout |
| Taps for a normal check-in from the 4th answered morning | 1 after a swipe | 1 |
| Taps to report pain outside a workout | about 16, or 4 through a hidden page | 4 |
| Taps to change the day | 3 | 2 |
| Pages that can open by themselves over the first Home | up to 3 | 0 |
| Dashes on day 1 | 2 | 0 |

On a normal day the page is only a little shorter. The gain there is order: one thing leads, and nothing is hidden sideways. Old tap counts are partly estimated from the findings.

---

## 7. Before and after: Home on day 1

**Before** (fresh-en 231). Phone frame, light mist. Top: person button, "Home", a chip with a sun "Normal day", magnifier. A large glass card with three lines of big grey-black text: "Start with a 30-second check-in — today's plan is built from it." A black button "Check in", under it a pill "Soccer" and the word "Post-season". Two dots, the **second** one lit. Three coloured tiles: violet with two figures, "Twin"; red with a book, "Campus"; yellow with a lifter, "Workout, 22 min today". Then a second violet card, half hidden behind a tab bar without words. Draw a small red cross on the button with the note "Nothing happens".

**After.** Same frame and mist. Top: person button, "Home", magnifier, nothing between. One lemon card, the only colour: small "Tue, Dec 22 · Hi Maya", large "Your first workout", below "Full body, 15 min. No equipment. It starts light.", a black button "Start", below it quietly "See exercises". Under the card two equal glass pills: "Something hurts", "Change today". Then "Next" with two plain rows: "Tomorrow, Practice" and "Next game, Add". Empty mist. The tab bar on solid ground with words, Home chosen. Draw an arrow from Start to a small picture of the page "Anything wrong today?" and on to the first exercise, with the note "4 taps".

Side by side, same size; below each one line: "13 things to tap, the main one is dead" and "8 things to tap, one stands out".

---

## 8. Small stuff

**What was decided about the objections**
| Objection | Answer |
|---|---|
| A1, A2, A4, A5, A6 | Accepted: states 1, 3, 4, 5, 15 and message 1. |
| A3, M12, M13 | Accepted as text proposals; decisions 8 and 9. |
| H1 | Accepted: day 1 changes words, never the order. |
| H2, H3, H4 | Accepted: change 7. Until it ships the practice question promises nothing. |
| H5, H6 | Accepted: states 6 to 8, and "Practice too?". |
| H7 | Accepted, but lower in the order: a game day needs no exercises. |
| H8, H9, H10 | Accepted: team instead of an invented coach's name, corrected reasons, limits after a hard activity. |
| H11 | Accepted: today's recovery words stay, no hidden "Full" switch, the rest is in section 5. |
| H12 | Accepted: one link per card. "Not today" and "Why?" are gone from it. |
| M1 to M11 | Accepted, each at its place in section 2. |
| Practice card with Start under the title "Practice today" (H2) | Changed: a Start button belongs under the name of the workout. |
| Low energy after the coach's note (home-merged) | Changed: health first. |
| "Continue" removed completely with pain | Not needed: the exercises are checked one by one. |
| Offering "10 min" in Less time today | Dropped: it starts at 20 until the engine is checked for 10. |
| Home needs no list, card is enough | Kept: without it a skipped question would vanish. |

**Rules for texts**
- No body part, sport word or day is put into a sentence that changes its grammar. Use a colon or one whole sentence per word.
- German: ATHLE's session is always "Workout"; the sport's own practice is "Training". "Something hurts" is "Etwas tut weh", as in the workout.
- "See exercises" replaces "Look first", which was too close to "Look around first" in setup.
- What's new, once, for existing athletes: "Home is one page now. Tap your sleep line for all scores."

**Details**
- A workout left open yesterday isn't shown on Home, as today.
- Me closes before a reminder, widget or Siri opens its page (B024).
- Status, sleep and pain are read again whenever something changes, not only when the app opens (B016, B224).
- "Your team · Join" is a row in Next for someone who came with an invite and hasn't joined; gone after joining or "Not in a team".
- A coach's private praise keeps today's "Just for you".
- VoiceOver reads: pain line, title, line, button, link. Button and "Something hurts" are one swipe apart at every text size.
- On the smallest iPhone the card and both pills must fit above the tab bar (estimate, check on the device).

**Test with 5 to 8 people who don't know ATHLE, half of them 13 to 15 with a parent's OK**
1. Day 1 for 3 seconds: "What would you do now?" Good: everyone names the button.
2. A normal day for 3 seconds: "What matters most here?" If someone names a pill, the pills move below Today.
3. "Your knee hurts." "You can't train today." "You have a game Saturday." Good: right first tap for at least 4 of 5.
4. "Did it feel like homework?"
This finds problems. It doesn't prove numbers.

**German, the texts seen most**
| English | German |
|---|---|
| Something hurts · Change today | Etwas tut weh · Heute ändern |
| Start · See exercises · Continue · End it here | Start · Übungen ansehen · Weitermachen · Hier beenden |
| How are you today? / A few quick questions. Then your training fits you. / Check in · Skip for now | Wie geht's dir heute? / Ein paar kurze Fragen. Dann passt dein Workout zu dir. / Check-in · Später |
| Feeling normal today? / Only if nothing hurts and you're not sick. | Alles normal heute? / Nur wenn nichts wehtut und du nicht krank bist. |
| Normal, no pain, not sick · Something's different | Normal, keine Schmerzen, nicht krank · Heute ist etwas anders |
| Your first workout / Full body, 15 min. No equipment. It starts light. | Dein erstes Workout / Ganzkörper, 15 Min. Ohne Geräte. Es fängt leicht an. |
| You're all set / Your first workout is Thursday: Full body, 15 min. / See my week | Alles bereit / Dein erstes Workout ist am Donnerstag: Ganzkörper, 15 Min. / Meine Woche ansehen |
| First workout done / See what you trained | Erstes Workout geschafft / Ansehen, was du trainiert hast |
| 16 min. Do it after practice. | 16 Min. Mach es nach dem Training. |
| 30 min. Your run is saved. Strength is still open. / Enough for today | 30 Min. Dein Lauf ist gespeichert. Kraft ist noch offen. / Reicht für heute |
| Done for today / That was a big one. Strength can wait. / I want to do more | Fertig für heute / Das war viel. Kraft kann warten. / Ich will noch mehr machen |
| Practice today / That's your training today. / No practice today? | Heute ist Training / Mehr brauchst du heute nicht. / Heute kein Training? |
| How was practice? / One tap, so your plan knows. / Normal · Hard · Didn't go · Not yet | Training: Wie war's? / Ein Tipp, dann weiß es dein Plan. / Normal · Hart · War nicht da · Noch nicht |
| Game at 3:00 PM / No workout today. Save your energy. / Get ready, 2 min | Spiel, 15:00 Uhr / Heute kein Workout. Spar dir die Kraft. / Vorbereiten, 2 Min. |
| Rest day / Nothing to do. Rest is part of training. / Want to move a little? | Ruhetag / Nichts zu tun. Pause gehört dazu. / Ein bisschen bewegen? |
| Rest up / No training until you feel better. Told to rest? Wait until you're cleared. / I feel better | Ruh dich aus / Kein Training, bis es dir besser geht. Sollst du dich schonen? Dann warte auf das Okay. / Mir geht's besser |
| Take it slow / Light movement only. Fever or feeling worse? Stop and rest. | Mach langsam / Nur leichte Bewegung. Fieber oder geht's dir schlechter? Dann hör auf und ruh dich aus. |
| Training is paused / Until a doctor clears you. / What to do now | Training ist pausiert / Bis eine Ärztin oder ein Arzt es erlaubt. / Was du jetzt tun sollst |
| No training today / You reported a lot of pain. Tell a coach, athletic trainer or parent. / When to get help | Heute kein Training / Du hast starke Schmerzen gemeldet. Sag es Coach, Physio oder Eltern. / Wann du Hilfe brauchst |
| Chest pain needs checking. Tell an adult now. | Schmerzen in der Brust müssen untersucht werden. Sag es jetzt einem Erwachsenen. |
| Tell your coach what hurts before you start. | Sag deinem Coach vor dem Start, was wehtut. |
| It leaves out what hurts. | Es lässt aus, was wehtut. |
| Hurts: Knee · Still hurts: Knee, Back · Still hurts · Gone | Schmerzen: Knie · Tut noch weh: Knie, Rücken · Tut noch weh · Weg |
| Gone means no pain at all, not just better. | Weg heißt: gar keine Schmerzen mehr, nicht nur besser. |
| Anything wrong today? / Does anything hurt? Not normal sore muscles. / Are you sick, or told to rest? / Go to workout | Ist heute etwas nicht okay? / Tut dir etwas weh? Muskelkater zählt nicht. / Bist du krank oder sollst dich schonen? / Zum Workout |
| How was today? / A few quick questions. Tomorrow's plan uses them. / Answer · Not tonight | Wie war dein Tag? / Ein paar kurze Fragen. Sie zählen für den Plan von morgen. / Antworten · Heute nicht |
| Your run, 40 min. Did anything hurt? | Dein Lauf, 40 Min. Hat etwas wehgetan? |
| Almost ready / Your exercises load as soon as you're online. / Try again | Fast fertig / Deine Übungen laden, sobald du online bist. / Nochmal versuchen |
| What's different today? / Can't train today · Less time today · I already trained · I'm sick | Was ist heute anders? / Kann heute nicht trainieren · Weniger Zeit heute · Ich habe schon trainiert · Ich bin krank |
| Want a check-in reminder at 7:15 AM? | Um 7:15 Uhr an den Check-in erinnern? |
| 3 more check-ins and you see your recovery. | Noch 3 Check-ins, dann siehst du deine Erholung. |

The safety lines need a native speaker and a clinician before they ship, in every language.

END
