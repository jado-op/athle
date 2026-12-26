# Workout, check-in and evening: final design

Built from workout-merged and workout-attack. Matched with home-final, navigation-final, onboarding-final and adaptation-final, which win on names, places and shared wording. Checked against the code (master `a17ef04`), all seven language files, the recorded German first workout on a small phone, and Dominik's branch at `91f6a47`.
Nothing was built, run or tested with athletes. "Seen" = on a recorded screen, "code" = read only, "calculated" or "estimate" = not measured. No recording shows a set with a real weight, so that state is judged from code.

---

## 1. The result in 5 sentences

1. The workout screen keeps its shape (one picture, one card, one button), but it now says what to do in words a beginner knows, and an exercise with weight gets two calm moments instead of one full screen: first get it, then do it.
2. Two buttons stand in the same place in every state, **Swap or skip** and **Something hurts?**, and "The bench is taken" is solved in two taps, also after the first set.
3. "See exercises" becomes a short list with Start always visible, "Why this one?" gives three or four short answers, and the end asks one question with nothing chosen before it shows the result.
4. The check-in shrinks from 8 pages to 3 and a practice evening from 5 to 3; it is shorter, not smarter: about the same number of answers.
5. Safety comes first in the order of work: no full workout starts while sick or after a head knock, no weight goes up on an area that is easing back in, and "Back" in the pain list means the body part in every language.

---

## 2. The screens, one by one

### 2.0 Three safety rules under every screen

**A. One check at every start and every "Continue"** (N5, B090)

Dominik's branch already has this check (`TrainingGate`, commit `57a6b65`; its Mac test run was still pending when I read it). This design uses it and adds no second one. It is asked when a workout is opened, continued, or when something new was told during it. The words are those of navigation-final 2.7.

| State | What can start | What the athlete reads |
|---|---|---|
| Head knock | Nothing, from any door | Training is paused until a doctor clears you. [What to do now] |
| Sick, or told to rest | Nothing. On a no to decision 1: stretching only | You're resting while you're sick. [I feel better] |
| "A lot" of pain, or chest pain, today | Nothing | No training today, with the text of home-final 2.3. [When to get help] |
| Day 1 and 2 after being sick | Easy movement only | Take it slow. Light movement only. Fever or feeling worse? Stop and rest. |
| Day 3 to 5 after being sick | The plan's lighter workout | Easy start after being sick. |
| A place hurts | Everything without what loads it | It leaves out what hurts. |
| Nothing is left after that | Nothing | No workout today. Give it time. [When to get help] |

- The doors: Home, the Workout card, a planned day, coach's workout, My workouts, a shared link, Gym, After practice, No equipment, skill drills, "Try it now", an open workout, the Watch's plan and the Watch's own activities.
- Buttons that can't start anything are gone, not grey. Exercises, Calendar and My workouts can still be looked at.
- Push-ups: the +10 on the row is gone while sick or paused. The page behind the row keeps "Add push-ups you already did". Writing down what already happened is never blocked.
- If it happens **during** a workout (told on the Watch, for example): rest clock, voice and Lock Screen stop. "Stop here for today. What you did is saved." [Finish] · When to get help.
- No full workout while sick is **not a new rule**: today's plan already obeys it, the other doors just never asked. New is only that stretching closes too (decision 1).

**B. No weight goes up on an area that is easing back in** (N6)

Cause in the code: the weight for today looks only at pain reported **today** (`PainStore.report()`), never at an area that is on day 1 to 10 after "Gone" (`PainReturn`). Its own text promises "no new bests for it yet". The branch corrects it (`PainProgression`). The screens must say the same:

| Moment | Weight, reps, seconds | Line in the card |
|---|---|---|
| Something hurts today, or isn't "Gone" yet | Exercises that load it are out. **Nothing** goes up, on any exercise | You reported pain, so no more weight today. Stop if it hurts. |
| Day 1 to 3 after "Gone" | Never more than last time. The weight opens by itself so she looks at it | Easing back in: Knee. 40 kg at most. Not sure? Take less. |
| Day 4 to 10 | Never more than last time | Easing back in: Knee. 40 kg at most. |
| From day 11 | Same weight. Steady workouts from before the pain don't count | Same weight as before the pain. Take less if it feels heavy. |
| After two new steady workouts | One step up is possible again | 2.5 kg more. Your last two workouts were steady. |

On an area easing back in: "How was the weight?" isn't asked, the voice word "heavier" does nothing ("No more weight on this one today."), swaps and added exercises get the same lighter dose, no "New best" appears, and a higher number typed by hand asks once: "Your knee is still easing back in. Last time: 40 kg." [Stay at 40 kg] [Use 45 kg]. The app doesn't know left from right, so both sides hold.
Whether last time's weight is the right start after pain is **not known**. A sports physician must answer that. Until then it is a ceiling, never a recommendation.

**C. "Back" is a body part** (found in all six translations)

The app has one key "Back" for three meanings: go back, the body part, and the back view of the figure.

| | "Back" in the file today | What goes wrong |
|---|---|---|
| German | Zurück | Pain list says "go back". Seen (091) |
| Italian | Indietro | Pain list says "go back" |
| Spanish, French, Portuguese, Japanese | Espalda, Dos, Costas, 背中 | Pain list is right, but the **go-back button** in the evening and for VoiceOver says "spine" |

Three keys of their own. `Text` finds the key by its English word, so the pain list must ask for "Back (body part)" itself.

| Meaning | en | de | es | fr | it | pt-BR | ja |
|---|---|---|---|---|---|---|---|
| Body part | Back | Rücken | Espalda | Dos | Schiena | Costas | 背中 |
| Button | Back | Zurück | Atrás | Retour | Indietro | Voltar | 戻る |
| Figure from behind | From behind | Von hinten | Por detrás | De dos | Da dietro | De costas | 後ろ |

- The button never stands on the pain page: the page closes with X.
- Same repair in the check-in, evening, watch-workout question, Home's pain line, Watch and Tell ATHLE.
- Sentences with a pasted place ("left out for your back") stay partly English today, because "back" with a small b has no translation. They become "Left out: Back" with the place after a colon.
- A test reads the twelve places in seven languages and fails if one equals the word for a button.

### 2.1 Who sees which help
No mode, no switch, no label for a person. Four conditions from data that exists:

