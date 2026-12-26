# Names, bars and places: final design

Built from navigation-merged and navigation-attack, matched with home-final, checked against the code and the recorded screens (Twin, Workout, Me and search in demo-campus-me; day 1 in fresh-de-u16-small).
Nothing was built, run or tested with athletes. Widths, tap counts and "a 13-year-old thinks" are estimates until the test in section 8. Pages with their own design file (check-in, lesson, live workout, team, paywall) are only placed here, not redesigned.

---

## 1. The result in 5 sentences

1. The four tabs stay in the same order and get words under the icons: **Home, Body, Campus, Workout**; only Twin is renamed, because it points to a second person.
2. Two buttons, **Something hurts** and **Change today**, stand in the same place on Home and Workout, so the two urgent things in real life never need a search.
3. Numbers get a word first: "Recovery: Low", "Trained today: A lot", "Muscles: Legs tired"; the figures and formulas stay one tap deeper.
4. Me shrinks from 26 rows to 11 rows and 2 tiles, search works from every tab, in the athlete's language and with the old names, and every existing function has a named place in section 4.
5. The attack was mostly right: there is now one pain page with fixed rules, honest sentences about who sees what and what a delete button deletes, about 15 renames in the first release instead of 32, and a test that can really decide.

---

## 2. The screens, one by one

### 2.1 The names

A word that says nothing gets one line of explanation. A word that says something wrong gets a new name.

| Word today | What a newcomer expects | Decision | On screen | The one line, and where it stands |
|---|---|---|---|---|
| **Twin** | A second person, an avatar | **Rename**, NEEDS OWNER OK | **Body** | "How you're doing today" · under the page name |
| **Campus** | School, maybe college | **Keep and explain**; the test decides | **Campus** | "Short lessons" · under the page name |
| **Recovery** | How rested I am | **Keep**, word before number, NEEDS OWNER OK | **Recovery: Good / OK / Low** | "How rested you are this morning, compared with your normal." · its own page |
| **Strain** | An injury. ATHLE's own lesson says "after a hamstring strain" | **Rename**, NEEDS OWNER OK | **Trained today: A little / Medium / A lot / Very much** | "How much you've trained today. There is no target." · its own page |
| **Muscle readiness** | Nothing clear; 3 looks better than 1, but is worse | **Rename**, words instead of 1 to 4, NEEDS OWNER OK | **Muscles: Ready / Almost ready / Tired / Very tired** | "Which muscles are ready for hard work and which need rest." · its own page |
| **HRV** | Nothing | **Keep and explain** | **HRV** | "How much the time between your heartbeats changes. Only compare it with yourself." · its own page |
| **Check-in** | A hotel, once. Then clear | **Keep and explain** | Button **Check in**, title **How are you today?** | "A few quick questions. Then your training fits you." · Home's card |
| Home, Workout | The right thing | Keep | same | none |

- Everybody sees the same: the word large, the percent small beside it, on Body only ("Low", small "11 %"). Trained today and Muscles show only the word; their number is on their own page. No switch, no age rule, nothing to look for.
- On each score's page the explaining line comes first. Below it a closed row **How this works** with today's full text, the formula and the sources.
- "Body" must never sound like weight or looks. Weight is not on the page's first level, the figure stays the same neutral dots for everyone, and the test asks about it.

### 2.2 The bars on all four tabs

```
 (M)  Body                    [Sick]      (search)
      How you're doing today
      ...
 +--------------------------------------------------+
 |  [house]     [1 figure]     [book]     [lifter]  |
 |   Home          Body        Campus     Workout   |
 +--------------------------------------------------+
```

| Element | Exactly |
|---|---|
| Round button | First letter, or a person symbol without a name. Opens Me over the tab. VoiceOver: "Me, profile and settings" |
| Page name | The same word as in the bar |
| Line under it | Only Body and Campus. Dropped at the accessibility text sizes; VoiceOver reads it as a hint |
| Status chip | Only when the day isn't normal. **Sick**, **Travel**, **Holiday** open Change today. **Paused** opens the head injury page and nothing else |
| Magnifier | Opens search over the tab you are on and closes back to it |
| Tab bar size | Page width minus 40 pt, at most 420 pt, centred. Four equal cells, 60 pt high, icon 20 pt, word 11 pt medium |
| Icons | `house.fill`, `figure.stand` (new: one person, not two), `book`, `figure.strengthtraining.traditional` |
| Ground | Solid enough that nothing shows through. Pages end 24 pt above it |
| Chosen tab | Charcoal capsule behind icon and word |
| Tap another tab | Opens it as it was left |
| Tap the open tab | Back to its first page; already there, to the top |
| Badges | None. What is due stands on Home |
| Large text | The word grows to 15 pt; a long press shows it big |
| Hidden | Only in full-screen flows and behind the keyboard |

The chip "Normal day" goes from all tabs (NEEDS OWNER OK). Its job is the button Change today.

| | Home | Body | Campus | Workout |
|---|---|---|---|---|
| de | Home | Körper | Campus | Workout |
| es | Inicio | Cuerpo | Campus | Entreno |
| fr | Accueil | Corps | Campus | Séance |
| it | Home | Corpo | Campus | Workout |
| pt-BR | Início | Corpo | Campus | Treino |
| ja | ホーム | 体 | キャンパス | ワークアウト |

### 2.3 Home
Designed in home-final. This file only fixes the names it uses: Body instead of Twin, "Change your week" instead of "Edit week", "I train on my own" instead of "No team practice".

### 2.4 Body

```
 (M)  Body                                (search)
      How you're doing today

 [ pain that came back: today's card, only then ]

 +------------------------------------------------+
 |  Sleep                              Recovery   |
 |  8 h 30 min                         Low  11 %  |
 |  as usual                                      |
 |                [ dotted figure ]               |
 |  Muscles                       Trained today   |
 |  Legs tired                              A lot |
 +------------------------------------------------+
 [ Sleep, 7 nights ] [ HRV ] [ Strength ]

 What changed                    Squat +5 kg    >
 What ATHLE knows about you      1 new          >
 Something hurts                                >
 Tell ATHLE  "Practice was hard, legs heavy"    >
```

| Element | What it shows | What a tap does |
|---|---|---|
| Pain card | "Worth getting checked", today's text unchanged | Nothing new |
| Sleep, or the head | Last night against the own usual: "as usual", "short for you", "longer than usual" | Its page |
| Recovery, or the chest | Good, OK or Low; the percent small | Its page: line, four signs, How this works |
| Trained today | Only once something is logged today. If half the minutes or more were never rated: "45 min" instead of a word | Its page. There, for an unrated session: "How hard was it?" |
| Muscles, or the legs | Only parts that were trained and are not ready: "Legs tired". Nothing tired: "Legs ready", or "All ready" once all three were trained. Held back because the week is full: "Upper body: enough this week" | Its page, with "See your week on the body" |
| Tiles | Only with data. Without a watch there is no HRV tile | The chart of exactly this value |
| What changed | The biggest change. A gain first if it is about as big as a drop. A drop is told flat: "Squat 5 kg less than in November". No arrow, no red, no rotation | 2.5 |
| What ATHLE knows about you | "1 new", else nothing | 2.6 |
| Something hurts | | The pain page, 2.8 |
| Tell ATHLE | An example of what to write | The writing page |

