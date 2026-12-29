# Canon: the one version the report uses

> **A proposal since 2026-12-29 ([P12](../../DECISIONS.md)).** "This file wins" below applies only inside this design folder, never over CLAUDE.md, DECISIONS or the realignment.

Editor's decisions of 2026-12-22 over the six final designs (home, navigation, onboarding, adaptation, workout, twin-campus-me), `verify.json`, `bugs.json`, `findings-index.md` and `dominik-overlap.md`.
**Where a design file says something else, this file wins.** The design files stay the source for detail (all card texts, all lesson sentences, German).
Compared code: master `a17ef04`; Dominik's branch `claude/vigilant-hypatia-r1rwtg` at `91f6a47` (its newest commit on 2026-12-22, checked on GitHub).
Marks: *seen* = on a recorded screen · *run* = executed · *code* = read only · *counted* = by script · *estimate* = not measured. Nothing here was built or tested with athletes.

---

## 0. Conflicts decided once

| # | Conflict | Files | Decision | Reason |
|---|---|---|---|---|
| 1 | Recovery percent: small beside the word for everyone, or not | navigation 2.1, adaptation 2.2, twin 2.2 against overlap D1 | **Short: words only on Body. Full: every number beside its word (Low · 11 %, A lot · 7.4, Legs 3 · Core 1 · Upper body 1). The Recovery page always shows the percent, small, after the word.** | One rule instead of one exception, and it matches what D1 already recommends to Jacob |
| 2 | Recovery words: low/moderate/recovered, Good/OK/Low, below/around/above | home, navigation, branch | **Good · OK · Low** (bands unchanged: 67, 34) | "OK" is right for an ordinary morning, which the formula puts at 66 % (checked: `BodyScores.recovery`, 1/(1+e^-0.66)) |
| 3 | Line "Several readings are a little off today" when nothing is off | adaptation 2.3 | **Deleted. Nothing off = "Everything is about as usual."** | Wrong as written: with nothing off the value is 51 % or more (calculated), and an exactly usual morning is OK. Such a morning would read "a little off" |
| 4 | "Never Good when you feel worse" | twin 2.3, D1 | **In.** Check-in clearly below the own usual (the code's own line, -0.3) = OK at most, and the sentence starts with the athlete's answer: "You feel lower than usual." On Home the word stands only after the check-in | Dominik's run: 68 % "Recovered" after 3 h less sleep and feeling awful |
| 5 | Place of "Something hurts" on Body | navigation: third row; twin: under the figure | **Directly under the figure** | On a small phone the row would be under the tab bar |
| 6 | A line above the figure | navigation: none; twin: one | **One, only when true, safety first** | Otherwise "Low" stands beside an unchanged workout without a word |
| 7 | Switch for numbers | navigation "No switch"; adaptation "Detail" | **Detail: Short / Full**, last row of Body and in Settings | Full keeps V10 alive for whoever wants it |
| 8 | "Back": two or three English texts, which translation | home, workout, twin | **Three English texts: `Back` (body part), `Go back` (button), `From behind` (figure).** es Volver · it Indietro · pt Voltar · fr Retour · ja 戻る · de Zurück | A forgotten place then shows the body part on a button, never "go back" in the pain list. Checked: 8 uses in 7 Swift files, plus one UI test |
| 9 | Weight on days 1 to 3 after pain | workout: filled in, "40 kg at most"; twin: empty, "Take less today" | **Field empty. "Easing back in: Knee. 40 kg at most. Not sure? Take less."** Days 4 to 10 filled, never above last time | A filled field reads like a recommendation; "take less" would be a medical instruction nobody has checked |
| 10 | Day 11 after pain | twin: "Back to your normal weight."; workout and branch: earned anew | **Workout and branch.** "Same weight as before the pain. Take less if it feels heavy." Steady workouts from before the pain don't count | Built on the branch (`PainProgression`), safer |
| 11 | Sleep limits | adaptation: every workout; twin: only ATHLE's gym pick | **Twin.** | Checked: under 6 h and under 7 h exist only in `GymFocus` 285 and 371 (watch-measured sleep); elsewhere two short nights in three take 5 minutes off (`WorkoutEngine` 639, 1060) |
| 12 | One-tap "Hard" after practice | home: 8; workout: 7 | **7. "Normal" 5** | 7 is "hard", 8 already "very hard" in the evening's own table (`Mindset.hardness`). On the branch the tap already counts as hard (N4) |
| 13 | Effort words | onboarding "As hard as I can", merged "Very hard" | **Very easy · Easy · Medium · Hard · As hard as I can** = 2, 3, 5, 7, 9 | Fits the code's lines: up to 3 light, from 7 hard |
| 14 | Setup question about strength | branch: "How long have you been lifting?" with "Not sure", stays as a card on Home; onboarding: three rows, no "Not sure" | **"How long have you done strength training?", three rows, small link "Not sure" = starting level. Later question only after a finished workout, never as a card on Home** | "Lifting" is gym talk; his stored "not sure" is honest and already built |
| 15 | Bike and rower | onboarding: app rule first, content tag later; branch: tag now | **Branch.** Unknown tags count as "not available" in old builds, on purpose | Nobody without a machine gets one; the price is that gym members on old builds lose the bike until they update |
| 16 | Leaving a workout | onboarding, home, workout | **Workout:** Save what I did · Keep going · Something hurts · Delete workout; without a set Keep going · Leave | Pain needs a door there too |
| 17 | Counting | "Warm-up · 1 of 5" against "1 of 3" | **Per part.** "5 exercises" counts the middle part only, everywhere | |
| 18 | Settings | navigation: "Weight", 16 rows; twin: "Units", 11 rows | **Twin** | "Weight" reads like body weight |
| 19 | Week page text | "ATHLE moves what fits" / "moves your workouts" | **"Your next 7 days. Change a day. ATHLE moves your workouts."** | |
| 20 | "Not sure" if sick | "Tell an adult…", 18+ version, one text | **One text: "Tell a coach, athletic trainer or parent how you feel."** Needs the clinician | |
| 21 | Title of the safety page in German | "Ist heute etwas nicht okay?" | **"Kurz vor dem Start"**; in the check-in "Erst das Wichtigste" | Yes and No got mixed up |
| 22 | German for Something hurts | "Tut was weh?" in one hint | **"Etwas tut weh"** everywhere, in the workout "Etwas tut weh? Stopp und hier tippen." | One wording |
| 23 | "Low 11 %" and an unrated day | "unrated counts as medium" | **If half or more of today's minutes were never rated, Trained today shows the minutes ("45 min"), no word and no number, also in Full** | D2, no invented effort |
| 24 | Improvements tile | branch: only improvements; designs: row "What changed" | **Row "What changed"; the branch's fix is right until then** | |
| 25 | Quick changes | branch D6: six controls inside Tell; ours: sheet "Change today" | **Change today, with Tell ATHLE as its row "Something else"** | Build one, not two |

---

## 1. Glossary

**A = now** · **B = only when its page is rebuilt or touched** · **T = only after the name test** (16 people from 13 to 20, half in German; navigation-final section 8). Old names stay search words forever. "Twin" stays in code, links and saved data. Legal texts keep the old word until a lawyer has read the new one.

| Today | New | German | When |
|---|---|---|---|
| Twin (tab) | **Body**, line "How you're doing today" | Körper, So geht's dir heute | **T.** Fails: stays Twin with one figure as icon |
| your twin learns, shaped, sees | **ATHLE** learned, changed, noticed | ATHLE … | with Body |
| Campus | **Campus**, line "Short lessons". "Learn" only if Campus fails the test and Learn passes | Campus, Kurze Lektionen | A for the line, **T** for the name |
| Strain | **Trained today:** A little · Medium · A lot · Very much | Heute trainiert: Wenig · Mittel · Viel · Sehr viel | **T** (7 of 8 must read it as "already done") |
| Muscle readiness 1 to 4 | **Muscles:** Ready · Almost ready · Tired · Very tired | Muskeln: Erholt · Fast erholt · Müde · Sehr müde | B |
| Recovery: Recovered, Moderate, Low; Take it easy, A bit tired | **Recovery:** Good · OK · Low | Erholung: Gut · OK · Niedrig | B, everywhere in one build |
| HRV | **HRV**, with one line | HRV | A for the line |
| Check-in | **Check-in**, page title "How are you today?" | Check-in, Wie geht's dir heute? | B |
| Normal day (chip) | gone; button **Change today** | Heute ändern | B |
| Pain reported | **Still hurts: Knee** | Tut noch weh: Knie | clinician |
| Edit week | **Change your week** | Woche ändern | B |
| Practice schedule, My schedule | **Practice days** | Teamtraining | B |
| Training calendar | **Calendar** | Kalender | B |
| Other workouts | **Train something else** | Etwas anderes trainieren | B |
| Exercise library | **Exercises** | Übungen | B |
| Mobility & movement prep | **Stretching**; after illness and on game days **Easy movement** | Dehnen; Leichte Bewegung | B |
| Travel workout | **No equipment** | Ohne Geräte | B |
| Gym development day, Aerobic intervals | the focus (**Upper body**), **Intervals** | Oberkörper, Intervalle | B |
| Preview, View workout | **See exercises** | Übungen ansehen | A |
| Why this plan? | **Why this one?** | Warum dieses Workout? | B |
| Train as planned instead | **Do the full version** | Volle Version machen | B |
| Movement prep, Main strength, Trunk & resilience | **Warm-up**, **Workout**, **Cool-down** | Aufwärmen, Workout, Ausklang | B |
| Anchor lift | **Main lift** | Hauptübung | B |
| 3–4 reps left | **Stop when you could still do 3 or 4 more.** | Hör auf, wenn du noch 3 oder 4 schaffen würdest. | A |
| Complete set, Log set | **Done** | Fertig | A |
| You pick (German "Du wählst") | **ATHLE's pick** | ATHLEs Vorschlag | A |
| Talk to ATHLE (Twin) | **Tell ATHLE** | ATHLE erzählen | A |
| Talk to ATHLE (workout microphone) | **Use your voice** | Stimme benutzen | A |
| Extra information | **What ATHLE knows about you** | Was ATHLE über dich weiß | with Body |
| Improvements, Every change, How are you performing/changing | **What changed** | Was sich verändert hat | with Body |
| Evidence | **How ATHLE knows this** | Woher ATHLE das weiß | B |
| Grey explanations, All details | **How this works** (closed row) | So funktioniert das | B |
| Recovery, Mental (Campus areas) | **Sleep & recovery**, **Mind** | Schlaf & Erholung, Mental | B |
| Read recommended | **Picked for you**; day 1 **Start here** | Für dich ausgesucht; Fang hier an | B |
| Pathways, Mental skills | **Step by step**, **Mind exercises** | Schritt für Schritt, Mentaltraining | B |
| Briefing | **Long read** | Langer Text | B |
| What you've told Campus | **About you** | Über dich | B |
| Safety Center | **Safety & help** | Sicherheit & Hilfe | B |
| Development Goals | **Goals** | Ziele | B |
| Training experience | **Gym experience** | Erfahrung im Gym | B |
| Apple Health (row) | **Watch & Health** | Uhr & Health | B |
| Parent summary, Coach mode | **For parents**, **I'm a coach** | Für Eltern, Ich bin Coach | B |
| Weight kg/lb | **Units** | Einheiten | B |
| Performances, Tests | **Records and tests** | Rekorde und Tests | B |
| Your chance 50 % | **How do you see it?** in words | Wie schätzt du es ein? | B |
| Lean my training this way | **Train for this** | Dafür trainieren | B |
| A bit tired (coach's page) | **Steady** (Ready · Steady · Go easy) | Bereit · Normal · Ruhig angehen | A |

**Left alone:** Home, Workout, Push-ups, Skill plans, Emergency card, Equipment, My team, My workouts, Season review, Help, Settings.
**One word per thing:** ATHLE's session is a *workout*, the team's is *practice* (German: Workout, Training). Game, race, meet and match follow the sport.
**Never in a text visible at once:** anchor, primer, conditioning, volume, load, session, exposure, readiness, strain, trunk, movement prep, programmed, baseline, evidence, all-out.
In this report the new names are used from here on; until the test, the tab is called Twin in the app.

---

## 2. From the first opening to the first finished workout

**7 pages to the plan, an 8th before training.** Rules: a tap selects, the button moves on; nothing is preselected; every answer is saved at once; the bar counts five questions; nothing opens over these pages. Exercises, days and minutes are examples; the app shows the saved plan.

**Page 1, Welcome** · one still lemon card, no turning looks, no terms yet
```copy p1
ATHLE
Example
Today · 30 min
Upper body
Game on Friday, legs rest
Know what to train today.
Made for your sport and your next game.
[Get started]
I already have an account
I have a team code
```
**Page 2, Birthday** · number entry in the order of the phone's region. Terms line only from 13; under 16 in the EU, EEA and Switzerland only the two links and one more line: "You can start now. Your training stays on this phone unless a parent says yes." Under 13: today's hard stop.
```copy p2
When's your birthday?
We use it to set safe training for your age.
[Month] [Day] [Year]
March 4, 2010 · 16 years old
[Continue]
General training information, not medical advice. Talk to your coach or athletic trainer before changing how you train. Stop and tell an adult if something hurts.
By continuing you agree to the Terms of Use and the Privacy Policy.
```
**Page 3, Sport** · eight tiles, search, full list. After the tap the tiles fold and the position chips appear (17 of 60 sports).
```copy p3
What's your sport?
[Search 60 sports]
[Soccer] [Football] [Basketball] [Volleyball] [Track & Field] [Swimming] [Tennis] [Baseball]
All sports
[Continue]
Soccer · Change
Your position (optional)
[Goalkeeper] [Defender] [Midfielder] [Forward]
```
**Page 4, Strength experience** · "Not sure" is a small link and starts like "new". Under 14 every answer trains at the starting level (decision 5).
```copy p4
How long have you done strength training?
It sets how much you start with.
[I'm new to it · Less than 6 months]
[I know the basics · 6 months to 2 years]
[I train regularly · More than 2 years]
Not sure
[Continue]
```
**Page 5, Place** · "At home" and "No equipment" open one optional row "Got any of these?"; the full list is one tap away.
```copy p5
Where can you do strength training?
[In a gym · Weights and machines]
[At home · With what I have there]
[No equipment · Just my body]
[Continue]
```
**Page 6, Week** · the game row slides in after the days. Individual sports read "Which days do you train for your sport?"
```copy p6
When do you practice?
Your workouts go around it.
[Mon] [Tue] [Wed] [Thu] [Fri] [Sat] [Sun]
Today
[No fixed days]
Game today or tomorrow?
[No] [Today] [Tomorrow]
[Build my plan]
```
**Page 7, Your first workout** · before it a thin bar "Building your plan", only as long as the work takes, no percent.
```copy p7
Your first workout
Full body · 15 min
Right here, no equipment. It starts light.
Bodyweight Squat · 2 x 8
Push-Up · 2 x 8
Glute Bridge · 2 x 8
2 more
At the gym right now? 30 min
[Start]
Look around first
```
| Day | Title | Line | Button · link |
|---|---|---|---|
| Practice, nothing after it | Practice today | Practice is your training today. First workout: Thursday. | Easy movement · 12 min · Go to Home |
| Practice, workout after it (never for "new") | Upper body | 16 min. Do it after practice. | Start · Look around first |
| Game today | Game day | Save your energy. First workout: Thursday. | Easy movement · 10 min · Go to Home |
| Game tomorrow | Game tomorrow | Just a little today. First workout: Sunday. | Easy movement · 12 min · Go to Home |
| 21:00 to 4:59 | You're all set | First workout: Tuesday, full body. | Go to Home |
| Offline | Your first workout | You're offline. This one works anyway. | Start · Look around first |

"I train regularly" sees 30 min in the own place first ("Built for your sport, with your equipment."), row "Not there right now? 15 min, no equipment".

**Page 8, before every workout without a check-in that day**, from every door, also on the Watch. Nothing preselected, can't be skipped.
```copy p8
Anything wrong today?
Does anything hurt?
Not normal sore muscles.
[No] [Yes]
Are you sick, or told to rest?
By a doctor, athletic trainer or coach.
[No] [Not sure] [Yes]
[Go to workout]
```
Hurts → where, how much, Save → page 7 again with "We changed it. It leaves out what hurts." · Head → head injury page, paused · Sick → Home "Rest up" · Not sure → light only and "Tell a coach, athletic trainer or parent how you feel."

**The first exercise** · standing, counted, both sides at once
```copy live1
Warm-up · 1 of 3
Bodyweight Squat
1 Feet shoulder-width apart.
2 Squat down. Heels stay on the floor.
3 Stand back up.
How to do it
8 times
Do it 8 times, then tap Done.
Swap or skip
Something hurts?
Stop and tap here.
[Done]
```
Then "First set done · Undo", later "Saved · Undo". First rest: "Catch your breath. The next set comes up by itself."

**The end, page 1**
```copy end1
How hard was the workout?
Very easy · I could have done it all again
Easy · It was light
Medium · Work, but in control
Hard · The last ones were hard
As hard as I can · Nearly nothing left
Pick a number instead
[Save]
Skip
```
**The end, page 2**
```copy end2
First workout done.
15 min · 5 exercises
Next: Thursday, 30 min.
What do you want to get better at? Pick up to 3.
[Faster] [Stronger] [Jump higher] [Last longer] [Move better] [Sport skills]
[Save]
Not now
```
After easy movement: "Done. / 12 min. First workout: Thursday." and the same question.

**Asked later, one uninvited thing a day** (health, pain and a parent's answer always first)
| When | Text | Buttons |
|---|---|---|
| Day 1, after the first finished session | Want a check-in reminder at 7:15 AM? · joined a team today instead: Get a message when your coach sends something? | Yes · Change the time · No thanks |
| Day 2, inside the sleep question | Fill in from Apple Health | opens Apple's page |
| Day 2, after the check-in | Is your season on right now? Your workouts stay short until ATHLE knows. | Answer · Not now |
| Day 3 | 3 questions about you · 1 min | a row in Today |
| From day 4, nothing connected | Do you wear a watch, band or ring? Your sleep can fill in by itself. | Connect · Not now |
| From day 5, after 2 workouts or 3 check-ins | Save your progress. New phone? Your plan and workouts come back. | Sign in · Not now |

**Other ways in.** Returning: "Welcome back / Sign in the way you did before." [Sign in with Apple] [Sign in with Google], then Home, 2 pages; a failed restore never leads into setup: "We couldn't load your training yet." [Try again] [Go back]. Invited: 8 pages, 9 with a typed code; the join page stands before page 7. Under 16 in the EU, EEA, Switzerland: the same 7 pages, the parent is asked when something would leave the phone. Full texts: onboarding-final 2.11 to 2.13; consent page: section 3.6.

---

## 3. Final skeletons

On all four tabs: round button (Me) · page name · status chip only when the day isn't normal (Sick, Travel, Holiday, Paused) · magnifier over the tab. Bar on solid ground with words: **Home · Body · Campus · Workout** (T: Twin until the test).

### 3.1 Home
One page, one card, two buttons, the day, Next, at most one message.
Day 1:
```copy home1
Home
Tue, Dec 22 · Hi Maya
Your first workout
Full body, 15 min. No equipment. It starts light.
[Start]
See exercises
[Something hurts] [Change today]
Next
Tomorrow · Practice
Next game · Add
```
A normal day:
```copy home2
Home
Mon, Dec 21 · Hi Maya
Upper body
16 min. Do it after practice.
[Start]
See exercises
[Something hurts] [Change today]
Today
Check-in · Change
Practice · Add time
How was today? · Tonight
Slept 7 to 8 h
Next
Tomorrow · Rest day
Next game · Sat
```
Which card wins, from the top: paused (status or head in today's report) → night → sick → a lot of pain or chest pain → workout left open (checked against pain) → can't train, travel, holiday → game soon or on → game over, not rated → practice soon or on → check-in due → game later → practice ahead → practice over → easy days or no workout because of pain → coach's workout → ATHLE's workout → evening question → done → rest day. One value holds title, line, button text and action together, so a dead button can't be built again.

| Moment | Title | Line | Button · link |
|---|---|---|---|
| Check-in due | How are you today? | A few quick questions. Then your training fits you. | Check in · Skip for now |
| Usual day known | Feeling normal today? | Only if nothing hurts and you're not sick. | Normal, no pain, not sick · Something's different |
| Workout with a reason | Upper body | 30 min. Your legs are tired, so they rest. | Start · See exercises |
| Coach's workout | Speed and core | From your coach, Eagles U16. 5 exercises, about 15 min. | Start · See exercises |
| Left open | Finish your workout | Upper body, 3 of 6 exercises done. | Continue · End it here |
| Practice over | How was practice? | One tap, so your plan knows. | Normal · Hard · Didn't go · Not yet |
| Game later | Game at 3:00 PM | No workout today. Save your energy. | Get ready, 2 min |
| Evening | How was today? | A few quick questions. Tomorrow's plan uses them. | Answer · Not tonight |
| Done | Done for today | Tomorrow: Practice. | See what you trained |
| Rest day | Rest day | Nothing to do. Rest is part of training. | Want to move a little? |
| Sick | Rest up | No training until you feel better. Told to rest? Wait until you're cleared. | I feel better · When to get help |
| Head | Training is paused | Until a doctor clears you. | What to do now |
| A lot of pain | No training today | You reported a lot of pain. Tell a coach, athletic trainer or parent. | When to get help |
| Chest pain | No training today | Chest pain needs checking. Tell an adult now. | When to get help |
| Pain, workout left | Upper body | 20 min. It leaves out what hurts. | Start · See exercises |

All other cards and the 21 reason lines: home-final 2.3. Until the 3-page check-in ships the line is "8 short questions. Then your training fits you."
Above the card with pain: **Still hurts: Knee** · Update → [Still hurts] [Gone], "Gone means no pain at all, not just better."

**Change today**
```copy change
What's different today?
Can't train today
Less time today · [20 min] [30 min]
Practice or game is different
I already trained
I'm sick
Travel or holiday
Something else
Another day
```
"20 min" appears only after a clean simulation; until then the row starts at 30.

**Something hurts** (one page for Home, Body, Workout, Safety & help, search, Tell ATHLE; the workout has the same list and its own ending)
```copy pain
Where does it hurt?
Not normal sore muscles.
Head: a knock, or feeling dizzy
Chest pain, or trouble breathing
[Neck] [Shoulder] [Arm / wrist] [Back] [Stomach / sides] [Hip / groin] [Thigh / calf] [Knee] [Ankle / foot] [Somewhere else]
How much?
[A little] [Quite a bit] [A lot]
Your team can't see this. Tell your coach yourself.
[Save]
```
With sharing on: "Eagles U16 staff can see where it hurts and how much. Tell them yourself too." No team: no line. A second report is added, never replaces. After Save: "Saved. Today's workout leaves out what hurts. Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away." [OK] · When to get help. Head: today's stop text with [Pause my training] and, quiet, "Tapped by mistake". Chest: the existing page When to stop training, emergency button on top.

### 3.2 Workout
```copy workout
Workout
Upper body
30 min. Your legs rest after yesterday's run.
[Start]
See exercises
[Something hurts] [Change today]
This week · Calendar
M T W T F S S
21 22 23 24 25 26 27
Next: Wed · Practice
Change your week
Train something else
My workouts
Exercises
Push-ups · 60 today · [+10]
```
Same card, decision and words as Home. Train something else: Gym · After practice · Stretching · No equipment · Skill plans · Make your own workout.

**See exercises** · Start is pinned
```copy preview
Upper body
30 min · 5 exercises · Change
Easier today, you slept less than usual.
Why this one?
You need
Dumbbells · Bench · Pulldown machine
First time in a gym? · 1 min
Not at the gym? 15 min, no equipment
Warm-up · 3 exercises
Workout
Dumbbell Row · 3 sets of 8 · last time 7.5 kg
Push-Up · 3 sets of 8
Cool-down · 1 exercise
3 sets of 8: do it 8 times, rest, 3 times in all.
Edit exercises
[Start]
```
**Why this one?** Pain first, whole, today's text. Then Why today (every reason from the body, others up to three lines) · What it trains · Your goal · How hard · **How this works** (closed) · Do the full version · [OK].
An edit counts for today. Strip: "Dumbbell Row → Band Row. Just for today. · Undo · Keep this workout".
**What do you want to train?** ATHLE's pick is chosen; Upper body, Legs, Core, Full body; How long? 30 · 60 · 90 (20 after the simulation). Opening or closing the page changes nothing.

### 3.3 Live workout
Same places in every state: reading on top; **Swap or skip** left and **Something hurts?** right; one big button **Start**, **Done**, **Skip rest** (quiet) or **Finish**. German for Swap or skip: "Geht nicht?".

| State | Card |
|---|---|
| Several sets | 8 times · Set 2 of 3 / 8 at most. Stop when you could still do 3 or 4 more. |
| New exercise with weight, first | Find your weight / Take the lightest dumbbell. It should feel easy. [Start] |
| then | 10 times · Set 1 of 2 / Weight, "tap to type", "one dumbbell" [Done] |
| Known exercise | 8 reps · 62.5 kg · Set 1 of 4 / Last time 60 kg × 8, or the reason: 2.5 kg more. Your last two workouts were steady. |
| Rest | Rest 0:48 · -15 s · +15 s / How was the weight? Too light · Just right · Too heavy |
| Between exercises | You need: pulldown machine / You can go there now. |
| Clock | 20 seconds / Hold until the clock shows 0. (stretch: Stay in the stretch until 0. · interval: Go until the clock shows 0.) |
| Last set | Last set. Then: Lat Pulldown. |

**Swap or skip:** It's taken. Do it later · Swap for something else · It's too hard · Skip it today · Something hurts. Works also after the first set.
**Effort line** comes from the engine's own field, only in plain words: starting level, easier day or after a break "3 or 4 more"; knows the basics or under 16 "2 or 3 more"; trains regularly 16 or 17 "2 more"; 18 and older, main lifts "1 or 2 more". Landings, sprints and fast lifts keep their own lines.
**Easing back after pain**
| Days since "Gone" | Weight field | Line |
|---|---|---|
| 1 to 3 | empty | Easing back in: Knee. 40 kg at most. Not sure? Take less. |
| 4 to 10 | last time's, never more | Easing back in: Knee. 40 kg at most. |
| From 11 | last time's | Same weight as before the pain. Take less if it feels heavy. |
| After two new steady workouts | one step up possible | 2.5 kg more. Your last two workouts were steady. |

No "Too light", no "New best", no voice "heavier" there. A higher typed number asks once: "Your knee is still easing back in. Last time: 40 kg." [Stay at 40 kg] [Use 45 kg].
**End, later workouts:** page 1 as in section 2, page 2 "Workout done. / 28 min · 5 exercises / Back, chest, shoulders / Dumbbell Row 7.5 kg, saved for next time / Next: Thursday, Legs, 25 min / All sets / [Done]". After head or chest pain: no effort question, no result, no next date.

**Check-in, 3 pages:** 1 Anything wrong today? (page 8, plus a due follow-up on top) · 2 How did you sleep? Under 6 h, 6-7 h, 7-8 h, 8-9 h, 9 h +, Not sure; How well? Badly, OK, Good, Great · 3 How do you feel? Energy, Sore muscles, Stress in rows of words. Nothing preset. Result: "Go lighter today / You said you feel low. / Upper body · 20 min (was 30 min) / [See exercises] Done". Sick never reads "You're feeling good".
**Evening, practice day 3 pages:** What did you do today? only when ATHLE can't know · How was practice? + How hard was it? on one page · How does your body feel? Good, Tired, Very tired, Something hurts · "Done for today. / Tomorrow: Legs, 25 min. / Add a note for next time".

### 3.4 Body
```copy body
Body
How you're doing today
Easier today, you slept less than usual.
Sleep · 6 h 10 min · short for you
Recovery · Low
Muscles · Legs tired
Trained today · A lot
Something hurts
Sleep, 7 nights
HRV
Strength
What changed · Squat +5 kg
What ATHLE knows about you · 1 new
Tell ATHLE · "Practice was hard, legs heavy"
Detail · [Short] [Full]
Full shows numbers and explanations right away.
```
First days:
```copy body1
Body
How you're doing today
Sleep · After your first check-in
Recovery · After a week of full check-ins
Muscles · After your first workout
Something hurts
[Start your first workout]
Tell ATHLE · "I have practice on Tuesdays"
```
Line on top, safety first: paused → chest pain → a lot of pain → other pain → pain that came back (today's card, whole) → sick → easing back ("Knee: day 2 of 10 back. Light work only.") → flat for days → Home's reason word for word → "Your recovery is low, but you said you feel normal. Today stays as planned." → nothing. Paused or sick: no recovery word.
**Recovery page:** Low · 11 % / How rested you are this morning, compared with your normal. / the strongest reading that is off, then "Other readings are off too.", or "Everything is about as usual." / chart / HRV, resting heart rate, check-in as rows / How this works: "From 67 % it says Good, from 34 % OK, below that Low. An ordinary morning is about 66 %. HRV counts most, then your check-in, then resting heart rate and sleep. Recovery alone never decides your workout."
**Trained today page:** "How much you've trained today. There is no target." The line "up 40 % on your four-week average" goes (rule A28); instead "This week 4 h 10 min. A usual week for you is about 3 h.", once known.
**Muscles page:** Tired · Ready on Sunday; Ready; Almost ready · Ready tomorrow; full week: Enough this week; nothing logged for two weeks: Nothing logged lately. Row "See your week on the body".
**What changed:** Strength · Training · Sleep & heart · Mind; + Add. **What ATHLE knows about you:** "Only you see this page." first; three lines and Show all; Almost there; Not right?; How this works holds hidden lines and delete.

### 3.5 Campus
```copy campus
Campus
Short lessons
Picked for you
When do you actually get fitter?
Not while you train.
[Read, 2 min]
Review, 3 questions
[Training · 3 read] [Sleep & recovery] [Mind] [Soccer]
More
Nutrition lessons come later.
```
More: Step by step · Long reads · Mind exercises · About you. The card is the only colour. After the first lesson: "Done for today / Next: How much sleep do you need?" and the link "Read one more". Pain, sick or paused: no coloured card, a quiet link.
**A lesson:** title as a question → first sentence is the answer → short paragraph → picture → one question with reasons → safety text, whole and open → "Read the rest · 4 min" (closed; open in Full) → [Done] in the page, never pinned. First five and all 91 titles: twin-campus-me-final 2.7 and 2.8. The sentences are drafts; about 60 of 91 were not compared with their lesson.
**Long reads** start with "This week", three steps, the help line always open, [Got it], "Read it all · 10 min".

### 3.6 Me, Games, My team, Pro
```copy me
Maya
Soccer · Midfielder · In season
20 days in a row. Rest days don't break it.
Your plan uses this
Goals · Speed, Strength
Sport · Soccer · In season
Practice days · Mon, Wed, Thu
Equipment · Full gym
Gym experience · Some
[Safety & help] [Emergency card]
Watch & Health · Connected
My team · Eagles U16
For parents · Off
Settings
Help
ATHLE Pro
```
Settings: Reminders · Units · Language · Detail · Dark mode · Winter icon · My data · I'm a coach · About ATHLE · Log out · Delete account.
Games:
```copy games
Games · Add
Friday
in 3 days, 4:00 PM
vs. Central, at home
Thursday is light, so your legs are fresh.
Until Friday
Go to bed 30 minutes earlier from tonight.
[Show me how]
2 more tips
Coming up · 1
Results · 2 won, 1 lost
```
Consent page for a team, the same in setup and later. Every fact of today's list stays:
```copy consent
Join Varsity Soccer
[Your name on the team]
Your coach sees:
Your team name, not your real name
Every day, for the last 14 days: if you checked in, and if you're ready, steady or should go easy
This week: how many workouts and minutes
Never what you write. Never your page What ATHLE knows about you.
Pain only if you turn it on later.
Leave any time.
Example
Maya · Ready · 3 workouts, 140 min
Last 14 days: 9 check-ins, 7 ready, 2 steady
I'm OK with that · (off)
[Join]
```
Pro, one sheet; prices always from the App Store:
```copy pro
See your whole season
Every game, practice and workout on one page.
Monthly · $0.99 a month for 3 months, then $2.99 a month
Yearly · 7 days free, then $24.99 a year
$0.99 a month for 3 months, then $2.99 a month.
Renews until you cancel. Cancel any time in your iPhone's Settings: tap your name, then Subscriptions.
A parent may need to approve.
[Start for $0.99]
Your plan, check-in, every workout, the Watch and safety stay free.
All of Pro, and what's free
Terms · Privacy · Restore purchases
```
"7 days free" stands there only if the App Store offers it.

---

## 4. Decisions that need Jacob

17, merged from 80 in the six files plus Dominik's D1 to D10, S1 to S6, P1 to P3. "On a no" stands in the design files.

| # | Decision | Old decision, date | Recommendation | Why, in one sentence |
|---|---|---|---|---|
| 1 | **Order of work.** Review Dominik's branch, then merge it, then our screens; one shared list of today's facts before new Body screens (D4) | none; delegation in #33 | Yes. N5 and N6 first | His branch changes 55 files in the shared app code, and the safety corrections are on it |
| 2 | **Setup ends in the first workout after 7 pages.** Gender, picture pages, count to 100 %, tutorial leave; account, device, reminder, look, goals come later (D7, D9) | 2026-12-15 onboarding: picture pages, account page, reminder, device question, tutorial | Yes | 28 pages stand between a newcomer and Home today, 12 of them only explain |
| 3 | **Home is one page with one card**, no swiping, no doors, "Change today" instead of the chip "Normal day", the recovery word only, Tell ATHLE reachable from there (D6) | V10, 2026-12-08; top bar 2026-12-09 | Yes | The page nobody sees held the check-in, and its button does nothing |
| 4 | **Scores: word first.** Trained today and Muscles in words, percent on the Recovery page, all numbers with Detail: Full; never Good when you feel clearly worse; one Recovery page; "up 40 %" goes (D1, D2) | "Scores are allowed", V10, 2026-12-08; recovery word from the heart 2026-11-27 | Yes | 68 % "Recovered" for somebody who slept 3 h less and feels awful is false comfort |
| 5 | **Experience and the first weeks.** Everyone is asked; under 14 always starting level, asked again from 14; first two workouts at most 30 min with a session "Right here"; 2 days a week until the season is known; "Ready for a bit more?" after 26 weeks and 30 workouts (D5) | 3 or 6 gym days off-season 2026-11-27; gym lengths 2026-11-19; experience set by the athlete | Yes, after the simulation | Unasked beginners got 251 working sets in four weeks instead of 107 (Dominik's run) |
| 6 | **Two safety questions before any workout without a check-in**, instead of the check-in on day 1; **check-in in 3 pages** | One question at a time, 2026-11-28 | Yes | 8 pages before 15 minutes of training are skipped, and then nobody asks about pain at all |
| 7 | **Sick means nothing starts**, stretching included (S3) | Easy mobility stays open when ill, V6 | Yes, with a physician's view. Full workouts are closed in both cases | "Sick / rest" and "I'm ill" act differently today |
| 8 | **Pain page and wording.** Doors on Home, Body and Workout; Head and Chest first; "Tapped by mistake"; "Not normal sore muscles."; chest pain ends the workout; no effort question after head or chest; own cards for a lot of pain and chest pain; pain line names the place; emergency number as a button; team line; new Tell emergency sentence | Pain and emergency texts are fixed | Yes, a clinician reads every line first | Outside a workout pain takes about 16 taps, and chest pain is treated like a sore knee |
| 9 | **After pain nothing gets heavier for ten days, and old progress doesn't count on day 11.** Lines of 3.3, field empty on days 1 to 3 | Easing back, roadmap 21 | Yes. The rule is built on the branch; the lines need the clinician | The app said "no new bests" and could suggest more |
| 10 | **Names:** Twin becomes Body, ATHLE speaks; Strain becomes Trained today; Campus stays (D3) | V10 2026-12-08; Digital Twin 2026-11-18; "everything turns into the twin" 2026-11-27 | Let the test decide, once, before either side builds | The word and the icon point to a second person |
| 11 | **An easy run, swim or ride no longer ends the day**, and its form becomes a message with the pain question first | "Training done" and form at next opening, 2026-11-20 | Yes, last, after simulations | Swimmers and runners lose their strength workout to a morning session |
| 12 | **The coach's workout leads on its day**, after the pain check; ATHLE's is "Optional today" | One brain, Home shows ATHLE's pick, 2026-11-26 | Yes | An invited athlete can't tell which of two workouts to do |
| 13 | **Live workout:** steps on the first set, Swap or skip and pain always visible, marks instead of the ring, effort in five words with nothing chosen, result on its own page | "Too busy", 2026-11-29; 0 to 10 row 2026-12-01; build plan §15 | Yes. Look closely: the first exercise shows more words than today, once | "5 reps", a figure and "Complete set" don't tell a beginner what to do |
| 14 | **"Too light" may raise a beginner's weight once inside a workout; starting level alone gets no bar over the body** | Engine: only after two steady workouts; the second is new | Yes, after a strength coach has read both | She stays at the lightest dumbbell for weeks, and bench alone is allowed from 14 |
| 15 | **Campus shows one lesson, and a lesson starts with its answer**; the rest is folded, long reads start with three steps, Nutrition becomes a tile when a lesson opens, levels aren't shown | Campus specification 2026-12-09; "quality over quick" 2026-11-18; V10 grid 2026-12-08; 5 levels 2026-11-17 | Yes. Nothing is deleted, safety stays open | On day 1 a personal question comes first, and one full lesson shows about 600 words |
| 16 | **Nothing opens by itself on a first launch:** winter icon only after a yes, What's new only after an update, no Health page over Home; Google sign-in only under "Welcome back" until Google's review is done | 2026-12-07; 2026-12-16; 2026-12-15 | Yes | The first thing a newcomer sees from December to February is a system message about an icon |

### Small ones he can approve in one go
1. Words under the tab icons, solid bar.
2. Push-ups below the week, chart one tap down; seven small days instead of seven tiles (2026-11-29, 2026-11-27).
3. Edits count for today, "Keep this workout" is an offer (2026-12-08).
4. Note from the twin as one line with an arrow instead of a card (2026-12-08).
5. Effort per body part only on request (2026-11-20).
6. Evening: one page per practice, notes behind a row; on rest days a row, Sundays it leads (2026-11-28).
7. A lesson never leads the day on Home (2026-11-18).
8. Three questions first, not on top of Campus; first-week card on Home (2026-11-18, 2026-11-27).
9. Goal question after the first session (2026-12-15).
10. Terms line on page 2 after the age (a lawyer reads it).
11. One page "What changed", nothing rotates; What ATHLE knows about you instead of Extra information; "How ATHLE knows this" (2026-12-02, V10).
12. "Hide this line" and "This isn't right for me" instead of "delete it" (2026-12-03).
13. The week on the body gets a door on Muscles and Trained today (2026-12-02, 2026-12-08).
14. One-tap mornings count towards the 7 mornings Recovery needs, never towards the spread (2026-11-27), after a simulation run.
15. Chance moves into Get ready, in words, nothing preset (2026-11-18).
16. One Pro sheet, small word "Pro" before the tap; prices and limits unchanged.
17. ATHLE's pick, Change your week, Goals, Tell ATHLE as names.
18. "Share pain with the team"; coach's page says "Joined today" and Ready · Steady · Go easy.
19. At accessibility sizes the readings stand above the figure (2026-12-02).
20. Own and shared workouts follow age and "needs a coach" (S4, already on the branch); starting an own workout on a game day stays allowed (S1).

**For the clinician, no recommendation from us:** Is "It's fine, keep going" right after pain? What weight is right for the first set after pain? Do ten days fit every place? Are two easy days after illness enough?
**Open:** two practices on one day can't be entered; one time per meet; may the sport guides' fuel paragraph stay visible while the nutrition lessons are held?

---

## 5. Numbers

"Measured" doesn't exist here: no time and no behaviour was measured. **Counted** = by one script over the text of the recorded screens (old) and over the copy blocks of this file (new), buttons included, words with a letter or digit. Older counts in the design files differ by up to 10 % because they used other rules; use these.

| Words on the whole page | Old (recording) | New | Kind |
|---|---|---|---|
| Setup up to Home or the plan | 1,418 on 28 pages (1,547 with what is scrolled) | 263 on 7 pages, 296 with the safety page | counted, fresh-en 001 to 035 |
| Home, day 1 | 81 | 31 | counted, fresh-en 036 |
| Home, normal day | 64 | 43 | counted, demo-home 002 |
| Body, day 1 | 86 | 35 | counted, fresh-en 107 |
| Body, established | 119 | 65 | counted, demo-campus-me 008 |
| Campus, day 1 / established | 170 / 203 | 34 | counted, first-en 042, demo-campus-me 001 |
| Workout, day 1 / established | 101 / 149 | 51 | counted, first-en 046, demo-workout 001 |
| See exercises | 160 | 76, with only 2 of 5 exercises drawn, so about 100 | counted, demo-workout 029 |
| First exercise, live | 22 | 45 (more, on purpose, once) | counted, first-en 083 |
| Me, day 1 / established | 201 / 171 | 55 | counted, first-en 051, demo-campus-me 016 |
| Games, one coming up | 175 | 44 | counted, demo-home 051 |
| Pro | 177, after a half sheet before it | 87 | counted, demo-campus-me 144 |
| One lesson, everything open | 599 | about 150 before Done, plus safety text | old counted (demo-campus-me 024), new from twin-campus-me-final |

| | Old | New | Kind |
|---|---|---|---|
| Pages from opening to Home or the plan | 28 (27 without a device) | 7 | counted; new on the design |
| Pages before the first set | about 37 | 8 | old partly estimated |
| Setup pages that only explain | 12 | 0 | counted |
| Answers that must be given in setup | 3 | 6, all used by the plan | counted |
| Answers that change nothing | 5 | 0 | code |
| Taps to the plan | about 31 | 13, plus 8 digits | old estimate, new counted |
| Taps to the first finished set | about 50 | 18 | estimate |
| Time to the plan | not measured | 65 to 110 s | **estimate**; target under 90 s must be shown in a test |
| Things that open by themselves on day 1 | 3 (icon message, tutorial, Health page) | 0 | seen |
| Things to tap on Home, day 1, without the tab bar | 13 | 8 | counted |
| Coloured cards on Home, day 1 | 4 | 1 | counted |
| Pages in a full check-in | 8 | 3 | counted, code |
| Taps in it | about 16 | about 11 | estimate |
| Pages on a practice evening | 5 | 3 | code |
| Taps to report pain outside a workout | about 16 (4 through the hidden page) | 4 | estimate |
| Taps for "The bench is taken" after set 1 | not possible | 2 | code |
| Rows on Me | 26 | 11 and 2 tiles | counted |
| Texts in which the twin acts | about 24 of 58 | 0 | counted by an earlier note |
| The 25 longest texts, words | 735 | 290 | counted (adaptation-final) |
| Recovery pages | 2 | 1 | code |
| Languages with a wrong word for "Back" somewhere | 6 of 6 | 0 | checked in the files |
| Bugs found | 255: 28 blocking, 159 annoying, 68 minor; 239 confirmed by a second reading, 16 plausible | | from code, mostly not run |
| Extra observations on the screenshots | 91 (N001 to N091), several twice | | seen |

**Honest points.** The first exercise has more words than today, on purpose, once. The check-in has fewer pages but nearly the same number of answers. Setup asks more questions than today, but each one is used. Rare settings are one tap deeper. The consent page isn't shorter on purpose.

---

## 6. Safety list

Status on the branch at `91f6a47`. **No iPhone or Watch check has passed for the safety gate yet:** the run for `f104e60` was cancelled on the Mac side, only the Linux checks are green; the run before it failed on purpose. So "corrected" means: code and tests exist, not in any build.

### Pain
| Id | What happens on master | Branch | Still to do |
|---|---|---|---|
| **N6** | Weight can go up on an area that eases back in; on day 11 old progress counts | corrected (`57a6b65`), 2 simulated athletes and a planted fault | Mac run; the plain lines of 3.3; how heavy: clinician |
| **N074** | With knee pain open, Mobility offers a Deep Squat Hold (*seen*). Cause checked: the exercise lists adductors, glutes and calf, the pattern is "mobility", so `PainFilter.loads` lets it through | **open.** `PainFilter.swift` is unchanged and the new gate uses the same filter, so it can't catch it. Not in Dominik's register: hand over | Deep knee bends count as loading the knee |
| **N042, N052** | "Back" in the pain list reads Zurück and Indietro; in the four other languages the back button reads "spine" | open | Three texts, a test over seven languages |
| **F189** | "It hurts" without a place: no safety line | open (run on `ea9f51a`; Tell not changed since) | Opens the pain page |
| B203 | "Hurts every time I run" saved as the worst level | open | |
| B208 | Pain lost with Apple Intelligence | pain kept, removed ticks return | |
| B065 | Pain lost when the check-in is closed | open | Save with Next on the pain page |
| B058 | Corrected evening pain stays | open | |
| B218 | Pain told on the Watch leaves the Watch workout unchanged | corrected in code (`WatchGate`), newer than `dominik-overlap.md` | Mac and device check |
| F246 | Pain that still hurts disappears from view | open | Line "Still hurts: Knee" |
| F334 | "Try it now" and skill plans skip the pain check | corrected in code (gate) | Mac run |
| Coach's, own, shared workouts, Continue | copied or resumed without a pain check | corrected in code (gate) | Mac run |
| B120, B253, B254 | Pain sentences half English | open | Whole sentences, colon |
| N039 | "Something hurts?" missing on "Every set done." | open | Always there |
| F244 | Chest pain in a workout offers "It's fine, keep going" | workout open; Tell now warns | Decision 8, clinician |
| F251 | "It's fine, keep going" for other pain | unchanged | Clinician |

### Head injury
| Id | Master | Branch | Still to do |
|---|---|---|---|
| **B090**, F075, F121 | Other workouts start while paused | corrected in code (gate) | Mac run |
| **B150** | One Save on the day chip ends the pause, no doctor question | **open** (`DayStatus`, day sheet unchanged). The gate then sees no pause | "Paused" opens only the head injury page |
| **B016** | Home still offers training after the pause was set in Safety Center | text on Home stays old; the start itself is now stopped by the gate | Read the status again |
| B084 | After a head knock the effort page leads back into the workout | effort question still comes; the workout behind it is closed by the gate | No effort question |
| F248 | A head report in the check-in doesn't set the status; the rule still pauses today | open | Pause at once, "Tapped by mistake" |
| F037 | Head in the watch-workout check pauses, but the text says "lighter" | open | Same words as elsewhere |
| F247, F249 | Order of the head page; emergency number as text | open | Decision 8 |

### Illness
| Id | Master | Branch | Still to do |
|---|---|---|---|
| **N5**, B090 | "I'm ill" stops only the day's workout | corrected in code; easy mobility stays open for "I'm ill" | Mac run; decision 7 |
| B067 | "You're feeling good" after "I'm ill" | partly: kinder text, can still appear (`CheckInCard` unchanged) | Illness decides the title |
| B002, F019 | Sick, travel, holiday: "Check in" leads to a page without a button | open | New Home |
| B201 | "I was sick yesterday" marks today | "I'm not sick" corrected, this one open | |
| F063 | Watch check-in skips illness | open | |
| S2 | "Track an activity" on the Watch ignores a pause | on purpose, only records | small decision |

### Consent, privacy, who sees what
| Id | Master | Branch | Still to do |
|---|---|---|---|
| **N2** | Pain, illness and head injury went to our server readable | upload stopped (`bae0618`) | **Old copies stay:** decision 17 |
| N21 | Practice notes, game reflections, private calendar links readable on the server | open | P2 |
| B050 | A parent's yes is lost on a new phone | open | with F295 |
| B049 | After the email to a parent nothing changes on the page | open | |
| B172, N3 | Log out leaves the emergency card, plan, Google sign-in | corrected, Watch copy remains | |
| B170, B171, B151, B181 | Log out, Change sport, a new phone or signing in delete data | open | Jacob's side for log out and sign-in |
| Pain message to the team (`HealthShare.send`) | Dropped silently without internet (code) | open | Queue it, with its day |
| B180, B183 | Parent link can be killed by bad reception; failed report says thanks | open | |
| B136, B184 | Help lessons use up free ones; emergency card loses typed text | open | |

**Never changes:** 13 as the lower limit, parental consent in the app and on the server, the medical sentence, only a doctor's clearance ends a pause, pain is closed only by the athlete's own "Gone", no diagnosis. Every new safety line needs a clinician and a native speaker before it ships.

---

## 7. The 25 strongest changes, by effect for newcomers

Effort: S up to a day or two, M about a week, L more (estimates). Files in `app/Shared/Sources` unless named. Safety repairs of section 6 come first, whatever their place here.

| # | Change | Ids | Screen · file | Effort | Needs | On Dominik's branch? |
|---|---|---|---|---|---|---|
| 1 | The dead "Check in" button works | B001, F011, F013, F329 | Home · `HomeView` 55, 678 | S | nothing | no |
| 2 | Setup: 7 pages, ends in a session | F001, F004, F024, F045, F050–F052, B006, B041, B042 | Setup · `SetupFlowView`, `OnboardingView`, `SetupComponents` | L | decision 2; 3, 7, 9 | no; his experience page is one of the seven |
| 3 | A first workout that fits: "Right here", 15 min, no machine | N018, N044, F051, F311, F312 | Engine · `TodayEngine`, `SessionBuilder`, `ConditioningEngine` | L | simulation, decision 5 | partly: machine tags (needs a server redeploy) |
| 4 | Home: one card, one page | F014, F016, F020, F021, B002, F313 | Home · `HomeView`, new `NowCard` | L | decision 3; 9 | no; three small truth repairs there |
| 5 | The first set says what to do; button "Done" | F030, F098, F100, F101, F144–F146, N035 | Live · `LiveSessionView`, `LiveSet`, content | M to L | decision 13; short steps in 7 languages | partly: full how-to page (C10) |
| 6 | Nothing opens by itself on the first launch | F017, F026, F027, F272, F318, F320 | `WinterIcon`, `WhatsNew`, `MainTabView` | S | decision 16 | no |
| 7 | Experience is asked, under 14 careful | F046, F099, F143, F296, F300 | Setup, end of workout · `TrainingExperience` | S to M | decision 5 | mostly: question and storage; not the rule under 14, and his Home card moves |
| 8 | Words under the tab icons, solid bar | F015, F321, B040 | All tabs · `DesignV8` (PillTabBar) | S | nothing | no |
| 9 | Two safety questions, check-in in 3 pages, honest result | F055–F059, B056, B065, B067, B068, N027 | Check-in · `CheckInCard`, Watch | M | decision 6 | partly: truer result sentence |
| 10 | "Something hurts" on Home, Body, Workout; one pain page | F189, F244–F248, B058 | new page, `DailyLoop`, `TellView`, `LiveSessionView` | M | decision 8, clinician | partly: gate behind it, no door |
| 11 | "Back" is a body part; no half-English pain, set or greeting texts | N042, N052, B021, B085, B120, B243, B247–B254, F155, F304 | `DailyLoop`, `l10n/`, `tools/l10n.mjs` | S for Back, M for the rest | after the branch (its `l10n` files are rebuilt) | no |
| 12 | Body on day 1 without dashes, zeros and "Learning" | F066, F072, F110, F170, F178, B118, N012, N043 | Body · `AcademyHomeView`, `TwinStageViews` | S | decision 4 | partly: no "1 1 1", no "1 week", "Nothing logged" |
| 13 | Words before numbers; one Recovery page; Detail | F067, F074, F169, F287, F297, F325, B222 | Body · `BodyScores`, `BodyScoresViews`, `TwinReadings` | M | decision 4 | no (open there as D1, D2) |
| 14 | The 25 hardest texts, no trainer words | F084, F089, F105, F148, F157, F289, F306, N037 | `PlanExplanation`, `SessionBuilder`, `BodyScoresViews` | M | 7 languages | no; some sentences truer |
| 15 | A preview you can start from; "Why" in three or four answers | F086, F087, F156, F157, F160, B092, N076 | Preview · `HomeView`, `PlanViews`, `WorkoutCustomizeViews` | L | 14 | no |
| 16 | End: nothing chosen, five words, then the result | F103, F133, F149, B081, B083, N010, N078 | Live · `LiveSessionView`, `GymStore` 226 | M | decision 13; missing effort must count as hard for legs | partly: nothing chosen, skip allowed |
| 17 | Help with the first weight | F102, F147 | Live · `LiveSessionView`, `ProgressionEngine`, content | L | paper test, decision 14 | no |
| 18 | Swap or skip in two taps, also after set 1 | F094, B073, B075, B076, B082 | Live · `LiveSessionView`, `SessionLogger` | L | own identity for each entry | no; swaps and skips survive a restart |
| 19 | "Change today" replaces "Normal day" | F019, B150, B017, N084 | Home, Workout · `HomeView`, `DayStatus` | M | 4, decision 3 | no (his D6) |
| 20 | First game and practice days with times | F047, F209, F210, B096, B154, B155 | `HomeView`, `ScheduleViews`, `CompetitionViews` | M | 4 | partly: calendar games stay as changed |
| 21 | Campus: one lesson first; the first sentence is the answer | F199, F217–F221, B131, B132, B135, N011, N062 | Campus · `CampusPage`, `CampusReader`, content | M, then L for 91 lessons | decision 15; a person checks each sentence | no (Campus 3.2A is something else) |
| 22 | Workout tab: the week is visible | F077, F079, F080, F091, F123, F124, N083 | Workout · `WorkoutTabView`, `PushUpViews` | M | 4 | partly: the sentence names what it counts |
| 23 | Twin becomes Body, ATHLE speaks | F069, F073, F285, F286 | all · `l10n/`, `AcademyHomeView`, Watch | M | **name test**, decision 10 | no (his D3 keeps the name) |
| 24 | The evening lets a newcomer say what she did | F018, F032, F033, F036, F131, F132 | Evening · `MindsetViews`, `Mindset` | M | 9 | no |
| 25 | Invited and under 16: no dead end, code isn't lost | F005, F254, F255, F257, F258, B049, B050 | `TeamViews`, `ParentConsentViews`, `CoachAssignments`, web page | M, with backend | 2, consent page shown to Jacob once | partly: gate for the coach's workout |

Next in line: Me with 11 rows (F229–F232) · search in every language (F333) · one Pro sheet (F264–F267) · Games shows what is due (F211) · a run doesn't end the day (decision 11) · an account on a new phone isn't new (F295) · What changed as one page (F114, F182).

**Order:** 0 review and merge the branch without skipping its Mac checks; redeploy for the exercise tags · 1 section 6 and changes 1, 6, 8, 11 (Back) · 2 changes 7, 9, 12, 14 · 3 changes 4, 19, 20, 22 in one build · 4 changes 2, 3, 5, 16 (the short check-in must be there first, or day 2 undoes day 1) · 5 changes 10 to 18 that are left, 21, 24, 25 · 6 name test, then 13 and 23 in one release in seven languages.
Never edit `l10n/*.json` in parallel with the branch.

---

## 8. Every function, old place to new place

Nothing is deleted except the entries marked **gone**. "Same" = place unchanged. Code names in brackets.

### Setup
| Today | New |
|---|---|
| Welcome, 3 turning looks | Page 1, one card |
| Gender | **gone** (never stored) |
| Birthday | Page 2; Settings > My data shows it with "Wrong date? Write to us" |
| Account; under 16 parent card | Day 5, under the name in Me, joining a team |
| Sport, position, format | Page 3; Me > Sport |
| Built for Soccer, season chart, every day is decided fresh, your twin learns you, learn why it works, your data stays yours | Me > Sport; under the season dates; Why this one?; Body's first days; Campus; one line wherever data is asked for and Privacy |
| Goal, "Why does that matter?" | End of the first session, Me > Goals; Campus > About you |
| Season dates | Day 2 message, Me > Sport |
| Equipment, 45 chips; room to move | Page 5, full list one tap; "Add sprints?" in the preview, Me > Equipment |
| Strength experience (new) | Page 4, after a workout, Me > Gym experience |
| Practice days, game (new) | Page 6 |
| Device, connect (health) | Sleep question on day 2, message from day 4, Me > Watch & Health |
| Look | Settings > Dark mode |
| Reminder | Message after the first session, Me > Settings > Reminders |
| Building your plan, 0 to 100 | thin bar before page 7 |
| Tutorial, 6 pages | one-line hints at the thing; Help > Show me around |
| Apple Health page over Home | sleep question on day 2 |
| Library download page | background; built-in list offline |

### Bars, Home
| Today | New |
|---|---|
| Tabs (today, academy, campus, workout); progress, me | Home, Body, Campus, Workout; Calendar; Me |
| Doors Twin, Campus, Workout | tab bar |
| Greeting, date, sentence | the card |
| Second page: check-in (checkIn), one-tap morning, sleep and recovery bars | card, row Check-in; Body; one line on Home |
| "Checked in at", Change | row Check-in > Change |
| Chip: day status (dayStatus), What's on today? (todayPlan) | Change today; chip only while sick, away or paused |
| Head injury pause (concussion) | pain page, chip Paused, Safety & help |
| Sport switch (sports), season word | card with 2 or more sports; Me > Sport |
| Why this plan?, readiness word, Train as planned | See exercises > Why this one?; coach's word in the check-in result of a team; Do the full version |
| Focus and length on the card | See exercises > Change |
| Coach's workout, coach's note, team announcement | card or row; top of its preview; message; My team |
| Skill drills, easy movement, season review (seasonReview) | rows in Today |
| Lesson or read | row in Today; Campus |
| Game preparation (gamePrep) | card on game days; Games > Get ready |
| Travel tips (tournament) | travel card; Games; search |
| Unfinished workout | card |
| Pain note (safety) | line above the card |
| When is practice? | row in Today until answered |
| Watch workout form (workoutCheck) | message (pain, practice), then "Add details" |
| Yesterday's practice, pattern, optional sessions, reminder, week review, plan change, low energy, what ATHLE learned | one message at a time, same functions |
| Tomorrow, next game (competitions, addGame) | Next, always, with "Rest day" and "Add" |
| Evening (reflection) | card or row; search |
| Search (search) | over every tab |
| What's new | after an update only; Help |

### Twin, now Body
| Today | New |
|---|---|
| Name, sport, season, weeks of data | Me; Recovery > How this works |
| Hero sentence, plan effects | line on top; What ATHLE knows, "In your plan" |
| Figure and readings (reading, score) | same, in words; numbers in Full and on their pages |
| Dots, boxes, formulas | How this works |
| Second recovery page, signs, usual values | the one Recovery page |
| Tiles Sleep, HRV, Strength | only with data; HRV opens HRV |
| Improvements | What changed |
| Every change, performing, changing, mind (changes, performing, body, mind) | What changed, four filters |
| Records, tests, add your own (tests), exercise progress (exerciseProgress) | What changed > Strength, + Add |
| Trends (trends), minutes, distance, easy pace, routes | What changed > Training |
| "Up 40 %" | **gone** (rule A28); this week and a usual week |
| All health data (allHealth) | What changed > Sleep & heart; Watch & Health |
| Your week by muscle | Muscles and Trained today > See your week on the body |
| Talk to ATHLE (tell), what it remembers | row Tell ATHLE; Change today > Something else; list under the field |
| Extra information (extra): letters, known lines, strengths, learning next, goals | What ATHLE knows about you; Goals opens Me |
| Evidence (evidence), counts | the opened line > How ATHLE knows this |
| "It's not true for me, delete it", fix what it read | the line > Not right? |
| Interview | 3 questions; all in Campus > More > About you |
| Hidden lines, how it reads, Delete twin | How this works of that page; delete also in Settings > My data |
| Helpline (support) | same page, Safety & help, lessons, search |

### Campus
| Today | New |
|---|---|
| Recommended lesson, review, lessons (lesson) | first card; row when due; same |
| "5 of 116 learned", lessons left | "3 read" on tiles; only at 1 or 0 |
| Campus asks, What you've told Campus | More > About you |
| Training, Recovery, Mental, Nutrition | Training, Sleep & recovery, Mind; one line until a nutrition lesson opens |
| Sport guide, Know your position (sportGuide) | tile with the sport's name, position on top |
| Pathways, Long reads, Mental skills (mentalSkills) | More |
| Levels | order of the lists |
| Example, research, memory, reflection, sources, table | Read the rest |
| Listen, text size | ⋯ in every lesson |
| Link to own numbers; read next | after Done |
| "Right first time", time | **gone** (the number is wrong, B139) |
| Long read: chapters, chart, five steps, follow-ups | Read it all; after Got it |

### Workout
| Today | New |
|---|---|
| Card, Preview, Edit exercises, share | card; See exercises; share under ⋯ |
| Week strip, Edit week | seven days; Change your week; a day > Change this day |
| Training calendar (progress), log practice (practiceLog), history (history), statistics, past check-ins (checkIns) | This week > Calendar; a day > Log a practice; search |
| Your body, by muscle | Calendar > Muscles trained; Body > Muscles |
| Gym, After practice, Mobility, Travel (workoutMode, gymDay) | Train something else |
| Skill plans (skillPlans, skill) | Train something else; last row of Goals |
| Library (library) | Exercises |
| My workouts, new, code, share, workouts you changed (myWorkout, newWorkout, addWithCode) | My workouts |
| Gym days and length (planSettings), Back to my first plan, days without a gym | Change your week |
| Push-up card, chart, −10 | last row; behind it |
| Log a workout (logWorkout); Add a training (addTraining) | Change today > I already trained; Practice days > One-time practice; search |
| Card "Your twin shaped this" | reason line with arrow |
| Per part sentences, quality word, muscle map, easier and harder version | How to do it > More tips |
| Minutes per part, sets per week, main lifts for four weeks | Why this one? > How this works |
| Name field, Back to the app's version | My workouts; Undo changes |

### Live workout, check-in, evening
| Today | New |
|---|---|
| Ring for sets; "Then: …" | marks; line on the last set |
| Swap, skip, how to do it, pain under ⋯ | bottom row; picture |
| Add, list, voice, kg/lb | ⋯; kg/lb also in Settings > Units |
| Reason for a changed weight; lighter warm-up sets | line before set 1 |
| Effort 1 to 10 | Pick a number instead |
| Heart rate, result | second page of the end |
| Effort per body part | Add details > One part much harder? |
| "What's on today?" in the check-in | Change today; Home's list |
| Follow-up questions | top of check-in page 1 |
| Went well, to improve, evening insights | Add a note; after a game by itself |
| Exam question on Sunday | last evening page; Change your week |

### Me and behind it
| Today | New |
|---|---|
| Name (name), pencil (sport) | tap the name; **pencil gone**, each row opens its page |
| Sport, position, season (sportPosition, season) | Sport |
| Goals (struggles, goals) | Goals |
| Practice schedule, calendars, TeamSnap (schedule, calendars), exams | Practice days; exams in Change your week |
| Equipment (equipment); experience, Train under a coach (experience) | Equipment; Gym experience with the switch |
| Apple Health, Google (health) | Watch & Health |
| Safety Center, emergency card (safety, emergency) | two tiles |
| Team (team), parent (parent) | My team; For parents (from 18 in Settings unless on) |
| Report, leave, trainer code, second team | My team > ⋯ |
| Health board for athletic trainers | first row of My team; search |
| Coach mode (coach), web sign-in (webLogin) | Settings > I'm a coach; link as today |
| Dashboard, sideline, delete team | the team's ⋯ |
| How ATHLE decides (decisions) | Help; Why this one? |
| Help and tour (help) | Help > Show me around |
| Reminders (reminders), units, language, dark mode, winter icon | Settings |
| Export (dataExport), shared workouts (shared), Reset Campus, backup | Settings > My data |
| Privacy, terms, support (link), usage, version | Settings > About ATHLE |
| Pro (upgrade), manage, redeem a code | ATHLE Pro |
| Half sheet before the price, 14 ticks | one sheet; All of Pro, and what's free |
| Log out, delete account; without an account Delete all my data | end of Settings |

### Games
| Today | New |
|---|---|
| Your chance, breathing, picture the game, went well lately | Get ready |
| Three tips, reads, lean my training | one tip, 2 more tips, Train for this |
| Last game, record | Results |
| Edit, delete, add another | pencil; + Add |

### From outside
Siri (workout, checkIn, reflection, logPractice, tell), widgets, reminders, coach messages, links, QR codes and the NFC card open the same functions, exactly the page they talk about. A running workout is never closed. The Watch keeps its pages with the new words.

---

## 9. What must not be claimed

1. **That anything here was tested with athletes, measured or shipped.** Personas are invented; "8 of 10" are targets, not results.
2. **"Setup takes under 90 seconds."** Estimate 65 to 110. Same for all tap counts marked estimate.
3. **That the safety corrections are in the app.** They are on a branch, not on master, in no build, and the iPhone and Watch checks for them haven't run through.
4. **That N5 and N6 are fully covered.** Mobility with knee pain (N074), the day chip (B150) and the wording are open.
5. "Dominik's register is complete", "17 blocking bugs unknown to him" without the date: that comparison was made at `ea9f51a`.
6. That the bugs were reproduced. Most were read in the code; B001 and those in `verify.json` were seen on screens. The Tell sentences were run.
7. **Causes of the pager bug beyond the code:** why the first value is dropped isn't known.
8. That a percent, a strain value or muscle readiness is validated, for teenagers or at all. No source was found.
9. That ATHLE prevents injuries, makes anyone faster, healthier or better, or that a strong upper back protects the shoulders. No causal words for "goes with" lines.
10. That ten days after pain, two days after illness or last time's weight are medically right. Unknown.
11. That texts were checked by a clinician, a lawyer, a strength coach or native speakers. None were.
12. That Fitbit or Pixel Watch and Google sign-in work for everyone. Test users only until Google's review.
13. That 91 lessons are finished in the new form. Titles and first sentences are drafts; nutrition, supplement, substance, pain and emergency lessons were not reviewed outside.
14. "Studies show" for Everlove (one company's test in a couples app, mixed results: more finished setups, fewer trial starts among those who saw the price), Adapty (vendor data, no cause) or "under 5 % change settings" (old, informal).
15. PISA and reading-level numbers as facts about ATHLE's users, or for Germany. They come from research notes and weren't opened again.
16. That competitors do or don't have a feature, beyond what the opened pages showed on that day.
17. "Nothing changed" or "nothing is gone" towards existing athletes. Places, names and some training loads change, and a few entries are marked gone.
18. That gender was used for anything: it was never stored.
19. That the day-1 streak is zero: on the recording it reads "1-day streak" after a workout was only opened (N010). This corrects F231.
20. That the 6 and 7 hour sleep limits apply to every workout (conflict 11), or that the recovery number steers the plan. It doesn't.
21. That data "never leaves the phone" as a blanket sentence: readable pain and head-injury records are still on the server (decision 17).

END