| Condition | True when | Turns on |
|---|---|---|
| **New exercise** | No saved set **from an earlier workout** | Steps beside the picture; with weight the two moments of 2.8 |
| **New to workouts** | Fewer than 3 finished ATHLE workouts (watch and told ones don't count) | "8 times" instead of "8 reps", the sentence under it, the longer pain label |
| **New to the gym** | Trains in a gym, no set with gym equipment saved yet | "First time in a gym?" |
| **Has a last time** | A saved set from an earlier workout | "Last time 40 kg × 8" |

- "I train regularly" turns the first three off, but only from 14 on (adaptation-final 2.6). Such an athlete still gets the row "New to you? See how it works" on an exercise never done.
- No answer about experience, but 10 or more finished workouts: treated as regular for the **help** only, never for the load.
- An update, or an unread backup, never makes anybody new.
- The setting Detail changes nothing here except that "How this works" stands open in "Why this one?".

### 2.2 The Workout tab
Order and names from navigation-final 2.7, the card from home-final 2.3.
```
 (M)  Workout                                (search)
 +------------------------------------------------+
 | Upper body                                     |
 | 30 min. Your legs rest after yesterday's run.  |
 | [                 Start                     ]  |
 |               See exercises                    |
 +------------------------------------------------+
 ( Something hurts )      ( Change today )

 This week                          Calendar     >
   M     T     W     T     F     S     S
  21   (22)   23    24    25    26    27
 [db]  [db]  [wh]   ·    [db]  [tr]    ·
 Next: Wed · Practice                            >

 Change your week                                >
 Train something else                            >
 My workouts                                     >
 Exercises                                       >
 Push-ups                60 today         [ +10 ]
```
db = dumbbell, wh = whistle, tr = trophy, dot = nothing planned. Filled = done, outline = coming. Today stands on a dark pill. Two things on one day stand one above the other.

| Element | Does |
|---|---|
| Card | The same component, decision and words as Home. This tab leaves out Home's cards for night, check-in, "How was practice?", "How was the game?" and the evening and shows the training instead |
| Start | Without a check-in today first "Anything wrong today?" (home-final 2.5), then the workout |
| A day | Opens that day: what happened or what is planned, below it **Change this day** and "Log a practice" for **that** day (B097) |
| The week | Starts on the phone's first weekday (B095). Days before joining are empty, never "Nothing logged" |
| Next | The next planned thing after today. Nothing planned: no line |
| Calendar | Month, past workouts, practice log, muscles trained, statistics, past check-ins, season review |
| Push-ups | Today's number, those from workouts included (B100). +10 counts at once: "70 today · Undo" for 6 seconds. The row opens chart, total and −10 |
| Practice days unknown | One row above Change your week: "When do you practice? · Add" |

Special cards: home-final 2.3 word for word (first workout, rest day, left open, sick, paused, "Almost ready" when exercises haven't loaded). One is new here:

| Title | Line | Button | Link |
|---|---|---|---|
| Nothing fits your equipment | Add what you have, or train without any. | Add equipment | Train without equipment |

After 21:00 an open workout stays on this tab until midnight. Whoever opens it wants to train.

**Train something else**
```
 (x)              Train something else

 Gym                  You choose what and how long  >
 After practice                          14 min     >
 Stretching                              10 min     >
 No equipment                            15 min     >
 Skill plans                                        >
 --------------------------------------------------
 Make your own workout                              >
```
Each row opens its preview, never the workout. Already trained today: "You already trained today. Something easy is enough." With pain today: "All of these leave out what hurts." Sick, paused or day 1 and 2 after being sick: rule A decides which rows exist.

**Names on every screen**
| Today | New |
|---|---|
| Gym development day · After-practice workout | The focus: Upper body, Legs, Core, Full body |
| Aerobic intervals · Aerobic base | Intervals · Easy endurance |
| Mobility & movement prep, Targeted mobility | Stretching (after illness and on game days: Easy movement) |
| Travel workout · Game-eve primer | No equipment · Short and quick |
| Movement prep · Main strength, Secondary strength | Warm-up · Workout |
| Trunk & resilience · Power & speed | Only on the exercise page: Core and injury prevention · Jumps and speed |
| Anchor lift | Main lift |
| Dumbbell Bench Press (push-up) | Push-Up. A name never contains a thing you don't need |

### 2.3 See exercises, the preview
```
 (x)              Upper body                 (...)

 30 min · 5 exercises                     Change  >
 Easier today, you slept less than usual.         >
 Why this one?                                    >

 You need
 Dumbbells · Bench · Pulldown machine
 First time in a gym? · 1 min                     >
 Not at the gym? 15 min, no equipment             >

 Warm-up                           3 exercises    v
 Workout
  [pic]  Dumbbell Row                             >
         3 sets of 8 · last time 7.5 kg
  [pic]  Push-Up                                  >
         3 sets of 8
  ...
 Cool-down                          1 exercise    v

 3 sets of 8: do it 8 times, rest, 3 times in all.

 Edit exercises                                   >
 -------------------------------------------------
 [                    Start                     ]
```
The exercises are examples; the engine picks them.

| Element | Does |
|---|---|
| Start | Pinned, visible from the first moment |
| (...) | Share, where sharing exists |
| Change | Gym workout: 2.7 with today's choice. Others: length only, [20 min] [30 min] [As planned] |
| Reason line | One line, only when true. Its arrow opens the page of that value (adaptation-final 2.4) |
| You need | All of this workout. Nothing: "No equipment". Three things, then "and 2 more", which opens in place |
| First time in a gym? · Not at the gym? | While 2.1 says so. The second swaps the page to 15 minutes without equipment and then reads "At the gym? 30 min" |
| Warm-up, Cool-down | Open in place |
| Exercise | How to do it, 2.5 |
| The sentence about sets | While new to workouts, with the numbers of the first exercise |

**One counting rule for all files:** "5 exercises" counts the middle part only: here, in the workout, on the cards and at the end.

**Lines that can replace the reason.** Pain and easing back never fold; if a coach's note is there too, both stand.
| When | Line |
|---|---|
| Pain, place known | Leaves out what hurts: Knee |
| Easing back in | Easing back in: Knee, day 2 of 10. Light work only. (day 8 to 10: Normal work, no more weight yet.) |
| Coach's workout | From your coach, Eagles U16. Below it the coach's own note, in full |
| Changed by the athlete | Your version. · Undo changes |

### 2.4 Why this one?
The page of adaptation-final 2.4, unchanged: pain first and always open in today's own words, then **Why today**, **What it trains**, **Your goal**, **How hard**, the closed row **How this works**, "Do the full version", [OK]. Every reason from the body stays visible. This file only adds the lines for days on which nothing special happened:

| Situation | Why today |
|---|---|
| First gym workout, full body | A good first gym workout: a bit of everything. |
| No practice today | No practice today, so there's time for the gym. |
| After practice | Practice trained your sport. This adds strength. |
| Intervals | This builds your endurance. Your other training has too little of it right now. |
| Stretching | For the parts your sport uses most. |
| Chosen by the athlete | You picked this. |
| Nothing special | It's Tuesday's workout in your week. (the real weekday) |

"Do the full version" is today's "Train as planned instead", under today's rules: never with pain, illness, easing back or a head knock.

### 2.5 How to do it, and the first gym visit
One page from the preview, the workout and the library. It opens at half height.
```
 Lat Pulldown
 [ picture with "Start" and "End" ]

 1  Sit with your thighs under the pad.
 2  Hands a bit wider than your shoulders.
 3  Pull the bar to the top of your chest.
 4  Let it rise slowly until your arms are straight.

 Watch out: don't lean far back to pull.

 More tips                                        >
 [      Swap      ]        [       Close       ]
```
- The steps exist for all 871 exercises (counted by script). Today the preview and the library open them; the sheet inside a workout doesn't show them.
- At most 4 steps, then "Show all". A step about the second side is never the one that is hidden.
- **More tips:** other cues and mistakes, muscles, rest, "Why it's here", easier version, harder version. In the library also equipment, sports, history and records.
- Machines, first line, written by hand: "The seat can be moved. Not sure? Ask the staff."
- In the workout the left button reads "Swap or skip". In the library both buttons are missing.
- The last button is "Close", not "Back" (rule C).

```
 First time in a gym?

 Bring         Clean shoes, water, a towel.
 At the desk   Ask if you may train alone,
               and what you may use.
 A machine     Not sure how it works? Ask the staff.
 It's taken    Ask: "How many sets do you have left?"
               Or tap Swap or skip.
 Weights       Start with the lightest. Put them back.
 Pain          Stop and tap "Something hurts?".

 [                    Got it                    ]
```
Offered, never pushed. Gone from the preview after "Got it" or the first saved set with gym equipment; always in Me > Help and in search. The same page for every age.

### 2.6 Swapping and editing before the start
```
 Instead of Dumbbell Row
 These train the same.

 [pic]  Band Row              Band
 [pic]  Seated Cable Row      Cable machine
 [pic]  Inverted Row          Bar at hip height

 All that fit                                     >
 Not in my gym: Bench                             >
```
- One tap swaps and closes. The right side says what you need. All offers pass today's check for pain, easing back, age, coach and equipment.
- Nothing fits: "Nothing else fits today. You can leave this one out." [Leave it out] [Keep it].
- "Not in my gym" asks once: "Take Bench out of your equipment? No workout will use it." [Take it out] [Only today].

Back on the preview a strip stands above Start while the page is open:
`Dumbbell Row → Band Row. Just for today.     Undo     Keep this workout`

- **Keep this workout** only on workouts that come back in the plan. It asks: "Keep the whole workout like this? ATHLE stops changing its exercises. What hurts still stays out." [Keep it] [Just today]. The last sentence is printed only once a test proves it.
- **Athletes who already edited plan workouts** keep them as they are. For their first two edits after the update "Keep this workout" is the first, stronger button, and What's new says: "Changes to a workout now count for today. Tap Keep this workout to keep them."
- **Edit exercises** is the same list with handles: swap, sets, times and rest, move, remove with Undo, add an exercise. It always starts from the workout on screen (B092). A name field exists only in My workouts. Way back: "Undo changes".

### 2.7 What do you want to train?
Opens from Change and from Train something else > Gym. A beginner never has to come here.
```
 (x)
 What do you want to train?
 +------------------------------------------------+
 | ATHLE's pick                               (v) |
 | Upper body                                     |
 | Your legs need one more day.                   |
 +------------------------------------------------+
 [ Upper body           ]  [ Legs                ]
 [ Arms, chest, back    ]  [ Rest one more day   ]
 [ Core                 ]  [ Full body           ]
 [ Belly, sides, back   ]  [ A bit of everything ]

 How long?   [ 20 ]  [ 30 ]  [ 60 ]  [ 90 ]  min

 See exercises                                    >
 [                    Start                     ]
```
- The small line is the body part, or a reason if today isn't ideal. The athlete's choice wins, except where pain keeps something out.
- 20 is saved as "time I have today", so the pick then reads "Upper body · 20 min, just today". It appears only after a clean simulation; until then the row starts at 30.
- Opening the page or closing it with X changes nothing (B093). Start saves the choice; a length is remembered only if it was tapped.
- Without any saved strength workout the pick is Full body, unless pain, a game or tiredness forbids it. Today a brand-new athlete can read "upper body not trained in two weeks".

| Reason today | New |
|---|---|
| Legs trained two days ago — one more day to recover | Rest one more day |
| Pain in your knee — it stays out until you say it's gone | Leaves out what hurts |
| Match tomorrow — legs stay fresh | Match tomorrow |
| Hard practice today already loads your legs | Practice was enough for your legs |
| Under 6 h of sleep — no heavy legs today | Too little sleep for heavy legs |
| 34 pushing sets this week, 0 pulling | More pulling, to balance your week |
| 160 push-ups yesterday — upper body gets its rest | 160 push-ups yesterday. Rest your arms |

### 2.8 The live workout

**Rules for every state**
| Rule | Why |
|---|---|
| Reading on top, tapping at the bottom | One hand holds a dumbbell |
| One big button: **Start**, **Done**, **Skip rest** or **Finish** | "Complete set" goes |
| **Swap or skip** left, **Something hurts?** right, above the button, in every state | Never searched, never moved. In the first 3 workouts the right one has two lines: "Something hurts? / Stop and tap here." |
| Small line on top: **Warm-up · 1 of 3**, **Workout · 2 of 5** | "Hip mobility" says nothing to her |
| Undo stands inside the card, top right, 6 seconds | Beside the pain button it breaks into two lines in German (seen, 089) |
| The button rests 1 second after a rest ends (dimmed) and after each saved set (not dimmed) | A late tap on "Skip rest", or a double tap, saves a set nobody did (B078). VoiceOver doesn't announce it |
| Text follows the phone's size. From the first accessibility size: picture 96 pt, steps behind How to do it, the two buttons one below the other, the rest scrolls | Today this screen stops growing at xLarge (code) |
| Done and Something hurts? are visible at every size | |
| Three dots: Add an exercise · All exercises · Use your voice · Weights in kg or lb | Rare things. The bar under the clock opens All exercises too |

**State 1: an exercise without weight, the first time**
```
 (x)                    0:06                   (...)
 ===  ---  ---  |  ---  ---  ---  ---  ---  |  ---
 Warm-up · 1 of 3
 Bodyweight Squat
 +------------------------------------------------+
 |                  [ picture ]                   |
 | 1  Feet shoulder-width apart.                  |
 | 2  Squat down. Heels stay on the floor.        |
 | 3  Stand back up.                              |
 | How to do it                                 > |
 +------------------------------------------------+
 +------------------------------------------------+
 | 8 times                                        |
 | Do it 8 times, then tap Done.                  |
 +------------------------------------------------+
  Swap or skip                  Something hurts?
                                Stop and tap here.
 [                     Done                      ]
```
- **Steps come only from a hand-written short version:** at most 3 steps of 8 words, checked by the content build. Every other exercise shows its one cue and the row **"New to you? See how it works"**. Nothing is shortened by a machine: that would cut the words about the other side in 29 exercises (counted), such as Dead Bug and Side Plank.
- In the first three workouts the engine takes exercises without a short version last.
- A tap anywhere on the picture card opens How to do it (B005). From the second workout with this exercise the steps are gone and the cue stands there.
- The sentence: one set "Do it 8 times, then tap Done." · two sets "Do it 8 times, rest, do it again." · more "Do it 8 times, then rest. 3 sets in all."
- A tap on "8 times" opens the number. Doing fewer is fine and isn't commented.
- First saved set: "First set done · Undo". Later "Saved · Undo".
- More than twice the planned number asks once: "48 instead of 5. Is that right?" [Yes] [Change]. The recording reached 48 without a word.
- "Add weight" never on a warm-up, a stretch or a clock.
- One side at a time: "10 times on each side" / "First one side, then the other. Then tap Done." The exercises whose steps mention another side without being marked for it are checked by hand; until then none of them is anybody's first exercise.

**State 2: several sets**
```
 | 8 times                            Set 2 of 3
 | [====]  [    ]  [    ]
 | 8 at most. Stop when you could still do
 | 3 or 4 more.
```
One mark per set, filled when saved. On the last set the line under it is "Last set. Then: Lat Pulldown."
At starting level the number is a limit ("8 at most"), so number and effort can't contradict each other: whichever comes first ends the set. Somebody who trains regularly may do more reps; the engine uses that.

**The effort line comes from the engine's own field (`item.effort`), never from a fixed sentence.** Only the words change. A test checks that each engine text has a plain version; a missing one shows today's text.

| Kind of work | Line |
|---|---|
| Strength, starting level, easier day, after a break | Stop when you could still do 3 or 4 more. |
| Knows the basics, or under 16 | Stop when you could still do 2 or 3 more. |
| Trains regularly, 16 or 17, and all smaller lifts | Stop when you could still do 2 more. |
| Trains regularly, 18 and older, main lifts | Stop when you could still do 1 or 2 more. |
| Game in two days | Game in two days. Stop when you could still do 3 more. |
| Landing | Land softly. Stand still for 2 seconds. |
| Sprint | Run fast. Stop when you get slower. |
| Quick jumps | Off the ground fast. |
| Fast lift | Lift fast. Stop when it gets slow. |
| Slow lowering | Go down slowly. Falling the last bit is fine. |
| Holding still | Stop when you start to shake or sag. |
| Easing back, days 1 to 3 | Easing back in: Knee. Stop when you could still do 4 or more. |
| Easing back, days 4 to 7 | Easing back in: Knee. Stop when you could still do 3 or 4 more. |
| Easing back, days 8 to 10 | Easing back in: Knee. Weights you know, nothing heavier yet. |

The easing-back lines stand there **from set 1, for everyone**, and never make room for another line.
Main lift with lighter warm-up sets, in set 1 instead of the effort line: "Do 2 lighter sets first. Don't count them." Not while a first weight is being found.

**State 3: an exercise with weight, the first time. Two moments**
```
 FIRST: get it                          THEN: do it
 Workout · 1 of 5                       Workout · 1 of 5
 Goblet Squat                           Goblet Squat
 [ picture ]                            [ picture, small ]
 1  Hold it at your chest.
 2  Squat down. Chest up.               | 10 times          Set 1 of 2 |
 3  Stand back up.                      | Do it 10 times, then rest.    |
 | Find your weight              |      |  ( - )   Weight      ( + )    |
 | Take the lightest dumbbell.   |      |       tap to type             |
 | It should feel easy.          |      |       one dumbbell            |
  Swap or skip   Something hurts?        Swap or skip   Something hurts?
 [            Start             ]       [            Done              ]
```
One screen for everything doesn't fit a small phone: of about 310 pt above the bottom row, the weight card needs about 216 (calculated from the German recording). "Start" is one tap more, once per new exercise with weight.

| Element | Does |
|---|---|
| Weight | Starts empty. ATHLE never names a first number and never compares with others; it doesn't know how strong she is |
| Tap to type | Number pad with OK above it. Picture and bottom row make room, the card stands right above the pad |
| Minus and plus | One step (2.5 kg or 5 lb). Holding them keeps counting |
| Small line | What the number means. New field, by hand, for the 75 exercises with real weight |
| Done without a number | Saves the set. In the rest: "Which weight was it?" [number] · I don't know |
| More than double the last weight | "120 kg instead of 50. Is that right?" [Yes] [Change] |
| "I train regularly" | Only the second moment, title "Your weight" |

| Kind | The number means | Said in the first moment |
|---|---|---|
| One dumbbell or kettlebell | one dumbbell | Take the lightest one. |
| Two dumbbells | each hand | Take the lightest pair. |
| Barbell | bar and plates together | Just the bar first. Ask what it weighs. Too heavy? Swap it. |
| Machine with a pin | the number at the pin | Put the pin at the top. |
| Machine with plates | all plates together | Start without plates. |
| Ball | the ball | Take the lightest one. |

**State 4: somebody who knows the exercise**
```
 | 8 reps · 62.5 kg                   Set 1 of 4
 | [    ]  [    ]  [    ]  [    ]
 | 2.5 kg more. Your last two workouts were steady.
```
Before set 1 one line says why the number is what it is, first that applies:

| Case | Line |
|---|---|
| Pain, easing back, after pain | The lines of 2.0 B |
| Step up | 2.5 kg more. Your last two workouts were steady. |
| Short sleep | Same weight. You slept little lately. |
| Lighter week | A bit less this week, on purpose. |
| After a lighter week | Back to your normal weight. |
| Easier day, or after a break | 60 kg at most. Take less if it feels heavy. |
| Beginner who left the effort question open | Same weight. Tell ATHLE how hard it was, then it can go up. |
| Else | Last time 60 kg × 8 |

If one of the first seven stands there, the last time is shown where the numbers are opened. From set 2 the effort line stands there.

**State 5: rest, same exercise**
```
 | Rest                              Saved · Undo
 |        0:48              ( -15 s )   ( +15 s )
 | How was the weight?
 | [ Too light ]  [ Just right ]  [ Too heavy ]
  Swap or skip                   Something hurts?
 [                  Skip rest                    ]     quiet, not black
```
| Answer | What happens | Line that takes the question's place |
|---|---|---|
| Just right | Same weight. Never asked again for this exercise until the weight goes up | Next: 10 times · 5 kg |
| Too light | One step up | Next: about 7.5 kg. Take the closest one. |
| Too light, but no step is allowed | Stays | Stay with this one today. |
| Too heavy | Two steps down, never below one step | From 10 kg: Next: about 5 kg. Take the closest one. |
| Too heavy, nothing lighter known | Weight stays open | Take a lighter one, or do fewer. |

- Asked after each set but the last, **until she first says "Just right" or "Too heavy"**, also in the next workouts. Otherwise the lightest dumbbell would stay for weeks.
- At most one step up per exercise and workout for the starting level and everyone under 14, two for others.
- **One function decides whether a step is allowed, the same one that sets the next workout's weight:** no step with any open pain, an area easing back in, days after illness, short sleep, a lighter week, first workouts after a break, a tournament close by, or a day the check-in or ATHLE made easier. The voice words "heavier" and "lighter" go through it too; today they have no limit.
- One question per rest. No number yet: only "Which weight was it?". If the clock ends first, the question stays until Done. No answer means the same weight.
- First rest ever: "Catch your breath. The next set comes up by itself."
- New best only against **earlier workouts**, not in the first two workouts with that exercise, never on an area easing back in: "New best: 62.5 kg."
- "Skip rest" stays quiet: the strong button never means less rest.
- Spoken "that was heavy" after a last set belongs to the finished exercise (B079).
- Lock Screen: "Rest 0:48", then "Set 3 of 4 · 8 reps · 60 kg", handed over together at the start of the rest (B086). Never body words.

**State 6: rest between two exercises.** The next exercise already stands above with name and picture (seen, 089). The card adds what is missing today:
```
 | Rest                              Saved · Undo
 |        1:05              ( -15 s )   ( +15 s )
 | You need: pulldown machine
 | You can go there now.
```
Nothing new needed: "You have everything." When the clock ends nothing starts by itself, so a long walk costs nothing. "Swap or skip" already means the next exercise.

**State 7: on the clock, and other kinds**
| Kind | Shows | First-time line | While it runs |
|---|---|---|---|
| Hold | 20 seconds · or "on each side" | Hold until the clock shows 0. | 0:14 · Hold |
| Stretch | 30 seconds | Stay in the stretch until 0. | 0:14 · Stretch |
| Interval | 30 seconds · Round 2 of 6 | Go until the clock shows 0. | 0:14 · Go |
| Distance | 20 metres | Run 20 metres, then tap Done. | none |
| Jumps | 5 jumps | Do 5 jumps, then tap Done. | none |

Start, "Get ready 3", the clock, "Other side 5", second side, buzz, saved by itself. Done earlier saves the seconds really held. A swap ends a running clock first (B076). The verb for a distance belongs to the exercise ("Push the sled 20 metres"). Holds and intervals under a watch or on a locked phone keep their time, as today.

**Swap or skip**
```
 Dumbbell Row

 It's taken. Do it later
 Swap for something else                          >
 It's too hard                                    >
 Skip it today
 ------------------------------------------------
 Something hurts                                  >
```
| Row | What happens |
|---|---|
| It's taken. Do it later | It moves behind the next exercise of the same part: "Dumbbell Row comes later · Undo". Missing for the last one |
| Swap for something else | 2.6. **Also after the first set:** finished sets stay with the old exercise, the new one gets the sets that are left |
| It's too hard | With a weight: "Use less weight". Without one: "Do fewer". Then the easier version if one is noted (41 exercises), then "Something else" |
| Skip it today | "Skipped · Undo". Can be done after all from All exercises (B073) |
| Something hurts | The pain page. Somebody who can't do it because of pain lands in the right place here too |

Coach's workout, one line on top: "You may swap in a coach's workout."

**Three dots.** All exercises: tap to jump there, no dragging. Exercises left out for safety stay in the list with "Left out: Knee". Use your voice: a switch, only when app and phone speak English or German, because only those commands exist: "Say: that was heavy, two more, skip, done." Not allowed: "Allow the microphone in Settings." Speech stays on the phone.

**Leaving**
| State | Text | Buttons |
|---|---|---|
| A set is saved | Stop here? / 3 of 5 exercises done. (only the warm-up: Warm-up done.) | Save what I did · Keep going · Something hurts · Delete workout |
| Nothing done | Nothing done yet. | Keep going · Leave |

- "Delete workout" asks: "Delete it? This can't be undone." [Delete] [Keep it].
- Without a single set nothing is saved, also when everything was skipped (B083).
- Continue brings back the whole list, minus what hurts since (B074). A gap of more than 15 minutes doesn't count as training, also when the app only slept in the background overnight (B080).
- A workout left open during this app update can't bring its list back: "We couldn't bring back the rest. Add what's missing." [All exercises].

**Something hurts?, during a workout**
```
 (x)
 Where does it hurt?
 Not normal sore muscles.

 Head: a knock, or feeling dizzy                  >
 Chest pain, or trouble breathing                 >

 Neck                                             >
 Shoulder                                         >
 Arm / wrist                                      >
 Back                                             >
 ... Stomach / sides · Hip / groin · Thigh / calf
     Knee · Ankle / foot · Somewhere else
```
Same first two rows, same words and same places as navigation-final 2.8. There is no row for a sore chest muscle; the sentence on top answers that.

| Place | Next | Buttons |
|---|---|---|
| Head | Today's text: "Stop training now. A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now." | Pause my training · quiet: Tapped by mistake |
| Chest, breathing | The page When to stop training, emergency button on top | End the workout · quiet: Tapped by mistake |
| Every other place | Today's text: "Stop this exercise. Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away. Today's plan will leave it alone." | Skip this exercise · End the workout · It's fine, keep going |

- "It's fine, keep going" **stays** in this redesign. Whether it is right is a question for the clinician; without it the only way back would be to claim a mistake.
- **After head or chest:** no effort question, no result page, no goal or experience question, no "Next: Thursday". The sets are saved without effort, then the existing help page opens. Today the effort question follows and leads back into the workout (B084).
- After any other pain: the effort question, a result page titled "Saved.", no goal or experience question that day, and "Next" only from the plan rebuilt after the pain.
- Closing with X without choosing: back to the same set, nothing saved.

### 2.9 The end
**Page 1**
```
 How hard was the workout?

 Very easy          I could have done it all again
 Easy               It was light
 Medium             Work, but in control
 Hard               The last ones were hard
 As hard as I can   Nearly nothing left

 Pick a number instead                            >
 [                    Save                      ]
                      Skip
```
- **Nothing is chosen.** Save is grey until something is. On master 6 is chosen before she answers, and the next weights build on it.
- Saved as **2, 3, 5, 7, 9**, because the code treats up to 3 as light, 4 to 6 as solid, from 7 as hard, and 9 and 10 alike. This is on purpose; 10 is in "Pick a number".
- After a run, practice or game the small lines speak about breath: I could chat all the time · Breathing a bit faster · Only short sentences · Only a few words · Nearly nothing left.
- "Pick a number instead" opens 1 to 10 and is remembered.
- With a watch: "Your watch says: medium. How it felt decides." It never picks and never replaces an answer (B088).
- **Skip** saves without effort. A hard leg day without an answer then counts as **hard** for the rest of the legs. Today a missing answer counts as easy (`GymStore` 226), so this must be corrected before Skip ships.
- Rest clock and voice are off on this page (B081).

**Page 2**
```
 Workout done.

 28 min · 5 exercises
 [ body, trained parts lit ]
 Back, chest, shoulders

 Dumbbell Row     7.5 kg     saved for next time
 Lat Pulldown     20 → 22.5 kg

 Next: Thursday, Legs, 25 min

 All sets                                         >
 [                    Done                      ]
```
| Line | When |
|---|---|
| Title | First workout done. · First gym workout done. · Workout done. · stopped early or after pain: Saved. |
| Weights | First time with a weight, more than last time, or a new best. At most three. Never "0 new bests" |
| Trains regularly | One line per main lift: "Bench Press 62.5 kg × 8 · last time 60" |
| Heart | With a watch: "Heart: 132 on average, 168 at the top." |
| Next | From the saved plan, always a weekday. Nothing planned: no line |
| Pain | "Knee stays out until you say it's gone." No praise |
| Easing back in | "Knee: day 3 of 10. No more weight on it yet." |
| Hard legs | "Legs: ready again on Saturday." (exists today) |
| After the first two strength workouts | "Sore muscles tomorrow or the day after are normal. Sharp pain isn't. Then tap Something hurts." |

No points, no confetti, no share prompt. Below it at most **one** question: after the first workout ever the goals (onboarding-final 2.9); for others at most the experience question (adaptation-final 2.7, its words and rules).

### 2.10 The morning check-in

**The first three mornings: 3 pages**
```
 1  Anything wrong today?
    [ follow-up, only if due: How do your legs feel?
      You said yesterday's practice was hard. ]
    Does anything hurt?           Not normal sore muscles.
    [ No ]    [ Yes ]
    Are you sick, or told to rest?
    By a doctor, athletic trainer or coach.
    [ No ]    [ Not sure ]    [ Yes ]
                                              [ Next ]
 2  How did you sleep?
    [ Under 6 h ] [ 6-7 h ] [ 7-8 h ]
    [ 8-9 h ]     [ 9 h + ] [ Not sure ]
    Fill in from Apple Health                      >
    How well?  [ Badly ]  [ OK ]  [ Good ]  [ Great ]
                                              [ Next ]
 3  How do you feel?
    Energy         [ Low ]   [ OK ]        [ Good ]      [ Great ]
    Sore muscles   [ None ]  [ A little ]  [ Sore ]      [ Very sore ]
    Stress         [ Calm ]  [ A bit ]     [ Stressed ]  [ Very stressed ]
                                              [ Save ]
```
| Detail | Rule |
|---|---|
| Page 1 | The page from home-final and onboarding-final. Answered today before a workout: filled in, "Already told · Change" |
| Follow-ups | At most two, on top, each with its reason. They uncover pain, so they stand **before** the pain question. After "Sore and heavy" one line opens: "Does it hurt, or is it tired? If it hurts, tap Yes below." A legs answer removes "Sore muscles" on page 3 |
| Yes to pain | Head and chest rows first, then the places and "How much?", then today's texts. Open pain comes first: Still hurts · Gone |
| Pain and sick | Saved with Next on their page, so closing can't lose them (B065). X with something picked: "Save this first?" [Save] [Don't save] |
| Head | Training pauses at once |
| Nothing chosen before | Also not on mornings 2 and 3 (B068). A tap selects, the button moves on |
| Measured sleep | "7 h 40 min, from Apple Health" instead of the hours |
| Body signs | Two: today's calm sentence over Energy. One: Energy is asked in every flow |
| "What's on today?" | Leaves the questions; Change today and Home's list do it, so a cancelled practice stays cancelled (B059) |
| Large text | Each row becomes a list, one answer per line |

Same stored values as today, other words. The Watch asks the same, also "sick", which it leaves out today.

**From the fourth answered morning:** Home's "Feeling normal today?" with "Normal, no pain, not sick", under today's conditions. "Something's different" opens page 1, then:
```
 What's different?
 Tap what isn't like usual.
 ( Sleep )  ( Energy )  ( Sore muscles )  ( Stress )
   Energy    [ Low ]  [ OK ]  [ Good · your usual ]  [ Great ]
 The rest is saved as your usual.
 [                     Save                     ]
```
A tapped word opens its row; taking it back removes the answer (B070). With any body sign the Energy row is already open, can't be closed, and Save waits for it: "Your heart was a little off its usual. How is your energy?"

**The result**
```
 Go lighter today
 You said you feel low.

 Upper body · 20 min                  (was 30 min)

 [              See exercises                   ]
                     Done
```
First match from the top, so nobody sick reads "You're feeling good" (B067):

| Case | Title | Line |
|---|---|---|
| Head | today's page, unchanged | |
| Sick or told to rest | Rest up | No training until you feel better. Told to rest? Wait until you're cleared. |
| A lot of pain, chest | No training today | home-final 2.3 |
| Pain, workout left | Your workout leaves out what hurts | Stop anything that hurts. |
| Not sure if sick | Light today | Tell a coach, athletic trainer or parent how you feel. |
| Very low | Take it easy today | Short sleep and low energy. (only what was said) |
| Lower | Go lighter today | You feel lower than your usual. (mornings 1 to 3: You said you feel low.) |
| Very sore | Go lighter today | You said you're very sore. |
| Practice, game, rest day | Practice at 4:00 PM · Game day · Rest day | The lines of home-final |
| Nothing changed | Train as planned | Your answers fit the plan. |

The black button is there only if a workout is left. "Was 30 min" only if it changed. In a team: "Eagles U16 sees: Go easy", small, because a coach reads this word and the athlete should know which one. Without a team the word stands on the page with today's answers, which opens from Recovery > Check-in.

### 2.11 How was today?
Every Next saves, closing loses nothing (B061). The day is fixed when the page opens (B057). A practice or game still ahead isn't asked about. Every page except pain has Skip.

**Page A, on every evening with unknown practice days and no known practice or game** (not after "I train on my own")
```
 What did you do today?
 [v] Upper body                                done
 [ ] Practice
 [ ] Game
 [ ] My own workout
 [ ] Nothing, rest day
 [                    Next                      ]
```
What ATHLE knows is already ticked, so a newcomer with a finished workout can still say "practice". "Practice" adds page B, "My own workout" asks only how hard; "Add details" opens Tell ATHLE.

**Page B, one per practice**
```
 How was practice?
 [ Badly ]   [ OK ]   [ Good ]   [ Great ]
 How hard was it?
 Very easy · Easy · Medium · Hard · As hard as I can
 90 min, from your schedule                Change
 [                    Next                      ]
 I didn't go                                 Skip
```
Effort as five rows. No schedule: "How long?" [30] [60] [90] [120 min] · Not sure. Already said on Home: "Hard · Change", and only the rest is open. Sports with two kinds show "On snow · Dry land" on top, nothing chosen.

**Page C, one per game:** "Did you play?" with today's answers, "How did you play?" Badly · OK · Good · Great · My best, "How hard was it?", "Result · Add", then "One thing for next time?" with Skip. Same store as Games, so nobody is asked twice.

**Page D**
```
 How does your body feel?
 Good · Tired · Very tired · Something hurts        (as rows)
 Upper body: medium                          Change
```
A workout whose effort was skipped asks here once: "Upper body: how hard was it?" "Something hurts" opens the pain page; correcting it really removes the first answer (B058). The Watch uses the same four answers, never "Beaten up" (B072).

**The end**
```
 Done for today.
 Tomorrow: Legs, 25 min.
 Add a note for next time                         >
 [                    Done                      ]
```
| Case | Line |
|---|---|
| Tomorrow really got lighter | Tomorrow is lighter now: Legs, 15 min. |
| Very tired on 3 of the last 4 evenings, within one week, and the plan is lighter | You've been very tired for days. Tomorrow is lighter. |
| Harder than usual, from 5 earlier evenings | Harder than your usual. |
| Pain | Today's sentence, unchanged |

- "Add a note" has "What went well?", "One thing for next time?", today's words under "Need ideas?" and "Focus went well 3 times this week" when true.
- Sunday, from the first full week on, above Done: "Next week: [Normal] [Busy at school]".
- The question from a Campus lesson only after 14 days, last, with "Not now".

**A workout from the watch.** Practice and pain are asked in Home's message (home-final 2.6). The rest waits behind "Run · Add details":
```
 Your run · 40 min · 7.2 km
 This was practice                           [ off ]
 How hard was it?         five rows
 What did you train?      only gym: four body parts
 [                    Save                      ]
 Don't count this workout
```
"This was practice" stands on top; on, it closes "What did you train?". A "Workout" without a kind first asks "What did you do?". No distance: "Distance · Add". Two or more parts: "One part much harder?" opens today's question per part; "Add exercises" stays. If pain isn't answered yet, it stands above Save. Not answered at all: it counts with the watch's effort, as today.

### 2.12 Without internet, large text, Watch, five athletes
- **Offline:** training, pain, check-in and evening work and are saved on the phone. Sharing: "You're offline. Try again later."
- **Watch:** same words: Done, Skip rest, Skip it today, five effort words, "Something hurts" with head and chest first, "Back" as in rule C. It keeps today's weights and reps; no first-weight question, no swap: "Swap on your iPhone." The weight rule of 2.0 B travels with the plan. Out of reach of the phone it uses the last plan it got.

| | 13, never trained | 15, invited by a coach | 16, basics | 17, own gym | 21, runner, lifts for years |
|---|---|---|---|---|---|
| Card | Your first workout, 15 min | From your coach, Eagles U16 | Upper body, 30 min | Legs, 60 min | Upper body. Your legs rest after yesterday's run. |
| New exercise | Steps, "8 times" | the same | Steps | "New to you? See how it works" | the same |
| First weight | Lightest, then the question | the same | the same, two steps allowed | Types it | Types it |
| Bench taken | Do it later | the same | Swap, also after set 1 | the same | the same |
| End | Five words | Five words | Five words | Five words, or numbers once chosen | the same |

---

## 3. Change list

Better is seen in tests with people and in automatic tests; no usage numbers leave the phone. **Dominik's branch comes first:** several of these files are changed there. Nothing below is started before that branch is reviewed and merged.

**1. No workout while sick or after a head knock** · all doors, `TrainingGate.swift` (branch), `WorkoutTabView.swift`, `GymSetupView.swift`, `LiveSessionView.swift`, Watch
- Problem: the card says rest, but Gym, After practice, My workouts and others still start a full workout. Evidence: B090, F075, F121; the failing test on the branch returned four full workouts for an ill athlete.
- Who: everyone hurt or ill. Solution: 2.0 A on the branch's gate.
- Text before: "Rest today" beside a Start button. After: "Training is paused until a doctor clears you."
- Effort small on top of the branch, large without it. Risk: one door is forgotten; the check sits where a workout opens.
- Better if: the test passes for every door × head, sick, strong pain, day 1 and 2.

**2. Weights hold while an area eases back in** · `ProgressionEngine.swift`, `LiveSessionView.swift` (branch), `Simulation.swift`
- Problem: from the day after "Gone" a lift could get heavier. Evidence: N6; code `painInArea = PainStore.report() != nil`.
- Who: anyone coming back after pain. Solution: 2.0 B.
- Text before: "Two steady sessions in a row: one step heavier." After: "Easing back in: Knee. 40 kg at most."
- Effort small on top of the branch. Risk: a healthy other side holds too; that is the careful side.
- Better if: the simulator's two athletes whose lifts are due pass, and fail when the rule is removed.

**3. "Back" means the body part** · `DailyLoop.swift` (`PainArea.title`), `MindsetViews.swift`, `DesignV9.swift`, `TrainingBodyView.swift`, `TwinWeekView.swift`, Watch, `l10n/*.json`
- Problem: 2.0 C. Evidence: recording 091, all language files.
- Who: every German and Italian athlete with back pain; Spanish, French, Portuguese and Japanese athletes at the go-back button.
- Text before: "Zurück". After: "Rücken". Effort small. Risk: one list keeps the old key; the test covers all of them.
- Better if: the test over seven languages passes.

**4. Head and chest end the workout honestly** · `LiveSessionView.swift`, Watch
- Problem: after a head knock comes the effort question with a way back (B084); chest pain is treated like a knee (F244).
- Who: the most serious cases. Solution: 2.8, last part.
- Text before: "It's fine, keep going" under chest pain. After: the page When to stop training.
- Effort medium. Risk: someone with a sore chest muscle is stopped; the safer mistake.
- Better if: no path from head or chest shows effort, praise or a next date.

**5. Effort in words, nothing chosen, Skip is honest** · `LiveSessionView.swift`, `MindsetViews.swift`, `WorkoutCheckSheet.swift`, `GymStore.swift`, `SessionLogger.swift`, Watch
- Problem: 6 is saved without an answer, "6 of 10" says nothing to a beginner, and a missing answer makes hard legs count as easy. Evidence: recording, F103, F149, `GymStore` 226.
- Who: all. Solution: 2.9. Text before: "How hard was that? 6". After: "How hard was the workout?" with five rows.
- Effort medium. Risk: old numbers beside new words; history shows the word (1–2, 3–4, 5–6, 7–8, 9–10) with the number small, and editing keeps the exact number until something is tapped.
- Better if: no effort exists that nobody gave.

**6. The effort line keeps its safety content** · `SessionBuilder.swift`, `PainReturn.swift`, `LiveSessionView.swift`
- Problem: "reps left" is trainer language, and one sentence for all would drop the rules for landings, sprints and easing back. Evidence: `SessionBuilder` 836 to 961.
- Who: all. Solution: table in 2.8. Text before: "Light enough for perfect form — stop with 3–4 reps left." After: "8 at most. Stop when you could still do 3 or 4 more."
- Effort small. Risk: a new engine text without a plain version; the test names it.
- Better if: testers answer "When do you stop?" the same way in set 1 and 2.

**7. Steps for whoever never did it** · `LiveSessionView.swift`, `LiveSet.swift`, content (new field, build check)
- Problem: a figure, "5 reps" and "World's Greatest Stretch". Evidence: recordings fresh-en 063, F143.
- Who: beginners. Solution: 2.5 and 2.8, state 1. Text before: "Complete set". After: "Do it 8 times, then tap Done."
- Effort medium to large: short versions for the first weeks' exercises in 7 languages. Risk: more words on the screen; they end after one workout.
- Better if: 8 of 10 testers do the right movement and number.

**8. Two buttons that never move** · `LiveSessionView.swift`, `SessionLogger.swift`
- Problem: swap and skip hide behind three dots, and swapping ends after the first set. Evidence: `swap(to:)`, B073, B075, B076, B082.
- Who: everyone in a full gym. Solution: Swap or skip. Text before: three dots. After: "It's taken. Do it later".
- Effort large: sets, skips and Undo are stored by position in the list, so each entry first needs its own identity. Risk: ticks at the wrong exercise; tests before the screen.
- Better if: "The bench is taken" is solved without help by 8 of 10.

**9. A first weight that is true** · `LiveSessionView.swift`, content (what the number means), `ProgressionEngine.swift`
- Problem: 60 kg takes 24 taps; nobody says whether the number is one dumbbell or both; a beginner stays at the lightest for weeks. Evidence: code.
- Who: beginners and lifters. Solution: 2.8, states 3 and 5. Text before: "Add weight". After: "Take the lightest dumbbell. It should feel easy."
- Effort large. Risk: "Too light" to look strong; one step per exercise, all brakes.
- Better if: every beginner starts light and a true number is saved. A paper test on a small German phone comes before building.

**10. A preview you can start from** · `HomeView.swift`, `PlanViews.swift`, `WorkoutCustomizeViews.swift`, `PlanExplanation.swift`
- Problem: Start stands below all exercises, up to 17 answers in "Why", an edit counts for one day in one place and for good in another. Evidence: recordings, F310, B092.
- Who: all. Solution: 2.3 to 2.6. Text before: "Gym development day". After: "Upper body".
- Effort large. Risk: existing users miss that edits count for today; strip and What's new.
- Better if: preview and workout show the same exercises in every test.

**11. Gym page with a chosen default** · `GymSetupView.swift`, `GymFocus.swift`, `GymStore.swift`
- Problem: opening it changes the plan, "You pick" says the opposite, invented history. Evidence: B093, F092, recording.
- Who: gym athletes. Solution: 2.7. Text before: "upper body not trained in two weeks". After: "A good first gym workout: a bit of everything."
- Effort medium. Risk: 20 minutes needs the simulation. Better if: open and close leaves the plan unchanged.

**12. The end shows what was done** · `LiveSessionView.swift`
- Problem: the result stands under the question, where nobody scrolls. Who: all, most the beginner. Solution: 2.9, page 2.
- Text before: nothing visible. After: "Workout done. Next: Thursday, Legs, 25 min".
- Effort medium. Risk: one page more; it has one button. Better if: testers can say what comes next.

**13. Check-in in three pages** · `CheckInCard.swift`, Watch
- Problem: 8 pages and about 16 taps before 15 minutes of training. Evidence: F055, B065, B067, B068, B070.
- Who: all, most on days 2 to 4. Solution: 2.10. Text before: "You're feeling good — train as planned" to somebody ill. After: "Rest up".
- Effort medium. Risk: a row is missed; then page 3 is split.
- Better if: about 11 taps, and closing never loses pain.

**14. An evening that knows what it asks** · `MindsetViews.swift`, `Mindset.swift`, Watch
- Problem: five pages after practice, and no place for "practice" without a schedule. Evidence: B057, B058, B061, persona walks.
- Who: team athletes. Solution: 2.11. Text before: 18 abstract words. After: "Add a note for next time".
- Effort medium. Risk: fewer notes; they are one tap away. Better if: a practice evening has two pages and a last one.

**15. Workout tab in reading order** · `WorkoutTabView.swift`, `PushUpViews.swift`
- Problem: six things in the card, the week is off the screen. Evidence: demo-workout 001, 002. Who: all. Solution: 2.2, together with Home's card.
- Text before: "Other workouts". After: "Train something else".
- Effort medium. Risk: push-up fans scroll once. Better if: a test finds the same words on Home and here.

**16. Bench press needs a second person** · content, `SessionBuilder.swift`
- Problem: `bench-press` is allowed alone from 14, and its steps say nothing about safety pins or a second person (checked). Who: anyone training alone.
- Solution: first step for everyone, "Set the safety pins, or ask someone to stand behind you."; starting level alone gets dumbbells or push-ups instead.
- Text before: "Lie on the bench, eyes under the bar …". After: the new sentence first.
- Effort small for the text, medium for the rule. Risk: none for the text. Better if: no simulated beginner alone gets a bar over the body.

**What the plan must do, or the screens lie** (engine owner, with simulation): "No equipment" really means none (the recording gave a bike; the correction in content is on the branch and needs a server redeploy) · first three workouts for new athletes at most 5 exercises plus warm-up, 2 sets, nothing explosive, no intervals · 20 minutes, "do it later" and a swap after set 1 keep safety and minutes.

**Order**
| Step | Changes | Owner OK |
|---|---|---|
| 0 | Review and merge the branch with its safety check | Integration as agreed; decision 1 only for stretching |
| 1 | 3, 4 for the head (no way back into the workout), lock of the button, picture opens How to do it, empty workouts | no |
| 1b | 4 for the chest, and no effort question after head or chest | 13, a clinician reads it first |
| 2 | 16 (text now, rule later), 6, then 5 with the leg rule first | 2, 11, 13 for the easing-back lines, 14 for the rule |
| 3 | 7, 12 | 3, 5 |
| 4 | 13, 14 | 6, 7 |
| 5 | 15 with Home, 10, 11 | 8, 9 |
| 6 | 8, then 9 after the paper test | 4, 12 |

Each step ships only with its texts in all seven languages.

---

## 4. Moved functions, old to new

| Today | New place |
|---|---|
| "5 exercises", Preview | See exercises |
| "Why this?", three-sentence reason, "Builds …", load word | One reason on the card; Why this one? |
| Train as planned instead | Why this one? > Do the full version |
| Focus and length on the card | See exercises > Change |
| Week tiles with words | Seven small pictures, line Next, the day page |
| Edit week · Training calendar | Change your week · Calendar |
| Other workouts, Skill plans | Train something else |
| Exercise library | Exercises |
| Your body on this tab | Calendar > Muscles trained; Body |
| New workout, Add with a code, Workouts you changed | My workouts |
| Gym days and length, Back to my first plan | Change your week, last rows |
| Today's skill drills | Row in Home's list; Train something else |
| Push-up card, chart, −10 | Row; chart and −10 behind it |
| Share | Three dots in the preview |
| Card "Your twin shaped this" | Reason line with arrow; Why this one? |
| Sentences per part, quality word, muscle map, easier and harder version | How to do it > More tips |
| "Main lifts stay for four weeks", minutes per part, sets per week | Why this one? > How this works |
| Name field in the editor · Back to the app's version | My workouts · Undo changes |
| Ring for sets | Marks per set |
| Swap, skip, how to do it, pain in the three dots | Bottom row, picture |
| Voice, kg/lb, add, list | Three dots; kg/lb also in Settings |
| "Then: {next exercise}" | Line on the last set |
| Reason for a changed weight | Line before set 1 |
| Lighter warm-up sets | Line in set 1 of a main lift |
| Effort lines for landings, sprints, holds, slow lowering, easing back | Same place, plainer words |
| Effort 1 to 10 | Pick a number instead |
| Heart rate at the end | Page 2 of the end |
| Result under the effort question | Page 2 of the end |
| "What's on today?" in the check-in | Change today; Home's list |
| Follow-up questions with their reason | Top of check-in page 1, still at most two |
| Readiness word (ready, steady, go easy) | Check-in result in a team; page with today's answers |
| Went well, to improve | After a game by itself, else Add a note |
| Evening insights | Last page of the evening; Add a note |
| Form that opens by itself after a watch workout | Home's message, then Add details |

Dragging in the live list doesn't exist today (only in the editor) and isn't added. Nothing is deleted.

---

## 5. Decisions for the owner

All are **NEEDS OWNER OK**.

| # | Decision | Earlier decision | Why it confuses newcomers | I recommend | On a no |
|---|---|---|---|---|---|
| 1 | While sick nothing starts, not even stretching; +10 for push-ups goes from the row | Easy mobility stays open when ill (Workout tab since V6). Same question as navigation-final 7 and S3 on the branch | "Sick / rest" and "I'm ill" act differently today | Yes, with a physician's view | Stretching stays open, everything else is closed. **Full workouts are closed in both cases** |
| 2 | Effort in five words, numbers one tap away | Row 0 to 10, 2026-12-01 | "6 of 10" of what? | Yes | Numbers, nothing chosen |
| 3 | Steps on the first set of a new exercise | "Too busy", 2026-11-29 (how-to behind the figure) | Your own complaint, so look closely: the first exercise goes from 23 to about 42 words, and back to about 15 the next time | Yes | Only the row "New to you? See how it works" |
| 4 | Swap or skip at the bottom; marks instead of the ring | Three dots and ring, 2026-11-29 | Nobody opens a symbol without a word | Yes | In both places; ring stays beside "Set 2 of 3" |
| 5 | Result on its own page after the effort question | Build plan §15: a workout ends with that question | She never sees that it worked | Yes | Result above the question |
| 6 | Check-in in 3 pages. Separate yes or no: "What's on today?" leaves it | One question at a time, 2026-11-28 | 8 pages before 15 minutes of training | Yes to both | Only page 1 joined: 6 or 7 pages |
| 7 | One page per practice, notes behind a row | One question per page, went well and to improve each evening, 2026-11-28 | Five pages at 10 PM | Yes | Two pages per practice, notes stay |
| 8 | Changes count for today, "Keep this workout" is an offer | Plan workouts save, 2026-12-08 | Same button, two meanings | Yes | One sentence at Done: "Saved for every Thursday." |
| 9 | Twin note becomes a line with an arrow | Card in the preview, 2026-12-08 | A second voice explains the same workout | Yes | Card below the exercises |
| 10 | Push-ups below the week; seven small days | 2026-11-29; seven tiles 2026-11-27 | The week is off the screen; one tile is fully visible at a time | Yes | Order stays, chart closed |
| 11 | Effort per body part only on request | Always asked, 2026-11-20 | Reads like "pick one", means "rate all" | Yes | As today |
| 12 | "Too light" may raise a beginner's weight once inside a workout | Engine rule: only after two steady, rated workouts | She stays at the lightest dumbbell for weeks | Yes, after a strength coach has read it with number 14 | The question only lowers, never raises |
| 13 | Pain wording: head and chest rows on top, chest ends the workout, "Tapped by mistake", easing-back lines in plain words, the line about sore muscles, no effort question after head or chest | Pain texts are fixed | Chest is treated like a knee; soreness gets reported as pain | Yes, a clinician reads them first | Only the chest rule and the missing effort question; they matter most |
| 14 | Starting level alone gets no bar over the body | none, engine change | She can't know that this is dangerous alone | Yes, a strength coach reads it | Only the new first step |

"ATHLE's pick" and "Something hurts" on this tab are decided in navigation-final 5 and 13.

**For the clinician, no recommendation from me:** Is "It's fine, keep going" right after pain? How heavy may the first set after pain be? Do ten days fit every place?

**Not touched:** age gate, parental consent, today's pain, head and emergency advice, privacy, prices, free editing, one plan decision, rest never saves a set, no streak, no guilt, no nutrition tracking, V9.

---

## 6. Numbers, old and new

Old from recordings and code on master, new counted on the drawings above. Taps are estimates.

| | Old | New |
|---|---|---|
| Things to tap in the Workout card (demo) | 6 | 2 |
| Longest reason on the card | 28 words | one line, up to 15 |
| Answers in "Why" at first | up to 17 | 3 or 4, and every body reason |
| Start in the preview | below all exercises | always visible |
| Taps to swap before the start | 7 and a scroll | 4 |
| Taps to swap in the workout | 3, only before the first set | 3, always |
| "The bench is taken" | no way after set 1 | 2 |
| Taps to enter 60 kg the first time | 24 | 1, two digits, OK |
| Words on the first exercise | 23 | about 42, 13 of them the steps |
| The same exercise the second time | 23 | about 15 |
| Extra taps per new exercise with weight | 0 | 1, once |
| Answers chosen by the app at the end | 1 | 0 |
| Pages in the first check-in | 8 | 3 |
| Taps in the first check-in | about 16 | about 11 |
| Pages on a practice evening, last one included | 5 | 3 |
| Doors that start a full workout while sick (failing test) | 4 found | 0 |
| Languages with a wrong word for "Back" somewhere | 6 of 6 | 0 |

**Honest points.** The first exercise gets more words, not fewer. The check-in has fewer pages but nearly the same number of answers. The first weighted set is one tap longer.

---

## 7. Before and after, for the sketch: the first set

**Before** (fresh-en 063). Phone frame, light mist. X, 0:08, three dots. Five grey bars. Small "1 of 5 · Hip mobility", large "World's Greatest Stretch". A figure in a twisted lunge, one arm up, below it tiny "Back leg long and strong". A yellow card "5 reps", "Then: Standing Hip Circles", a stepper with a black plus, "Add weight". Far right, grey, "Something hurts?". Black button "Complete set". Three handwritten notes: "Which side?" · "What is a rep?" · "Weight on a stretch?"

**After.** Same frame, same mist, same yellow card: the look stays. Small "Warm-up · 1 of 3", large "Bodyweight Squat". The figure stands upright, right under it three short numbered steps and "How to do it". The yellow card holds only "8 times" and "Do it 8 times, then tap Done." Below on one line two equal quiet buttons: "Swap or skip" and "Something hurts? / Stop and tap here." Black button "Done". One arrow from the button to the word "Done" in the sentence.

Beside it, small, two frames joined by an arrow: "Find your weight / Take the lightest dumbbell." with Start, then "10 times" with the weight field and Done. Caption: "First get it. Then do it."

---

## 8. Small stuff

### What was decided about the objections
| Objection | Answer |
|---|---|
| O1 effort lines | Accepted, in the words of adaptation-final where it has some |
| O2 number against effort | Accepted, solved with "8 at most", because adaptation-final keeps "Stop when …" |
| O3, O4, O5, O6 | Accepted |
| O7 to O22 | Accepted. O20 with "Keep this workout" |
| O23 chest | Accepted, but without a row "Chest muscle": navigation-final decided against it |
| O24 sick | Changed: the block for full workouts is a repair, because the plan's own rule already says so. Only stretching is a new rule |
| O25 to O35, O37 to O63 | Accepted, each at its place. O46, O47 and O61 without a change |
| O27 German button | Accepted: "Geht nicht?" |
| O36 readiness word | Solved here: it stands where a coach sees it, and with today's answers |
| Fifth effort word "Very hard" (merged) | Dropped: onboarding-final says "As hard as I can" |
| B074, B088, own workouts without a check | Solved on the branch; this file only gives them their words |

### Lines for the other files
1. **home-final**, change 7: "Hard" after practice saves 7, not 8; 8 counts as "very hard" in the evening's own table. "Normal" stays 5. The engine owner decides.
2. **home-final and onboarding-final**, leaving a workout: "Save what I did · Keep going · Something hurts · Delete workout", without a set "Keep going · Leave".
3. **home-final**: "3 of 6 exercises done" and the coach's "5 exercises" count the workout part only.
4. **onboarding-final** 2.15: hint 4 isn't needed (Swap or skip is always visible), hint 5 becomes "Find your weight". Hint 6 stays, as the second line of the pain button. 2.9: "Warm-up · 1 of 5" becomes "1 of 3".
5. **adaptation-final** 2.4: at starting level the workout says "8 at most." before "Stop when …". "Why this one?" stays as it is.
6. **The branch**: its page "Not today" takes the words of 2.0 A; "Save without a rating" becomes Skip; its easing-back note takes the words of 2.0 B.

### Details
- The bar under the clock has one piece per exercise and small gaps between the three parts. Weights of the running workout are never compared with other athletes.
- A gym exercise that no longer exists after a content update shows its saved name and no steps.
- "Practice" in German is "Training" for the team's session; ATHLE's is always "Workout". Today some places say "Teamtraining".
- The big numbers ("8 reps · 60 kg") are English in every language today (B085); each becomes a whole translated sentence.
- Reduce Motion: marks fill without movement. A saved set gives a short tap of the phone, the end of a rest a longer one, as today.
- Old names (Other workouts, Edit week, Travel workout) stay as search words.

### Risks
| Risk | Answer |
|---|---|
| Steps, weight and buttons are too much at 320 pt or in German | Paper test on a real small phone before change 9 is built. If it fails, the steps go behind the row |
| "Take the closest one" leads to a heavier dumbbell | The effort line stands there; "Too heavy" goes two steps back |
| "Swap or skip" invites skipping | No comment, no guilt. If testers skip more than they swap, the row moves to the end |
| Three rows on one check-in page | If two of five miss one, page 3 is split |
| Words lose detail for strong athletes | "Pick a number instead" is remembered |

### Test with people
5 aged 13 to 15 (a parent's OK) and 5 aged 17 to 22, in a real gym, a trainer present, one hand holds a bottle. The tester doesn't help. At least four in German.
| Task | Passed |
|---|---|
| "What do you train today, and for how long?" | 9 of 10 within 5 seconds |
| First exercise | Right movement and number, 8 of 10 |
| "When do you stop this set?" | 8 of 10 name the number or the effort, nobody is torn between them |
| First weight | Light, and a true number saved, all beginners |
| "The bench is taken." | Goes on without asking, 8 of 10 |
| "Your back starts to hurt." | First tap right and the right word found, 10 of 10 |
| "You're sick today. Try to start any workout." | Nobody can, everybody can say why |
| "You have to go." | Leaves and knows it is saved, 9 of 10 |
| The older five: 60, 60, 62.5, 62.5 kg | Fewer taps than today, no wrong set |

If a beginner takes too heavy a weight, the test stops and counts as a fault of 2.8. This finds problems; it doesn't prove numbers.

### Tests by machine
Every door × head, sick, "a lot" of pain, day 1, 2 and 3 after illness · knee "Gone": day 1, 3, 4, 10, 11 with a lift due for a step, by plan, own workout, coach's workout, swap, voice, typed number and Watch · "Back" in seven languages in all pain lists · each engine effort text has a plain version · hard legs without an effort answer count as hard · head knock with saved sets: no effort page · swap after set 1, later, Undo: ticks stay at the right exercise · double tap saves one set · update with a changed plan workout · small phone, German, largest text, VoiceOver.

### German, the texts seen most
| English | German |
|---|---|
| See exercises · Why this one? · Do the full version | Übungen ansehen · Warum dieses Workout? · Volle Version machen |
| You need · Not at the gym? 15 min, no equipment · First time in a gym? | Du brauchst · Nicht im Gym? 15 Min., ohne Geräte · Zum ersten Mal im Gym? |
| Warm-up · 1 of 3 / Workout · 2 of 5 | Aufwärmen · 1 von 3 / Workout · 2 von 5 |
| 8 times / Do it 8 times, then tap Done. | 8-mal / Mach es 8-mal, dann tippe auf Fertig. |
| Do it 8 times, rest, do it again. | Mach es 8-mal, Pause, dann nochmal. |
| 10 times on each side / First one side, then the other. | 10-mal pro Seite / Erst die eine Seite, dann die andere. |
| 8 at most. Stop when you could still do 3 or 4 more. | Höchstens 8. Hör auf, wenn du noch 3 oder 4 schaffen würdest. |
| Land softly. Stand still for 2 seconds. · Run fast. Stop when you get slower. | Lande leise. Steh 2 Sekunden still. · Lauf schnell. Hör auf, wenn du langsamer wirst. |
| Lift fast. Stop when it gets slow. · Go down slowly. Falling the last bit is fine. · Stop when you start to shake or sag. | Heb schnell. Hör auf, wenn es langsam wird. · Geh langsam runter. Das letzte Stück darfst du fallen. · Hör auf, wenn du zitterst oder absinkst. |
| Easing back in: Knee. 40 kg at most. Not sure? Take less. | Langsam zurück: Knie. Höchstens 40 kg. Unsicher? Nimm weniger. |
| Same weight as before the pain. Take less if it feels heavy. | Gleiches Gewicht wie vor den Schmerzen. Nimm weniger, wenn es schwer ist. |
| You reported pain, so no more weight today. Stop if it hurts. | Du hast Schmerzen gemeldet, darum heute nicht mehr Gewicht. Hör auf, wenn es wehtut. |
| 2.5 kg more. Your last two workouts were steady. · Last time 60 kg × 8 | 2,5 kg mehr. Deine letzten zwei Workouts liefen gut. · Letztes Mal 60 kg × 8 |
| Do 2 lighter sets first. Don't count them. | Mach zuerst 2 leichtere Sätze. Sie zählen nicht mit. |
| New to you? See how it works · How to do it | Neu für dich? So geht's · So geht's |
| Swap or skip · Something hurts? Stop and tap here. · Done | Geht nicht? · Etwas tut weh? Stopp und hier tippen. · Fertig |
| It's taken. Do it later · Swap for something else · It's too hard · Skip it today | Ist besetzt. Später machen · Gegen etwas anderes tauschen · Ist zu schwer · Heute auslassen |
| Find your weight / Take the lightest dumbbell. It should feel easy. | Finde dein Gewicht / Nimm die leichteste Kurzhantel. Es soll sich leicht anfühlen. |
| one dumbbell · each hand · bar and plates together · the number at the pin | eine Kurzhantel · pro Hand · Stange und Scheiben zusammen · die Zahl am Stift |
| How was the weight? Too light · Just right · Too heavy | Wie war das Gewicht? Zu leicht · Passt · Zu schwer |
| Next: about 7.5 kg. Take the closest one. · Stay with this one today. | Als Nächstes: etwa 7,5 kg. Nimm das nächstliegende. · Bleib heute bei diesem. |
| Rest · Skip rest · Saved · Undo · You can go there now. | Pause · Pause überspringen · Gespeichert · Rückgängig · Du kannst schon hingehen. |
| Round 2 of 6 · Go · Hold · Stretch | Runde 2 von 6 · Los · Halten · Dehnen |
| Stop here? Save what I did · Keep going · Delete workout | Hier aufhören? Speichern und beenden · Weitermachen · Workout löschen |
| Head: a knock, or feeling dizzy · Chest pain, or trouble breathing · Back | Kopf: Stoß oder schwindelig · Schmerzen in der Brust oder Atemnot · Rücken |
| How hard was the workout? Very easy · Easy · Medium · Hard · As hard as I can | Wie anstrengend war das Workout? Sehr leicht · Leicht · Mittel · Hart · So hart es geht |
| Pick a number instead · Skip | Lieber eine Zahl wählen · Überspringen |
| Workout done. / saved for next time | Workout geschafft. / fürs nächste Mal gespeichert |
| ATHLE's pick · Rest one more day | ATHLEs Vorschlag · Noch einen Tag Pause |
| Just for today. Undo · Keep this workout | Nur für heute. Rückgängig · Workout behalten |
| Keep the whole workout like this? ATHLE stops changing its exercises. | Das ganze Workout so behalten? ATHLE ändert die Übungen dann nicht mehr. |
| Anything wrong today? (in the check-in / before a workout) | Erst das Wichtigste / Kurz vor dem Start |
| How did you sleep? Under 6 h · 6-7 h · 7-8 h · 8-9 h · 9 h + · Not sure | Wie hast du geschlafen? Unter 6 Std. · 6–7 · 7–8 · 8–9 · Über 9 Std. · Weiß nicht |
| Badly · OK · Good · Great | Schlecht · Okay · Gut · Super |
| Energy: Low · OK · Good · Great | Energie: Wenig · Okay · Gut · Super |
| Sore muscles: None · A little · Sore · Very sore | Muskelkater: Keiner · Ein bisschen · Deutlich · Stark |
| Stress: Calm · A bit · Stressed · Very stressed | Stress: Ruhig · Ein bisschen · Gestresst · Sehr gestresst |
| What's different? Tap what isn't like usual. The rest is saved as your usual. | Was ist anders? Tippe an, was nicht wie sonst ist. Der Rest wird wie sonst gespeichert. |
| Go lighter today / You said you feel low. | Heute etwas leichter / Du hast gesagt, dass es dir nicht so gut geht. |
| Train as planned / Your answers fit the plan. | Trainiere wie geplant / Deine Antworten passen zum Plan. |
| What did you do today? Practice · Game · My own workout · Nothing, rest day | Was hast du heute gemacht? Training · Spiel · Eigenes Workout · Nichts, Ruhetag |
| How was practice? · I didn't go · How long? | Wie war das Training? · Ich war nicht da · Wie lange? |
| How does your body feel? Good · Tired · Very tired · Something hurts | Wie fühlt sich dein Körper an? Gut · Müde · Sehr müde · Etwas tut weh |
| Done for today. Tomorrow: Legs, 25 min. · Add a note for next time | Fertig für heute. Morgen: Beine, 25 Min. · Notiz fürs nächste Mal |

Pain, illness and easing-back lines need a native speaker and a clinician in every language before they ship. The Spanish, French, Italian, Portuguese and Japanese words in 2.0 C are mine and need a native check too.

END