**First days.** No dash, no zero, no "Learning":
```
 Sleep       After your first check-in
 Recovery    After a few full check-ins
 Muscles     After your first workout
 [        Start your first workout         ]
```
One button, the same next thing as on Home: **Start your first workout**, then **Check in**, then **3 questions about you**, then none. Missing tiles aren't shown and aren't announced. "3 of 7 check-ins" may only appear once one-tap mornings count too (F314); until then an athlete could read the same number for weeks.

A new reading shows a small lemon dot once; VoiceOver says "New". From accessibility size 1 the readings stand as a list above the figure (NEEDS OWNER OK, only for these sizes).

### 2.5 What changed
One page instead of six. Filters: **Strength · Training · Sleep & heart · Mind**. A filter without data isn't there.

| Filter | Holds |
|---|---|
| Strength | Records and tests, add your own, Exercise progress (Pro as today) |
| Training | Minutes per week, distance per week, runs at your usual pace, routes, Trends |
| Sleep & heart | Sleep, resting heart, HRV, all health data |
| Mind | Calm, how training felt |

First the changes, biggest first, then the charts. A tap on a change opens its steps and "How ATHLE knows this".

### 2.6 What ATHLE knows about you
From top to bottom: new letter, if there is one · the known lines, three and "See all" · goals (opens Me > Goals) · "Almost there: 4 of 10 rated games" with its one action · foot.
Foot: "This page is only for you. Coaches, parents and teammates never see it. Your backup of it is encrypted." · Show hidden lines · Need to talk? · How ATHLE works this out · Delete my answers and added records.

**The delete dialog**
```
 Delete your answers and added records?
 Your answers, the long reads you finished and the
 records you added are deleted on this phone and from
 your backup. Lines you hid can show again. Your
 training stays.
 [ Delete ]     [ Cancel ]
```
Under the button on the page: "Want everything gone? Delete your account in Settings."

### 2.7 Campus and Workout

```
 (M)  Campus                              (search)
      Short lessons

 Picked for you
 When do you actually get fitter?         2 min
 [                  Read                    ]
 Review, 3 questions                            >

 [ Training ]            [ Sleep & recovery ]
 [ Mind     ]            [ Your sport       ]

 More: Step by step · Long reads ·
       Mind exercises · About you
 Nutrition lessons come later.
```
- The review row stands there only when something is due.
- Nutrition becomes a full tile the day one of its lessons can be opened. NEEDS OWNER OK.
- Lessons left today: only when 1 or 0 are left.

```
 (M)  Workout                             (search)
 [ today's workout · Start · See exercises ]
 ( Something hurts )      ( Change today )

 This week                          Calendar    >
  M    T    W    T    F    S    S
 Change your week                               >
 Train something else                           >
 My workouts                                    >
 Exercises                                      >
 Push-ups                      60 today   [ +10 ]
```

| Element | Does |
|---|---|
| Card | The same decision and the same words as Home. The full reason is behind "Why this one?" in See exercises |
| The two buttons | The same component as on Home, the same place under the card |
| A day in the week | Opens that day: workout or what happened, and under it **Change this day** |
| Calendar | The month, past workouts, practice log, statistics, past check-ins |
| Change your week | 2.9 |
| Train something else | Gym, After practice, Stretching, No equipment, Skill plans |
| Push-ups | +10 counts at once. A tap on the row opens the chart and −10. Moves below the week: NEEDS OWNER OK |

**Paused or sick: one check for every start.** It sits where a workout opens (`LiveSessionLaunch`), and once on the Watch. So it covers the card, the coach's workout, skill drills, My workouts, a shared link, "Try it now", a planned day, search, an unfinished workout and the Watch's own activities. The buttons read the same check and are gone, not grey.
- Paused: "Training is paused until a doctor clears you." [What to do now]
- Sick: "You're resting while you're sick." [I feel better]. The full block while sick is stricter than today: NEEDS OWNER OK.
Exercises can still be looked at.

### 2.8 Something hurts
One page, the same from Home, Body, Workout, Safety & help, search and Tell ATHLE.

```
 (x)
 Where does it hurt?
 Not normal sore muscles.

 Head: a knock, or feeling dizzy                >
 Chest pain, or trouble breathing               >

 [ Neck ]  [ Shoulder ]  [ Arm / wrist ]  [ Back ]
 [ Stomach / sides ]  [ Hip / groin ]
 [ Thigh / calf ]  [ Knee ]  [ Ankle / foot ]
 [ Somewhere else ]

 How much?
 [ A little ]  [ Quite a bit ]  [ A lot ]
 Eagles U16 staff can see where it hurts and
 how much. Tell them yourself too.
 [                  Save                    ]
```

