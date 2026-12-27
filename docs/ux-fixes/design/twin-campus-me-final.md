# Body, Campus, Me, Games, My team, Pro: final design

Built from twin-campus-me-merged and twin-campus-me-attack. Names, places and shared sentences come from navigation-final, home-final, onboarding-final and adaptation-final; the few places where this file differs are listed in section 8. The Workout file isn't final yet, so its merged version was used.
Checked in the code (master a17ef04, read, not run): progression, easing back after pain, workout starts, translation files, team data. Nothing was built, run or tested with athletes. Example values are examples; prices always come from the App Store.
Jacob splits the work (dominik-overlap): app changes are Dominik's, safety text and privacy need Jacob's OK. This file is a proposal, not an assignment.

---

## 1. The result in 5 sentences

1. Every page opens with an answer in words and at most one dark button; everything else is a short row, one tap down.
2. **Body** never shows a zero, a dash or "Learning", says in one line what the body changed today, and pain always comes before any number.
3. **Campus** shows one lesson; a lesson is a two-minute page whose first sentence answers its own title, with the full lesson below it.
4. **Me** is one screen of rows, **Games** shows only what is due, **My team** is either "join" or "your team", and **Pro** is one sheet with the full price.
5. Nothing can be started while sick or paused, no weight goes up on a spot that is easing back after pain, and no function is lost: section 4 names each new place.

---

## 2. The screens, one by one

### 2.0 Rules for every page here

1. At most one charcoal button. No button is a normal state.
2. The button names what happens ("Add game, Sat Dec 26"). A grey button says what is missing ("Pick a day").
3. One explaining line, 15 words at most, only if the title doesn't say it.
4. A row is a name and a value of about 15 characters. If it doesn't fit, the value goes below. Never "Midfi…".
5. Nothing empty: no dash, no 0, no "Not set". There stands what brings the value.
6. Formulas, ranges and sources are in one closed row, **How this works**. With Detail on Full it is open.
7. Never in a closed row: anything that changes what to do today, pain, illness, who sees what, a price.
8. One coloured surface on a page. A chosen answer gets an ink edge and a check, not charcoal.
9. Pain, illness and a paused day come before every other state. They never make room for a lesson, a tip or an offer.

### 2.1 Three safety rules behind all pages

**A. No workout can be started when sick or with a head injury (N5, B090)**
Today only the main card on Home and Workout says "rest". Gym, After practice, My workouts and other doors still start a full session.

| Case | Text | Button |
|---|---|---|
| Head injury | Training is paused until a doctor clears you. | What to do now |
| Sick, or told to rest | You're resting while you're sick. | I feel better |

- The check sits where a workout **opens** (`LiveSessionLaunch`), not at the buttons, plus once on the Watch. The buttons read the same check and are gone, not grey.
- These doors must pass the test:

| Page | Doors |
|---|---|
| Home, Workout | Today's workout, continue an open one, easy movement, a planned day, Train something else, My workouts, coach's workout |
| Exercises, search | "Try it now" |
| Body | "Start your first workout" on day 1; **+ Add > Test** in What changed when ATHLE times or films it. Typing in an old result stays possible |
| Games | "Train for this", "Show me how", "Get ready" |
| My team | "See the workout" |
| Me > Goals | Skill plans can be read; their drills don't start |
| Outside | Shared link, Siri, widget, the Watch's workouts and activities |

- Exercises, plans, lessons and old workouts can still be looked at.
- Only a doctor's clearance on the head injury page ends the pause. Changing the day to "normal" doesn't (B150). "I feel better" asks home-final's two questions and always starts the easier days.
- The full stop while sick is stricter than today: navigation-final decision 7.

**B. Nothing goes up on a spot that is easing back (N6)**
When somebody says "the knee is fine again", the plan is lighter for ten days. The weight suggestion doesn't know that. It only looks at pain reported **today** (`LiveSessionView` 1248). It gets worse in season: the planner marks these days as "returning", and that mark **replaces** the one that normally holds the weight for experienced athletes. So on day 9 ATHLE writes "no new bests yet" and fills in one step more.

| Days since "Gone" | What the set starts with | Line at the set |
|---|---|---|
| 1 to 3 | The number stays empty | Last time 40 kg. Take less today. |
| 4 to 7 | Last time's value, never more | Same weight as last time. Your knee is still easing back. |
| 8 to 10 | The same | Weights you know. No new bests yet. |
| First workout after | The last normal weight | Back to your normal weight. |

- It counts for every exercise that loads this spot, and for all three ways of getting harder: weight, repetitions, seconds. Other exercises go on as usual.
- Workouts inside the ten days don't count towards "two steady workouts, now one step more". So nothing jumps on day 11.
- "Too light" and the voice word "heavier" answer: "Stay with this one today."
- Whoever types more is asked once: "That's more than last time, and your knee is still easing back." [Take 40 kg] [Keep 50 kg]. No ban, no blame.
- No "New best" on such a set, here and on the finish page. It is still saved as a record.
- "Somewhere else" has no muscles, so ATHLE can't know the exercise. Then nothing goes up anywhere for ten days.
- The days after illness and the first workouts after a long break have the same gap in the code. Same rule: hold.
- The Watch starts with the last weight and never raises it by itself. It gets the same line.
- One function decides it, and the simulation uses the same one. NEEDS OWNER OK for the new lines and the empty number; a clinician reads them. The rule only ever takes load away.

**C. "Back" is a body part, never "go back"**
One English word is used three times: the place that hurts, the button to the last page, and the rear side of the body figure. The translation file has room for one meaning, so three to four languages are always wrong somewhere:

| | Now | Wrong for |
|---|---|---|
| German, Italian | Zurück, Indietro | the place that hurts, also in "Schmerzen: Zurück" |
| Spanish, French, Portuguese, Japanese | Espalda, Dos, Costas, 背中 | the back button (read out by VoiceOver, visible in Picture the game) |

The solution needs no new technique, three English texts are enough:

| Meaning | English | de | es | fr | it | pt-BR | ja |
|---|---|---|---|---|---|---|---|
| Place | Back | Rücken | Espalda | Dos | Schiena | Costas | 背中 |
| Button | Go back | Zurück | Volver | Retour | Indietro | Voltar | 戻る |
| Rear of the figure | From behind | Von hinten | Por detrás | De dos | Da dietro | Por trás | 後ろから |

- Pages with the place: check-in, evening, live workout, watch workout check, Watch, Home's pain line, Why this one?, What ATHLE knows.
- No button with the word "Go back" stands on the pain page; it has only X. So nobody can mix them up in English either.
- Names of places are never put into a sentence in small letters ("Dein knee tut wieder weh", B120). Always a colon ("Hurts: Back") or one whole sentence for each place.
- A test compares: in no language may one of the 12 places have the same text as "Go back", "Close", "Done" or "From behind". A native speaker reads all 12 places and 3 levels in every language once.

---

### 2.2 Body

```
 (M)  Body                                (search)
      How you're doing today

 Easier today, you slept less than usual.       >

 +------------------------------------------------+
 |  Sleep                              Recovery   |
 |  6 h 10 min                         Low  11 %  |
 |  short for you                                 |
 |                [ dotted figure ]               |
 |  Muscles                       Trained today   |
 |  Legs tired                              A lot |
 +------------------------------------------------+
 Something hurts                                >

 [ Sleep, 7 nights ] [ HRV ] [ Strength ]

 What changed                    Squat +5 kg    >
 What ATHLE knows about you      1 new          >
 Tell ATHLE  "Practice was hard, legs heavy"    >

 Detail                       [ Short |  Full  ]
 Full shows numbers and explanations right away.
```

| Element | Does |
|---|---|
| Line on top | The table below. 20 pt, no card, no colour. Opens Why this one? of today's workout |
| Four readings, or the place on the figure | The page of that reading |
| Something hurts | The pain page. Directly under the figure, so it is on the first screen of a small iPhone |
| Tiles | Only with data. Each opens the chart of exactly this value; HRV opens HRV (B112) |
| Detail | adaptation-final 2.2. In Full: "A lot · 7.4" and "Legs 3 · Core 1 · Upper body 1" |

**The line on top.** Safety lines first. Several can stand together; pain never hides pain.
| No | When | Line | Opens |
|---|---|---|---|
| 1 | Paused, or the head in today's report | Training is paused until a doctor clears you. | What to do now |
| 2 | Chest pain today | Chest pain needs checking. Tell an adult now. | When to get help |
| 3 | A lot of pain today | No training today. You reported a lot of pain. Tell a coach, athletic trainer or parent. | When to get help |
| 4 | Other pain, a workout is still open | Today's workout leaves out what hurts. | When to get help |
| 4 | Other pain, no workout open | Still hurts: Knee. If it doesn't go away, get it checked. | When to get help |
| 5 | Pain that keeps coming back | Today's card "Worth getting checked", whole and unchanged | as today |
| 6 | Sick | You're resting while you're sick. | When to get help |
| 7 | Easing back | Knee: day 2 of 10 back. Light work only. (days 4 to 7: One set fewer. Days 8 to 10: No new bests yet.) | Why this one? |

Only if none of 1 to 6 is true, one of these:
| No | When | Line |
|---|---|---|
| 8 | Flat for days, and the body signs agree | You've felt flat for a few days, and your body signs agree. If it keeps going, talk to your athletic trainer or a doctor. |
| 9 | Home's reason today is about the body | The same sentence as on Home |
| 10 | Recovery is low, a full check-in was normal, the plan is unchanged | Your recovery is low, but you said you feel normal. Today stays as planned. |
| 11 | Anything else | No line |

- Body decides nothing. It reads the one decision Home reads. If Home's first reason is a game, Body has no line instead of a second opinion.
- Row 10 never appears without a finished check-in.
- Paused or sick: no percent is shown, as in adaptation-final 2.3.

**First days**
```
 (M)  Body                                (search)
      How you're doing today
 +------------------------------------------------+
 |                [ dotted figure ]               |
 |  Sleep       After your first check-in         |
 |  Recovery    After a week of full check-ins    |
 |  Muscles     After your first workout          |
 +------------------------------------------------+
 Something hurts                                >
 [          Start your first workout            ]
 Tell ATHLE  "I have practice on Tuesdays"      >
```
| Order | Button | Until |
|---|---|---|
| 1 | Start your first workout | One is done. Not on a paused, sick or practice-only day |
| 2 | Check in | Today's is done. From day 2 on |
| 3 | 3 questions about you | Answered, or "Not now" |
| 4 | none | |

- What changed and What ATHLE knows about you appear with their first content. Until then search opens them.
- A reading that has appeared stays: "No night yet today", never an older night as if it were new (B110).
- New phone: "Getting your training back…", then the usual page. An athlete with data never sees the first-days page.

### 2.3 The reading pages

All: the word large, one line, the signs, a line with dots and the athlete's own range shaded, How this works.

**Recovery** is adaptation-final 2.3, unchanged, with two additions:
- After the 7th full check-in without a watch: "7 of 7 full check-ins. You see it tomorrow morning." The code needs seven **earlier** mornings, so without this line the page would look broken for a day.
- "Never Good when you feel clearly worse." If the check-in is clearly under the athlete's own usual, the word is OK at most, and the line says "You feel lower than usual." This joins Dominik's proposal D1 with this design. NEEDS OWNER OK.

