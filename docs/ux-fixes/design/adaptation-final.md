# How ATHLE adapts to age, experience and use: final design

Built from adaptation-merged and adaptation-attack. Matched with home-final, navigation-final, onboarding-final and with the merged files for Workout and for Body, Campus and Me. Checked against the code and the recorded screens demo-twin 001, 037 and 045.
Nothing was built, run or tested with athletes. "Seen" = on a recorded screen, "code" = read only, "estimate" = not measured. Example values are examples. Names follow navigation-final: Body (today Twin), Trained today (today Strain). If the owner keeps the old names, only those words change here.

---

## 1. The result in 5 sentences

1. A 13-year-old and a college athlete get the same tabs, the same words and the same buttons in the same places; there is no kids' version and no expert version.
2. What differs is the training (age and experience), the help (ends once something was done) and what is on the page (a value appears once it exists).
3. One visible control, **Detail: Short / Full**, stands at the end of Body and in Settings; Full puts the numbers beside the words on Body and opens the explanations, and nothing else changes.
4. New athletes start with Short, athletes who update choose once, and ATHLE never changes it again by itself.
5. Pain, illness, emergency, consent, privacy, prices and the plan never listen to any of this, and everything that made today's workout easier is always said openly.

---

## 2. The screens, one by one

### 2.1 What changes between athletes, and what doesn't

| Because of | This changes | This never changes |
|---|---|---|
| **Age** | Exercises, sets, jumps (engine) · parental consent · from 18 For parents stands in Settings, unless it is on | Words, tone, amount of text, numbers, colours, order, help, functions |
| **Strength experience** | Exercises, sets, weights · how many first-time lines a workout shows | Everything else |
| **What was already done** | First-time lines end · the one-tap morning appears · one question after a workout (2.7) | Places and names |
| **Values that exist** | Which reading, tile or sentence is there | What it is called, where it stands |
| **Detail** | Two small numbers on Body, explanations open or closed | Every other page, the plan, every question |
| **The day** (game, sick, pain, travel) | The card on Home | The two buttons under it |

The app knows a birthday, not a school. No text says "college athlete", "kids", "teen" or "for your age". Days since installing count for nothing: somebody can open the app twice in ten days.

**The five personas** (assumed people, not testers)
| Who | On the first view | Detail | What fits |
|---|---|---|---|
| 13, soccer, reads nothing | One card, Start, one line in the first set | Short; may never notice it | Starting level whatever was tapped, and the first-time lines with it |
| 15, invited by a coach | The coach's workout on its day | Short | Same words as on the coach's phone. The coach doesn't see the setting |
| 16, basketball, wants to get faster | Title, minutes, one reason | Short | "Your goal: Speed gets trained today" in Why this one? |
| 17, swimmer, watch, exams | "Easier today, you slept less than usual." | Short, or Full after a look | One tap on that line opens Sleep: 5 h 40 min, usually 7 h 50 min |
| 21, college runner | Low 11 %, HRV tile, distance under What changed | Full, with one tap on Body | Trained today 7.4, the formulas open |

### 2.2 The control on Body
The end of the page, after Tell ATHLE, below the first screen.
```
 What changed                    Squat +5 kg    >
 What ATHLE knows about you      1 new          >
 Something hurts                                >
 Tell ATHLE  "Practice was hard, legs heavy"    >

 Detail                       [ Short |  Full  ]
 Full shows numbers and explanations right away.
```

**The same card in both settings**
```
 SHORT                          FULL
 Recovery                       Recovery
 Low  11 %                      Low  11 %
 Trained today                  Trained today
 A lot                          A lot · 7.4
 Muscles                        Muscles
 Legs tired                     Legs tired
                                Legs 3 · Core 1 · Upper body 1
```

| Element | Exactly what it does |
|---|---|
| Detail | One setting for the whole app. The chosen half is lit. Not there before the first real reading, because there would be nothing to show |
| Tap on Full | Saved at once. The two numbers fade in within 0.2 seconds. Nothing moves its place: the line under Muscles always has its space |
| Tap on Short | Saved at once. The numbers fade out |
| Size | Row 52 pt high, each half at least 44 pt |
| Large text | From accessibility size 1 the two halves become two full-width rows with a check |
| VoiceOver | "Detail, Short, 1 of 2. Full shows numbers and explanations right away." |
| Reduce Motion | No fade |

**Full does exactly this, and no more**
| Place | Short | Full |
|---|---|---|
| Body, Trained today | A lot | A lot · 7.4 |
| Body, Muscles | Legs tired | plus the three values, 1 is ready, 4 is very tired |
| Sleep, Recovery, HRV, Trained today, Muscles | How this works closed | open |
| Why this one? | How this works closed | open |
| Lesson | Read the rest closed | open. "The numbers" of a study stay closed |
| Help, one rule | How this works closed | open |

Home, Workout, check-in, evening, live workout, calendar, games, Me, team, Pro, Watch, widgets and messages are the same in both. **Lists never open by themselves**, otherwise Full would bring the text wall back.
NEEDS OWNER OK (decision 1): Short shows two of the V10 scores as words; Full keeps all of them on Body.

**The other two places**
- **Settings**, after Language: the same row, the same line. Below it: "Your training stays the same."
- **Inside the open row How this works** on Recovery, Trained today and Muscles, last line. After a tap on Short there, the line reads: "Short closes this the next time you come here." The block stays open until the page is left.

Search finds it with: detail, numbers, percent, stats, formula, sources, simple, less text, expert.

### 2.3 "How this works", and the Recovery page
One look for depth: a glass row, 52 pt high, always the last block of a page. A tap opens it in place, nothing above it moves.

| Label | Where |
|---|---|
| **How this works** | Every page with a formula, a range or a rule |
| **How ATHLE knows this** | One opened line in What ATHLE knows and What changed |
| **Read the rest** | A lesson |

**Never inside a closed row:** something that changes what you should do today · a pain or illness text · who sees your data · a price · a button that exists nowhere else.

**Recovery, Short**
```
 (<)  Recovery

 Low   11 %
 How rested you are this morning, compared with
 your normal.

 Your HRV is lower than usual.
 Other readings are off too.

 Resting heart rate
 ( 7 days )  ( 4 weeks )  ( 3 months )
 [ line with dots, your usual range shaded ]

 HRV                  52 ms, usually 62         >
 Resting heart rate   58, usually 53            >
 Check-in             as usual

 +------------------------------------------------+
 |  How this works                             v  |
 +------------------------------------------------+
```
**The row, open**
```
 From 67 % it says Good, from 34 % OK, below that Low.
 An ordinary morning is about 66 %.

 HRV counts most, then your check-in, then
 resting heart rate and sleep.

 "Usually" means the middle of your last 4 weeks.
 It needs 14 nights.

 Recovery alone never decides your workout.

 Lesson: Recovery, what the number means        >

 Detail                       [ Short |  Full  ]
 Full shows numbers and explanations right away.
```

| Element | Does |
|---|---|
| Two pages become one | Today "Recovery" exists twice, with different words for the same morning: "11 %, Low" (037) and "Take it easy" (045); B222. This page holds both. One word everywhere: Good, OK, Low. NEEDS OWNER OK, decision 7 |
| Chart | As today: range switch, dragging along the line, the usual range |
| Reading rows | Every reading that exists, also "Breathing at night: higher than usual" and "Wrist temperature: higher than usual". HRV, resting heart rate and sleep open their own page with their chart. The check-in opens today's answers |
| Large text | The value goes under its name. Inside the open row the three values come first; the explaining lines have their own "Read more", also in Full |