| Part | Behaviour |
|---|---|
| Places | Several can be picked. Places already told today are picked, with "Already saved: Knee". They can only be taken away with **Gone** on Home's pain line |
| Save | Grey with "Pick a place and how much" until both are there. A second report is **added** to the first (`PainReport.joining`), never replaces it |
| Head | Needs no level and no Save. Opens the existing prompt "Stop training now. A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now." Buttons: **Pause my training** and, quiet, **Tapped by mistake**. The first pauses at once and opens the head injury page. The second saves nothing. It can't be swiped away |
| Chest | Needs no level. Saves chest pain for today, so Home shows its card, and opens the existing page When to stop training, the emergency button on top |
| Team line, sharing on | "{Team} staff can see where it hurts and how much. Tell them yourself too." Only teams with sharing on are named |
| Team line, sharing off | "Your team can't see this. Tell your coach yourself." |
| No team | No line |
| After Save | The ending of home-final: "Saved. Today's workout leaves out what hurts. Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away." [OK] · When to get help |
| X with something picked | "Save this first?" [Save] [Don't save] |
| No internet | Saves on the phone at once. The team message waits and is sent later; today it is lost without a word |

The live workout keeps its own prompt, because there is an exercise to stop. The check-in keeps its page and fills in what was told here.
NEEDS OWNER OK, and a clinician reads it first: the two rows on top, "Tapped by mistake", the line about sore muscles and the team lines.

**Emergency number.** With a known number: button **Call 112**, below it "In another country? Use the number there." Without one: no button, "Call your local emergency number." NEEDS OWNER OK.

**Safety & help**, from Me: Something hurts · I hit my head · Call 112 · Need to talk? (free help in your country) · Emergency card · then the seven existing topics by title · the disclaimer in full.

### 2.9 The schedule: four names, no overlap

| Question | Page | Doors |
|---|---|---|
| Is today different? | **Change today** (sheet of home-final) | Home, Workout, status chip, search |
| Is one day in the next week different? | **Change your week** | Workout, last row of Change today, a day in the week, search |
| When do I practice every week? | **Practice days** | Me, Home while unknown, Change your week, search |
| What was, what comes? | **Calendar** | title row of This week, search |

**Change your week**
```
 Your next 7 days
 Change a day. ATHLE moves what fits.
  Today   Upper body
  Wed     Practice
  Thu     Can't train        Moved to Friday: Legs
  ...
 Same every week?      Practice days            >
 Exams or a busy week  [ This week ] [ Next week ]
 Gym days and length                            >
 Back to my first plan
```
- A tap opens the day in place: Practice (on, time) · Game (on, time) · Can't train · No gym that day.
- If a workout has no free day: "Out this week: Legs. No free day left." Never without a word.
- [Undo] takes back the last change, across both weeks. "Back to my first plan" only if something was changed.

**Practice days**
```
 When do you practice?
 With your team, club or coach.
 ( M ) ( T ) ( W ) ( T ) ( F ) ( S ) ( S )
  Mon    5:00 PM, 90 min       Use for all days
  Wed    Add time
 I train on my own

 Team calendar                       Connect    >
 One-time practice                   Add        >
 Kind of practice                    On snow    >
 School hours                                   >
 Usual game time                     Sat 3 PM   >
```
"I train on my own" sets the same empty schedule as today; Me then says "On my own". Two practices on one day ("Add another time") need a change in the stored data and come as their own step.
"One-time practice" is where search's "Add a training" now leads: a coming practice, not a past workout.

**Games.** Home > Next game > **Add** opens the form at once: day, time ("Not sure yet" is fine), opponent (optional). With a game the row opens the Games page. Same form in Change your week, Tell ATHLE and search. The word is the sport's own: Games, Races, Meets, Matches. No tab for games: many athletes have none for months.

**Tell ATHLE.** One page, one name, for what has no button. Doors: Change today > Something else, the row on Body, search, Siri. Under the field: "ATHLE remembers", each line removable, as today. Pain typed without a place opens 2.8 instead of being dropped (F189). In the live workout the microphone is called **Use your voice**.

### 2.10 Me and Settings

```
 (x)
 Maya
 Soccer · Midfielder · In season
 20 days in a row. Rest days don't break it.

 Your plan uses this
  Goals              Speed, Strength            >
  Sport              Soccer · In season         >
  Practice days      Mon, Wed, Thu              >
  Equipment          Full gym                   >
  Gym experience     Some                       >

 [ Safety & help ]     [ Emergency card ]

  Watch & Health     Connected                  >
  My team            Eagles U16                 >
  For parents        Off                        >

  Settings                                      >
  Help                                          >
  ATHLE Pro                                     >
```
- A tap on the name changes the name. The pencil goes; the sport is in the row Sport, with position, format and season dates.
- Empty rows say what to do: "Pick up to 3", "Add your days", "Pick one", "Join". Never "Not set", never "0 days". The line about days in a row starts at 3.
- A value that doesn't fit goes under the title. Never "Midfi…".
- Without an account, under the name: "Save your progress. Get it back on a new phone." [Sign in]. Under 16 where it applies: the existing Ask a parent card, unchanged. My team then says "Needs a parent's OK" and opens the same card.
- Whoever coaches a team also gets "Teams I coach".
- Goals ends with one row: "Train one skill: Skill plans".
- At the sport-change limit: "You've changed sport 3 times this month. You can change again on {date}, or any time with Pro." The rule is today's.

**Settings**, every change saves at once: Reminders · Weight [kg | lb] · Language · Dark mode · Winter icon in winter · **My data**: Backup, Export my data, Shared workouts, Start Campus over · I'm a coach · Privacy, Terms, Contact us · Log out · Delete account · version.
Backup says one of four things: "All saved" (only after a full sync) / "Waiting for internet" / "Waiting for your parent" / "Only on this phone".

**Help**: Show me around · questions and answers · How ATHLE decides · Contact us.

### 2.11 Search

```
 [ What are you looking for?                  ]
 Something hurts                                >
 Change today                                   >
 Add a game                                     >
 Practice days                                  >
 Past workouts                                  >
```
After use, the last three picks stand above them.

| Typed | First |
|---|---|
| head, concussion, knock, passed out | Head injury |
| dizzy, faint, chest pain, can't breathe | When to stop training, emergency button on top; then "Head: a knock, or feeling dizzy" |
| hurt, pain, sore, knee, back, any place | Something hurts, before exercises |
| A visible title in the athlete's language | That page |
| An old name | The page under its new name, small: "earlier: Edit week" |
| weight, log out, delete account | The row itself, not the top of a page |
| Nothing found | Nothing for "xyz". · Tell ATHLE (text filled in) · All exercises |

New entries: Something hurts, Tell ATHLE, Change today, Change your week, Emergency card, How ATHLE decides, Language, Dark mode, Winter icon, Shared workouts, Start Campus over, Redeem a code, Push-ups, Long reads, Step by step, About you, What ATHLE knows about you, What changed, HRV, Health data, Travel tips, Exams, ATHLE remembers. "TeamSnap" and "delete twin" keep working. Unread lessons are found too (B141).
The two safety groups are new in all seven languages: NEEDS OWNER OK.

**One way to open things** (search, links, reminders, widgets, Siri):
1. A live workout is never closed. "Opens after your workout."
2. A form with something typed asks: "Leave without saving?" [Leave] [Stay]. The pain page asks "Save this first?".
3. Any other sheet closes, then the page opens over the right tab.

**Without internet** all four tabs, search, pain, the schedule pages, downloaded lessons and Tell ATHLE work. Team code, sign-in, calendar links and sharing say "This needs internet." and keep what was typed.

---

## 3. Change list

"Better if" means tests with people and automatic tests. There are no usage statistics on a server, and that stays so.

**1. Words in the tab bar** · all tabs, `DesignV8.swift` (PillTabBar), `MainTabView.swift`
- Problem: four icons without a word, the bar covers content, a second tap does nothing. Evidence: screenshots demo-campus-me 008 and 012 (push-up chart under the bar), F015, F321, B040.
- Who: everybody new. Solution: 2.2.
- Text before: none. After: "Home · Twin · Campus · Workout", later "Body".
- Effort small. Risk: long words in Spanish at large text; long press shows them.
- Better if: 6 of 8 testers find sleep with the first tap.

**2. One pain page with a door on Home, Workout and Body** · new page, `DailyLoop.swift`, `LiveSessionView.swift`, `SafetyViews.swift`, `TellView.swift`
- Problem: outside a workout pain takes about 16 taps; two pickers act differently for the head; typed pain without a place is dropped; a new report can replace the first. Evidence: F189, F248, persona walks, `PainStore.set`.
- Who: everyone, above all without a check-in. Solution: 2.8.
- Text before: no button. After: "Something hurts".
- Effort medium. Risk: many reports of sore muscles; the line "Not normal sore muscles." guards, and too many is the safer mistake.
- Better if: every tester finds it; test: ankle at 5 PM keeps knee from the morning.

**3. Honest team line and a waiting list for it** · `TeamViews.swift` (HealthShare), pain page
- Problem: the message to the team is dropped silently without internet. Evidence: code `HealthShare.send`.
- Who: team athletes, first the invited 15-year-old. Solution: line in 2.8, queue like the check-in's.
- Text before: none on the pain page. After: "Eagles U16 staff can see where it hurts and how much. Tell them yourself too."
- Effort small to medium. Risk: an old message arrives late; it carries its day.
- Better if: a report made in flight mode arrives once, later, with sharing still on.

**4. One check before every start** · `TodayView.swift` (LiveSessionLaunch), `WorkoutTabView.swift`, Watch
- Problem: after a head knock or while sick other workouts can still be started; one Save in the day chip lifts the pause. Evidence: B090, B150.
- Who: anyone hurt or ill. Solution: 2.7.
- Text before: a Start button. After: "Training is paused until a doctor clears you."
- Effort medium. Risk: one start is forgotten; the check sits at the opening, not at the buttons.
- Better if: the test passes for all ten starts in 2.7.

**5. Change today replaces "Normal day"** · top bar, `HomeView.swift`, `WorkoutTabView.swift`
- Problem: the chip has a sun and reads like weather; its page mixes sport and illness. Evidence: screenshots 008, 012, 020; B150.
- Who: everyone. Solution: sheet of home-final, button on Home and Workout.
- Text before: "Normal day". After: "Change today".
- Effort medium. Risk: sick athletes on Body or Campus see no button; the chip appears there while sick, and search shows it before typing.
- Better if: "You can't train today" is solved with the first tap by 6 of 8.

**6. Twin becomes Body, ATHLE does the talking** · `AcademyHomeView.swift`, `l10n/`, Watch, Siri, Help
- Problem: 58 texts contain "twin", in about 24 of them it acts like a person beside ATHLE; the icon shows two people. Evidence: F285, F286, screenshot 008.
- Who: newcomers. Solution: 2.1, texts in section 8.
- Text before: "Your twin needs to get to know you. Start with the five-minute interview." After: "3 questions about you".
- Effort medium. Risk: sounds like weight, "Körper" more than "Body"; the test can stop it.
- Better if: at most 1 of 8 says weight, looks or dieting.

**7. Words before numbers** · `BodyScores.swift`, `BodyScoresViews.swift`, `TwinStageViews.swift`
- Problem: hours, percent, 0 to 10 and 1 to 4 on one picture; Legs 3 is worse than Core 1. Evidence: screenshot 008, F287.
- Who: all, most the youngest. Solution: 2.1 and 2.4.
- Text before: "Strain · rest 0.0", "Muscle readiness Legs 3 Core 1 Upper body 1". After: "Trained today: A lot", "Legs tired".
- Effort small to medium. Risk: experienced athletes miss a number; the percent stays, the rest is one tap away.
- Better if: 7 of 8 say no to squats when they read "Legs tired".

**8. Body without empty boxes** · `AcademyHomeView.swift`, `BodyScoresViews.swift`
- Problem: day 1 shows "–", "0.0", "1 1 1" and four empty tiles. Evidence: fresh-de 041, F313, F314.
- Who: newcomers. Solution: first days in 2.4.
- Text before: "Schlaf · learning / Lernt". After: "After your first check-in".
- Effort small. Risk: the page looks short on day 1; that is the point.
- Better if: no state prints a dash, a zero or "Learning".

**9. One page What changed** · `AcademyHomeView.swift`, `TwinChanges.swift`, `TrendsViews.swift`, `PerformanceViews.swift`
- Problem: six pages answer one question, up to five levels deep; the runner finds no distance; "Improvements" also lists drops. Evidence: F340, runner persona, B117.
- Who: athletes with data. Solution: 2.5.
- Text before: "Improvements", "Every change", "How are you changing?". After: "What changed".
- Effort medium to large. Risk: one long page; filters keep it short.
- Better if: the runner finds distance per week in 3 taps.

**10. Honest page, honest delete** · `AcademyHomeView.swift`, `AcademyStore.swift`, `CloudSync.swift`
- Problem: "Extra information" sounds like small print; "Delete twin" can bring hidden lines back without saying so. Evidence: `AcademyStore.delete`.
- Who: all who care about privacy. Solution: 2.6.
- Text before: "Extra information", "Delete twin". After: "What ATHLE knows about you", "Delete my answers and added records".
- Effort small. Risk: legal texts; they keep "twin" until they were read.
- Better if: testers can say after the dialog what stays.

**11. Workout in the order people look for it** · `WorkoutTabView.swift`, `PushUpViews.swift`
- Problem: four lines of reasons, then push-ups, and the week only starts below the first screen (at 1,060 pt on a phone 874 pt high). Evidence: screenshot 012 ("34 pushing sets this week, 0 pulling").
- Who: newcomers and runners. Solution: 2.7.
- Text before: "Training calendar", "Other workouts", "Edit week". After: "Calendar", "Train something else", "Change your week".
- Effort medium. Risk: push-up fans scroll once; +10 stays on the row.
- Better if: "What do you train on Thursday?" is answered without a search.

**12. Seven days ahead, across the weekend** · `WeekBendView.swift`, `WeekBend.swift`, `PlanStore.swift`
- Problem: Edit week works on one plan week; on a Saturday Monday can't be blocked; US phones show two different weeks; a workout can vanish. Evidence: B095, B156, `BusyDays.moveOff`.
- Who: runner, swimmer, team athletes. Solution: 2.9.
- Text before: "Edit week". After: "Your next 7 days. Change a day. ATHLE moves what fits."
- Effort large. Risk: Undo over two weeks; test it for Saturday, Sunday and Monday.
- Better if: no workout disappears without a line.

**13. Practice days with times** · `ScheduleViews.swift`, `ProgressModels.swift`, `HomeView.swift` (PracticeDaysSheet)
- Problem: no screen sets a weekly practice time, though search promises "Practice days and times"; seven sections stand open. Evidence: F209, B096.
- Who: every team athlete. Solution: 2.9, together with home-final change 7.
- Text before: "Practice schedule · Tap to change". After: "When do you practice?"
- Effort medium; two times a day is its own step, large.
- Risk: athletes alone feel left out; "I train on my own".
- Better if: a watch workout in the entered time is no longer asked about.

**14. A door for the first game** · `HomeView.swift`, `CompetitionViews.swift`
- Problem: without a game there is no row, so no way to add one. Evidence: F210, day-1 persona walks.
- Who: newcomers. Solution: 2.9.
- Text before: nothing. After: "Next game · Add".
- Effort small. Risk: useless for athletes without games; one quiet row.
- Better if: 6 of 8 add Saturday's game without help.

**15. Me and Settings** · `MeView.swift`, `SettingsSheets.swift`
- Problem: 26 equal rows on more than three screens, "Soccer · Midfi…", "Not set", a pencil that gets around the sport limit. Evidence: screenshot 016, fresh-de 053 ("0-Tage-Serie"), B178, F229 to F232.
- Who: all. Solution: 2.10.
- Text before: "Training experience · Not set". After: "Gym experience · Pick one".
- Effort medium. Risk: kg/lb, dark mode and log out are one level deeper; search opens the row.
- Better if: equipment and reminders are found in under 10 seconds.

**16. Search that helps** · `AppSearch.swift`, `FuzzySearch.swift`, `HomeView.swift`, `MainTabView.swift`
- Problem: app functions are only found by English words, every hit opens over Home, pain leads to articles. Evidence: F333, code AppSearch 74 to 138.
- Who: everyone not typing English. Solution: 2.11.
- Text before: "Popular". After: "What are you looking for?"
- Effort medium. Risk: safety word groups in languages nobody here speaks; a native speaker checks them.
- Better if: the automatic test finds every visible title first, in all seven languages.

**17. One way to open things** · `MainTabView.swift`, `IntentRoute.swift`, `DeepLinks.swift`
- Problem: a tapped reminder or widget seems dead while a sheet is open. Evidence: B024, B031, B034, B038.
- Who: everyone with reminders. Solution: rules in 2.11.
- Text before: none. After: "Opens after your workout."
- Effort medium. Risk: a form is closed; rule 2 asks first.
- Better if: the test passes for every route with Me, check-in and a workout open.

**18. Labels that are wrong today** · `LiveSessionView.swift`, `GymSetupView.swift`, `PaywallView.swift`, `HealthMetric.swift`, `BenchmarkViews.swift`, `Safety.swift`, Watch
- Problem and text: see "Faults" in section 8. Evidence: F288.
- Who: everyone who follows a label. Effort small, risk low.
- Better if: no text names a place that doesn't exist.

**Order of work**

| Step | What | Owner OK |
|---|---|---|
| 0 | F189, B150, B090, the dead Check in button (B001), pain texts in one language (B120, B253, B254) | no |
| 1 | Change 1 with today's word Twin, one-figure icon; change 18, except the safety text about Sick, which waits for step 4 | only "ATHLE's pick" |
| 2 | Changes 2, 3, 4, 14 | yes |
| 3 | Change 17, then 16 (search needs it) | word groups |
| 4 | Change 5, in the release of the new Home. First the button, then the chip goes | yes |
| 5 | Changes 11, 12, 13 | yes |
| 6 | Change 15 | "Goals" |
| 7 | The name test. It can run any time before step 8 | testers |
| 8 | Changes 6 to 10 in one release, all seven languages, Watch, Help, website, store pictures | yes |

---

## 4. Moved functions, old to new

Code names in brackets. "Same" = the place doesn't change. Home's own cards are listed in full in home-final, section 4.

**Bars and Home**
| Function | Old | New |
|---|---|---|
| Tabs (today, academy, campus, workout) | four icons | Home, Body, Campus, Workout |
| Old routes (progress, me) | redirect | Calendar; Me |
| Doors Twin, Campus, Workout | Home | tab bar |
| What's on today (todayPlan) | chip | Change today > Practice or game is different |
| Kind of day (dayStatus: active, sick, travel, holiday) | chip, second sheet | Change today > I'm sick / Travel or holiday; chip while it lasts |
| Head injury pause (concussion) | Safety Center, chip | pain page, chip "Paused", Safety & help |
| Check-in (checkIn), evening (reflection) | Home | Home card and row; search |
| Recovery and sleep bars | Home, second page | Body; one line on Home |
| Sport switch (sports), season word | Home | Me > Sport; the switch stays on Home's card with 2 or more sports |
| Games (competitions, addGame) | row only with a game | Home > Next game, always |
| Game prep (gamePrep) | Home, hub | Home on game day; Games |
| Travel tips (tournament) | row | travel card; Games; search |
| Season review (seasonReview), recruiting profile, PDF | Home, calendar | Home when due; Calendar; profile and PDF are its last rows |
| Pain line (safety) | notice | Home, above the card |
| Coach's private note, team announcement | notice | Home, one message; again in My team > From your coach |
| Workout check (workoutCheck) | opens by itself | message and "Add details", see home-final |
| Past workouts (history) | search, calendar | Calendar; search |
| Search (search) | throws you to Home | over every tab; hits that are a tab (tab) open it |

**Twin, now Body**
| Function | Old | New |
|---|---|---|
| Figure and readings (reading) | Twin | same |
| Score pages (score) | Twin | same, new words |
| Tiles Sleep, HRV, Strength | always | only with data |
| Improvements | rotating tile | row What changed |
| Talk to ATHLE (tell), "ATHLE remembers" | row | Tell ATHLE; list under the field |
| Extra information (extra) | row | What ATHLE knows about you |
| Letters, known lines, strengths, "Not right?" | in there | same page |
| Show hidden lines | in there | foot of the page |
| Learning next, interview | in there | same page; Campus > About you |
| Goals line | in there | same page, opens Me > Goals |
| Evidence (evidence) | tap a line | same: "How ATHLE knows this" |
| Every change (changes), performing, body, mind | up to 4 levels | What changed, four filters |
| Records, tests (tests), Exercise progress (exerciseProgress) | up to 5 levels | What changed > Strength |
| Trends (trends), minutes per week, distance, easy pace, routes | up to 5 levels | What changed > Training |
| All health data (allHealth) | 5 levels | What changed > Sleep & heart; Watch & Health |
| Your week by muscle | no door | Muscles > See your week on the body |
| Helpline (support) | page foot | Safety & help; foot of What ATHLE knows about you; lessons; search |
| Delete twin, how it reads, privacy | page foot | foot of What ATHLE knows about you |
| Name and season on top | Twin | Me |

**Campus**
| Function | Old | New |
|---|---|---|
| Recommended lesson, review, lessons (lesson) | Campus | same, lesson first |
| Campus asks, What you've told Campus | first and last block | one question after a finished lesson; More > About you |
| Training, Recovery, Mental | tiles | Training, Sleep & recovery, Mind |
| Nutrition | first tile | one line until a lesson opens, then a tile |
| Sport guide, Know your position (sportGuide) | rows | tile Your sport |
| Pathways, Long reads, Mental skills (mentalSkills) | sections | More |
| Lesson buttons (checkin, support, emergency) | lesson | same, opened after the lesson has closed |

**Workout**
| Function | Old | New |
|---|---|---|
| Today's workout, Preview, Edit exercises | card | card; "See exercises" with Edit exercises |
| Edit week | button | Change your week; a day > Change this day |
| Training calendar (progress), log practice (practiceLog), statistics, past check-ins (checkIns) | row | title row This week > Calendar |
| Gym, After practice, Mobility, Travel (workoutMode), gym day (gymDay) | Other workouts | Train something else; planned days in the week |
| Skill plans (skillPlans, skill) | row | Train something else; last row of Goals |
| Your body, by muscle | row | Body > Muscles; Calendar |
| Exercise library (library) | row | Exercises |
| My workouts (myWorkout), new (newWorkout), code (addWithCode), share | section | My workouts |
| Gym days and length (planSettings), Back to my first plan | end of page | Change your week, last rows |
| Days without a gym | only through Tell | also Change your week > a day |
| Push-ups | above the week | last row; chart and −10 one tap down |
| Log a workout (logWorkout) | search | Change today > I already trained; search |
| Add a training (addTraining) | search | Practice days > One-time practice; a day in the week |

**Me**
| Function | Old | New |
|---|---|---|
| Name (name) | pencil, search | tap the name |
| Pencil (sport) | top right | gone; Sport |
| Sport, position, season (sports, sportPosition, season) | two rows | Sport |
| Goals (struggles, goals) | card | Goals |
| Practice schedule, calendars, TeamSnap (schedule, calendars) | row | Practice days |
| Exams | inside the schedule | Change your week |
| Equipment (equipment) | row | same |
| Experience, Train under a coach (experience) | row, switch | Gym experience; the switch is on that page |
| Apple Health, Google (health) | row | Watch & Health |
| Safety Center (safety) | row | tile Safety & help |
| Emergency card (emergency) | row | tile |
| How ATHLE decides (decisions) | row | Help; foot of "Why this one?" |
| Team (team), parent (parent) | rows | My team; For parents |
| Coach mode (coach), web sign-in (webLogin) | row, link | Settings > I'm a coach; then Teams I coach. Web sign-in stays a link and is explained there |
| Help and tour (help) | row | Help > Show me around |
| Reminders (reminders), weight, language, dark mode, winter icon | rows | Settings |
| Pro (upgrade), Redeem a code | rows | ATHLE Pro; "Have a code?" at its foot |
| Export (dataExport), Shared workouts (shared), Reset Campus, backup | rows | Settings > My data |
| Privacy, Terms, Support (link), version | rows | Settings |
| Log out, Delete account | end of page | end of Settings |
| Sign in, Ask a parent card | end of page | under the name, texts unchanged |

**From outside**
| Entrance | Goes to |
|---|---|
| Siri (workout, checkIn, reflection, logPractice, tell) | same functions, old phrases keep working |
| Widgets, reminders, coach messages | exactly the page they talk about |
| Links, QR codes (team, workout, code, webLogin), NFC card | same |
| Watch | same pages, new words |

---

## 5. Decisions for the owner

All **NEEDS OWNER OK**.

| # | Decision | Earlier decision | Why it confuses | I recommend | On a no |
|---|---|---|---|---|---|
| 1 | Twin is called Body, ATHLE does the talking | V10, 2026-12-08; Digital Twin, 2026-11-18; "everything turns into the twin", 2026-11-27 | A second person, two speakers, nobody knows who decides | Yes, if the test passes | "Twin" with one figure and "How you're doing today"; ATHLE still speaks |
| 2 | Campus may become Learn, only if the test says so | V10, 2026-12-08 | Also a weak word by our own judgement, but it points the right way | Let the test decide | Campus stays |
| 3 | Strain becomes Trained today, muscles in words, recovery word before the percent | V10, 2026-12-08 | An injury word; 3 is worse than 1; "11 %" reads like a bad mark | Yes | "Strain today" with the line; "Legs · Tired" beside the number |
| 4 | Chip "Normal day" goes | same top bar on every tab, 2026-12-09 | Looks like weather | Yes, together with the button | Keep it, but call it "Change today" |
| 5 | Pain page: doors, the rows Head and Chest on top, "Tapped by mistake", "Not normal sore muscles.", team lines, search words | Pain paths are fixed | No way to report pain outside a check-in; one wrong tap pauses until a doctor clears it | Yes, read by a clinician first. The most important door in the app | Doors with today's picker; the head pauses at once; no team line |
| 6 | Emergency number as a button with the line for other countries | Emergency texts are fixed | "Your local emergency number" is no help in a hurry | Yes | Today's sentence |
| 7 | While sick nothing can be started | Sick eases the plan, other workouts stay open | Home says rest, another tab says Start | Yes, "I feel better" is one tap away | Only the head injury pause blocks |
| 8 | Tell ATHLE is the one name, and has a door in Change today | V10 moved it to the Twin as "Talk to ATHLE" | Two names, one of them also the microphone | Yes | Only the row on Body |
| 9 | One page What changed; no rotating Improvements tile | 2026-11-19, 2026-12-02, V10 | Six pages for one question; "Improvements" lists drops | Yes | Keep the pages, linked from one list |
| 10 | "Extra information" becomes What ATHLE knows about you; name and season leave the top of the page | V10; 2026-11-27/28 | Sounds like small print; the first lines say nothing about the body | Yes | Old order, new name |
| 11 | Nutrition is a tile only once something opens; Mental becomes Mind, Recovery becomes Sleep & recovery, Read recommended becomes Picked for you | V10, 2026-12-08 | The first tile leads nowhere; "mental" is an insult at school; Recovery is also a score | Yes | Nutrition last instead of first |
| 12 | Push-ups below the week, chart one tap down | 2026-11-29 | The week is off the screen | Yes | Order stays, chart closed |
| 13 | Edit week becomes Change your week; "You pick" becomes ATHLE's pick; Development Goals becomes Goals | 2026-11-27, 2026-11-19, wording rule | "You pick" says the opposite of what happens | Yes | Keep single names |
| 14 | What's new shows only after an update | first launch too, 2026-12-16 | A newcomer would read "Twin is now Body" | Yes, same as home-final 14 | On the first launch a text without renames |
| 15 | At accessibility sizes readings stand above the figure | always beside the body, 2026-12-02 | They don't fit there | Yes, only these sizes | Smaller figure |

**Not touched:** four tabs and their order, one plan decision, one home per thing, age gate, parental consent, wording of pain and emergency advice, privacy promises, prices, Pro limits, free safety, V9, no nutrition tracking.

---

## 6. Numbers, old and new

Old words from the screen audit, new words counted on the wireframes above (English, examples included). Not measured on a phone.

| | Old | New |
|---|---|---|
| Words in the tab bar | 0 | 4 |
| Words on Me, whole page | 190 | about 55 |
| Rows on Me | 26 | 11 and 2 tiles |
| Words on Body, established athlete | 95 | about 50 |
| Words on Body, day 1 | 80 | about 35 |
| Words on Workout, whole page | 165 | about 35 plus the card's reason |
| Words on Campus | 240 | about 40 |
| Different scales on the body picture | 4 | 2 (hours, and words with one percent) |
| Texts in which the twin acts | about 24 | 0 |
| Pages that answer "what changed" | 6 | 1 |

| Taps from Home | Old | New |
|---|---|---|
| Report pain outside a workout | about 16, or 4 through a hidden page | 4 |
| Can't train today | 3 | 2 |
| Can't train Thursday | 4 | 4, now also across the weekend |
| Add the first game | 4 to 5, no visible door | 3 |
| Add a lift record | 5 | 4 |
| Distance per week | no named place | 3 |
| Helpline | 3 | 3 |
| kg or lb | 2 and a long scroll | 3 |
| Log out | 2 and three screens of scrolling | 3 |

Rare things get one tap deeper. That is the price for a Me that fits on about one screen.

---

## 7. Before and after: Body

**Before** (demo-campus-me 008). Phone frame, light mist. Top: round button with M, "Twin", a wide chip with a sun "Normal day", magnifier. Large "Maya", below a grey line that wraps: "Midfielder · Soccer · In-season · until February 20 · 3 weeks of your data". A white card with a red edge and four lines about the knee. A violet card with a dotted body and four readings: "Sleep · usual 8 h 30 min", "Recovery · low 11 %" with ten dots, "Strain · rest 0.0" with ten dots, "Muscle readiness" with boxed 3, 1, 1. In the corner "Read 10:04 AM Watch 2 check-ins". A tab bar without words covers the tiles; the chosen icon shows two people. Note beside the boxes: "Which is better, 3 or 1?"

**After.** Same frame, same violet card, same body: the look stays, only the words change. Top: M, "Body", small under it "How you're doing today", magnifier. The knee card stays on top, unchanged, because pain always leads. In the violet card four short readings in large thin type: "8 h 30 min, as usual", "Low" with a small "11 %", "Legs tired", and only when something is logged "Trained today: A lot". No dots rows, no boxes, no time stamp; those are on the pages behind. The legs glow as before. Below: three small tiles, then four plain rows ending in "Something hurts" and "Tell ATHLE". Solid tab bar with four words, one figure chosen.

Second pair, small: Me before (nine headings, 26 rows, three and a bit screens as one long strip) and after (one screen). Caption: "Same functions. Everything rare is behind one row."

---

## 8. Small stuff

### Faults to correct at once
| Now | New | Why |
|---|---|---|
| Talk to ATHLE (live workout, switches the microphone on) | Use your voice | It is no conversation |
| You pick (gym page) | ATHLE's pick | ATHLE chose. Decision 13 |
| Always free: … the Academy, teams. | Always free: check-in, your plan, every workout, logging, Watch, a few lessons every day, your body today, teams. | No tab is called Academy, and Campus has a daily limit |
| Saved. Your iPhone and your twin pick it up. (Watch) | Saved. Your iPhone gets it next time it's near. | On a run without the phone "saved on your iPhone" would be false |
| Health heading Body (holds weight) | Temperature and weight, last in the list | "Body" is only the tab |
| Tests heading Body | Speed and power | same |
| Set your day to Sick / rest on Home and the plan backs off. | Tap Change today, then I'm sick, and the plan backs off. | The old door goes. Safety text, decision 5 |
| Test your sprint (Academy → Performances → Tests) … | Test your sprint to see if you got faster too. [Add a sprint test] | A button instead of directions |

### Texts in which the twin spoke
| Now | New |
|---|---|
| Your twin learned something new: … | ATHLE learned something about you: … |
| Your twin shaped this | The change itself: "Shorter today. You slept less than usual." |
| What does your twin change? | What did ATHLE change for me? |
| What the twin reads here | Where this comes from |
| Your twin is learning you. Check in each morning … | ATHLE is getting to know you. After about two weeks of check-ins you'll see your first patterns. |
| Your twin learns your usual sleep from 14 nights: 5 so far. | 5 of 14 nights. Then you see what's normal for you. (on the sleep page only) |
| Your twin learns your usual week from 3 weeks of training. | After 3 weeks you'll see your normal week. |
| Create my twin / Meet your twin | 3 questions about you / See how you're doing |
| With a watch, your twin also reads your body signs. | A watch adds your sleep and heart. |
| A new letter from your twin is inside | A new letter for you |
| Your twin sees short nights before {events}. Bed 30 minutes earlier … | Your nights are often short before {events}. Try 30 minutes earlier, three nights before. |
| Picked for you by ATHLE Coach, from your twin | Picked for you |
| Opens your twin / In your twin | See it in Body |
| … and the twin won't compare that week's sleep with your usual. | At most two shorter workouts that week. Its sleep doesn't count toward your normal. |
| They shape your twin and what Campus suggests. | Only you see your answers. They help Campus pick lessons for you. |
| You told your twin that after a mistake you … | You said that after a mistake you … |
| You told your twin how big moments feel for you. | You said how big moments feel for you. |
| An account backs up your plan, your workouts and your twin. | An account saves your plan, your workouts and what you told ATHLE. It works without one too. |
| Its sets leave your history, progress and the twin's analysis. | Its sets leave your history and your progress. This can't be undone. |
| They're in your twin, under More insights into your health. | You'll find them in Body, under What changed. |
| Your twin is still reading your data. | One moment. |
| The first ones are picked from what your twin reads. Three a day are free. | Short lessons, picked for you. Three a day are free. |
| The twin reads your check-ins, sleep, training and games … (Help) | Body shows how you slept, how rested you are and which muscles are tired. Compared only with you. |
| On the twin, the shaded band is your usual range. … | In Body, the shaded band is your normal range. A few dots outside are fine. Several on one side are worth a look. |
| Your training, check-ins and twin stay. (Reset Campus) | Your training, check-ins and answers stay. |

The event word is stored in the grammatical case each language needs. The rest of the 58 texts follow the same rule: ATHLE learns, notices and asks; Body is a place and never does anything.
**Privacy and team texts** never say "what ATHLE knows about you is yours alone", because a team can see readiness and training. The page is named instead: "Never what you write, and never your page What ATHLE knows about you. Pain only if you turn on sharing." Privacy page: "your private answers and records (earlier called the twin)". Until whoever checks the legal texts has read this, they keep the old word.
"Twin" stays in code names, links, saved data and search words.

### Renames, in two waves
- **First**, with pages that are rebuilt anyway: Body, Trained today, Muscles, Tell ATHLE, What ATHLE knows about you, What changed, Change your week, Practice days, Safety & help, ATHLE's pick, Sleep & recovery, Mind, Picked for you, About you, Use your voice.
- **Only when their page is touched**: Records and tests, Step by step, Mind exercises, Watch & Health, For parents, I'm a coach, Exercises, Calendar, Goals, Gym experience, Train something else. Until then the old name stands in the new place.
- **Left alone:** Skill plans, Long reads, Push-ups, Emergency card, Equipment, My team, My workouts, Season review.

### What's new, once, only after an update
The first two lines come with steps 2 and 4, the others with step 8 or 6.
| Title | Detail |
|---|---|
| Something hurts? | One button on Home and Workout. |
| Today is different? | Tap Change today. Your plan adapts. |
| Twin is now Body | Same page, same data. |
| Me is shorter | kg or lb, dark mode, reminders and log out are in Settings. |
| Can't find something? | Search knows the old names. |

### German
| English | German |
|---|---|
| How you're doing today · Short lessons | So geht's dir heute · Kurze Lektionen |
| Something hurts · Change today | Etwas tut weh · Heute ändern |
| Change your week · Change this day · Calendar | Woche ändern · Diesen Tag ändern · Kalender |
| Practice days (row / page) | Teamtraining / Wann hast du Training? Mit Team, Verein oder Coach. |
| I train on my own · On my own | Ich trainiere allein · Allein |
| Change a day. ATHLE moves what fits. | Ändere einen Tag. ATHLE verschiebt, was passt. |
| Out this week: Legs. No free day left. | Fällt diese Woche aus: Beine. Kein Tag mehr frei. |
| Recovery: Good / OK / Low | Erholung: Gut / OK / Niedrig |
| Trained today: A little / Medium / A lot / Very much | Heute trainiert: Wenig / Mittel / Viel / Sehr viel |
| Muscles: Ready / Almost ready / Tired / Very tired | Muskeln: Erholt / Fast erholt / Müde / Sehr müde |
| HRV line | Wie stark sich die Zeit zwischen deinen Herzschlägen verändert. Vergleiche nur mit dir selbst. |
| What changed · What ATHLE knows about you | Was sich verändert hat · Was ATHLE über dich weiß |
| Safety & help · Need to talk? | Sicherheit & Hilfe · Willst du reden? |
| Where does it hurt? Not normal sore muscles. | Wo tut es weh? Muskelkater zählt nicht. |
| Head: a knock, or feeling dizzy | Kopf: Stoß oder schwindelig |
| Chest pain, or trouble breathing | Schmerzen in der Brust oder Atemnot |
| Pause my training · Tapped by mistake | Training pausieren · Aus Versehen getippt |
| {Team} staff can see where it hurts and how much. Tell them yourself too. | Das Team {Team} kann sehen, wo es wehtut und wie stark. Sag es auch selbst. |
| Your team can't see this. Tell your coach yourself. | Dein Team sieht das nicht. Sag es deinem Coach selbst. |
| Save this first? | Erst speichern? |
| In another country? Use the number there. | In einem anderen Land? Nimm die Nummer dort. |
| Training is paused until a doctor clears you. | Training ist pausiert, bis eine Ärztin oder ein Arzt es erlaubt. |
| You're resting while you're sick. | Du bist krank und ruhst dich aus. |
| Delete my answers and added records | Meine Antworten und eigenen Rekorde löschen |
| Picked for you · Mind · Mind exercises · Step by step | Für dich ausgesucht · Mental · Mentaltraining · Schritt für Schritt |
| Nutrition lessons come later. | Lektionen zur Ernährung kommen später. |
| Temperature and weight · Speed and power | Temperatur und Gewicht · Schnelligkeit und Kraft |

- "Legs tired" and its like are whole translated sentences, one for each body part and state, never glued together.
- The person button is "Profil" in German; Help says "Tippe oben links auf den runden Knopf (Profil)".
- The two buttons stand one below the other if both texts don't fit. Text is never cut or shrunk.
- "Back" is "Zurück" in the German file, also as a body part. The place needs its own key (home-final step 0). The same goes for "Body" the tab and "body" elsewhere.
- Old translated titles become search words by tool before the texts change: Belastung, Muskelbereitschaft, Weitere Informationen, Woche bearbeiten, Trainingskalender, Teamtrainingsplan, Übungsbibliothek, Wettkämpfe, Mentale Fähigkeiten, Mit ATHLE sprechen, Entwicklungsziele, Coach-Modus, Sicherheitscenter; the same for every language.
- A native speaker from sport reads every language before step 8; safety lines also a clinician.

### The test that decides the names
16 people aged 13 to 20 who don't know ATHLE, under 18 with a parent's OK. Clickable picture, no help. Eight see Twin and Learn, eight see Body and Campus. Nobody sees both. At least half in German, because "Körper" sounds more like weight than "Body".

| Task | Good |
|---|---|
| Only the bar: "Where do you see how you slept?" / "Where do you find a lesson about sleep?" | 6 of 8 at the first tap, each |
| "What do you expect behind this word?" (Body) | At most 1 of 8 says weight, looks or dieting |
| "Your knee hurts, you're not working out." / "You can't train Thursday." / "You have a game Saturday." | 6 of 8; for the knee everybody |
| "Legs tired. Would you do squats?" | 7 of 8 say no |
| "Trained today: A lot. What does that mean?" | 7 of 8 say "I already trained", not "a lot is coming" |

Fixed beforehand: Body fails one of its two rows, the tab stays Twin with one figure. Campus fails and Learn passes, it becomes Learn (Lernen, Aprender, Apprendre, Impara, Aprender, 学ぶ) in the same release. Body and Twin both fail: Twin stays until a third word, "My day" or "Me today", was tested. Sixteen people find big mistakes. They prove no percentages.

### What was decided about the objections
| Objection | Answer |
|---|---|
| N01 one pain page | Accepted. Changed: instead of a new question the head shows ATHLE's existing stop text with two buttons |
| N01 "Chest" also as a sore muscle in the list | Dropped. Chest always leads to the stop page, as home-final treats every chest report as serious |
| N02, N03, N04, N05 | Accepted: 2.8 and 2.11 |
| N06, N07, N08 | Accepted: 2.6 and the texts above |
| N09, N10, N11 | Accepted: 2.7, faults, What's new |
| N12, N13 | Accepted: section 4 |
| N14 | Accepted: search over the tab is step 3 |
| N15, N16 | Accepted: 2.4 and 2.5 |
| N17 | Accepted as its own later step; until then one time per day, and that is said openly |
| N18, N19, N20 | Accepted |
| N21 | Accepted: amounts instead of intensity. The muscle reason "Trained today" becomes "Used today" |
| N22, N23, N24 | Accepted |
| N25, N26, N27 | Accepted: both names are weak by our own judgement; Twin goes because it points to something wrong |
| N28 | Accepted, texts above |
| N29 | Partly: Calendar moves into the title row; Change your week stays a row because a tap on a day isn't found by everyone |
| N30 | Accepted. "Twin" is the word until step 8 |
| N31 note on Me about moved settings | Dropped as a card, it is one line in What's new |
| N31 setting for numbers | Solved by dropping the switch: percent stays small beside the word, for everyone |
| N32 to N43 | Accepted, each at its place. N41 was an internal wording |
| German "Tut was weh" | Not taken: home-final and the live workout say "Etwas tut weh". One wording everywhere |
| Large text | Accepted: 2.2, 2.4, and Start is always the first button after the pain line |
| "A run still ends the day" | Not a name problem. home-final change 9 solves it in the engine |

### Dropped from the merged design
Switch "Numbers: Words / Words and numbers" · tile "Biggest change" · "Look first" (home-final: "See exercises") · Calendar as its own row · greyed teasers · counters such as "0 of 14 nights" on day 1 · "Nothing is gone" in What's new.

### Fits home-final, with these additions there
Twin reads Body, and its "season word in the Twin header" is only in Me · recovery words Good, OK, Low change on Home in the same build ("Slept 7 h 40 min · Recovery: low") · "Save the pain first?" reads "Save this first?" · "Edit week" reads "Change your week" · "No team practice" reads "I train on my own" · "How ATHLE decides" is in Me > Help · the pain page has the two rows on top.

### Guards against coming back
- A check over `l10n/en.json` fails when Academy, Strain as a score, Muscle readiness, Extra information, Talk to ATHLE or "your twin" returns. Allowed: search words, sources, "hamstring strain", the bracket in the privacy text.
- One function has one home. Another place may show a value or something due, and then opens that home.
- Before an old door is removed, a script compares every sheet, route, tab, link and search target in the code with section 4. It proves that each name has a row. Whether the row is right, a person reads.

END