**Sleep**
```
 Sleep
 6 h 10 min
 Short for you. You usually sleep 8 h.
 [ 7 nights ]   ( 7 days ) ( 4 weeks ) ( 3 months )
 Bedtime            about 10:40 PM
 Remind me at bedtime                     ( off )
 How this works                                 >
```
| Case | Line |
|---|---|
| Usual, longer | As usual for you. / Longer than usual for you. |
| Under 14 nights | 5 of 14 nights. Then you see what's normal for you. |
| No night | Tell ATHLE how you slept in your check-in, or connect a watch. [Check in] · Connect a watch |

How this works: "Your normal is the middle of your last 28 nights. Short means at least an hour less. Two short nights out of three make your workout a bit shorter. If ATHLE picks your gym workout, one night under 7 hours makes it shorter, and under 6 hours there is no heavy leg work."
(The sentence in the other files promises the 6 and 7 hour limits for every workout. The code has them only for ATHLE's pick on the gym page.) "Remind me at bedtime" shows only after a short night while that reminder is off.

**HRV**: "60 ms" · "How much the time between your heartbeats changes. Only compare it with yourself." · chart (new; today there is none). How this works: "One low morning means little. ATHLE looks at several."

**Trained today**
```
 Trained today
 A lot
 How much you've trained today. There is no target.
 Practice       90 min      hard                >
 Upper body     25 min      How hard was it?    >
 [ line, your weeks ]
 See your week on the body                      >
 How this works                                 >
```
Nothing logged: "Nothing logged today." How this works as in adaptation-final. The line "Your training load is up 40% on your four-week average" isn't taken over: it breaks the owner's own rule A28 (no load comparison as a warning number). In its place: "This week 4 h 10 min. A usual week for you is about 3 h." only once ATHLE knows a usual week (after 3 weeks).

**Muscles**
```
 Muscles
 Legs          Tired           Ready on Sunday
 Core          Ready
 Upper body    Almost ready    Ready tomorrow
 See your week on the body                      >
 How this works                                 >
```
A day stands there only if the engine names one. Week full: "Enough this week" (B232). Told by the athlete: "Tired, you said so". Never trained: "Shows after your first workout." Nothing logged for two weeks: "Nothing logged lately", never "Ready".
How this works: "Legs 3, Core 1, Upper body 1. 1 is ready, 4 is very tired. After hard work, legs rest about three days, upper body two, core one. After easy work it's less. If yours need longer, ATHLE adds time."
**See your week on the body** opens the week view that has no door today: "Tap a muscle." · sets and exercises · Rested, Light, Solid, Hard.

### 2.4 What changed

```
 What changed                                + Add
 ( Strength )( Training )( Sleep & heart )( Mind )

 Goblet squat     best 38 kg, was 30    6 weeks >
 10 m sprint      best 2.01 s, was 2.05 8 weeks >
 Push-ups         best 17, was 12       6 weeks >
 Show all 9
 Records and tests                              >
 Exercise progress                       Pro    >
```
- Lifts and tests compare the first value with the **best** one, so the row says "best". Weekly values say "from, to". No plus before a time, so a faster sprint can't read "+0.20 s" (B115). One lift is one row in the athlete's unit (B116).
- A tap opens every step, and "How ATHLE knows this".
- **+ Add**: "What did you do?" Lift · Test · Something else, then today's forms.

| State | Line |
|---|---|
| Nothing logged | Your first change shows about two weeks after your first weight, once you lift more. |
| No weights, but training | Your weeks show here after four weeks of training. |

| Filter | Holds |
|---|---|
| Strength | Records and tests, add your own, Exercise progress (Pro as today) |
| Training | Minutes a week, **distance a week (new, from the runs the phone already keeps)**, runs at your usual pace, routes, Trends |
| Sleep & heart | Sleep, resting heart, HRV, All health data |
| Mind | Calm, how training felt |

**All health data**: Sleep · Resting heart · Steps, then closed groups More sleep, More heart, Activity, Temperature and weight. All 20 values stay. Calories and weight only inside their group.

### 2.5 What ATHLE knows about you

```
 What ATHLE knows about you
 Only you see this page.

 Your legs usually need 4 days after a hard
 leg day.                       In your plan    >
 Your best games came after two nights
 of 8 h or more.                                >
 You usually fall asleep around 10:40 PM.       >
 Show all 9

 Almost there
 Your games         4 of 10 rated    Rate one   >

 Your goals         Speed, Strength             >
 Need to talk?                                  >
 How this works                                 >
 Coaches, parents and teammates never see this
 page. Your backup of it is encrypted.
```
- Pain lines first, whole, never hidden. Right after them the flat-days line with its advice, also never cut by "Show all".
- How this works holds: how lines come about · Show hidden lines · Delete my answers and added records (dialog of navigation-final 2.6; also Settings > My data).

| Today | New |
|---|---|
| After your hardest leg days your legs usually feel normal again on day 4, not day 3 (5 of 6 times). Your plan gives them that extra day. | Your legs usually need 4 days after a hard leg day. · In your plan |
| Your 5 best-rated games so far all came after two nights of 8 h or more sleep. Your other games averaged 7 h 10 min. | Your best games came after two nights of 8 h or more. |
| Your usual resting heart rate is about 53 beats a minute. It has come down from about 58 two months ago… | Your resting heart rate went from 58 to 53 in two months. That often goes with getting fitter. |
| On days after short nights you rated practice 1.2 lower (5 of 7 times). | You rate practice lower after short nights. |

**One line, opened:** the sentence · chart · "Based on 12 games you rated." · How ATHLE knows this (all values) · "They happen together. That doesn't prove one causes the other." · a matching long read as a row · **Not right?**
| Kind of line | What Not right? offers |
|---|---|
| In your plan | **This isn't right for me.** "Your plan goes back to the usual 3 days of rest for your legs." [Yes, go back] [Keep it] |
| Any other | [Fix what it read] [Hide this line] |
| Pain | nothing |

Today "delete" on the leg line quietly takes the extra day of rest out of the plan. In "Show hidden lines" it then says "Your plan ignores this. [Use it again]".

| State of the page | Line | Button |
|---|---|---|
| Nothing known | ATHLE is getting to know you. | 3 questions about you |
| Questions done | At most two real counts: "Sleep, 5 of 14 nights" | Check in, only if open |

**Letters** are one row on top while new. "Your first week": "3 check-ins · 2 workouts · 1 practice", one known line, "7 more nights, then you see what's normal for you." [Done]. Only counts above zero, never about days before joining. A month without a new line gets no letter.

**3 questions about you.** "There are no right answers. Only you see this."
| Question | Answers (existing) |
|---|---|
| In a big moment of a game, you usually… | Lock in, my focus gets sharper · Tense up and play safer · Want the moment even more · Hope it passes me by |
| After you make a mistake in a game, you… | Reset quickly and play the next action · Replay it in my head for a while · Get angry, at myself or others · Go quiet and play it safe |
| Your confidence comes mostly from… | How well I prepared · How my last games went · What coaches and others say · It comes and goes |

"Not now" on every page; the row then stays here (B119). End: "Thanks. Picked for you: Shake off a mistake, 2 min." [Read] [Later]. The other questions stay in Campus > More > About you.

---

### 2.6 Campus

```
 (M)  Campus                              (search)
      Short lessons
 +------------------------------------------------+
 | Picked for you                                 |
 | When do you actually get fitter?               |
 | Not while you train.                           |
 | [                Read, 2 min                 ] |
 +------------------------------------------------+
 Review, 3 questions                            >

 [ Training  3 read ]    [ Sleep & recovery ]
 [ Mind             ]    [ Soccer           ]

 More                                           >
 Nutrition lessons come later.
```

| Element | Does |
|---|---|
| Card | The only colour. Title, one line, one button |
| Review | Only when due |
| Tiles | Glass, icon, one or two words. "3 read" from the first lesson, never "0 of 12". A sport without a guide: the tile is Mind exercises |
| More | Step by step (7) · Long reads (5) · Mind exercises (7) · About you (2 of 9 answered) |
| Nutrition line | Not a button. Becomes a tile when one lesson may be opened |

| When | Small label | Title | Line | Button |
|---|---|---|---|---|
| Day 1 | Start here | When do you actually get fitter? | Not while you train. | Read, 2 min |
| A reading picked it | Picked for you | What your resting heart rate tells you | Your resting heart rate is higher than usual. | Read, 2 min |
| Opened, not finished | Keep reading | the title | none | Keep reading |
| One read today | Done for today | Next: How much sleep do you need? | none | none; link "Read one more" |
| Free, one new one left | as above | as above | 1 new lesson left today. | Read, 2 min |
| Free, none left | Done for today | That was today's 3 new lessons. | More tomorrow. Read ones stay open. | none; link "Keep learning · Pro" |
| Pain or sick | Lessons | the next neutral lesson, never one about what hurts | none | none; quiet link "Read, 2 min" |
| Paused | Lessons, glass instead of colour | as above. Above the card, small: "Training is paused. What to do now >" | none | none; quiet link |

- Lines for a reading: "Your HRV is lower than usual." · "You slept less than usual." · "Your recovery is low today." · "Today was a big day."
- First five for a newcomer: When do you actually get fitter? · How much sleep do you need? · Shake off a mistake · Why practice counts as training · Do you need to be sore? Lessons about watch values wait until a watch sends some.
- Lessons opened from a safety or help page never use up the three (B136).
- No internet: the page looks as always. The lessons are built into the app.
- **An area** lists its lessons directly: "Next" with the first unread one, then up to three for each topic and "All 12". No level headings, because 52 of 91 lessons have no level and all land under "Foundations". Foot, once: "From published research. Not yet checked by an outside expert."
- **About you**: nine questions as rows, a tap changes exactly that one (B142). "Only you see your answers."

### 2.7 A lesson: one page, two minutes

```
 (x)                                         (...)
 When do you actually get fitter?
 2 min

 Not while you train. Training makes you tired.
 The days and weeks after make you better.

 A workout tells your body: that was hard. While
 you recover, the body answers a little. One
 workout does little. Many, with rest between
 them, add up.

 [ picture: train, get tired, recover, train again ]

 You feel wrecked after a hard workout.
 A teammate says that proves it worked.
 ( It was hard. If it worked shows over weeks. )
 ( I'll train hard again today. )
 ( I'll say it in my check-in. )

 Train, recover, come back.
 The coming back is where it adds up.

 Read the rest · 4 min                          v
 [                    Done                      ]
```

| Part | From | Behaviour |
|---|---|---|
| Answer | **New**, 2.8 | 22 pt |
| Under the title, small | today | "Shown in English" and "Updated", only when true |
| Short paragraph | One `explanation`, **chosen by hand** (`shortBlock`). "The first one" is wrong for ice baths and for Recovery and Strain | unchanged text |
| Picture | First `visual`; 10 of 91 have none | |
| Question | One question of the lesson; a second one if it is about pain | A tap shows the reason. No points, no red, not needed for Done |
| Safety | `safety`, 37 of 91 lessons | Always whole, always open, above Done |
| Paragraphs with pain, illness or "talk to somebody" advice | **New mark `keepOpen`** | Never folded. At least: discipline, confidence, Recovery, coach, responsibility, ask why, feedback, burnout |
| Read the rest | Everything else, unchanged | Opens in place; open in Detail > Full. Research starts with its plain sentence, statistics in "The numbers". Reflection is still never saved |
| **Done** | | **In the page, after the safety text. Not pinned**, so nobody passes the safety text without seeing it |
| ⋯ | | Listen (where the phone has a voice for the language) · Text size |

- After Done, same page: "Learned." · "Next: How much sleep do you need? 2 min" · with data also "See your sleep >" or "See your recovery >" (today's link, 16 lessons).
- X at the end counts as learned (B135). X earlier closes without a question and keeps the place.
- Free lesson used up: the page is never cut in the middle.
- "This is me right now" opens the check-in, Need to talk? or the emergency page after the lesson has closed (B030, B134).
- The review asks the question of the short part again, nothing from the folded part.
- The 25 older card lessons keep today's reader until each has an answer sentence.
- NEEDS OWNER OK: Campus specification, 2026-12-09.

**The first five, finished**
| Lesson | Text |
|---|---|
| When do you actually get fitter? | As above. Reasons: "Yes. Tired is the price. Getting better is slower." · "Better not. Hard on top of tired costs more and builds no more." · "Good habit. Your plan can ease today. It still doesn't prove the workout worked." |
| How much sleep do you need? | **Enough to feel rested on most days. You can't force it, but you can make room for it.** Small, only from 13 to 18: "Ages 13 to 18: 8 to 10 hours. American Academy of Sleep Medicine." From 19 on no number, until a checked adult source is in the lesson · "Make room when the evening winds down and the screen goes off. If your schedule makes that impossible, tell a coach or a parent. It isn't your fault." · picture · "You wake up after a bad night. What helps most?" ( Check my sleep stages. ) "That mostly feeds worry. Those numbers are rough." ( Say it in my check-in and warm up as always. ) "Yes. Your plan gets what it needs." · safety text, unchanged · "A routine you can live with beats a perfect rule you can't." |
| Shake off a mistake | **The mistake already happened. Your next job hasn't.** · "Say what happened in plain words. Take one breath if it helps. Look at something that matters now: your spot, a target, a teammate. Pick one thing to do. Practise this in training first." · picture · "You lose the ball. Which thought helps?" ( Don't mess up again. ) "It keeps you on the thing you fear." ( I'm the best player here. ) "Hard to believe right now, and it names no job." ( Find the player I guard. ) "Yes. It points to the next job. In your sport the words will be different." · "A reset doesn't erase the last play. It helps you arrive at the next one." |
| Why practice counts as training | **Your sport already trains you. ATHLE adds what's missing.** · "One practice is all sprints. Another is slow and technical. The word practice doesn't say which. So tell ATHLE how it was, and it won't make you do the same work twice." · picture · "Your plan has intervals, but practice was full of running. What now?" ( Do both. ) "The same work twice only makes you more tired." ( Tell ATHLE how practice was. ) "Yes. Your plan can only use what it knows." · "Something hurts? Stop. That comes first." |
| Do you need to be sore? | **No. Being sore mostly means your body did something new.** · "Do it again and you get less sore, even while you keep getting stronger. Better signs: you lift a little more, or the same workout feels easier." · picture · "Same leg workout as last week, barely sore. What does that tell you?" ( My body is getting used to it. ) "Yes. Progress shows in what you can do." ( It didn't work. Make it much harder. ) "Chasing soreness leaves you flat for practice." · "Your knee feels sharp on the stairs. What now?" ( Stop and get it checked. ) "Yes. Sharp or joint pain isn't soreness." ( Train through it. ) "Sharp pain in a joint means stop." · safety text, unchanged · "Judge training by what you can do, not by how much it hurts." |

### 2.8 Titles and first sentences for all 91 lessons

IDs stay, old titles stay search words, list and lesson show the same title and minutes (B131). For the first weeks lists of read lessons add, small: "earlier: {old title}".
The sentences are drafts from each lesson's own text, without new facts. **None ships before a person has compared it with its lesson.** The attack compared about 30; its corrections are in here.

| Id | Title | First sentence |
|---|---|---|
| adaptation | When do you actually get fitter? | Not while you train. Training makes you tired. The days and weeks after make you better. |
| tr-practice-counts | Why practice counts as training | Your sport already trains you. ATHLE adds what's missing. |
| ts-specificity | Does lifting make you better at your sport? | It makes you stronger. Timing, reading and deciding you only learn in your sport. |
| ts-power | Why jumps and sprints need long breaks | Because only a fresh try is a fast one, and fast is what you're training. |
| ts-sets-reps | When should you stop a set? | With a couple of good reps still left in you. That's on purpose. |
| ts-more-less | When to add weight | When your form holds, you've recovered, and your week has room for it. |
| ts-in-season | Why you train less before a big game | Less work lets the tiredness go. A little hard work keeps the strength you built. |
| ts-variation | When to change your exercises | When there's a reason. If everything changes every day, you can't see yourself get better. |
| ts-testing-noise | What one test can tell you | Not much by itself. A change you can trust shows up again. |
| ts-acceleration | Fast start or top speed? | They are two different things, and you train them differently. |
| ts-conditioning | What is conditioning good for? | It fills what your sport doesn't give you. First the job, then how hard. |
| am-deceleration | How to stop and turn well | Stopping, turning and reacting are three skills. You can practise each one. |
| tr-prevention-programs | Can exercises prevent injuries? | They lower the odds in a group. They can't promise that you never get hurt. |
| landing | How to land well | Land with control first. Then jump more. |
| am-mobility-stability | Do you need to be flexible? | Only as much as your sport asks for, and with control. |
| am-single-leg | Why train one leg at a time? | Because in most sports you run, cut and land on one leg at a time. |
| am-trunk | What is your core for? | It links your legs and arms, and often its job is to not move. |
| am-patterns | The ways your body moves | Most exercises are versions of a few movements. |
| am-muscles | Muscles work as a team | No exercise belongs to one muscle. A squat uses almost all of you. |
| am-squat-hinge | What makes a good squat? | One you control, the same way, rep after rep. It needn't look like anyone else's. |
| am-hinge | How to bend at the hips | Push your hips back, keep your back long, bend your knees only a little. |
| am-push-pull | Why push and pull belong together | They work opposite sides of your shoulder. It needs both. |
| tr-growth-spurts | Training while you're growing | If a skill suddenly feels strange, that's common while you grow. Give it time. |
| feedback | How to fix one thing at a time | Look once, change one thing, look again. |
| iq-decide-first | Was it a good decision or good luck? | Judge a decision by what you could know before it, not by how it ended. |
| iq-attack-defend | What to do when the ball changes hands | Look right away: where is the space, and who is free? |
| iq-pacing | How fast should you start? | At the pace you planned, not the pace of whoever starts fastest. |
| iq-practice-transfer | How drills help in a real game | They help most when you have to react to something, as in a game. |
| iq-anticipation | How to see it coming | Read the signs early, and be ready to be wrong. |
| iq-rules | How to check a rule | Look in your sport's current rulebook, or ask your coach or an official. |
| game-plan | How to make a game plan | Keep it short and make it fit your position. Then you remember it under pressure. |
| reading | Look before the ball comes | One look a second earlier, and your first touch already has a plan. |
| positioning | What's your job in your position? | Each position looks at other things first. Know yours, then follow your team's plan. |
| sr-how-much | How much sleep do you need? | Enough to feel rested on most days. You can't force it, but you can make room for it. |
| sr-night-before | Can't sleep before a big game? | That's common. Write down tomorrow's plan, so your head has less to do in bed. |
| sr-consistency | Does it matter when you go to bed? | Yes, about the same time on most nights helps. One late night doesn't undo it. |
| sr-naps | Do naps help? | Often, after a short night or on a long day. Late naps can cost you the next night. |
| sr-travel | How to sleep away from home | Bring what helps you sleep, and ask early about rooms and lights-out. |
| sr-school-stress | Early school, late practice: what can you change? | Small things you can change yourself. For the rest, ask a coach, teacher or parent. |
| sr-downshift | How to switch off | Do something just because you like it. That counts as recovery too. |
| rest-days | Why rest days are training too | Rest is when your body catches up. You don't have to earn it. |
| ts-soreness | Do you need to be sore? | No. Being sore mostly means your body did something new. |
| rc-cold-water | Do ice baths work? | They may make you less sore. Right after every strength workout, they may cost you some gains. |
| bs-hrv | What is HRV? | How much the time between your heartbeats changes. Only compare it with yourself. |
| bs-resting-hr | What your resting heart rate tells you | That something changed, not what. One reading is a question, not an answer. |
| bs-sleep-stages | Can your watch see deep sleep? | It can only guess. Your sleep time and how you feel tell you more. |
| bs-trends | One reading or many? | Many. One night is a single piece of information. |
| bs-recovery-strain | Recovery: what the number means | How this morning compares with your own normal. Pain and how you feel come first. |
| healthy-data | You're allowed to stop measuring | If a number makes you worried instead of clear, you can leave it out. |
| dg-attention | How to focus with a phone around | Decide on purpose when it's on and when it's away. You don't have to give it up. |
| dg-study-recall | A better way to study | Close the notes and say it from memory. Then check. |
| dg-feeds | Seen it everywhere. Is it true? | Not because you saw it often. Ten copies of one post are still one source. |
| dg-before-games | Put the phone away before a game? | Pick a time you can keep, and make sure family can still reach you. |
| dg-switching | Can you do two things at once? | Music and an easy jog, yes. A chat while your coach explains, no. |
| dg-notifications | Which notifications do you need? | The people who may need you now. Most of the rest can wait. |
| dg-comparison | Their highlight, your whole week | A perfect clip leaves out the failed tries. Compare yourself with your own last season. |
| dg-sleep | Why your phone can keep you awake | It takes time, keeps your head busy and is bright. Change one of them. |
| ps-reset | Shake off a mistake | The mistake already happened. Your next job hasn't. |
| confidence | How to feel ready when you're not sure | Think of what you've practised. You don't need to know that you'll win. |
| ps-identity | You are more than your sport | A result tells you about one day. It doesn't decide what you're worth. |
| ps-control | What can you control? | Your preparation and your questions. Not the list, the referee or the result. |
| ps-breathing | Can breathing calm you down? | One slow breath helps some people. If you feel dizzy, stop and breathe normally. |
| ps-acceptance | You don't have to believe every thought | "What if I mess up?" is a thought, not an order. You can still play. |
| ps-pressure-others | When others expect a lot | Their hopes can stay theirs. How you play your sport is yours. |
| teammates | How to be a good teammate | Say what you saw, what it did, and what you'd like. Then listen. |
| ps-burnout | Tired of your sport? Signs to notice | Being worn out isn't weakness. Notice what changed, and talk to someone you trust. |
| ps-bad-games | What to do after a bad game | Wait a bit. Then ask what one or two things you can work on. |
| ps-self-talk | What to say to yourself | Say what to do, not what to avoid. "Soft hands" beats "don't miss". |
| ps-imagery | Practise in your head | Run through one skill in your head, step by step. It adds to real reps, it doesn't replace them. |
| ps-routines | Build a routine before you start | The same few small things each time give your head a job. |
| ps-perfectionism | High standards without the fear | Aim high on things you control, and leave room for mistakes. |
| ps-goals | From a big goal to the next play | Keep the big goal. In the game, think of one or two words that tell you what to do. |
| ps-focus | How to stay focused in a big moment | Pick one useful thing to look at. Come back to it when you drift. |
| ps-keep-it-fun | When it stops being fun | That can change, and it's no failure. You may ask why and change something. |
| coach | How to talk with your coach | Ask what "try harder" means in this one movement. Then you can practise it. |
| leadership | What does a leader do? | Be someone others can rely on. You don't need the armband or a loud voice. |
| sc-future-self | Who do you want to be? | You don't have to know. One small step this week is enough. |
| sc-discipline | Discipline without punishment | Doing less can be the disciplined choice, when it has a reason. |
| sc-wish-plan | Turn a wish into a plan | Tie it to a moment you'll notice: "After school, I pack my bag." |
| sc-read-claims | Can you trust that chart? | First ask what the numbers measured. "Not proven" isn't the same as "doesn't work". |
| sc-learn-to-learn | How learning works | Reading it again feels like learning. Saying it without looking is the real test. |
| sc-change-mind | Changing your mind is a skill | It is, if there's a new reason. If it's only pressure, that's giving in. |
| sc-responsibility | What is your part, and what isn't? | Your warm-up is yours. The referee's calls aren't. Some things you share. |
| sc-beginner | Being a beginner again | Ask. One question saves you the most common mistake. |
| sc-transitions | When something ends | What you learned comes with you: fitness, friends, how you handle nerves. |
| sc-success | What does success mean to you? | Ask yourself: would this still matter if nobody saw it? |
| years | How long does progress take? | Years, and that's normal. Patience also means knowing when the plan needs a change. |
| balance | Sport, school and everything else | Every yes costs time for something else. Choose it on purpose. |
| sc-low-energy | No energy? The smallest useful step | Pack your bag, or do the warm-up and then decide. Sick? Rest. Something hurts? Stop and get it checked. |
| sc-ask-why | How to ask your coach why | Calmly, and best in private. If something hurts, stop first and ask later. |
| sc-influencers | Can you trust that influencer? | Check what they know and what they sell. Followers prove nothing. |

### 2.9 Your sport

```
 Soccer
 Right now: in season
 Two short strength workouts a week.
 Never the day before a game.

 Your position: Midfielder
 Look over your shoulder before the ball
 comes. Then repeat your sprints.

 What the best do                               >
 What the sport takes                           >
 Through the year                               >
 In the gym                                     >
 Common injuries                                >
 The mind                                       >
 Other positions                                >
 Quiz                          4 questions      >
 Sources                                        >
```
Know your position moves to the top here. No button: this page is for looking up. Plain words: "Strong back of the thigh" for eccentric hamstring strength, "Strong inner thigh" for adductor strength, "Long running with many sprints" for aerobic base with repeated bursts. The fuel paragraph stays where it is; that row is then called "The mind and fuel".

### 2.10 Long reads: this week first

```
 (x)
 Sleep before a big game
 One bad night matters less than the week before it.

 This week
 1  Go to bed at about the same time every night.
 2  Three nights before, go 30 minutes earlier.
 3  Last 20 minutes: pack, phone away, lights low.

 Sleeping badly most nights? Talk to someone you
 trust, your coach or a doctor.

 Read it all · 10 min                           v
 Why you got this                               >
 This page teaches. It can't tell you what's wrong.
 [                   Got it                     ]
```
| Read today | Title, line | This week | Help line, always open |
|---|---|---|---|
| Sleep before the big night | as drawn | as drawn | as drawn |
| The 48 hours after you compete | The two days after a game · You often feel it most a day later. Easy movement and sleep help. | 1 Right after: 5 to 10 easy minutes. 2 Next day: only an easy walk, ride or stretching. 3 Day two: train normally if the soreness gets less. If not, tell your coach first. | Sharp pain, swelling or one sore spot isn't soreness. Stop and get it checked. After a knock to the head: stop and tell an adult. |
| The next play | When one mistake turns into three · Your head stays on the first one. A short reset breaks the chain. | 1 Pick one word today. 2 In practice, after every mistake: long breath out, your word, next job. 3 Before your next game, picture one mistake and your reset. | Worry that follows you into school or sleep? Talk to someone you trust. |
| Wanting the moment | Be ready for the big moment · Confidence grows from things you've really done. | 1 Write down five things that show you're prepared. 2 Build one short routine and use it every time in practice. 3 Before your next game, picture one hard moment and what you'll do. | Same line |
| Turning strength into speed | Turning strength into speed · Being stronger doesn't make you faster by itself. | 1 Do fast work first, right after the warm-up, when you're fresh. 2 Rest fully between sprints and jumps. 3 Stop when they get slower. | Sharp pain or swelling: stop and get it checked. |

- All five steps, all chapters, the athlete's own chart and the sources stay under **Read it all**. Steps held for the nutrition review stay held.
- Three steps with training in them ("fast work first", "5 to 10 easy minutes") are hidden while sick, paused or in pain at that spot; the help line stays.
- **Got it** counts as read; then one row "Next: {lesson}, 2 min" with today's follow-ups. **Why you got this** shows the athlete's own pattern; without data the row is missing (F203).
- The word "briefing" goes. NEEDS OWNER OK: "quality over quick", 2026-11-18.

**Mind exercises**: One word to focus · What to say to yourself · Shake it off · Practise under pressure · Proof you're ready · One small goal this week · Talking to your coach or a parent. The page: steps, [I tried it], "Did it help?" [Yes] [Not really]. Below "Hide for 2 weeks" (today it does this without saying so) and "Where this comes from".

---

### 2.11 Me

Layout of navigation-final 2.10. On day 1 the values from setup are filled in:
```
 (x)
 Add your name
 Soccer
 Your plan uses this
  Goals              Pick up to 3               >
  Sport              Soccer                     >
  Practice days      Mon, Wed                   >
  Equipment          No equipment               >
  Gym experience     New to it                  >

 [ Safety & help ]        [ Emergency card ]

  Watch & Health     Connect                    >
  My team            Join                       >
  For parents        Off                        >

  Settings                                      >
  Help                                          >
  ATHLE Pro                                     >
```
At most one card between name and rows, only in these cases:
| Order | Text | Button |
|---|---|---|
| 1 | Under 16: today's parent card, unchanged | as today |
| 2 | Payment problem. Pro stays on while Apple tries again. (only in Apple's grace period) | Fix it |
| 3 | No account: Save your progress. Get it back on a new phone. | Sign in |

"20 days in a row. Rest days don't break it." from day 3. No "80 % complete", no dots, no counts.

**Settings**
```
 Settings
  Reminders          7:15 AM                    >
  Units                     [ kg, km | lb, mi ]
  Language           English                    >
  Detail                      [ Short |  Full ]
  Dark mode                               ( off )
  Winter icon        only December to February
  My data            All saved                  >
  I'm a coach                                   >
  About ATHLE                                   >
  Log out
  Delete account
```
- "Units", not "Weight": in a list of personal settings "Weight" reads like body weight, and the switch also changes kilometres and miles. Search still finds it with "weight", "kg", "lb".
- **My data**: Backup (four states of navigation-final) · Export my data · Shared workouts · My answers and added records · Start Campus over.
- **About ATHLE**: Privacy · Terms · Contact us, with "Send app usage" · version.
- **Log out**, only after B170 and B172 are fixed: "Log out? What's saved in your account comes back when you sign in with Google." (the way this athlete signs in). Something unsaved: "3 things aren't saved yet." [Save first] [Log out anyway].
- **Without an account** the last row is **Delete all my data** with today's dialog; Log out and Delete account aren't there.
- From 18, For parents stands here, unless it is on.

**The pages behind Me.** A choice saves at once; closing never loses anything.
| Page | Title | Content |
|---|---|---|
| Goals | What do you want to get better at? | "Pick up to 3." Faster · Stronger · Jump higher · Last longer · Move better · My sport's skills. **More goals**: Top speed · Quick turns · Strong for my size · Power · Easy endurance · Loose and mobile · Recovery · Confidence · Focus. A fourth: "You have 3. Tap one to swap it." Last row: "Train one skill: Skill plans" |
| Sport | Soccer | Position · Format · Season dates · Change sport · Add a sport. "Change to Basketball? Your soccer history stays." With several sports: "Your other sports stay." (today they are deleted, B171). At the limit: the sentence of navigation-final 2.10 |
| Practice days | When do you practice? | navigation-final 2.9 |
| Equipment | What can you train with? | Full gym · Some things at home · No equipment. "7 things · Change the list". "Room to move" stays, nothing ticked |
| Gym experience | How long have you done strength training? | The three answers of onboarding-final. Switch: "A coach watches me lift" / "Adds lifts that need a coach next to you." Under 14: the line of adaptation-final 2.7 |
| Reminders | Reminders | Morning check-in 7:15 AM · Evening question 8:30 PM · Evening before a game · Bedtime · Fit the times to my day. If iPhone says no: "Messages are off for ATHLE." [Open Settings] |
| Export | Get a copy of your data | [Save or share]. "Check-ins, workouts, games, decisions and pain reports in one file." It names only what is really in it. After B186: "Everything you told ATHLE, in one file." |

**Emergency card**
```
 Emergency card
 For someone helping you.
  Name · Allergies · Medications · Medical notes
  Who should we call?   Name · Relation · Phone
  + Add another person
 Kept on this phone only. Never uploaded or backed up.
 [                    Save                      ]
```
After saving, always visible: "Someone helping you can't open your phone. Add the Emergency widget to your Lock Screen, and fill in Medical ID in Apple's Health app." [Show me how]. Under 18: "Fill it in with a parent." From 18: "Fill it in with someone who knows you." X with something typed: "Save this first?" [Save] [Don't save] (B184).

**Safety & help**: navigation-final 2.8. **Help**: "What do you need?" Something hurts · Show me around · Contact us; six answers, each with a button to the place: How do I start a workout? · Why did my workout change? · How do I add a game? · How do I log practice? · How do I change my sport? · Does it work without internet? Then Words (adaptation-final 2.6) · More questions · How ATHLE decides.

**How ATHLE decides**
```
 How ATHLE decides
 Safety first. Then your answers. Then your season.
 These rules haven't been checked by outside
 experts yet.

 Today        Lighter workout, you reported pain. >
 Yesterday    Rest day.                           >
 All rules and sources                            >
```
All codes, versions and sources stand complete on the last page.

### 2.12 Watch & Health

| State | Text | Button | Below |
|---|---|---|---|
| Never asked | Do you wear a watch, band or ring? | Apple Watch · Garmin · Fitbit or Pixel Watch · Oura, WHOOP, Polar and others · Nothing. Then only this device's steps, then **Connect Apple Health** | |
| "Nothing" picked | Your iPhone still counts your steps. | Connect Apple Health | |
| Asked, nothing there | Nothing has arrived yet. Open your watch's own app once, so it can sync. | Check again | My device · Check permission |
| Data there | Last night 7 h 40 min · Resting heart 52. From Apple Watch, today 7:10 AM. | none | See my health data · Recent workouts (with "Count it") · Add a device · Privacy and access |
| Fitbit or Pixel Watch, until Google's review is done | Fitbit and Pixel Watch can't connect for everyone yet. Tell ATHLE your sleep in the check-in. | none; link "Try anyway" | Add another device |

- Garmin: "1 Open Garmin Connect. 2 More, Settings, Connected Apps, Apple Health. 3 Turn on sleep, heart rate and workouts." Check this path before release.
- "Connect Apple Health" never stands where Apple would show nothing (B185).
- Always: "Heart and watch readings stay on this phone. The sleep you save in a check-in is part of the check-in."

### 2.13 For parents

```
 For parents
 A weekly look at how it's going.
 They see: workouts and minutes, check-ins, average
 sleep, ready and tired days, next games, lessons,
 evening answers and weekly goals as numbers, and
 your latest test.
 If your energy was low on 4 or more days, it says so.
 Never what you write.

 [               Send a link                    ]
 Email every Sunday                             >
```
On: "Your link is on. Anyone with it can see this page." [Send it again] · ⋯ New link (the old one stops working), Turn off. Bad internet: "Couldn't check. Try again.", never a new link (B180).
**Email every Sunday**: "Your parent's email" [Send the confirmation]. "They confirm first. Nothing else is sent before." Then "Waiting for {address}" [Send again], then "Sent every Sunday to {address}" [Stop the emails].

---

### 2.14 Games

The page's name is the sport's own word: Games, Races, Meets, Matches.
```
 (x)              Games                   + Add
 +------------------------------------------------+
 | Friday                                 (pencil)|
 | in 3 days, 4:00 PM                             |
 | vs. Central, at home                           |
 +------------------------------------------------+
 Thursday is light, so your legs are fresh.

 Until Friday
 Go to bed 30 minutes earlier from tonight.
 [                Show me how                   ]
 2 more tips                                    >

 Coming up                               1      >
 Results                      2 won, 1 lost     >
```

**Which card, which button.** First true row wins.
| No | When | Card | Button |
|---|---|---|---|
| 1 | Paused or sick | The game, and home-final's sentence | none; link "What to do now" or "When to get help" |
| 2 | Pain, or day 1 or 2 after illness, and a game today or tomorrow | "Tell your coach what hurts before you start." / "Tell your coach you were sick. Go easy, or skip it." | none; link "When to get help" |
| 3 | Game today, not over yet | Today, 4:00 PM | **Get ready, 2 min** |
| 4 | Game tomorrow | Tomorrow, 4:00 PM · Nothing new now. Keep it short and sleep well. | **Get ready, 2 min** |
| 5 | Game over, up to 7 days, no answer | How did Friday's game go? | Won · Draw · Lost, three equal answers; each opens the result with it picked. Races and judged sports: **Add my result**. Link **Not now** |
| 6 | Later, tip with a step | as drawn | **Show me how** or **Train for this** |
| 7 | Later, no step | Your plan already fits this game. | none |
| 8 | No game, season on | When's your next game? · Your training gets lighter just before it. | **Add a game**; link "Use my team calendar" |
| 9 | No game, off-season | No games right now. Your plan builds you up until the season. | none |

- In rows 1 to 4, and after Not now, the old game is a row: "Friday's game · Add result".
- The result is the same stored answer as on Home and in the evening questions, so it is asked once.
- Draw is left out where the sport normally has none (basketball, volleyball, baseball). An equal score still makes a draw.
- The line about Thursday comes from the saved plan and is missing if nothing changes. No time: "Add the time", never 12:00 AM (B154).
- From a calendar: Dominik's branch keeps the athlete's own change, so no warning is needed. [Hide this game] really hides it (B152).

**The tips.** One on the page, chosen by today's rules; "2 more tips" opens the others.
| Now | New line | Button |
|---|---|---|
| Sharpen, don't build | Nothing new now. Keep it short and sleep well. | none |
| A reset for the next mistake | After every mistake in practice: breathe out, one word, next job. | Show me how |
| Build evidence, not hope | Write down three things that went well in training this week. | Show me how |
| Speed work while fresh | Do a few short, fast sprints at the start of two workouts. Rest fully between them. | Train for this |
| Keep the strength work | Two strength workouts before the game, the last one two days before. | Train for this |
| One skill, focused minutes | After two practices: 10 minutes on the one skill that let you down. | Train for this |
| Arrive fresh · Bank sleep | Go to bed 30 minutes earlier on the three nights before. | Show me how |
| Talk more | Agree on one call with your team and use it early. | none |
| Plan it with your coach | Agree on one clear plan with your coach. | none |
| Energy on game days | Your energy often dips on game days. Talk about it with your coach. | none |
| Recover between games | The day after: move a little, go to bed early. | Show me how |
| Want the moment | Practise the same short routine until it runs by itself. | Show me how |
| Keep the week steady | This week was bigger than usual. Don't add more before the game. | none |
| Keep what works | Same sleep and same warm-up as before your best games. | none |

**Train for this** puts one goal first and says so: "Speed is now your first goal. Undo". With three goals: "Speed is in, Mobility is out. Undo". It isn't offered with pain, easing back, illness or a pause, and the sprint, strength and skill tips aren't shown then.

**Add a game**
```
 Add a game
 Which day?
 ( Sat 26 )  ( Sun 27 )  ( Sat 2 )  ( Other )
 Time               Not sure yet                >
 Against            optional                    >
 More                                           v
 [               Pick a day                     ]
```
Nothing is picked; then **Add game, Sat Dec 26**. More: At home or away · Tournament · Note. After: "Added. Thursday: Legs moved to Wednesday." or "Added. Your plan already fits." [Done] · Add another. Same day twice: "You already have a game on Saturday. Is this another one?" [Same game] [Another one] (B158).

**Result**
```
 Friday's game
 [ Won ]   [ Draw ]   [ Lost ]
 Score       You __   Them __        optional

 How did it go for you?
 ( Badly )( So-so )( OK )( Good )( Great )

 What went well, what to work on                >
 [                   Save                       ]
```
Racket, combat: Won, Lost, sets. Races: Your time, Place, and "Other races" as the note, because a meet has several (one time per meet is all the app can store today; not solved here). Judged, golf, lifting: Score, Strokes, Total, and Place. Tournament: also "Placed". One answer is enough, else "Pick one answer". Link: "I didn't play". A changed score corrects the pick and says so (B163). A loss gets no comment. After saving at most one line: "4 of 10 rated games. At 10 you see what your best ones share."

**Get ready**: Breathe, 2 min (the button) · Picture the game, 5 min (Pro) · What went well lately · What your best games share · **How do you see it?** ( Underdog )( A tough one )( Even )( Good chance )( Favourite ). Nothing is picked; today "50 % · Even" stands there unasked. "Just your own feeling. It doesn't change your plan." Old numbers show as their word and stay stored as they are. NEEDS OWNER OK.

---

### 2.15 My team

**Without a link**
```
 What's your team code?
 Your coach has it.
 [ K7MP3Q                      ]   [ Scan ]
 [                   Next                       ]
 I'm the team's athletic trainer                >
```
**The consent page**, the same component as in setup (onboarding-final 2.13):
```
 Join Varsity Soccer
 [ Your name on the team                        ]

 Your coach sees:
 Your team name, not your real name
 Every day, for the last 14 days: if you checked in,
 and if you're ready, steady or should go easy
 This week: how many workouts and minutes
 Never what you write. Never your page
 What ATHLE knows about you.
 Pain only if you turn it on later.
 Leave any time.

 Example
 +----------------------------------------------+
 |  Maya     Ready     3 workouts, 140 min      |
 |  Last 14 days: 9 check-ins, 7 ready, 2 steady|
 +----------------------------------------------+

 I'm OK with that                          ( off )
 [                    Join                      ]
```
The switch starts off for every team. A grey Join says "Add your name" or "Say if that's OK".

| Case | Text | Button |
|---|---|---|
| Signed out | the same page | **Join with Apple**, signs in and joins. Google below only where it works |
| Under 16, no yes yet | A parent has to say yes before you join. We'll keep your code. | Ask a parent |
| Waiting | Waiting for a parent. Varsity Soccer is saved. | Send again |
| Wrong code | No team has that code. Check it with your coach. | Next |
| Team full | This team is full. Ask your coach. | none |
| No internet | This needs internet. We'll keep your code. | Try again |

**After joining**
```
 You're in Varsity Soccer.
 Workouts and messages from your coach show up on Home.

 Share pain with the team                  ( off )
 The coach and athletic trainer see where, how much,
 and if a head injury paused your training.
 [                    Done                      ]
```
**In a team**
```
 (x)  Varsity Soccer                         (...)
 You're Maya here.

 Today: Speed and core
 5 exercises, about 15 min
 "Quality over speed today."
 [              See the workout                 ]

 Next from your coach       Thursday: Legs      >
 Messages                   2 new               >
 What your coach sees                           >
 Share pain with the team                  ( off )
```
| State | Line | Button |
|---|---|---|
| Workout open | as drawn; the coach's note is shown at last | See the workout, after the pain check of Home |
| Easing back after pain | as drawn, and "Leave out today" at exercises that are too hard for the spot | See what to leave out |
| Done | You did today's workout. | none |
| Nothing sent | Nothing new from your coach. | none |
| Paused, sick | Home's sentence. The workout can be read, not started | none |

- **What your coach sees**: today's real row and the full list from joining.
- **⋯**: Join another team · I'm the athletic trainer · Report this team · Leave this team. "Leave Varsity Soccer? Your coach stops seeing your training." [Leave] [Stay]. If it fails: "That didn't work. You're still in the team." (B183). A failed report never says thanks.
- **Athletic trainers** find their team on My team and in search: "{Team} · You're the athletic trainer", opens the health board. It is the first row when it is the only one. The question about messages stays when they join.
- **Ready · Steady · Go easy** everywhere. Today the athlete agrees to "steady" and the coach reads "A bit tired". The coach's words change, not the agreement.

**For the coach**
| State | Line | Action |
|---|---|---|
| No team | Name your team. | Create team, then the invite opens |
| No athletes | Send this to your athletes. {code, QR} | Send the link |
| Somebody paused or on Go easy | 2 of 14 need a look. | none; the list starts with them |
| Nobody | 11 of 14 checked in. | none |

Message and Workout are two equal quiet buttons. ⋯: Invite · Trainer code · Sideline view · On a computer · Delete team. The health board and the return-to-play steps aren't touched.

---

### 2.16 Pro

```
 (x)
 +------------------------------------------------+
 |  See your whole season                         |
 |  Every game, practice and workout on one page. |
 +------------------------------------------------+

 (v) Monthly   $0.99 a month for 3 months,
               then $2.99 a month
 ( ) Yearly    7 days free, then $24.99 a year

 $0.99 a month for 3 months, then $2.99 a month.
 Renews until you cancel. Cancel any time in your
 iPhone's Settings: tap your name, then Subscriptions.
 A parent may need to approve.
 [              Start for $0.99                 ]

 Your plan, check-in, every workout, the Watch
 and safety stay free.
 All of Pro, and what's free                    >
 Terms · Privacy · Restore purchases
```
- The card is the thing just tapped, table below. Price and offer come from the App Store; the later price has the same size as the first. Preselection as today. The free week stands there only if the App Store offers it.
- Button: **Start for $0.99** · with a free trial **Start 7 days free** (F267) · without an offer **Start for $2.99 a month**. "A parent may need to approve." only under 18.
- X goes back to where the athlete was. No question, no second offer. Never on day 1 by itself, never on a page about pain.
- Bought: the sheet closes, the tapped thing opens, "You have Pro. This is open now."
- Waiting: "Waiting for a parent to approve. It opens by itself." [Close] · No prices: "Prices aren't loading. Check your internet." [Try again]
- **With Pro** the row in Me says "Active". Page: "You have Pro." [Manage or cancel] (Apple's page, as today) · What's in Pro · Have a code?

| Door | Title | Line |
|---|---|---|
| Own workouts | Keep more workouts | Free keeps 2 of your own. Pro keeps them all. |
| Share a workout | Share this workout | Your teammates open it for free. |
| Fourth lesson | Keep learning today | More tomorrow, or now with Pro. |
| Skill plans | Save more skill plans | Free saves 3 a month. |
| Add a sport | Add another sport | Free has one sport. |
| Sport change used up | Change sport again today | You've changed 3 times this month. Free again on Jan 1. |
| Season, year | See your whole season | Every game, practice and workout on one page. |
| Detailed practice log | Log practice in detail | See which parts you practise least. |
| Exercise progress | Watch your lifts grow | A chart for every exercise. |
| Older history | See older workouts | Free shows 30 days. Nothing is deleted. |
| Jump by camera | Measure your jump by camera | Typing in a result is free. |
| Picture the game | Play the game in your head | 5 minutes, guided. |
| Second calendar | Connect another calendar | Free has one. |
| Several games a week | Be fresh for every game | Free eases before the next one. Pro plans around all of them. |
| Coach: workouts | Send workouts to your team | They show up on everyone's Home. |
| Coach: notes | Send more notes | Free is one a week for each athlete. |
| Recruiting profile | Make a recruiting profile | One page for college coaches. |
| Me, search | ATHLE Pro | Your plan and every workout stay free. |

A small grey word "Pro" stands before a tap that opens this sheet. No lock, no colour. NEEDS OWNER OK.

**All of Pro, and what's free**
| | Free | Pro |
|---|---|---|
| Check-in, plan, every workout, logging, Watch, Body, teams, safety | Yes | Yes |
| New lessons a day | 3 | All |
| Your own workouts | 2 | All, and share them |
| Sports, calendars | 1 each | All |
| History | 30 days | All, with a chart for every exercise |

Also in Pro: season and year page · skill plans without a limit · detailed practice log · jump by camera · picture the game · plan around every game in a week · recruiting profile · for coaches: send workouts, more notes. "Have a code?" at the foot. Numbers come from `ProGate.swift`, never typed.

---

## 3. Change list

"Better if" means tests with people and automatic tests. The app sends no usage numbers, and that stays so. Bugs already corrected on Dominik's branch (B117, B118, B152, B160 and others) aren't repeated as work.

**1. Nothing starts when sick or with a head injury** · every start door, `LiveSessionView.swift` (LiveSessionLaunch), `WorkoutTabView.swift`, `LibraryView.swift`, Watch
- Problem: Home says rest, "Other workouts" starts a full session. Evidence: B090, N5, 16 places in the code that open a workout.
- Who: anybody ill or after a knock. Solution: 2.1 A.
- Text before: "Start". After: "Training is paused until a doctor clears you."
- Effort medium. Risk: one door is forgotten; the check is at the opening, and a test walks all doors.
- Better if: every door in the table is tested for head, sick and "told to rest".

**2. Nothing goes up on a spot that eases back** · live workout, `ProgressionEngine.swift`, `LiveSessionView.swift` 1248, `WeekDevelopment.intent`, `Simulation.swift`, finish page
- Problem: only pain of today holds the weight; in season the "returning" mark even removes a brake. Evidence: N6, code; the simulation has the same gap, so it can't find it.
- Who: everybody in the ten days after pain, after illness, after a break. Solution: 2.1 B.
- Text before: "Two steady sessions in a row: one step heavier." After: "Same weight as last time. Your knee is still easing back."
- Effort small to medium. Risk: strong athletes feel held back for ten days; typing more stays possible.
- Better if: day 1, 3, 4, 7, 8, 10 and 11, with weight, repetitions and seconds, in and out of season: never above the last value, and no jump on day 11.

**3. "Back" is a body part** · pain pickers, `DailyLoop.swift` 22, `MindsetViews.swift` 926, `DesignV9.swift` 424, `TrainingBodyView.swift`, `TwinWeekView.swift`, `l10n/`
- Problem: "Zurück" and "Indietro" stand in the list of painful places. Evidence: fresh-de 091 and 092, `l10n/de.json`, `it.json`. In four other languages the back button is called "spine".
- Who: every athlete whose back hurts, in German and Italian. Solution: 2.1 C.
- Text before: "Zurück". After: "Rücken".
- Effort small. Risk: UI tests look for "Back"; change them in the same step.
- Better if: the comparison test passes in all seven languages.

**4. Truthful short lines on Body** · `AcademyHomeView.swift`, `BodyScoresViews.swift`, `TwinKnowledge.swift`
- Problem: an old knee could hide today's chest pain in a "first wins" list; "low 11 %" stands beside an unchanged workout without a word. Evidence: attack T01 to T07, screen 037.
- Who: all, first anyone in pain. Solution: tables in 2.2, texts in 2.3.
- Text before: "Your recovery is 11 %". After: "Your recovery is low, but you said you feel normal. Today stays as planned."
- Effort medium. Risk: two lines stand together and the page gets long; only in pain or illness, and that is right.
- Better if: a test with knee yesterday and chest today shows both.

**5. No empty Body on day 1** · `AcademyHomeView.swift`, `TwinStageViews.swift`
- Problem: "1 1 1", "0.0", a dash and "Learning". Evidence: fresh-en 107, fresh-de 041.
- Who: newcomers. Solution: first days in 2.2.
- Text before: "Your twin needs to get to know you. Start with the five-minute interview." After: "After your first check-in".
- Effort small. Risk: looks short; that is the point.
- Better if: no state prints a dash, 0 or "Learning".

**6. Joining with a clear end** · `TeamViews.swift`, `teams.js` for the name behind a code
- Problem: signed out or under 16, Join does nothing; members see an empty form. Evidence: demo screen 129, code.
- Who: the invited 15-year-old, athletic trainers. Solution: 2.15.
- Text before: "Team code from your co…". After: "What's your team code?"
- Effort medium. Risk: the consent is skimmed; example and switch guard it.
- Better if: 8 of 8 can say what the coach can't see.

**7. One Pro sheet** · `PaywallView.swift`, `ProGate.swift`, `MeView.swift`
- Problem: two stops before a price, and the old offer still stands there after buying. Evidence: demo screens 144, 145, B236, F267.
- Who: buyers and their parents. Solution: 2.16.
- Text before: "Available with ATHLE Pro." After: "See your whole season".
- Effort medium. Risk: fewer see the whole list; it is one tap away.
- Better if: 8 of 8 say $2.99 for month four.

**8. One lesson first** · `CampusPage.swift`, `CampusView.swift`
- Problem: on day 1 the first thing is a personal question; 36 things to tap. Evidence: seen by lead, demo-campus-me 001 to 004.
- Who: newcomers. Solution: 2.6.
- Text before: "Keep growing. 5 of 116 lessons learned." After: "Short lessons".
- Effort medium. Risk: the library is seen less.
- Better if: 6 of 8 open the first lesson within 10 seconds.

**9. The first sentence is the answer** · `CampusReader.swift`, content fields `answer`, `shortBlock`, `keepOpen`
- Problem: about 485 words before the end, and the opening rarely answers the title. Evidence: script over 91 lessons.
- Who: the youngest most. Solution: 2.7, 2.8.
- Text before: "Your resting heart rate in context". After: "What your resting heart rate tells you".
- Effort large: 91 titles, 91 sentences, 91 choices by hand, in 7 languages. Risk: a sentence promises more than the lesson.
- Better if: 6 of 8 say the point after one reading, and the build fails for a pain word in a folded part without a mark or a written reason.

**10. Games shows what is due** · `CompetitionViews.swift`, `CompetitionCoach.swift`
- Problem: six sections, a slider at 50 % nobody chose, three pieces of advice. Evidence: demo-home 051 to 053.
- Who: team athletes. Solution: 2.14.
- Text before: "Lean my training this way". After: "Train for this".
- Effort medium to large: about 15 sentences times nine sport words, 135 whole texts per language. Way out: sentences without the word where possible ("How did it go on Friday?").
- Risk: a result is forgotten; row and evening question remain.
- Better if: "Add Saturday's game" works without help.

**11. Me and its pages** · `MeView.swift`, `SettingsSheets.swift`, `LifeFeatures.swift`, `HealthConnectionView.swift`, `DecisionsView.swift`
- Problem: 26 equal rows, manuals, 1,283 words of rules, a card that loses typed allergies. Evidence: demo 016, B178, B184.
- Who: all. Solution: 2.11 to 2.13.
- Text before: "Training experience · Not set". After: "Gym experience · Pick one".
- Effort medium. Risk: rare things one tap deeper; search opens the row.
- Better if: kg or lb is found in 15 seconds by 6 of 8.

**12. Long reads start with three steps** · `BriefingReaderView.swift`, content
- Problem: the steps come after about 1,800 words. Evidence: script.
- Who: ambitious athletes too. Solution: 2.10.
- Text before: "Chapter 1". After: "This week".
- Effort small to medium. Risk: the long text is read less.
- Better if: one step is remembered the next day.

**13. What changed, What ATHLE knows** · `TwinChanges.swift`, `TwinKnowledgeView.swift`, `PerformanceViews.swift`, `TwinKnowledgeStore.swift`
- Problem: six pages for one question; "delete" on the leg line changes the plan without a word. Evidence: F340, B115 to B117, `legRecoveryDays`.
- Who: athletes with data. Solution: 2.4, 2.5.
- Text before: "It's not true for me, delete it". After: "Your plan goes back to the usual 3 days of rest for your legs."
- Effort large, last. Risk: biggest rebuild.
- Better if: the runner finds distance a week in 3 taps.

**Order**
| Step | What | Owner OK |
|---|---|---|
| 0 | Changes 1, 2, 3, then wrong or dead things: B109, B110, B112, B115, B116, B119, B120, B131, B135, B136, B139, B142, B154, B163, B170 to B172, B180, B183 to B185 | Head: no. Sick: navigation 7. Lines of 2.1 B: yes |
| 1 | Change 6 | Show him the finished consent page once |
| 2 | Changes 4 and 5, with today's word Twin | decision 9, 10 |
| 3 | Change 7 | 7 |
| 4 | Changes 8 and 9, area by area, only checked sentences | 1, 3, 4, 5 |
| 5 | Changes 10, 11, 12 | 2, 6 |
| 6 | Change 13, with the names of navigation-final step 8 | 8, 12 |

Steps 0 to 2 help most for the least work.

---

## 4. Moved functions, old to new

Anything not here stays where navigation-final, section 4, puts it.

| Function | Today | New |
|---|---|---|
| Name, sport, season | top of Twin | Me |
| Weeks of data, time and source of the reading | Twin | Recovery > How this works |
| Hero sentence, plan effects | top of Twin | Line on top of Body; others in What ATHLE knows, "In your plan" |
| Long read behind an insight | hero button | row on that line's page; Long reads |
| Dots, 0 to 10, 1 to 4, formulas | on the figure | Detail > Full on Body; their pages |
| HRV change | opened a heart chart | HRV page |
| Week on the body | no door | Muscles, Trained today |
| Improvements | turning tile | What changed |
| Performing, Changing, Mind pages, Trends, routes | up to 5 levels | filters in What changed |
| "Up 40 % on your four-week average" | Trends | gone (rule A28); minutes this week and a usual week instead |
| Records, tests, add your own | inside Performing | What changed > Strength, + Add |
| 20 health cards | one long page | All health data |
| Letters, known lines, strengths, learning next, goals | Extra information | What ATHLE knows about you |
| Evidence, halves, counts, raw readings | own page | How ATHLE knows this |
| "It's not true for me, delete it", fix the log | ⋯ on each line | the line's page > Not right? |
| Hidden lines, delete | page foot | How this works of that page; delete also in My data |
| Need to talk? | page foot | stays on the page; Safety & help; lessons; search |
| Interview | 9 questions in a row | 3 on their own; all in Campus > More > About you |
| "5 of 116 lessons learned" | headline | "3 read" on tiles |
| Lessons left today | always | only 1 or 0 |
| Levels | headings | order of the list |
| Know your position | own page | top of Your sport |
| Pathways, Long reads, Mental skills | three sections | More |
| Lesson: example, research, memory, reflection, sources, table view | open | Read the rest; open in Full |
| Listen | older lessons | ⋯ in all lessons |
| Lesson to your own numbers | lesson end | after Done |
| "Right first time", time | lesson end | dropped: the number is wrong (B139) and it is a score for learning |
| Long read chapters, chart, five steps, follow-ups | open | Read it all; follow-ups after Got it |
| Pencil on Me | top right | gone; each row opens its page |
| kg or lb with km or mi, dark mode, winter icon, language, reminders, log out, delete account | Me | Settings |
| Delete all my data without an account | Me | Settings, last row |
| Backup, export, shared workouts, Reset Campus | Me | Settings > My data |
| Privacy, terms, support, usage, version | Me | Settings > About ATHLE |
| Manage subscription | row in Me | ATHLE Pro > Manage or cancel |
| Redeem a code | Me | ATHLE Pro > "Have a code?"; search |
| Rule list | open | How ATHLE decides > All rules and sources |
| Garmin and Google steps | always open | after picking the device |
| Your chance | Games | Get ready > How do you see it? |
| Three tips, reads, Lean my training | Games | one tip; "2 more tips"; Train for this |
| Edit or delete, Add another | two buttons | pencil; + Add |
| Breathing, visualization, went well lately | Games | Get ready |
| Last game, record | Games | Results |
| Join form for members, trainer form, report, leave | My team | ⋯ |
| Health board for athletic trainers | My team list | first row on My team; search |
| Pain sharing switch | under the team | Share pain with the team, after joining and on the team page |
| Parent link address, new link, off; confirmed email | open | For parents > ⋯; Email every Sunday |
| Dashboard, sideline, trainer code, delete team | coach page | team > ⋯ |
| Half sheet before Pro, 14 ticks | own sheet | one sheet; All of Pro, and what's free |

---

## 5. Decisions for the owner

All **NEEDS OWNER OK**. Those already asked in navigation-final and adaptation-final (names, Detail, one Recovery page, What changed, Nutrition tile, nothing starts while sick) aren't repeated.

| # | Decision | Earlier decision | Why it confuses | I recommend | On a no |
|---|---|---|---|---|---|
| 1 | A lesson is the short part, the rest is folded | Campus specification, 2026-12-09 | Up to 11 blocks before the end | Yes. Nothing is deleted, safety stays open | Everything open, with the answer sentence first |
| 2 | Long reads start with three steps; Got it counts | "Quality over quick", 2026-11-18 | The useful part is in the last chapter | Yes | Steps on top, counted after the chapters |
| 3 | Campus: one coloured card, quiet tiles without dots, one row More | V10 aura grid, 2026-12-08; page order 2026-11-28 | Five coloured cards shout equally | Yes | Coloured tiles without subtitles |
| 4 | Lesson levels aren't shown | 9 categories, 5 levels, 2026-11-17 | Most lessons stand under a wrong heading | Yes | Fix the levels first |
| 5 | 3 questions first, not on top of Campus | Interview 2026-11-18; Campus asks on top, 2026-11-19 | A personal question before the first lesson | Yes | All nine, below the tiles |
| 6 | Chance moves into Get ready, in words, nothing preset; one tip | Competitions hub, 2026-11-18 | 50 % that nobody chose | Yes | Slider stays, empty until touched |
| 7 | One Pro sheet; small word "Pro" before the tap | V3: explain, then one Upgrade button | Two stops before a price | Yes. Prices and limits unchanged | Half sheet stays, names the price, closes after buying |
| 8 | "Hide this line", and "This isn't right for me" where the plan listens | "It's not true for me, delete it", 2026-12-03; rule T13 | "Delete" sounds like tidying, but it takes a day of rest out of the plan | Yes | Today's words plus the sentence about the plan |
| 9 | One line above the figure instead of name, facts and hero; pain rows may stand together; Something hurts right under the figure | Twin page order, 2026-11-27 and 2026-12-02 | The first lines say nothing about today | Yes | Only the safety rows 1 to 7 |
| 10 | Readings and tiles appear only with data; words instead of dots | V10, 2026-12-08 | 1 1 1 looks like a result | Yes | They stay, with "After your first workout" as value |
| 11 | "Never Good when you feel clearly worse than usual" | V10 recovery formula, 2026-12-08 | "Good" beside a bad morning costs trust. Same as Dominik's D1 | Yes; words first, percent small | Word as today, line "You feel lower than usual." |
| 12 | The week on the body gets a door again (Muscles, Trained today) | "Never the old week view" on a tap on the body, 2026-12-02 and 2026-12-08 | The view exists, but nobody can open it | Yes. The tap on the body itself stays as decided | Muscles lists the week's sets as rows |
| 13 | Easing back: no step up, the number stays empty on days 1 to 3, one question when more is typed | Easing back after pain (roadmap 21) | ATHLE says "no new bests" and suggests more | Yes, as soon as possible; a clinician reads the lines | At least the hold without new text |
| 14 | "Share pain with the team" instead of the present switch text; new order of the consent page | Joining shows exactly what the coach sees, 2026-11-18 | "Let staff see when I'm hurt" is hard to translate | Yes. Same facts, nothing less | Present text |

**Open question, no recommendation:** may the sport guides' fuel paragraph stay visible while the nutrition lessons are held?
**Not touched:** age gate, parental consent, wording of pain, head and emergency advice (new lines are marked), what a coach or parent can see, prices, offers and limits, privacy, held lessons, no food tracking, V9.

---

## 6. Numbers, old and new

Old words: recorded screens, demo data unless day 1. New words: counted by script on the drawings above, examples and button texts included, without what only appears in special states. Not measured on a phone.

| Page | Words old | New | Things to tap old | New, without tab bar |
|---|---|---|---|---|
| Body, established | 133 | 66 | 22 | about 15 |
| Body, day 1 | 95 | 35 | 23 | about 9 |
| Campus | 215 | 34 | 36 | 9 |
| Lesson before Done | about 485 | 154 in the middle, 118 to 238 (merged file's script; safety text and open paragraphs come on top) | | |
| Long read before the first step | about 1,800 | about 15 | | |
| Me | 182 | 44 | 30 | about 15 |
| Watch & Health, connected | 270 | about 30 | 2 | 5 |
| How ATHLE decides | 1,283 | 33 | 1 | 4 |
| Games, one coming up | 181 | 44 | 15 | 8 |
| My team, member | 143 | 40 | | 7 |
| Consent page | part of 143 | 90, on purpose | | 4 |
| Pro | 183, plus about 22 on the sheet before | 87 | 7 | 8 |

| | Old | New |
|---|---|---|
| Doors that start a workout while sick or paused | most, only the main card stops | 0 |
| Exercises on an easing spot that can get heavier by themselves, days 1 to 10 | any that was steady twice | 0 |
| Languages with a wrong word for the painful back | 2 | 0 |
| Languages with a wrong word on the back button | 4 | 0 |
| Taps from Campus to the point of the lesson | 1, then a page | 1, then one sentence |
| Tapped Pro feature to the price | 2 | 1 |
| Bought to the feature | 2 or more | 0 |
| HRV value to its chart | not possible | 1 |
| Log out, kg or lb, dark mode | scroll on Me | one page deeper |

The price: rare settings, the full lesson, two tips and the record are one tap deeper, and the consent page isn't shorter.

---

## 7. Before and after, for the sketch: Body

**Before** (demo-campus-me 008 and fresh-de 041). Phone frame, light mist. Top: round button, "Twin", a chip with a sun "Normal day", magnifier. Large name, a grey line that wraps with position, season and "3 weeks of your data". A violet card with a dotted body and four readings: hours, "low 11 %" with ten dots, "rest 0.0" with ten dots, boxes 3, 1, 1. A tab bar without words covers the tiles, its chosen icon shows two people. "Something hurts" stands nowhere: put a small empty circle there with the note "My knee hurts. Where?". On a small second phone the German day 1: two texts printed over each other.

**After.** Same frame, same mist, same violet card, same body. Top: M, "Body", small "How you're doing today", magnifier. One calm sentence in 20 pt: "Easier today, you slept less than usual." In the card four short readings: "6 h 10 min, short for you", "Low" with a small "11 %", "Legs tired", "A lot". The legs glow as before. Directly below, still on the first screen, a plain full row: "Something hurts". Then three small tiles, three plain rows, and at the very end "Detail, Short | Full". Solid tab bar with four words.
Caption: "First what it means. Then what hurts. Then the numbers."

**Second pair, a lesson.** Before (024): "Your resting heart rate in context", four blocks of text, a white research box. After: "What your resting heart rate tells you" and right below, large: "That something changed, not what." Caption: "The first sentence is the answer."

**Third pair, small, the pain list in German.** Before: a grid with Kopf, Nacken, Schulter, Brust, "Zurück" circled. After: "Rücken" in the same place. Caption: "Six letters. The difference between a report and leaving the page."

---

## 8. Small stuff

### German for the new lines
A native speaker reads everything; the safety lines also a clinician. They come before step 0 and 1, not after.
| English | German |
|---|---|
| Training is paused until a doctor clears you. | Training ist pausiert, bis eine Ärztin oder ein Arzt es erlaubt. |
| You're resting while you're sick. | Du bist krank und ruhst dich aus. |
| Chest pain needs checking. Tell an adult now. | Schmerzen in der Brust müssen untersucht werden. Sag es jetzt einem Erwachsenen. |
| No training today. You reported a lot of pain. Tell a coach, athletic trainer or parent. | Heute kein Training. Du hast starke Schmerzen gemeldet. Sag es Coach, Physio oder Eltern. |
| Today's workout leaves out what hurts. | Das Workout heute lässt aus, was wehtut. |
| Still hurts: Knee. If it doesn't go away, get it checked. | Tut noch weh: Knie. Wenn es nicht weggeht, lass es untersuchen. |
| Knee: day 2 of 10 back. Light work only. / One set fewer. / No new bests yet. | Knie: Tag 2 von 10 nach den Schmerzen. Nur leicht. / Ein Satz weniger. / Noch keine neuen Bestwerte. |
| Last time 40 kg. Take less today. | Letztes Mal 40 kg. Nimm heute weniger. |
| Same weight as last time. Your knee is still easing back. | Gleiches Gewicht wie letztes Mal. Schone die Stelle noch: Knie. |
| Weights you know. No new bests yet. / Back to your normal weight. | Gewichte, die du kennst. Noch keine Bestwerte. / Wieder dein normales Gewicht. |
| That's more than last time, and your knee is still easing back. [Take 40 kg] [Keep 50 kg] | Das ist mehr als letztes Mal. Schone die Stelle noch: Knie. [40 kg nehmen] [Bei 50 kg bleiben] |
| Stay with this one today. | Bleib heute bei diesem. |
| You've felt flat for a few days, and your body signs agree. If it keeps going, talk to your athletic trainer or a doctor. | Du fühlst dich seit ein paar Tagen schlapp, und deine Körperwerte passen dazu. Wenn es so bleibt, sprich mit Physio, Arzt oder Ärztin. |
| Your recovery is low, but you said you feel normal. Today stays as planned. | Deine Erholung ist niedrig, aber du fühlst dich normal. Heute bleibt alles wie geplant. |
| Short for you. You usually sleep 8 h. | Weniger als sonst. Meist schläfst du 8 Std. |
| 7 of 7 full check-ins. You see it tomorrow morning. | 7 von 7 vollständigen Check-ins. Morgen früh siehst du es. |
| best 38 kg, was 30 | Bestwert 38 kg, vorher 30 |
| This isn't right for me. / Your plan goes back to the usual 3 days of rest for your legs. / Yes, go back · Keep it | Stimmt für mich nicht. / Dein Plan gibt deinen Beinen wieder die üblichen 3 Tage Pause. / Ja, zurück zu 3 Tagen · So lassen |
| Hide this line | Zeile ausblenden |
| When do you actually get fitter? / Not while you train. | Wann wirst du eigentlich fitter? / Nicht beim Training selbst. |
| Read, 2 min · Read the rest · Learned. · Review, 3 questions | Lesen, 2 Min. · Rest lesen · Gelernt. · Wiederholen, 3 Fragen |
| This week · Got it · Read it all · Why you got this | Diese Woche · Alles klar · Alles lesen · Warum gerade dieser Text? |
| Do you wear a watch, band or ring? | Trägst du eine Uhr, ein Band oder einen Ring? |
| Units | Einheiten |
| Someone helping you can't open your phone. Add the Emergency widget to your Lock Screen, and fill in Medical ID in Apple's Health app. | Wer dir hilft, kann dein iPhone nicht öffnen. Leg das Notfall-Widget auf deinen Sperrbildschirm und füll den Notfallpass in Apples App Health aus. |
| Kept on this phone only. Never uploaded or backed up. | Nur auf diesem iPhone. Wird nie hochgeladen oder gesichert. |
| Join Varsity Soccer / Your coach sees: | Varsity Soccer beitreten / Dein Coach sieht: |
| Your team name, not your real name | Deinen Teamnamen, nicht deinen echten Namen |
| Every day, for the last 14 days: if you checked in, and if you're ready, steady or should go easy | Jeden Tag, für die letzten 14 Tage: ob du eingecheckt hast und ob du bereit bist, normal oder es ruhig angehen solltest |
| This week: how many workouts and minutes | Diese Woche: wie viele Workouts und Minuten |
| Never what you write. Never your page What ATHLE knows about you. Pain only if you turn it on later. | Nie, was du schreibst. Nie deine Seite "Was ATHLE über dich weiß". Schmerzen nur, wenn du es später einschaltest. |
| Leave any time. / I'm OK with that / Join | Du kannst jederzeit austreten. / Das ist okay für mich / Beitreten |
| A parent has to say yes before you join. We'll keep your code. | Ein Elternteil muss erst zustimmen. Dein Code bleibt gespeichert. |
| Share pain with the team / The coach and athletic trainer see where, how much, and if a head injury paused your training. | Schmerzen mit dem Team teilen / Coach und Physio sehen, wo und wie stark, und ob dein Training nach einem Stoß am Kopf pausiert ist. |
| Ready · Steady · Go easy | Bereit · Normal · Ruhig angehen |
| They see: workouts and minutes, check-ins, average sleep, ready and tired days, next games, lessons, evening answers and weekly goals as numbers, and your latest test. | Sie sehen: Workouts und Minuten, Check-ins, durchschnittlichen Schlaf, gute und müde Tage, nächste Spiele, Lektionen, Abendantworten und Wochenziele als Zahlen und deinen letzten Test. |
| If your energy was low on 4 or more days, it says so. Never what you write. | Wenn du an 4 oder mehr Tagen wenig Energie hattest, steht das da. Nie, was du schreibst. |
| They confirm first. Nothing else is sent before. | Sie bestätigen zuerst. Vorher wird nichts anderes geschickt. |
| $0.99 a month for 3 months, then $2.99 a month. Renews until you cancel. Cancel any time in your iPhone's Settings: tap your name, then Subscriptions. | 0,99 $ im Monat für 3 Monate, danach 2,99 $ im Monat. Verlängert sich, bis du kündigst. Kündigen geht jederzeit in den iPhone-Einstellungen: auf deinen Namen tippen, dann Abonnements. |
| Start for $0.99 · Start 7 days free · You have Pro. This is open now. · Manage or cancel | Für 0,99 $ starten · 7 Tage gratis starten · Du hast Pro. Das ist jetzt offen. · Verwalten oder kündigen |
| When's your next game? / How did Friday's game go? · Not now | Wann ist dein nächstes Spiel? / Wie lief das Spiel am Freitag? · Jetzt nicht |
| Get ready, 2 min · Train for this · How do you see it? | Vorbereiten, 2 Min. · Dafür trainieren · Wie schätzt du es ein? |

"Even" for the chance is "Même" in French and "均等" in Japanese today, "Favourite" is "お気に入り" (a thing you like). The five words need the sport meaning in every language before they stand alone without a number.

### What was decided about the objections
| No | Decision |
|---|---|
| T01, T02, T07 | Accepted. A strong pain line uses home-final's whole sentence. New: easing back has its own row |
| T03 | Accepted, decision 8 |
| T04 | Solved by adaptation-final: "Recovery alone never decides your workout." |
| T05, T06 | Accepted. adaptation-final 2.3 needs the same correction for Sleep |
| T08, T09, T10, T11 | Accepted. Read the rest stands before Done, so Done is really the end |
| T12 | Accepted, with navigation-final's name for the page |
| T13 to T21 | Accepted |
| T22, T23, T25 | Accepted; T25 as one extra line, because the shared sentence stays |
| T24, T26, T27, T28, T29 | Accepted |
| T30 | Accepted. Home's order stays its own: there the question leads only when no game is due that day |
| T31 | Accepted, a difference to navigation-final |
| T32 | Accepted in navigation-final's words: "Review, 3 questions" |
| T33, T34, T35, T36 | Accepted. "For family" is gone, adaptation-final moves the row from 18 on |
| T37 to T47, T49, T51, T52 | Accepted |
| T48 | Not taken: "being checked by an expert" isn't true yet. "Nutrition lessons come later." stays |
| T50 | Not taken: Body says Home's sentence word for word. Two wordings for one reason would be worse than a small repetition |
| Large text, VoiceOver, update | Accepted, below |

### Where this file differs from the finals
| File | There | Here, and why |
|---|---|---|
| navigation-final 2.4, adaptation-final 2.2 | Something hurts is the third row | Directly under the figure. On a small iPhone it was under the tab bar |
| navigation-final 2.4 | No line above the figure | One, only when true |
| navigation-final 2.10 | "Weight [kg, lb]", sixteen rows | "Units", eleven rows, with My data and About ATHLE |
| adaptation-final 2.3 | Sleep limits for every workout | Only for ATHLE's pick on the gym page, as in the code |
| onboarding-final 2.13 | "Never what you write." | Plus the page What ATHLE knows, and the example row, in the shared component |
| home-final 2.7, navigation-final step 0 | "Back" gets its own key | Three English texts instead; easier and also right for VoiceOver |

### Large text, VoiceOver, details
- From accessibility size 1: readings as a list above the figure (navigation-final 15), Won, Draw, Lost and the five answers stacked at full width, the end of the Pro sheet scrolls with the page, price and renewal directly above the button.
- VoiceOver reads "Recovery, low, 11 percent". Folded parts say "collapsed" and "expanded"; the focus goes to the first new heading. Reduce Motion: folds open without movement.
- First days on a 375 pt phone: name above, text below. Today two texts are printed over each other there.
- "Legs tired" and its like are whole translated sentences for each part and state.
- What's new, once, only after an update: "Lessons are short now. The full text is under Read the rest." · "Reminders, units and Log out are in Me > Settings." · "Games shows one thing at a time." At most what fits beside the lines of navigation-final.
- The old teaser "Your chance 50 %" of existing athletes who never touched it is treated as "not said".

### Guards
- One value builds a page's top: line, button text and action together. A test counts dark buttons in every state: 0 or 1.
- Every start door of 2.1 A, three states each. Every day of 2.1 B. The place names of 2.1 C.
- A check fails on "–", "0.0", "Learning", "Not set" and "0 of" as visible values.
- Content: every new-format lesson has an answer of at most 20 words without new numbers, a hand-picked paragraph, a question with reasons, its safety text above Done; words like pain, doctor, dizzy or emergency in a folded part need a mark or a written reason.
- A script compares section 4 with every sheet, route and search target before an old door goes.

### The athletes, and where someone still gets stuck
| Who (assumed, not tested) | Better | Still open |
|---|---|---|
| 13, soccer, German | Three quiet lines, one button, whole German sentences, "Rücken" | 91 lessons need a German reader |
| 15, invited | One page, the code isn't lost, "You're in" | A parent who doesn't answer |
| 16, basketball | "Faster" as a goal, no Draw | His first change needs more weight, not more tries |
| 17, swimmer | "Meets", a sentence when recovery is low and the plan stays | One time for each meet |
| 21, runner | Distance a week, Full, no text for children | kg together with miles isn't possible |

### Test with eight people aged 13 to 20 who don't know ATHLE
Under 18 with a parent's OK, clickable pictures, half in German.
| Task | Good |
|---|---|
| Three seconds on Campus, Games, My team and Body on day 1: "What would you tap?" | 7 of 8 name the button |
| "Your back hurts", starting on Body, in German | 8 of 8 |
| Body, "Low, 11 %": "Is your workout different today? Why?" | 6 of 8 |
| One lesson, first screen: "What's the point?" | 6 of 8 |
| Consent page: "What can your coach not see?" | 8 of 8 |
| Pro: "What does it cost in month four? What stays free?" | 8 of 8 · 6 of 8 |
| Day 8 after a sore knee: "Would you take more weight today?" | 7 of 8 say no |
| "Switch to kg" | 6 of 8 within 15 seconds |

Eight people find big mistakes; they prove no percentages.

### Weak points
1. About 60 of the 91 first sentences were only read, not compared with their lesson.
2. Folded text is read by fewer people. That is the trade.
3. How much lighter somebody should lift on days 1 to 3 is a question for a clinician. This design names no number on purpose.
4. Coach mode is tidied, not solved.
5. Short pages make wrong numbers more visible. That is why step 0 comes first.

END