**The sentence above the chart, first true one**
| Case | Text |
|---|---|
| Head injury | Training is paused until a doctor clears you. (no percent) |
| Sick today | You're sick, so rest comes first. (no percent) |
| Two or more body signs, not checked in yet | Two of your body signs are outside your usual. How do you feel? (today's text) [Check in] |
| One reading off | The sentence of that reading |
| More than one off | The sentence of the strongest, then: Other readings are off too. |
| None off, word is Good | Everything is about as usual. |
| None off, word is OK or Low | Several readings are a little off today. |
| No value yet | Needs 7 full check-ins, or a watch you've worn for two weeks. Below it, once one exists: "4 of 7 full check-ins. One tap doesn't count here." [Do a full check-in], only if today's is still open |

The six single sentences: Your HRV is lower than usual. · Your resting heart rate is higher than usual. · You slept less than usual. · You feel lower than usual. · You breathed faster than usual last night. · Your wrist was warmer than usual last night.
"Off" is the line today's page already uses (`pull` −0.15 or lower). Breathing and temperature carry a fixed −0.12 in the code, so they count as off whenever they are there; otherwise the page would call a raised breathing rate "as usual".

**The other pages** keep the layout of the Body design. In their row stands:
- **Trained today:** "7.4 of 10. Minutes times how hard it felt, added up. Each extra hour counts a little less. Minutes you didn't rate count as medium." An unrated session asks "How hard was it?" above the row.
- **Muscles:** "Legs 3, Core 1, Upper body 1. 1 is ready, 4 is very tired. After hard work, legs rest about three days, upper body two, core one. If yours need longer, ATHLE adds time."
- **Sleep:** "Your normal is the middle of your last 28 nights. Short means at least an hour less. Under 6 hours, your plan skips heavy leg work. Under 7 hours, it gets shorter."
- **One line in What ATHLE knows, opened:** sentence, chart, "Based on 12 games you rated." and, as How ATHLE knows this, all values with their dates.

### 2.4 Why this one?
The frame of the Workout design, with three additions: pain, all reasons for an easier day, and the goal.
```
 (x)  Why this one?

 Nothing today loads your knee. Train around it,
 not through it — if it's sharp, swelling or getting
 worse, stop and get it checked.

 Why today       Easier today, you slept less
                 than usual.                    >
                 More pulling today, to balance
                 your week.
 What it trains  Back, chest, shoulders       [body]
 Your goal       Strength gets trained today.
 How hard        Stop when you could still do
                 2 or 3 more.

 +------------------------------------------------+
 |  How this works                             v  |
 +------------------------------------------------+
 Do the full version

 [                      OK                      ]
```

| Element | Does |
|---|---|
| Pain | Always first, always open, **today's text word for word**. Also: "You said something hurt last night, so today is gentle movement only. If it still hurts, tell a coach or athletic trainer." The dash in it stays until a clinician reads the text |
| Why today | First **every** reason from the body, however many there are; then other reasons until three lines stand there |
| Arrow | On a reason that comes from a reading: opens that page (Sleep, Recovery, What ATHLE knows). So every why from the twin still leads there |
| Your goal | Only if a goal is trained today. Else inside the row: "Speed gets its turn on another day." |
| How hard | The engine's own value, never a fixed sentence (table below). Not for stretching, easy movement or intervals |
| How this works | All other answers of today's page, each once: minutes, order, what practice covered, what is left out today, sets per week, "The main lifts stay for four weeks. The rest changes. That way you can see progress." |
| Do the full version | "Train as planned instead", under today's rules. Never with pain, illness, easing back or a head injury |

**Reasons that are never folded away:** pain reported · easing back after pain · after illness · something hurt last night · well below or below normal · felt flat for days · short nights · a much bigger week than usual · legs still tired after a game · first workouts after a break · no safe conditioning today.

| The engine's rule | On the exercise and here |
|---|---|
| Starting level, an easier day, after a break | Stop when you could still do 3 or 4 more. |
| Knows the basics, or under 16 | Stop when you could still do 2 or 3 more. |
| Trains regularly, 16 or 17 | Stop when you could still do 2 more. |
| Trains regularly, 18 and older | Main lifts: Stop when you could still do 1 or 2 more. Other lifts: 2 more. Here: 1 or 2 more |

**See exercises** has one line above the list, only when true: "Easier today, you slept less than usual." with the arrow to the page of that value. It takes over the card "Your twin shaped this". On that card the owner has the last word (Workout design, decision 7); the arrow stays either way.

### 2.5 The start view grows with what exists
| Place | Day 1 | Later | Never |
|---|---|---|---|
| Home, card | Your first workout. Full body, 15 min. No equipment. It starts light. | The one thing to do now | A lesson about the app |
| Home, body line | Not there | Slept 7 to 8 h → Slept 7 h 40 min → + Recovery: low | A dash, "No night yet" |
| Body, Sleep | After your first check-in | 7 h 40 min → from 14 nights "as usual" | "Learning" |
| Body, Recovery | After a week of full check-ins | Low, small 11 % | A percent without its word |
| Body, Muscles | After your first workout | Legs tired | 1, 1, 1 for somebody who never trained |
| Body, tiles and Detail | Not there | Each with its first real value | Empty tiles |
| See exercises | 3 sets of 8 | + Last time 40 kg | "0 kg" |
| What ATHLE knows | 3 questions about you | 1 new | Counters at zero |

So a trained athlete in week 3 sees more than a newcomer on day 1, and nobody had to choose anything.

| Kind of number | On a tab's first view? |
|---|---|
| Everyday numbers: 30 min, 3 sets of 8, 40 kg, 7 h 40 min | Yes, for everyone |
| Recovery percent | Only on Body, small, after its word |
| Trained today, Muscles | As a word; the number beside it in Full |
| Formulas, ranges, ms | No. Exception: the HRV tile |
| Averages of other people | Never as a statement about the athlete |

After a long break nothing is repeated and nobody is missed. If the engine really makes the workout lighter, the Workout card says: "30 min. Easy start after your break." Somebody who never trained reads "It starts light." instead.

### 2.6 Help that ends by itself
The lines are those of onboarding-final 2.15 and the Workout design. The rules for any help, now and later:
1. One line inside the thing it explains. No dimmed screen, no arrow, no page.
2. It ends when the thing was done, after 3 showings, or on x. Never after days.
3. One at a time; outside a workout at most one new one a day. Never on a page about pain, illness, consent or a price.
4. Never the only place for something. It also stands in Help.
5. The same line for every age. Lines about sets, holds, rest and the first weight are off for "I train regularly", **but only from 14 on**: under 14 the starting level applies, and its help with it.
6. Safety is not a hint. The longer label "Something hurts? Stop and tap here." ends after 3 workouts, the button never does.

**Words that stay**, because athletes meet them elsewhere. One explanation for everyone, on the word's own page and in Help > Words:
| Word | The line |
|---|---|
| Set, rep | A rep is doing it once. A set is all your reps, then you rest. |
| Main lift | The big exercise that stays for four weeks. |
| Recovery | How rested you are this morning, compared with your normal. |
| HRV | How much the time between your heartbeats changes. Only compare it with yourself. |
| Resting heart rate | How fast your heart beats when you rest. |
| Effort | How hard it felt. 1 is very easy, 10 is all you had. |
| In season, off-season | In season you play games, so workouts are short. Off-season you build. |
| Core | Your belly, back and sides. |

Where HRV stands in a sentence, the word itself is a link to its page.

### 2.7 Experience: one question, one place
Asked in setup (onboarding-final 2.4): "How long have you done strength training?" · I'm new to it · I know the basics · I train regularly.

| Who | Counts as |
|---|---|
| No answer, no finished workout | I'm new to it |
| No answer, but finished workouts | I know the basics, as today, so no plan jumps overnight. Asked once, below |
| Under 14, any answer | I'm new to it, in **every** engine rule |
| Turned 14 | Still the starting level, until the question is answered once more |

**Why the last line.** With the rule "under 14" alone, a 13-year-old who tapped the top answer would go in one night from at most 60 to at most 120 jump landings a week and get an extra set. With the last line only the engine's own age limit moves (60 to 75 landings), the rest waits for an answer.

**One place for everything about experience: the page after a finished workout**, below the result. Never before Start, never on Home, never on the day of What's new, never together with the goal question, never with open pain or while sick.
```
 Workout done.
 ...
 How long have you done strength training?
 It sets how much you start with.
 [ I'm new to it      Less than 6 months   ]
 [ I know the basics  6 months to 2 years  ]
 [ I train regularly  More than 2 years    ]
   Later
```
| When | Text above the answers | After it |
|---|---|---|
| Existing athlete without an answer, 14 or older | It sets how much you start with. | "Saved. It starts with your next workout." |
| First finished workout from 14 on, answer is from before and was not "I'm new to it" | Your workouts can grow a little now. | the same |
| "New" for 26 weeks **and** 30 finished strength workouts | **Ready for a bit more?** You've done 34 strength workouts. [Yes, a bit more] [Keep it as it is] | Yes: I know the basics, from the next workout. Keep: quiet for 12 weeks |
| "Basics" for 2 years, 80 workouts, 16 or older | Same words, same buttons | Yes: I train regularly |

- Later: not asked again by itself. Me > Gym experience always works and shows "Pick one".
- **Me > Gym experience, under 14 only**, one line: "Until you're 14, workouts stay at the starting level." Otherwise somebody taps a row and nothing happens. It is the one place that names an age, because a real age limit is behind it.
- No badge, no counter in advance. It changes training, never Detail.
- NEEDS OWNER OK: decisions 2 and 3.

### 2.8 The update: athletes who already use ATHLE
At the foot of What's new, once, only after an update, never for new athletes:
```
 Texts are shorter now.
 How much do you want to see?
                              [ Short |  Full  ]
 Full shows numbers and explanations right away.
 Change it any time at the end of Body.

 [                      OK                      ]
```
- Lit from the start: Full with 14 or more mornings (one-tap ones count too) or 10 finished workouts, else Short. OK or closing saves the lit half.
- First-time lines count as done for everyone with a check-in or workout before the update.
- The tabs and pages are the new ones for them too. The text says so honestly and doesn't claim "nothing changed".

### 2.9 A new phone
| Case | What happens |
|---|---|
| Same account | "Getting your training back…", then Home. Detail, experience, finished lines and history as before. No setup, no first-time lines, no first-week texts, no What's new |
| Backup didn't load | "We couldn't load your training yet." [Try again] [Go back]. No setup, nothing is written over the backup |
| Between sign-in and the first successful read | **Unknown is not new.** No first-time line, no "first workout", no first-week letter |
| Signed in on day 1, now without signal | Counts as loaded, if this phone has ever finished a read for this account. So the 15-year-old in a gym without signal gets his lines |
| Backup without Detail in it | After loading the rule of 2.8 decides once, silently. The control stands on Body |
| No account | Only the iPhone's own transfer brings data back. Me says so before: "Save your progress. Get it back on a new phone." [Sign in] |
| Under 16, no parent's yes yet | There is no backup; starts as new. A yes given before must survive the change of phone (B050) |
| Sleep and heart values | Stay on the phone on purpose. Body shows one row, no empty tiles: "Allow Apple Health to see your sleep and recovery here." [Connect] |
| Two phones, iPad | The later change of Detail wins. An open page changes the next time it is opened, not under the finger |
| Watch | Has its own short pages, doesn't read Detail |

### 2.10 Writing rules
**Budget, the same for every age and both settings**
| Place | English, at most | German and other languages |
|---|---|---|
| Title | 6 words | 28 characters |
| One line, one reason | 15 words | 95 characters |
| A text that has to say two true things (texts 6, 21, 22) | 20 words, short sentences | 120 characters |
| Everything before the main button | 25 words | 170 characters |
| Button | 3 words, answers to a question 6 | 22 characters |
| Value word | 2 words | 15 characters |
| Value line | 8 words | 45 characters |
| Paragraph inside How this works | 25 words, sentences up to 15 | 170 characters |
| First screen of a tab, without scrolling | 60 words, one black button | the same |
| Message, notification | 12 words | 85 characters |

**Reading level.** English that is visible at once: school grade 6 or lower (NN/g's advice for teenagers [1]); inside a row grade 8. The formula only counts syllables and sentence length, so a person reads every text too. For the other six languages it doesn't work: there the lengths count, plus a native reader aged 13 to 16 where possible. The word limits are working values, not research results. One text for all ages, because age is a bad guess: 31 % of 15-year-olds read below Level 2 in PISA 2025 [2].

**Not cut to a budget:** pain, head injury, illness, emergency, consent, privacy, prices, legal texts, delete dialogs. There clear beats short, still in short sentences.

**Twelve rules**
1. The answer first, the reason second, the number third.
2. A score never stands without its word: "Low, 11 %".
3. One reason on a card. Pain first, then illness, game, tired muscles, everything else.
4. One idea a sentence. No dash or semicolon that hides a second one.
5. Everyday words: tired, not fatigued. Easier week, not deload.
6. One thing, one word. ATHLE's is a workout, the team's is practice.
7. Buttons say what happens: "Add the time". Never "More" or "Details".
8. "Than usual" and "usually", never "usual" as a label beside a number.
9. Never paste a body part or sport word into a sentence. A colon, or one whole sentence for each.
10. No promise: "That often goes with getting fitter", not "makes you fitter".
11. No praise for obeying, no blame for resting, no exclamation marks, no emojis, no slang. Never name age, beginner or expert, except where a real age limit is the reason.
12. Two readers: would a 13-year-old ask what it means? Would a 21-year-old feel talked down to? One yes, and it is written again.

**Not in a text that is visible at once:** anchor, primer, conditioning, volume, load, session, exposure, readiness, strain, trunk, movement prep, training age, programmed, baseline, evidence, reps left, all-out. Lessons may use them once explained.

### 2.11 25 real texts
"Now" is the text in the code or on the screen; numbers in it are examples. "New" is what everybody sees, at every age and in both settings. "Deeper" stands in How this works on that page, unless a button or page is named.

**1. Home, morning** (HomeView 1267, seen) · 11 to 13 words, longest sentence 11 to 5
- Now: Start with a 30-second check-in — today's plan is built from it.
- New: **How are you today? A few quick questions. Then your training fits you.**
- Deeper: Nothing. Until the 3-page check-in ships: "8 short questions."
- German: Wie geht's dir heute? Ein paar kurze Fragen. Dann passt dein Workout zu dir.

**2. Home, body line** (HomeView 666, code) · 11 to 7 words, longest sentence 11 to 7
- Now: You slept 8 h 30 min and your recovery is 11 %.
- New: **Slept 8 h 30 min · Recovery: low**
- Deeper: The percent, on Body
- German: 8 Std. 30 Min. geschlafen · Erholung: niedrig

**3. Workout card with pain** (GymFocus 440-480, seen) · 31 to 9 words, longest sentence 12 to 7
- Now: Upper body today: upper body not trained in two weeks. Pain in your knee — it stays out until you say it's gone. Pulling first: 34 pushing sets this week, 0 pulling.
- New: **Upper body. 11 min. It leaves out what hurts.**
- Deeper: Why this one?: knee, two weeks, 34 and 0
- German: Oberkörper. 11 Min. Es lässt aus, was wehtut.

**4. Why this one?, main lifts** (PlanExplanation 72, code) · 21 to 10 words, longest sentence 21 to 7
- Now: The anchor lifts stay the same for four weeks so you can see them go up; the rest changes every session.
- New: **The main lifts stay for four weeks. The rest changes.**
- Deeper: "That way you can see progress."
- German: Die Hauptübungen bleiben vier Wochen. Der Rest wechselt.

**5. Workout, endurance day** (PlanExplanation 80, seen) · 17 to 14 words, longest sentence 17 to 10
- Now: Your sport isn't giving you enough aerobic intervals right now, so this is a programmed conditioning session.
- New: **This builds your endurance. Your other training has too little of it right now.**
- Deeper: The kind of intervals. One whole sentence for each kind
- German: Das baut deine Ausdauer auf. Davon steckt in deinem übrigen Training gerade zu wenig.

**6. Preview, interval line** (ConditioningEngine 69, seen) · 20 to 14 words, longest sentence 20 to 8
- Now: Aerobic intervals: 10 × 1 min, 1 min easy between — hard — about 8 out of 10, breathing hard but in control.
- New: **10 times: 1 minute hard, 1 minute easy. Hard is about 8 of 10.**
- Deeper: How to do it: "Breathe hard, but stay in control."
- German: 10-mal: 1 Minute hart, 1 Minute locker. Hart heißt etwa 8 von 10.

**7. Recovery page** (BodyScoresViews 307-311, seen) · 51 to 10 words, longest sentence 20 to 10
- Now: Your recovery compares this morning with your own usual: heart rate variability, resting heart, last night's sleep and your check-in. 67 % and up is recovered, 34–66 % moderate, 33 % and under low. It describes your body; your plan still decides from everything ATHLE knows, and pain always goes its own way.
- New: **How rested you are this morning, compared with your normal.**
- Deeper: The three ranges, the order of weight (2.3)
- German: Wie erholt du heute Morgen bist, verglichen mit sonst.

**8. Recovery page, no value yet** (BodyScoresViews 231, code) · 16 to 12 words, longest sentence 16 to 12
- Now: Check in this morning, or wear a watch to bed, and your twin reads your recovery.
- New: **Needs 7 full check-ins, or a watch you've worn for two weeks.**
- Deeper: What counts as a full check-in (2.3)
- German: Braucht 7 ganze Check-ins oder eine Uhr, die du zwei Wochen getragen hast.

**9. Trained today page** (BodyScoresViews 312-316, seen) · 43 to 9 words, longest sentence 24 to 5
- Now: Strain adds up minutes × effort for everything you did today — workouts, practice, games — on a curve where each extra hour counts a bit less. Minutes nobody rated count as moderate (4 of 10). It's not a target: rest days are part of training.
- New: **How much you've trained today. There is no target.**
- Deeper: The number and how it adds up
- German: Wie viel du heute trainiert hast. Es gibt kein Ziel.

**10. Muscles page** (BodyScoresViews 243, 317-319, seen) · 50 to 11 words, longest sentence 39 to 11
- Now: 1 is ready for hard work, 4 is just trained hard. Each region gets the rest your gym plan gives it after hard work (legs about three days, upper body two, core a day), longer after a hard run or game on the legs, or when you said they're tired.
- New: **Which muscles are ready for hard work and which need rest.**
- Deeper: The numbers 1 to 4 and the days of rest
- German: Welche Muskeln bereit für harte Arbeit sind und welche Pause brauchen.

**11. Body, first days** (TwinAnalysis 759, code) · 13 to 13 words, longest sentence 8 to 5
- Now: Your twin needs to get to know you. Start with the five-minute interview.
- New: **3 questions about you. There are no right answers. Only you see this.**
- Deeper: Nothing
- German: 3 Fragen über dich. Es gibt keine richtigen Antworten. Nur du siehst das.

**12. Change your week** (WeekBendView 30, 48, seen) · 32 to 11 words, longest sentence 13 to 4
- Now: Your week. Tap a day to change it and watch the plan adapt. Past days stay as they were. Gym days never land on a game or a day you can't train.
- New: **Your next 7 days. Change a day. ATHLE moves your workouts.**
- Deeper: Nothing. Until the week is rebuilt (navigation-final, change 12) the title stays "Your week"
- German: Deine nächsten 7 Tage. Ändere einen Tag. ATHLE verschiebt deine Workouts.

**13. Live workout, starting level** (SessionBuilder 961, code) · 11 to 15 words, longest sentence 11 to 10
- Now: Light enough for perfect form — stop with 3–4 reps left.
- New: **Go light and move well. Stop when you could still do 3 or 4 more.**
- Deeper: Nothing. Without a weight: "Move well. Stop when you could still do 3 or 4 more." / "Beweg dich sauber. Hör auf, wenn …"
- German: Nimm wenig Gewicht und beweg dich sauber. Hör auf, wenn du noch 3 oder 4 schaffen würdest.

**14. Live workout, after a break** (SessionBuilder 959, code) · 11 to 15 words, longest sentence 11 to 10
- Now: First sessions back: stop each set with 3–4 reps left.
- New: **Easy start after your break. Stop when you could still do 3 or 4 more.**
- Deeper: Only with earlier workouts. Somebody who never trained gets text 13
- German: Lockerer Start nach deiner Pause. Hör auf, wenn du noch 3 oder 4 schaffen würdest.

**15. Why this one?, short nights** (PlanExplanation 203, code) · 19 to 7 words, longest sentence 19 to 7
- Now: From your own data: your last nights were short for you, so it's a bit shorter with nothing all-out.
- New: **Easier today, you slept less than usual.**
- Deeper: The arrow opens Sleep: 5 h 40 min, usually 7 h 50 min (example)
- German: Heute leichter, du hast weniger geschlafen als sonst.

**16. Why this one?, push and pull** (PlanExplanation 215, code) · 27 to 7 words, longest sentence 27 to 7
- Now: This week had a lot more pushing than pulling, push-ups included, so pulling comes first until it catches up: a strong upper back keeps the shoulders healthy.
- New: **More pulling today, to balance your week.**
- Deeper: 34 pushing sets, 0 pulling (example). The promise about healthy shoulders goes
- German: Heute mehr Ziehen, damit deine Woche im Gleichgewicht ist.

**17. Why this one?, jumps** (PlanExplanation 229, code) · 19 to 12 words, longest sentence 19 to 12
- Now: Jumps are capped at what you're ready to land in one session; more come as your training age grows.
- New: **Fewer jumps for now, so your body can get used to them.**
- Deeper: Nothing
- German: Vorerst weniger Sprünge, damit sich dein Körper daran gewöhnt.

**18. Why this one?, easier week** (PlanExplanation 220, code) · 33 to 10 words, longest sentence 20 to 5
- Now: This is the lighter week of your cycle: one set fewer on the main work and a little less weight. It lets the last weeks' training settle in, and next week builds again.
- New: **A lighter week, on purpose. Next week builds up again.**
- Deeper: One set less on the main lifts, a bit less weight
- German: Eine leichtere Woche, mit Absicht. Nächste Woche geht es wieder hoch.

**19. Why this one?, hard practice** (PlanExplanation 221, code) · 31 to 10 words, longest sentence 16 to 10
- Now: You said yesterday's practice was hard, so today has fewer leg sets and no extra jumping. Say your legs feel fresh in the morning check-in and the full session comes back.
- New: **Practice was hard yesterday, so your legs get less today.**
- Deeper: Fewer leg sets, no extra jumps. "Legs feel fine?" [Change my check-in]
- German: Das Training gestern war hart, also bekommen deine Beine heute weniger.

**20. Why this one?, big week** (PlanExplanation 223, code) · 28 to 11 words, longest sentence 18 to 11
- Now: You've already done a lot of hard sets this week. The main lifts stay and the extras are shorter: past a point, more sets add tiredness, not strength.
- New: **You've done a lot this week, so today has fewer sets.**
- Deeper: "Past a point, more sets make you tired, not stronger."
- German: Du hast diese Woche viel gemacht, darum sind es heute weniger Sätze.

**21. What ATHLE knows, heart** (TwinKnowledge 556-566, code) · 41 to 18 words, longest sentence 16 to 12
- Now: Your usual resting heart rate is about 53 beats a minute. It has come down from about 58 two months ago — that often goes with getting fitter. Middle value of your last 28 nights from Apple Health. Compared only with you.
- New: **Your resting heart rate went from 58 to 53 in two months. That often goes with getting fitter.**
- Deeper: Middle of your last 28 nights, from Apple Health, with the chart. If it went up: "Your resting heart rate went from 53 to 58 in two months. Hard training, short sleep or stress can do that."
- German: Dein Ruhepuls ging in zwei Monaten von 58 auf 53. Das passt oft dazu, dass man fitter wird.

**22. What ATHLE knows, foot** (AcademyHomeView 983, code) · 42 to 17 words, longest sentence 20 to 6
- Now: Worked out on your phone, from your own data, compared only with you. It says what goes together, never what causes what. Your twin is yours alone — never shown to coaches, parents or teammates, and backed up encrypted to your own account.
- New: **Only you see this page. Coaches, parents and teammates never do. Your backup of it is encrypted.**
- Deeper: "On your phone, from your own data. It shows what goes together, not what causes what."
- German: Nur du siehst diese Seite. Coaches, Eltern und Teamkollegen nie. Deine Sicherung davon ist verschlüsselt.

**23. Lesson, resting heart rate** (body-signals.js 261, seen) · 68 to 14 words, longest sentence 37 to 9
- Now: A review of heart-rate monitoring in athletes argued that many apparently contradictory findings came from inconsistent methods or from misreading the data. It recommended reading a change against the measure’s own error and the smallest change that matters, in its training context, and alongside training logs and questionnaires, because heart rate can’t tell you everything about fatigue or performance. It is one author’s review, mostly about endurance sports.
- New: **One high number says little. Look at several days, and at how you feel.**
- Deeper: Read the rest: today's text and its source, complete
- German: Ein hoher Wert sagt wenig. Schau auf mehrere Tage und darauf, wie du dich fühlst.

**24. Tell ATHLE, nothing understood** (TellView 324, 333, code) · 45 to 11 words, longest sentence 45 to 4
- Now: Tell works with days and what happens on them: games, practice and what it was like, how your body feels, workouts you did, the equipment and time you have, the season, pain, exams, being sick or away, and what you want to get better at.
- New: **ATHLE didn't get that. Nothing was saved. Try one of these:**
- Deeper: Three buttons that fill the field: Game on Saturday · My legs are tired · Exams next week. With a pain word in the text the first button is **Something hurts**. The full list is in Help. If part was read, today's "Not used" with the unread words stays
- German: ATHLE hat das nicht verstanden. Nichts wurde gespeichert. Versuch eins davon:

**25. Help, live workout** (Guidance 324, code) · 44 to 10 words, longest sentence 20 to 6
- Now: You see one exercise at a time with its key positions. Set the reps or weight with the big buttons, tap Log set, and a rest timer starts on its own. Swipe or tap Next when you're done with an exercise. Tap × to finish.
- New: **Do the set, then tap Done. Rest starts by itself.**
- Deeper: Nothing. Waits until the button really says Done
- German: Mach den Satz, dann tippe auf Fertig. Die Pause startet von selbst.

---

### 2.12 What must never adapt
One text, one size, one place, for every age, experience, use and Detail setting.

| Fixed | In practice |
|---|---|
| Something hurts | Same words, same place on Home, Body and Workout, and in every live workout |
| Pain, head, chest, illness, emergency, helplines | Never shortened, never in a closed row, never counted as "seen often enough". Helplines follow the country, nothing else |
| The questions about pain and illness | Asked in full. The one-tap morning still names both |
| "It leaves out what hurts" | Wins over every other reason |
| "Easier today", and why | Never silent, never folded away |
| Return after pain or illness | The slow start stays, however experienced somebody is |
| Pain that came back, low energy for weeks | First on their page, fully open |
| Limits by age | An answer can make training lighter than the age allows, never heavier |
| The plan | Never reads Detail. Same body, same answers, same workout |
| Consent, age gate, what a coach or parent sees, prices, renewing, deleting | Full sentence, open |
| Honest gaps | "3 of 14 nights", "Not a diagnosis" |
| Lock Screen, widgets, notifications | Public text only |
| No calorie counting | Full doesn't open any either |

**Two rules for whoever builds it**
1. If a sentence changes what somebody should do with their body today, it is visible at once.
2. If the app doesn't know how experienced somebody is, training takes the careful case, and first-time lines wait until the backup was read.

**Tests that stop the build:** every safety text is identical for 13, 16 and 21, new and regular, Short and Full, restored and not · the pain button exists in each case · for every reason in the list of 2.4, Why this one? shows its line while the row is closed · the pain answer contains "sharp, swelling or getting worse" in every language's own words · the same day in Short and Full gives the same workout, exercise by exercise.

### 2.13 How it is built, with data that exists
| Need | Exists | New |
|---|---|---|
| Age | `Athlete.birthDate` | |
| Experience | `profile.trainingExperience` | `detail.experienceSince`, the day of the answer. Missing for old users: first launch of this version |
| Finished workouts, mornings | `Session` without imported or told ones; check-ins, minus one-tap days where it says so | |
| First-time lines | `tip.` keys, backed up. Not `hint.`, `ui.` or `setup.`, those aren't | One key for each line |
| Detail | | `detail.level`: short or full |

**Four small pieces**
1. **`Adaptation.swift`**, Foundation only, listed in `tools/engine-sources.sh`, tested in the harness. It holds Detail, finished workouts, answered check-ins, the **effective** training level and `restored`. It has no age in it, so nobody can make words depend on age by accident. It is not part of `TrainingDay`, `PlanRecord`, the Watch or widgets, so the plan can't read it. `MainTabView` builds it once; no view counts for itself.
2. **`TrainingExperience.level(answer, answeredOn, birthDate, today, hasTrained)`** is the one function with the rules of 2.7. All callers take it: `MainTabView` 503, `TodayEngine` 243, 389 and the cache key at 421, `LiveSessionView` 1258, `KnowledgeLink` 62, and the simulation.
3. **`HowRow(title)`**: open means "this visit's tap, else Full".
4. **Reasons in parts.** `PlanExplanation` returns `code, line, value?, more?, page?` instead of whole paragraphs. A `switch` over `PlanReason` without a default says for each code whether it is a reason from the body. A new code doesn't compile until somebody decides it, so none can slip into the closed row. The plan's decision doesn't change.

**The trap in the backup.** All `profile.` values are one document, the newer one wins, and `applySettings` removes what the winner doesn't have. One tap on Detail on an old iPad that hasn't read the server yet would therefore overwrite newer goals. So Detail gets **its own small group**, prefix `detail.` in `CloudSync.settingsPrefixes`. The server takes new group names already (`state.js`, `KEY`); no change there or in the database. The start value is still only saved after a successful read, or at once without an account.

**A check that keeps it short.** `node tools/copy-check.mjs` in `check.yml`, warnings first, failing later. It fails when a visible text breaks its limit or uses a word from the list and didn't before, when a German button is longer than 22 characters, or when code picks a text by Detail. It starts from today's state, so old texts don't block a build. Safety, consent, price and legal texts only warn.

**Order**
| Step | What | Effort | Done when |
|---|---|---|---|
| 1 | Repairs: joining date (F295), one level function, no answer = new, "back" only after a break, one recovery word (B222) | Small to medium | 13 y with every answer gives the same workout; a restored account isn't new |
| 2 | The 25 texts in 7 languages, reasons in parts | Medium | The tests of 2.12 pass. **If time is short, stop here: this is most of the gain** |
| 3 | Recovery as one page, HowRow, Detail, What's new | Medium | Full on Body shows every V10 score |
| 4 | `Adaptation`, first-time lines, with setup | Medium | No existing athlete sees one after the update |
| 5 | Experience question after a workout | Small | 13 y 364 d and 14 y 0 d differ only in the engine's own age limits |
| 6 | HowRow in lessons and Help, copy-check | Small to medium | One look for depth |

---

## 3. Change list

"Better if" means tests with people and automatic tests. The app sends no usage numbers, and that stays so.

**1. The 25 longest and hardest texts** · `PlanExplanation.swift`, `SessionBuilder.swift`, `BodyScoresViews.swift`, `TwinKnowledge.swift`, `TellView.swift`, `Guidance`, `l10n/`
- Problem: nobody reads 45-word sentences; words like "anchor lifts" and "programmed" aren't explained. Evidence: screens 037, Workout demo-home 028, F306, F310.
- Who: everyone, most the 13-year-old and whoever reads German. Solution: 2.11.
- Before: "Your sport isn't giving you enough aerobic intervals right now, so this is a programmed conditioning session." After: "This builds your endurance. Your other training has too little of it right now."
- Effort medium. Risk: a short text says less than the rule; the rest is one tap away.
- Better if: 5 of 6 in both age groups say in their own words what it means.

**2. Detail, Short or Full** · `AcademyHomeView.swift`, `TwinStageViews.swift`, `SettingsSheets`, new `Adaptation.swift`, `CloudSync.swift`
- Problem: newcomers get formulas, experienced athletes would lose numbers. Evidence: F297; 001 shows hours, percent, 0 to 10 and 1 to 4 on one picture, F287.
- Who: runner and existing athletes (Full), all newcomers (Short). Solution: 2.2.
- Before: "Strain · rest 0.0", "Legs 3 Core 1 Upper body 1". After: "A lot", "Legs tired", in Full "A lot · 7.4", "Legs 3 · Core 1 · Upper body 1".
- Effort medium. Risk: most people never change a setting (an old, informal count: under 5 % of Word users [3]); so Short has to be good alone.
- Better if: 4 of 6 older testers find it on Body without help.

**3. One Recovery page** · `BodyScoresViews.swift`, `TwinReadings.swift`, `TwinStageViews.swift`, `HeartSignals.swift`
- Problem: two pages, two words for one morning, and neither says simply what Recovery is. Evidence: 037, 045, B222, B109.
- Who: everybody with a watch. Solution: 2.3.
- Before: 51 grey words with three ranges. After: "How rested you are this morning, compared with your normal."
- Effort medium. Risk: a door to the old page is missed; a script lists all routes to both.
- Better if: "Why is it low?" is answered without a scroll by 5 of 6.

**4. Reasons in parts, body reasons always open** · `PlanExplanation.swift`, `PlanViews.swift`, `HomeView.swift`
- Problem: up to 17 answers in a row; the one about pain comes second or third. Evidence: F310, code.
- Who: everyone with pain, short nights or after illness. Solution: 2.4.
- Before: "From your own data: your last nights were short for you, so it's a bit shorter with nothing all-out." After: "Easier today, you slept less than usual."
- Effort medium. Risk: a code lands in the wrong class; the compiler asks for each one, the test reads the page.
- Better if: the test over all body reasons passes with the row closed.

**5. One effort rule** · `SessionBuilder.swift` 957, `PlanExplanation.effort`
- Problem: the workout says "3–4 reps left", another page could say something else; for 16 and 17 the exercise says 2, Why says 1 to 2; people who never trained are told they are "back". Evidence: F301, code.
- Who: new lifters first. Solution: table in 2.4, one function.
- Before: "First sessions back: stop each set with 3–4 reps left." After: "Go light and move well. Stop when you could still do 3 or 4 more."
- Effort small. Risk: none for the plan, only words change.
- Better if: exercise and Why never differ in a test over age and level.

**6. The starting level holds until 14, everywhere** · `TrainingExperience.swift` and its callers, `Simulation.swift`
- Problem: only the stage looks at the age; sets, weight steps and the jump limit read the tapped answer. Evidence: code, F296.
- Who: 13-year-olds, and everyone on the 14th birthday. Solution: 2.7.
- Before: nothing said. After, on Me's page: "Until you're 14, workouts stay at the starting level."
- Effort small to medium. Risk: some 13-year-olds get lighter workouts than today; that is the intention.
- Better if: 13 with each answer gives the same workout in the simulation.

**7. Experience is asked, and can grow** · `OnboardingView.swift`, the finish page in `LiveSessionView.swift`, `MeView.swift`
- Problem: nobody is asked, everyone is "Some experience", and "New" never ends. Evidence: F143, F296, F300.
- Who: beginners first, later everyone. Solution: 2.7.
- Before: "Training experience · Not set". After: "How long have you done strength training?"
- Effort small. Risk: a proud answer; from 14 on the age limits still hold.
- Better if: no athlete is asked before Start or twice.

**8. Help that counts what was done** · `Adaptation.swift`, `LiveSessionView.swift`, Help
- Problem: six tutorial pages before anything can be done, later no help at all. Evidence: F298, onboarding-final change 12.
- Who: the 13-year-old. Solution: 2.6.
- Before: a 44-word paragraph in Help. After: "Do the set, then tap Done. Rest starts by itself."
- Effort medium. Risk: a line at large text covers something; it stands inside the element.
- Better if: 13 years, top answer, first workout still shows the first line.

**9. A new phone isn't a new athlete** · `OnboardingView.persistAthlete`, `APIClient.swift` 175, `CloudSync.swift`
- Problem: the joining date is read and dropped, so a two-year athlete gets "Your first week" and the cycle of easier weeks starts again. Evidence: F295, code; B043.
- Who: everyone with a new phone. Solution: pass the date on; if a restored check-in or workout is older, take that. Rules of 2.9.
- Before: "Your first week". After: Home as it was.
- Effort small. Risk: none known.
- Better if: a restore test keeps the date, the week cycle and Detail.

**10. One look for depth** · `HowRow` in the design files, `CampusReader.swift`, `HelpView`
- Problem: "Evidence", "See the evidence", "The numbers", "What's behind it?" and grey paragraphs. Evidence: 037, 045, F287.
- Who: all. Solution: 2.3.
- Before: "Evidence". After: "How ATHLE knows this".
- Effort medium. Risk: German labels share no word; look and place do that job.
- Better if: testers who opened it once find it on the next page without searching.

**11. A check that keeps texts short** · new `tools/copy-check.mjs`, `check.yml`
- Problem: jargon returns with every feature. Evidence: F293, F309.
- Who: whoever writes the next text. Solution: 2.13. Before and after: no visible text.
- Effort small. Risk: too strict gets switched off; it starts from today's state and first only warns.
- Better if: the count of long visible texts never grows.

---

## 4. Moved functions, old to new

Nothing is removed.
| Today | New place |
|---|---|
| Percent in Home's sentence | Body, small after the word |
| Strain 0.0 to 10 | Full: beside the word on Body. Short: Trained today > How this works |
| Muscles 1 to 4 | Full: under Muscles on Body. Short: Muscles > How this works |
| Ten dots under each score | Recovery keeps the percent, Trained today its number; the dots go with the boxes (navigation-final) |
| Paragraphs on Recovery, Strain, Muscle readiness | How this works on that page |
| "Read from", "pulls it down", "lifts it" | The sentence above the chart, and the reading rows |
| Second recovery page: 7 d, 4 wk, 3 mo, dragging, usual values, "The signs behind the word" | The one Recovery page |
| "What the twin reads here" | The reading's own page, as a row to that line in What ATHLE knows |
| Resting heart over time | The chart on Recovery; HRV and sleep behind their rows |
| "What about the pain?" in Why this plan? | First block of Why this one?, same words |
| All other answers in Why this plan? | Why this one?: three lines and the goal; the rest in How this works |
| Card "Your twin shaped this" | Line above the exercises and in Why, both with the arrow to that value |
| "Evidence", "See the evidence", counts under a line | The opened line: "Based on …", then How ATHLE knows this |
| Study text in a lesson | Read the rest, complete |
| "Always open everything" in the lesson menu (Body and Campus design) | The one control, Detail |
| "Training experience" | Me > Gym experience, setup, and once after a workout |
| "About 8 out of 10, breathing hard but in control" | The number stays, the breathing stands in How to do it |

---

## 5. Decisions for the owner

All **NEEDS OWNER OK**.

| No | Decision | Earlier decision | Why it confuses newcomers | I recommend | On a no |
|---|---|---|---|---|---|
| 1 | Detail exists; in Short Trained today and Muscles are words, in Full the numbers stand beside them on Body. Goes with navigation-final 3, whose "No switch" it replaces | V10 scores on the body, 2026-12-08 | "Legs 3, Core 1" reads like marks, and there 1 is best | Yes. With Full, V10 lives on for everyone who wants it | Numbers for everyone, each after its word; no control |
| 2 | Under 14 always the starting level, asked again after the 14th birthday, one honest line in Me. Extends onboarding-final 12 | Experience is set by the athlete | It doesn't confuse, it protects: 13-year-olds tap the top answer too | Yes | Rule without the line in Me; without the second question the 14th birthday must not raise anything |
| 3 | "Ready for a bit more?" after 26 weeks and 30 workouts, on the page after a workout | none, new; it changes training | "New to it" never ends today | Yes | Only the row in Me |
| 4 | "Tell a coach, athletic trainer or parent how you feel." instead of "Tell an adult how you feel." for "Not sure" if sick, one text for all; the 18+ version in onboarding-final 2.8 goes | Illness texts are fixed | "Tell an adult" is odd for a 21-year-old; the new line names the same people as the pain text | Yes, read by a clinician | Today's line, for all ages |
| 5 | One-tap mornings count towards the 7 mornings Recovery needs, never towards the usual spread | Check-in rules, 2026-11-27 | ATHLE offers one tap and then says "not enough" | Yes, after a run in the simulation. Then the text is "Needs 7 check-ins, or a watch you've worn for two weeks." | The line in 2.3 with the true count and [Do a full check-in] |
| 6 | "How ATHLE knows this" instead of "Evidence", and the counts one tap down instead of under every line | 2026-11-27 (basis in counts), 2026-12-02, 2026-12-03 | "Evidence" sounds like a court | Yes | Counts stay under each line |
| 7 | One Recovery page with one set of words; "Take it easy", "A bit tired" and "Recovered" go | Recovery word from the heart, 2026-11-27; reading page, 2026-12-02 | The same morning reads "Low" on one page and something else on the next | Yes. The calm question stays word for word | Two pages, same word on both |

Already asked elsewhere, not repeated: names (navigation-final 1 and 3), percent off Home (home-final 2), twin note as a line (Workout design 7), short lesson with the rest folded (Body and Campus design 1), What's new only after an update (navigation-final 14).

**Not touched:** training rules besides 2 and 3, age gate, parental consent, pain, head and emergency texts (4 is one illness line), privacy, free functions, Pro limits, prices, no nutrition tracking, V9.

---

## 6. Numbers, old and new

| | Today | New |
|---|---|---|
| Words in the 25 texts (script) | 735 | 290 |
| Longest sentence in them | 45 words | 12 words |
| Middle school grade of them, rough syllable count | 5.8 | 2.3 |
| Hardest new text | | grade 6.0 |
| Labels for "more about this" | 5 or more | 3, one look |
| Recovery pages | 2 | 1 |
| Settings to choose from | 0 | 1, with 2 positions |
| Places of the control | | 5: Body, Settings, three open rows |
| Taps to a formula | 0, inside a text wall | 1 in Short plus the page, 0 plus the page in Full |
| Text versions to translate | 1 | 1 |
| Sentences for "what is off" on Recovery | none | 6 and one that can follow |
| New questions in setup | | 0 besides the one in onboarding-final |
| New questions for existing athletes | | 1, after a workout |
| New saved values besides the first-time lines | | 2 |

**Honest points.** The words that move into rows aren't in the new count. Texts 1, 11, 13 and 14 stay as long or grow by a few words; they are easier or truer. No study I have compares one text with several levels in a training app for teenagers; "one version is better" is a conclusion from older or general studies, and section 8 says how to find out.

---

## 7. Before and after, for the sketch: Recovery, and the end of Body

**Before**, two phones side by side. Left (demo-twin 037): back button, "Recovery", a very large thin "11 %", "Low", a row of ten dots, "Read from" with two white tiles ("Heart rate variability, 52 ms · usual 62, pulls it down"), a grey paragraph of 51 words, a row half hidden by a tab bar without words. Right (045): the same title, a violet picture of a chest, "Two of your body signs are outside your usual. How do you feel?", a large violet "Take it easy", a chart. Note between them: "Same morning. Which one is right?"

**After**, one phone, same mist, same thin type. "Low" large with a small "11 %", one quiet line saying what it is, one dark sentence saying why, the chart with its shaded range, three plain rows with values, and at the end one glass row "How this works". A small second frame shows the end of Body: four rows and "Detail", Short and Full, Full lit, beside it the reading "A lot · 7.4". Caption: "Same page. As deep as you like."

---

## 8. Small stuff

### What was decided about the objections
| No | Decision in one line |
|---|---|
| A1 | Accepted, further: the pain text isn't rewritten at all, so nothing can get lost. |
| A2 | Accepted, further: every reason from the body is open, and the compiler asks for each new code. |
| A3 | Accepted. Asked after a workout instead of before it; the test allows the engine's own age limits to move. |
| A4 | Accepted: one function. The line stays in Why, because there it now comes from the engine and is never folded. |
| H1 | Accepted: end of Body, Settings, three open rows. |
| H2 | Accepted in substance: one label for all formulas. "How ATHLE knows this" and "Read the rest" stay, two other files already use them. |
| H3 | Accepted: Full puts the numbers on Body. |
| H4 | Accepted: choose once, one-tap mornings count. |
| H5 | Accepted: own group `detail.`. |
| H6 | Accepted: effective level, lines off only from 14. |
| H7 | Accepted: line with its arrow in both places. |
| H8 | Accepted: one page. Readings stand open, not in the row, as in the Body design. |
| H9 | Accepted, corrected: breathing and temperature never reach −0.15, so they count whenever present. |
| M1, M2 | Accepted, in the shorter words of the Body design; "After a week of full check-ins" on day 1. |
| M3 to M7 | Accepted. |
| M8 | Accepted: after the workout. |
| M9 | Accepted. |
| M10 | Solved differently: "Ready for a bit more?" leaves Home and stands after a workout; the break is a line on the card. |
| M11 | Accepted: 15 words and 95 characters, 20 and 120 for two facts; all 25 texts pass by script. |
| M12 | Accepted. |
| M13 | Accepted, with "ATHLE" instead of "I". |
| L1 to L6 | Accepted; L3 is gone with the label. |
| Dropped from the merged file | The control in every row · six labels · fifteen sentences for pairs of readings · "Same numbers" in What's new · the question before Start · two messages on Home. |

### Lines for the other files, so all say the same
- **navigation-final** 2.1 "No switch": replaced by 2.2 here. 2.4: Detail as the last line, "After a few full check-ins" becomes "After a week of full check-ins". 2.9: "ATHLE moves what fits" becomes "ATHLE moves your workouts". 2.10: Detail after Language.
- **home-final** 2.3: "Tell an adult how you feel" follows decision 4. FIRST_SESSIONS_BACK with earlier workouts reads "Easy start after your break."; without them "It starts light."
- **onboarding-final** 2.8: no 18+ version. 2.15: lines off for "I train regularly" only from 14.
- **Workout design** 5.1: "All details" is called How this works; the goal line and the arrow come in. "Trains regularly": 2 more at 16 and 17, 1 or 2 from 18. The rule "no text says so" for under 14 has one exception, Me > Gym experience.
- **Body and Campus design** 4.4: "The number alone never changes your plan. Your check-in does." isn't quite right, because short nights from a watch also make a workout easier; it becomes "Recovery alone never decides your workout." in the row. 5.2: "Always open everything" is Detail. 4.6: "Coaches, parents and teammates never see this page" stands open at the foot, because who sees data is never folded. 6.2: Detail after Language.

### Details
- Old names (Twin, Strain, muscle readiness, evidence) stay as search words for good.
- Paragraphs of today that are glued together with a plus sign appear in English in other languages (B251). Each new text is one key.
- "3 of 14 nights" uses the engine's own count (B126).
- Launch arguments `-detail short|full` and `-age 13` for screenshots.

### German
| English | German |
|---|---|
| Detail: Short / Full | Details: Kurz / Ausführlich |
| Full shows numbers and explanations right away. | Ausführlich zeigt Zahlen und Erklärungen sofort. |
| Short closes this the next time you come here. | Kurz schließt das, wenn du das nächste Mal hier bist. |
| Your training stays the same. | Dein Training bleibt gleich. |
| Texts are shorter now. How much do you want to see? | Die Texte sind jetzt kürzer. Wie viel willst du sehen? |
| Change it any time at the end of Body. | Du kannst es jederzeit unten bei Körper ändern. |
| How this works · How ATHLE knows this · Read the rest | So funktioniert das · Woher ATHLE das weiß · Rest lesen |
| A lot · 7.4 / Legs 3 · Core 1 · Upper body 1 | Viel · 7,4 / Beine 3 · Rumpf 1 · Oberkörper 1 |
| Your HRV is lower than usual. | Deine HRV ist niedriger als sonst. |
| Your resting heart rate is higher than usual. | Dein Ruhepuls ist höher als sonst. |
| You slept less than usual. / You feel lower than usual. | Du hast weniger geschlafen als sonst. / Du fühlst dich schwächer als sonst. |
| You breathed faster than usual last night. | Du hast letzte Nacht schneller geatmet als sonst. |
| Your wrist was warmer than usual last night. | Dein Handgelenk war letzte Nacht wärmer als sonst. |
| Other readings are off too. | Andere Werte weichen auch ab. |
| Everything is about as usual. / Several readings are a little off today. | Alles ist ungefähr wie sonst. / Mehrere Werte weichen heute etwas ab. |
| 4 of 7 full check-ins. One tap doesn't count here. | 4 von 7 ganzen Check-ins. Der eine Tipp zählt hier nicht. |
| Do a full check-in | Ganzer Check-in |
| Recovery alone never decides your workout. | Die Erholung allein entscheidet nie über dein Workout. |
| Your goal: Strength gets trained today. / Speed gets its turn on another day. | Dein Ziel: Kraft ist heute dran. / Schnelligkeit ist an einem anderen Tag dran. |
| Your workouts can grow a little now. | Deine Workouts dürfen jetzt etwas wachsen. |
| Ready for a bit more? You've done 34 strength workouts. | Bereit für etwas mehr? Du hast 34 Kraft-Workouts gemacht. |
| Yes, a bit more · Keep it as it is · Later | Ja, etwas mehr · So lassen · Später |
| Saved. It starts with your next workout. | Gespeichert. Es gilt ab deinem nächsten Workout. |
| Until you're 14, workouts stay at the starting level. | Bis du 14 bist, bleiben die Workouts auf dem Einstiegslevel. |
| Tell a coach, athletic trainer or parent how you feel. | Sag einem Coach, Athletiktrainer oder deinen Eltern, wie du dich fühlst. |

Pain and illness lines need a native speaker and a clinician in every language.

### Tests by machine
13 y 364 d and 14 · 15 y 364 d and 16 · 17 and 18 · each answer and none · 13, top answer, first workout shows the first line · 10 watch imports without an own workout stay "new" · old backup without the keys · failed restore · signed in, then offline, first workout shows the line · tap Detail on an old iPad in flight mode, then online: the goals from the phone survive · German at 320 pt and the largest text, both settings, VoiceOver.

### Test with people, before building
A click-through, 12 people who don't know ATHLE: six from 13 to 15 (with a parent's OK), six from 18 to 22, three of them regular lifters or runners. All see the same screens.
| No | Task | Good |
|---|---|---|
| 1 | Home, Body, Workout for 5 seconds each: "What does it say? What would you do?" | 5 of 6 in each group |
| 2 | Five texts from 2.11, old and new mixed: "What does it mean? Who was it written for?" | At most one of the older six says "for children" |
| 3 | "Why is recovery low? And how is it worked out?" | 5 of 6 older testers, without help |
| 4 | "You always want to see the numbers." | 4 of 6 older testers find Detail |
| 5 | "Your knee hurts." | 12 of 12 |
| 6 | Why this one? with a short night: "Is today different? Why?" | 11 of 12 |

Test 2 fails for the older group even after rewriting: only then are two text levels worth trying. Test 4 fails: Detail moves up, directly under the figure. Test 6 fails: nothing is built until it passes. Twelve people find problems; they prove no percentages.

### What could still go wrong
| Risk | Answer |
|---|---|
| Nobody finds Detail | Likely for many. The app has to be good without it, and every value is one tap away |
| Full becomes the new text wall | One row a page, 25 words a paragraph, lists stay closed |
| Existing athletes miss the old look | Yes, some will; press reports describe this after Fitbit's redesign of 2023. They choose on the first day, and Full keeps the scores on Body |
| A first-time line misses somebody who does it wrong | How to do it stays open in every set |

### Sources
From the research notes of this audit, not opened again for this file.
1 nngroup.com/articles/usability-of-websites-for-teenagers · 2 PISA 2025, national report for England, OECD average · 3 archive.uie.com, do users change their settings

END
