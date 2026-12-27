# From first opening to the first finished set: final design

Built from onboarding-merged and onboarding-attack, matched with home-final, checked against the code and both recorded first runs (fresh-en and fresh-de-u16-small).
Nothing was built, run or tested with athletes. "Estimate" means not measured. The tab names Twin and Campus are used as today; the navigation design decides whether they change.

---

## 1. The result in 5 sentences

1. Setup shrinks from 27 or 28 pages to **7**: Welcome, five questions, your first workout; an 8th page with two safety questions comes only before training, so the owner's target of 8 is right and I would keep it.
2. The five questions (birthday, sport, strength experience, place, week) are exactly the ones where a wrong guess makes the first workout wrong or unsafe; everything else moves to the moment it is needed.
3. Setup ends in a real session and not in a tutorial: a workout on a free day, 10 to 12 minutes of easy movement on a practice day, a game day or the day before a game.
4. The six tutorial pages become eight one-line hints that appear at the thing they explain and disappear once it was done.
5. The attack was mostly right: the final version keeps 13-year-olds at beginner level, asks for agreement only after the age is known, gives practice days a first success too, and takes nothing away from people who already use ATHLE.

**90 seconds:** my estimate to the finished plan is 65 to 110 seconds, depending on how much someone reads. It is not measured. The build ships only if the median in the test is under 90.

---

## 2. The screens, one by one

### 2.0 Rules for every setup page
1. One title, at most one line under it, one black button fixed at the bottom. The button is grey until the page can go on.
2. A tap selects, the button moves on. Nothing is preselected, except a sport's usual format.
3. Every answer is saved at once as a draft on the phone. Closing the app reopens the same page with the answers. Nothing is written before the birthday is accepted.
4. Back never deletes an answer. Position is cleared only when a different sport is picked.
5. The bar on top counts the five questions: Birthday is 1 of 5, Week 5 of 5. No bar on Welcome and on the workout page. VoiceOver: "Question 2 of 5."
6. Nothing covers these pages: no icon alert, no Apple Health page, no What's new, no system question.
7. The exercise library loads in the background from the first second. That request says nothing about the athlete.
8. Look (V9): light mist, dark ink, glass tiles, charcoal button. The only coloured surface in setup is a lemon card, on Welcome and on the workout page. Large text: the content scrolls, two columns become one, buttons wrap.
9. "Practice", "game" and "position" are the sport's own words, as whole translated sentences. No sport name is put into a sentence.

### 2.1 Page 1: Welcome
```main
                 ATHLE

  +--------------------------------------+
  | Example                              |
  | Today · 30 min                       |
  | Upper body              (body, upper |
  | Game on Friday, legs rest   half lit)|
  +--------------------------------------+

  Know what to train today.
  Made for your sport and your next game.

  [            Get started             ]
        I already have an account
           I have a team code
```
(The words in brackets describe the drawing and are not shown.)

| Element | Does |
|---|---|
| Card | One still lemon card with the dotted body. Not tappable, doesn't turn. VoiceOver reads it as "Example" plus its lines |
| Get started | Page 2 |
| I already have an account | 2.10 |
| I have a team code | 2.12. Quiet text link |

No terms here: nobody should agree to anything before the age is known.

### 2.2 Page 2: Birthday
```main
  (<)  ==------------------------------
  When's your birthday?
  We use it to set safe training for your age.

   [ Month ]   [ Day ]   [ Year ]

  March 4, 2010 · 16 years old

  [             Continue               ]

  General training information, not medical advice. Talk to
  your coach or athletic trainer before changing how you
  train. Stop and tell an adult if something hurts.
  By continuing you agree to the Terms of Use and the
  Privacy Policy.
```
| Element | Does |
|---|---|
| Three fields | Empty, in the order of the phone's region, number pad open, the cursor moves on by itself. With VoiceOver or Switch Control the wheel appears instead |
| Date and age | Shown back in words once the date is complete. This is the check against a mistyped year |
| Medical sentence | Word for word as today, visible from the start |
| Terms line | Appears only when the full date is 13 or older. **Under 16 in the EU, EEA or Switzerland** there is no "you agree", only the two links "Terms of Use · Privacy Policy", as today, where this group isn't asked to agree either |
| Continue | Active from 13 on. Saves the draft, opens page 3 |

| Case | Text |
|---|---|
| Impossible date | That date doesn't exist. Check the day and month. |
| Under 13 | ATHLE is for athletes 13 and up. Come back once you turn 13. (today's text, hard stop) |
| Under 16, EU, EEA, Switzerland, one line under the age | You can start now. Your training stays on this phone unless a parent says yes. |

### 2.3 Page 3: Sport, with position
```main
  (<)  ======--------------------------
  What's your sport?
  [ Search 60 sports                   ]
  [ Soccer        ]  [ Football        ]
  [ Basketball    ]  [ Volleyball      ]
  [ Track & Field ]  [ Swimming        ]
  [ Tennis        ]  [ Baseball        ]
  All sports
  [             Continue               ]
```
After the tap the tiles fold away:
```main
  Soccer                          Change
  Your position (optional)
  (Goalkeeper) (Defender) (Midfielder) (Forward)
```
| Element | Does |
|---|---|
| Eight tiles | Icon and name, no season word. US list as shown. Germany, Austria, Switzerland: Soccer, Team Handball, Basketball, Volleyball, Tennis, Track & Field, Swimming, Gymnastics. Elsewhere: US list with Rugby for Football and Badminton for Baseball. My choice, not based on numbers |
| Search | Finds names and everyday words. "Running" shows two rows: "Cross Country · long runs, trails" and "Track & Field · sprints, laps, jumps, throws" |
| All sports | The whole list A to Z, one line each |
| Change | Brings the tiles back |
| Position chips | Only for the sports that have positions or formats (17 of 60). No chip = "I play everywhere", which exists today. A format (sand, wheelchair) stands above as "How you play" |
| Continue | Needs only the sport |

Drawn chips carry only the name. "Vertical power · Stiffness" goes.

### 2.4 Page 4: Strength experience (new)
```main
  (<)  ===========---------------------
  How long have you done strength training?
  It sets how much you start with.
  [ I'm new to it                      ]
  [   Less than 6 months               ]
  [ I know the basics                  ]
  [   6 months to 2 years              ]
  [ I train regularly                  ]
  [   More than 2 years                ]
  [             Continue               ]
```
- Three rows, each with a name and a time. They save today's Beginner, Some experience, Experienced.
- **Under 14 the engine always trains at beginner level, whatever is tapped** (change 3). The page doesn't say so.
- Not sure? "I'm new to it" is the careful answer and stands first.

### 2.5 Page 5: Place
```main
  (<)  =================---------------
  Where can you do strength training?
  [ In a gym                           ]
  [   Weights and machines             ]
  [ At home                            ]
  [   With what I have there           ]
  [ No equipment                       ]
  [   Just my body                     ]
  [             Continue               ]
```
| Tap | Saves |
|---|---|
| In a gym | Barbell, rack, plates, bumper plates, dumbbells, kettlebells, cable machine, lat pulldown, bench, box, pull-up bar, med ball, bands, foam roller, bike, rower |
| At home, No equipment | Nothing yet. One optional row opens in place: "Got any of these?" Pull-up bar · Band · Dumbbells · Bench · Kettlebell · Jump rope |

Quiet link under "In a gym" and "At home" after the tap: "Pick from the full list". It opens today's page with all 45 things. Room to sprint, jump or throw stays off, as today, until 2.9.

### 2.6 Page 6: Week
```main
  (<)  ================================
  When do you practice?
  Your workouts go around it.
  (Mon) (Tue) (Wed) (Thu) (Fri) (Sat) (Sun)
         Today
  ( No fixed days )

  Game today or tomorrow?
  [ No ]     [ Today ]     [ Tomorrow ]

  [           Build my plan            ]
```
| Element | Does |
|---|---|
| Day buttons | Several allowed. Today's day has a ring and the word "Today" under it. Two or three letters, never one. Week starts as in the phone's region. On narrow phones and with large text: two rows, 4 and 3. VoiceOver: "Tuesday, today, not selected" |
| No fixed days | An answer like any other. Home doesn't ask again |
| Game row | Slides in only after the days are answered, so the page starts with one question. The black button doesn't move |
| Build my plan | Active when both are answered. "Today" or "Tomorrow" creates the game with "Time not set" |

| Sport | Question |
|---|---|
| Team sports | When do you practice? / Game today or tomorrow? |
| Cross country, track | Which days do you run or train? / Race today or tomorrow? |
| Everyone else | Which days do you train for your sport? / {Race, Match, Meet, Tournament …} today or tomorrow? |

Practice times, a calendar and the kind of practice (pool or dry land) come later, on the row "Practice · Add time" on Home and in Me → Practice schedule.

### 2.7 Page 7: Your first workout
First a thin bar with "Building your plan". It lasts only as long as the work takes, at most 5 seconds. No percent, no invented waiting. Then the same page becomes:
```main
  Your first workout

  +--------------------------------------+
  | Full body · 15 min                   |
  | Right here, no equipment.            |
  | It starts light.                     |
  | (fig)  Bodyweight Squat    2 x 8     |
  | (fig)  Push-Up             2 x 8     |
  | (fig)  Glute Bridge        2 x 8     |
  | 2 more                               |
  +--------------------------------------+
  At the gym right now? 30 min         >

  [               Start                ]
           Look around first
```
The exercises are an example; the engine picks them. Start stays fixed at the bottom while the list scrolls.

| Element | Does |
|---|---|
| Exercise | Opens "How to do it" |
| 2 more | Opens the rest in place, with "Edit exercises" at the end |
| At the gym right now? 30 min | Swaps the card to the 30-minute workout with the athlete's equipment. The row turns into "Not there right now? 15 min, no equipment" |
| Start | Page 8, then the workout |
| Look around first | Home. The same workout waits on its card. No reminder, no comment |

**Who sees which offer first**
| Experience | First | The row |
|---|---|---|
| New, or knows the basics | 15 min, right here | Gym: "At the gym right now? 30 min" · Home: "Got your equipment there? 30 min" · None: "More time? 30 min" |
| Trains regularly | 30 min, own place | "Not there right now? 15 min, no equipment" |

The first two workouts are at most 30 minutes for everybody. That is a rule in the engine (change 4), not only a label. All minutes shown are the engine's own number.

**The line**, first true one: new "Right here, no equipment. It starts light." · basics "Right here, no equipment. A bit of everything." · regularly "Built for your sport, with your equipment."

**The page tells the truth about today**
| Today | Title | Line | Black button | Quiet link |
|---|---|---|---|---|
| Free day | Your first workout | as above | Start | Look around first |
| Practice, nothing planned after it | Practice today | Practice is your training today. First workout: Thursday. | Easy movement · 12 min | Go to Home |
| Practice, and the plan has a workout after it | Upper body | 16 min. Do it after practice. | Start | Look around first |
| Game today | Game day | Save your energy. First workout: Thursday. | Easy movement · 10 min | Go to Home |
| Game tomorrow | Game tomorrow | Just a little today. First workout: Sunday. | Easy movement · 12 min | Go to Home |
| 21:00 to 4:59 | You're all set | First workout: Tuesday, full body. | Go to Home | none |
| Offline | Your first workout | You're offline. This one works anyway. | Start | Look around first |

- Weekday, workout and minutes always come from the saved plan. A weekday, never "tomorrow", so the text is right after midnight too.
- **Easy movement** is the existing mobility session (the engine gives 12 minutes, 10 on a game day). It adds no load, shows how the workout screen works, and is never called the first workout.
- "Practice, and the plan has a workout after it" never appears for "I'm new to it".
- Game tomorrow never offers "right here": two sets of squats don't leave the legs of a beginner fresh.
- Offline the row "30 min" is missing until the library is there.
- Tapped the wrong day? Back leads to page 6 with everything still selected.

**When setup counts as finished:** when the first exercise opens, or with "Look around first" or "Go to Home". Until then closing the app reopens page 7.

### 2.8 Page 8: Anything wrong today?
The page from home-final 2.5. It stands before every workout on a day without a check-in, behind every door, also on the Watch.
```main
  Anything wrong today?

  Does anything hurt?
  Not normal sore muscles.
  [ No ]        [ Yes ]

  Are you sick, or told to rest?
  By a doctor, athletic trainer or coach.
  [ No ]     [ Not sure ]     [ Yes ]

  [          Go to workout             ]
```
| Answer | What happens |
|---|---|
| No, No | The first exercise opens |
| Hurts: Yes | "Where does it hurt?" and "How much?", then Save, unchanged. Then page 7 again with the new list, above it: "We changed it. It leaves out what hurts." If nothing is allowed: Home with its card "No workout today" or "No training today" |
| Head | Today's head injury page, unchanged. Training is paused, no way back to page 7 |
| Sick or told to rest: Yes | Home with its card "Rest up" / "No training until you feel better. Told to rest? Wait until you're cleared." with "When to get help" |
| Not sure | The careful path that exists: light only, and "Tell an adult how you feel." (from 18: "Stop if you feel worse.") |
| Pain still open from before (restored account) | The first block is "How is it now?" with one row for each place, [Still hurts] [Gone], then "Anything else that hurts?" |

Nothing is preselected, the page can't be skipped. A tap on the grey button says: "Answer both questions first." It saves pain and illness, not a check-in. Home asks for no check-in on day 1.

### 2.9 The first set, and what follows
The live design owns this screen. Setup needs from it:
```main
  Warm-up · 1 of 5
  (figure)
  Bodyweight Squat
  8 times
  Do it 8 times, then tap Done.
  [               Done                 ]
  How to do it
  Something hurts? Stop and tap here.
```
- One button from the first second, and its word is "Done".
- The first exercise of the first session is standing, counted and works both sides at once. Not "World's Greatest Stretch, 5 reps", which both recordings show. The same holds for easy movement.
- After the first tap: "First set done · Undo". Later the usual "Saved · Undo". Nothing else moves.

**At the end, two things**
```
  How hard was the workout?
  Very easy · Easy · Medium · Hard · As hard as I can          [ Save ]

  First workout done.
  15 min · 5 exercises          (body, trained parts lit)
  Next: Thursday, 30 min.
  What do you want to get better at?   Pick up to 3.
  (Faster) (Stronger) (Jump higher) (Last longer) (Move better) (Sport skills)
  [ Save ]                                                       Not now
```
- After easy movement: "Done." / "12 min. First workout: Thursday." and the same question.
- The goals are saved as the real ones: acceleration, strength, vertical jump, repeated-effort fitness, movement quality, sport skill. Today's goal page says itself that it changes nothing, and it doesn't.
- After Save with "Sport skills": "Skill drills are in Workout." It changes nothing in the strength plan, so nothing else is promised.
- Who never finished a session and hasn't answered sees one row in Home's "Today": "What do you want to get better at? · 1 min".
- Leaving early: "Stop here?" [Save what I did] [Keep going] [Leave without saving]. Without a set only the last two, and no "First workout done".

### 2.10 Asked later, and exactly when
One uninvited thing a day. Health, pain and a parent's answer always go first. "Not now" ends the message for good, two days without a tap count the same, and the last column always stays.

| When | Where | Text | Buttons | Always in |
|---|---|---|---|---|
| Day 1, after the first finished session | Home message, no page | Want a check-in reminder at 7:15 AM? | Yes · Change the time · No thanks | Me → Reminders |
| Day 2, in the check-in's sleep question | a row inside the question | Fill in from Apple Health | opens Apple's page | Me → Apple Health |
| Day 2, after the check-in | Home message | Is your season on right now? Your workouts stay short until ATHLE knows. | Answer · Not now | Me → Season |
| Day 3 | row in Home's "Today" | 3 questions about you · 1 min | opens them | Twin, Campus |
| From day 4, no device connected | Home message | Do you wear a watch, band or ring? Your sleep can fill in by itself. | Connect · Not now | Me → Apple Health |
| From day 5, after 2 workouts or 3 check-ins | Home message | Save your progress. New phone? Your plan and workouts come back. | Sign in · Not now | Me → Account |
| From the 2nd workout, only when the engine left something out for missing room | workout preview | Add sprints? You need 20 m of clear, flat ground. · Add jumps? You need a floor that doesn't slip, and height above you. · Add throws? You need a solid wall or open space. | I have that · Not here | Me → Equipment |
| 4 weeks after the season ends | Home message | Next season Aug 1 to Nov 30? | Yes · Change | Me → Season |

**The season page:** "Is your season on right now?" with [Yes, until] [Not yet, starts] [Not sure]. The first two open one month list. The usual month is filled in only on US phones, because the stored months are US school seasons. "Not sure" keeps the careful plan.
**While the season is unknown** the plan stays careful in every phase: at most 2 gym days, 30 minutes, the smaller number of sets, no added conditioning. Under "Why this one?" stands: "Kept short until you say when your season is. Add it". Days the athlete set himself always win.
**Room:** not with leg pain, sore legs or the day before a game. "I have that" counts from the next workout.
**Reminder:** only "Yes" opens Apple's question. If iPhone says no: "Messages are off for ATHLE." [Open Settings].

### 2.11 Returning athlete: 2 pages
```
  (<)
  Welcome back
  Sign in the way you did before.
  [        Sign in with Apple          ]
  [        Sign in with Google         ]
```
Then "Getting your training back…" and Home. No birthday, no setup, no hints, no first-week texts, no What's new.

| Case | Text | Buttons |
|---|---|---|
| No account | No ATHLE account with this sign-in. | Start new · Try another way |
| Backup didn't load, server says one exists | We couldn't load your training yet. Nothing on our side is lost. | Try again · Go back |
| Server not reached | We can't reach ATHLE. Check your connection. | Try again · Go back |
| Account without a finished setup | Page 3, known answers filled in | |
| Under 16, no parent's yes known | A parent has to say yes before your training comes back. You can train on this phone until then. | Ask a parent · Start on this phone |

- A failed restore never leads into setup. Today it does, and old answers can be overwritten.
- While a sign-in runs, all buttons rest, so two athletes can't be created.
- "Ask a parent" and "Start on this phone" ask for the birthday first (page 2) if the phone doesn't know it.
- After the yes, old and new training are joined: "We found your old training. Both are here now." Whether the server can join two histories isn't checked. Until it can, the page says before starting: "What you do here stays separate from your old training."
- The Google button stays here for people who already use it. See decision 11.

### 2.12 Under 16 in the EU, EEA and Switzerland: the same 7 pages
The rules don't change: nothing personal goes up without a parent's yes, checked in the app and on the server. Setup sends nothing personal, so it doesn't need the parent. Today this group gets the fullest page of all, cut off on a small phone (fresh-de 007), before the first question about sport.

The parent is asked when something would leave the phone: saving progress, joining a team, the parent summary. The day-5 message becomes: "Save your progress. A parent has to say yes first. Training works without it." [Ask a parent] [Not now]
```
  Ask a parent
  They get an email and decide there.
  [ Your first name (optional)         ]
  [ Parent's email                     ]
  [         Send the email             ]
  What are they agreeing to?
```
| Moment | Text | Buttons |
|---|---|---|
| Sent, same sheet | Email sent to parent@example.com. It can take 10 minutes. Keep training. | Done · Use another email |
| Yes, on Home | Your parent said yes. Save your progress? | Sign in · Not now |
| No, on Home | Your parent said no. Everything stays on this phone, and training works the same. | Got it |

"What are they agreeing to?" opens today's three points. If the email doesn't leave: "We couldn't send it. Check the address and your connection." [Try again]

### 2.13 Invited by a coach: 8 pages, 9 with a typed code
**Web page behind the link**
```
  Join Varsity Soccer
  ATHLE tells you what to train each day. Your coach can send you workouts.
  1  Get ATHLE
  2  Come back here and tap Join
  [ Join ]          Code: K7MP3Q
```
The App Store doesn't carry the link into the app. That is why step 2 is there and why Welcome has "I have a team code".

**Welcome with a known code:** card "Varsity Soccer" / "Your coach invited you." Title "Join your team." Line "A few quick questions first." [Get started]
**Typed code:** "What's your team code?" with [Scan] [Next]. Wrong: "No team has that code. Check it with your coach." Offline: "No connection. We'll keep your code and try again."

Pages 2 to 6 as for everyone. Then, before page 7:
```
  Join Varsity Soccer
  [ Your name on the team              ]

  Your coach sees:
  Your team name, not your real name
  Every day, for the last 14 days: if you checked in,
  and if you're ready, steady or should go easy
  This week: how many workouts and minutes
  Never what you write. Pain only if you turn it on later.
  Leave any time.

  I'm OK with that                      (switch, off)
  [        Join with Apple             ]
                Not now
```
- Every fact of today's list is still there. The switch stays, and the button rests until a name is in and the switch is on. One tap then signs in and joins.
- Success: "You're in Varsity Soccer." Then page 7. If the coach sent a workout for today, it stands first after the pain check: "Speed and core" / "From your coach, Varsity Soccer. 5 exercises, about 15 min." ATHLE's own is the row "ATHLE's workout · Optional today". Exercises that load a sore spot say "Leave out today". Until that check exists, only ATHLE's own workout can be started here.
- Not now or no internet: the code is kept. Home shows "Varsity Soccer is waiting · Join".
- Under 16 without a yes: "A parent has to say yes before you join. We'll keep your code." [Ask a parent] [Start training]. In Me → My team: "Waiting for a parent · Send again". That is what he can show his coach. After the yes: "Your parent said yes. Join Varsity Soccer?" [Join]
- Joining from setup opens no system question. After the first session Home asks once: "Get a message when your coach sends something?" [Yes] [No thanks]. It takes the place of the reminder that day; the reminder comes on day 2 and the season a day later.
- The coach's page shows "Joined today" on the first day, not "Not checked in".

### 2.14 Watch, band or ring: no page in setup
- Nothing ever reads the device answer today, and the first set needs no watch.
- First door: the row in the sleep question on day 2. Second: the message from day 4. Who used one never sees the other.
- "Connect" asks "What do you wear?" with the existing list, then shows only that brand's steps, then Apple's page.
- Something appears at once: "Reading your last 4 weeks…", then "Got 24 nights. Your sleep fills in by itself now." With nothing: "Nothing there yet. Your first night shows up tomorrow."
- A run or swim from before the athlete joined goes quietly into the history. No question about it.
- Wants it on day 1: Me → Apple Health, or search for "watch", "Garmin", "sleep".
- ATHLE opened first on the Watch: "Set up ATHLE on your iPhone first. It takes about a minute."
- Start on the Watch without a check-in asks the two questions of page 8, one per screen. Until that is built, Start opens the Watch's own check-in.

### 2.15 Hints instead of the tutorial
One line inside the element it explains, with a small lemon dot. Never a dimmed screen, an arrow or a cover. One at a time; outside a workout at most one new hint a day. It ends when the athlete does the thing, after 3 showings, or on x. Never on a page about pain, illness or a parent. VoiceOver reads it as part of its element.

| # | Trigger | Place | Text | Ends |
|---|---|---|---|---|
| 1 | First workout, first exercise with reps | Under the number | Do it 8 times, then tap Done. (several sets: Do it 8 times, rest, do it again.) | After the first workout |
| 2 | First timed exercise | Under the clock | Hold until the clock shows 0. | After that set |
| 3 | First rest | Under the ring | Catch your breath. The next set comes up by itself. | After that rest |
| 4 | First exercise with equipment | Under the figure | Don't have this? Swap it. (tap opens the swap list) | One swap, or workout 3 |
| 5 | First weight to choose | Weight card | Pick one you could lift 4 more times. Not sure? Go lighter. | First saved weight |
| 6 | First 3 workouts, everyone | The pain button's own label | Something hurts? Stop and tap here. | The label returns to "Something hurts?". The button never leaves |
| 7 | First visit to the Twin with a real reading | Under the body | Tap a number to see more. | First tap |
| 8 | A game or day off added by hand, from day 3 | Under the saved entry | Faster next time: write "game on Saturday". (tap opens Tell ATHLE) | First use |

Hints 1, 2, 3 and 5 are off for "I train regularly". Everyone with a workout or check-in before the update starts with all hints done.

**Always there:** Me → Help → **Show me around**. Five rows, each opens the place: "Home: what to do today" · "Workout: your training and your week" · "Twin: how your body is doing" · "Campus: short lessons" · "Me: goals, sport, settings". Below: "Show hints again" (counts from the next workout).

---

## 3. Change list

There are no usage statistics on a server, and that stays so. "Better" is seen in tests with people, automatic tests and support messages.

**1. Setup asks five things** · `OnboardingView.swift`, `SetupFlowView.swift`, `SetupComponents.swift`, `OnboardingInsights.swift`
- Problem: 27 to 28 pages; twelve of them only explain, five ask something that changes nothing. Evidence: both recordings, F001, F045, F051, F052. One A/B test (Everlove, about 24,000 people, a couples app) went from 28 to 19 steps and finished setups rose from 78.1 to 86.7 %; its other results were mixed.
- Who: everyone, most of all the 13-year-old who reads nothing. Solution: 2.1 to 2.7.
- Text before: "Keep your training safe. An account backs up your plan, your workouts and your twin. ATHLE works without one too." After: gone from setup; on day 5 "Save your progress. New phone? Your plan and workouts come back."
- Effort medium. Risk: fewer accounts, watches and reminders on day 1. Compare day 7.
- Better if: median to page 7 under 90 seconds, 4 of 5 testers finish without help.

**2. Setup ends in a session** · `SetupFlowView.swift`, `AppTourView`, `AthleApp.swift`, `MainTabView.swift`
- Problem: after setup come a count to 100 %, six tutorial pages, an Apple Health page, then a Home whose "Check in" button is dead (B001). A test by NN/g (70 people, 4 apps) found no benefit from tutorials read up front.
- Who: everyone. Solution: 2.7 to 2.9.
- Text before: "Home opens with one message: how you slept, your recovery and today's plan with its reason. Swipe it for sleep and recovery. The three doors below lead to Twin, Campus and Workout." After: "Your first workout. Full body · 15 min."
- Needed underneath: today `AthleApp` leaves setup the moment a sport is saved. A saved flag "setup finished" replaces that; **everyone who already has a sport counts as finished**; `PlanStore.rebuild` runs before page 7; Health page, What's new and team links wait for the flag.
- Effort large. Risk: existing athletes land in setup if the second point is forgotten; one update test for it.
- Better if: closing the app on page 7 reopens page 7, and 4 of 5 testers finish a set within 3 minutes.

**3. Experience is asked, and under 14 it stays careful** · new page, `TrainingExperience.swift`, all engine calls, `Simulation.swift`
- Problem: nobody is asked, everyone counts as "Some experience" (F143). And a 13-year-old who taps the top answer gets the bigger doses: only the stage looks at the age, sets, reps, jump limit and harder variants don't.
- Who: beginners and 13-year-olds. Solution: one function `effective(age:)`, under 14 always beginner, used everywhere. No answer and no finished workout = beginner.
- Text before: none. After: page 4.
- Effort medium. Risk: some 13-year-olds who use ATHLE today get lighter workouts; that is the intention, tell the owner.
- Better if: age 13 with each of the three answers gives the same workout.

**4. A named session "Right here", and 30 minutes for the first two** · `WorkoutEngine.swift`, `SessionBuilder.swift`, `PlanExplanation.swift`, `TodayEngine.swift`, simulator
- Problem: the first workout of the new soccer player without equipment is "Aerobic intervals" with a bike in it (fresh-de 086, fresh-en 061). The gym session is at least 30 minutes, and the travel session starts with a stretch and speaks of hotel rooms.
- Who: people who install on a sofa. Solution: a new input in the one decision, `TodayEngine.todaysPick`, so Home, Workout, widget and Watch show the same. Order: standing counted warm-up, squat, push, glutes, trunk. Two sets at most, no drill of the sport.
- Text: warm-up "Gets your joints moving." Summary "Strength without equipment. A good first one." Why "You said you're not at the gym, so it needs nothing."
- Effort large. Risk: a second way to decide the day creeps in; the test compares all five places. If it isn't ready in time, page 7 shows the 30-minute workout with the athlete's equipment, or without any.
- Better if: ages 13 to 22, three experience levels and three places run without a safety violation.

**5. Bike and rower are equipment** · `ConditioningEngine.swift`, `exercisesExtra.js`
- Problem: `bike-intervals`, `easy-bike-ride` and `rowing-machine-intervals` are marked "none", and hard intervals try the bike first.
- Who: everyone without a machine, also today. Solution in two steps: first the app itself treats the three as "needs a machine" and allows them to everyone who has a cable machine or lat pulldown; the tag in the content changes only when old builds are gone, because packs are downloaded and old builds have no box to tick.
- Text: two new chips "Bike" and "Rower" in the full list.
- Effort small. Risk: gym members lose bike workouts; the rule above prevents it.
- Better if: no plan without equipment contains a machine. Also check every item marked "none" whose setup names one.

**6. Careful while the season is unknown, and the right year** · `SetupComponents.swift`, `WorkoutEngine.swift`, `MainTabView.swift`
- Problem: the season page fills in US months and in winter the wrong year (B045). A German soccer player in March counts as off-season.
- Who: everyone outside the US, all winter sports. Solution: 2.10; the season is the one that contains today, else one that ended in the last 4 weeks, else the next. Everyone with saved dates counts as answered; the mark is stored under `profile.` so a new phone knows it.
- Text before: "When's your season? We filled in the usual dates for Soccer. Adjust them to your team's." After: "Is your season on right now?"
- Effort medium. Risk: someone ignores it for months and trains less than he could; the line under "Why this one?" stays.
- Better if: updating with 3 or 6 gym days changes nothing in the week.

**7. The first week starts on the joining day** · `PlanGenerator`/`WeeklyPlan`, `TodayEngine.swift`
- Problem: the first week depends on the phone's region (F311), and a free day without a planned gym day turns into intervals.
- Who: newcomers. Solution: the joining day counts as a planned workout unless there is practice or a game today, a game tomorrow, or it is after 21:00. No added conditioning on the first day. Nothing asks about a time before joining (F312).
- Text: 2.7. Effort medium. Risk: a promised day moves; the page reads the saved plan.
- Better if: every joining weekday × free, practice, game today, game tomorrow gives a page that is neither empty nor wrong.

**8. Two safety questions before a workout** · new page, shared with Home, Watch app
- Problem: in both recordings Start worked without a finished check-in. The check-in itself is 8 pages.
- Who: all. Solution: 2.8.
- Text before: 8 pages. After: "Anything wrong today?"
- Effort small to medium, with the Watch medium. Risk: tapped away without reading; the pain button in the workout stays.
- Better if: every door shows it in the test, and all testers with "your knee hurts" find Yes.

**9. Answers are never lost** · `SetupFlowView.swift`, `AgeGateView.swift`, `OnboardingView.swift`
- Problem: closing the app loses everything (B006, B042), Back forgets the birthday (B048) and the position (B047), Back during the download ends in an endless spinner (B041).
- Who: all. Solution: 2.0, rules 3 and 4. Text: none.
- Effort medium. Risk low.
- Better if: closing on every page brings back the same page with its answers.

**10. The age before the agreement** · `AgeGateView.swift`, `OnboardingView.swift`
- Problem: a typed year is easily wrong, and no place to correct it was found in Me. The terms sit on a page that leaves setup.
- Who: all, most of all under 16. Solution: 2.2; Me → Account shows the birthday with "Wrong date? Write to us", which opens the support page. Not freely changeable, because it would open the age and consent gate.
- Text before: "ATHLE is built for athletes 13 and up. We only use this to keep training age-appropriate." After: "We use it to set safe training for your age."
- Effort small. Risk: legal; a lawyer checks the wording for both groups.
- Better if: testers notice a deliberately wrong year.

**11. The library doesn't stop anyone** · new built-in list
- Problem: without internet a first start has no exercises.
- Who: people in a gym basement or on a train. Solution: about 15 bodyweight exercises with names, steps and doses built in, in 7 languages, checked against the pack by a test. The figures are already in the app.
- Text before: "Getting your library ready." (own page). After: "You're offline. This one works anyway."
- Effort medium. Risk: two sources drift apart; the test compares them.
- Better if: with the network off after installing, a set can be finished.

**12. Hints instead of the tutorial** · `AppTourView`, `LiveSessionView.swift`, Twin, `HelpView`
- Problem: 376 words about screens nobody has seen (F024). In a study with 45,000 players help at the moment of need helped in a complex game, and an early manual didn't.
- Who: beginners. Solution: 2.15. Effort medium. Risk: a hint covers something at large text; it sits inside the element.
- Text before: six pages. After: eight lines.
- Better if: 4 of 5 testers tap Done after the first exercise without asking.

**13. Goals that count** · end of the workout, `Struggles`
- Problem: "Pick a focus for your setup preview. This won't change your training plan." The 16-year-old who wants to be faster is ignored (F045).
- Solution: 2.9. Effort small. Risk: he misses that it is asked at all; see decision 13.
- Text before: as quoted. After: "What do you want to get better at? Pick up to 3."
- Better if: "What did you want to tell the app that it never asked?" isn't answered with "my goal".

**14. Returning without losses** · `OnboardingView.swift`, `GoogleSignIn.swift`, backend sign-in
- Problem: a failed restore leads into setup without a word (B043); Google sign-in shows no progress (B044); the parent's yes and the joining date are lost on a new phone (B050, F295).
- Who: everyone with a new phone. Solution: 2.11. Text before: nothing. After: the table there.
- Effort medium, with backend. Risk: wrong comfort; "Nothing on our side is lost" appears only if the server confirmed a backup.
- Better if: airplane mode right after sign-in ends in "Try again", never in setup.

**15. Parent and coach paths** · `AskParentSheet`, `TeamViews.swift`, `CoachAssignments`, `PushSettings`, web invite page, coach dashboard
- Problem: after sending the email nothing changes on the page (B049); joining without an account loses the code (F255); joining opens Apple's message question at once.
- Who: under 16, invited athletes. Solution: 2.12, 2.13. Text before: "Your coach will see, every day:" and a list. After: the same facts, on the join page.
- Effort medium, with backend and website. Risk: the consent gets thinner; it keeps every fact.
- Better if: testers can say what the coach sees and what he doesn't.

**16. Quiet first launch** · `WinterIcon`, `WhatsNew.swift`
- Problem: from December to February "You have changed the icon for ATHLE" covers the first page (fresh-en 001).
- Solution: for new installs the icon never changes by itself; the switch in Me stays, and one Home message offers it after the first week: "Snow on your ATHLE icon?" [Use it] [No thanks]. People who already have it keep it. What's new stays silent on a new install and only remembers the build.
- Effort small. Risk low. Better if: nothing covers Welcome in a December test.

**17. People who already use ATHLE** · update path
- Problem: three repairs could take something from them. Solution: changes 2, 5 and 6 each name their rule. Who has no experience saved and starts the next workout is asked once: "How long have you done strength training?" with the three answers and "Later". Someone in the middle of today's setup keeps the birthday and continues on page 3.
- What's new for this build: "Before a workout we ask if anything hurts." · "Tell ATHLE how long you've trained: Me, Training experience." · "Season dates now follow the right year. Check yours in Me."
- Effort small to medium. Risk: forgotten under time pressure; it is a release condition.
- Better if: an update test with 3 and 6 gym days, a ticked gym and no saved experience changes neither week nor equipment.

**Order of work**
| Step | What | Alone useful |
|---|---|---|
| 0 | Dead "Check in" button (B001), change 5, change 16 | Yes, now |
| 1 | Changes 3 and 6 with tests and the update rules from 17 | Yes |
| 2 | Change 9 and the flag from change 2 | Yes |
| 3 | The short check-in (F055, home-final) | Yes, and it must come before step 5, or day 2 undoes day 1 |
| 4 | Changes 4, 7 and 11 with simulation | Yes |
| 5 | Pages 1 to 8 in one build; tutorial, count and Health page leave in the same build | Only together |
| 6 | End of the workout, hints, later questions, "Show me around" | Yes |
| 7 | Changes 14 and 15, the Watch questions | Yes |

Until step 6, account, device, season and reminder stay reachable in Me. Nothing is missing in between.

---

## 4. Moved functions

| # | Page today | Decision | New place |
|---|---|---|---|
| 1 | Welcome, 3 turning looks | Shorten | Page 1, one still card |
| 2 | Gender | Remove | Nowhere. The answer was never stored or used |
| 3 | Birthday | Keep, faster entry | Page 2 |
| 4 | Account | Ask later | Day 5, Me → Account, joining a team. The terms line moves to page 2 |
| 5 | Sport | Keep, shorten | Page 3 |
| 6 | Position | Merge | Page 3 |
| 7 | Built for Soccer | Show when needed | The workout itself; Me → Sport |
| 8 | What do you want to work on? | Ask later, and make it count | End of the first session, Home row, Me → Goals |
| 9 | Why does that matter? | Ask later | Campus questions, where answers are kept |
| 10 | Season dates | Ask later | Day 2, Me → Season |
| 11 | Season chart | Show when needed | Me → Season, under the dates |
| 12 | Equipment, 45 chips | Shorten | Page 5; the full list one tap away and in Me |
| 13 | Every day is decided fresh | Show when needed | "Why this one?"; Me → How ATHLE decides |
| 14 | Your twin learns you | Show when needed | Twin, while it has no data |
| 15 | Device yes or no | Ask later | From day 4, Me → Apple Health. Lists already given are kept and open the right steps |
| 16 | Connect your device | Ask later | Behind "Connect", steps unchanged |
| 17 | Learn why it works | Show when needed | Campus shows the same four areas |
| 18 | Choose your look | Show when needed | Me → Settings → Dark mode |
| 19 | Reminder | Ask later | Message after the first session, Me → Reminders |
| 20 | Your data stays yours | Show when needed | One line wherever data is asked for; Me → Privacy |
| 21 | Building your plan, 0 to 100 | Merge | First moment of page 7 |
| 22 | Tutorial: Home | Show when needed | One card with one button explains itself; Show me around |
| 23 | Tutorial: check-in | Show when needed | Home card: "Then your training fits you." |
| 24 | Tutorial: Workout | Show when needed | Hints 1 to 6 |
| 25 | Tutorial: Twin | Show when needed | Hint 7 |
| 26 | Tutorial: Campus | Show when needed | The lesson after the 3 questions on day 3 |
| 27 | Tutorial: Me and safety | Show when needed | "Something hurts" on Home; Me → Help |
| 28 | Apple Health page on Home | Ask later | Day 2, inside the sleep question |
| new | Strength experience | | Page 4 |
| new | Week | | Page 6 |
| new | Anything wrong today? | | Page 8; replaces the check-in on day 1 |

Not a page, but moved too: "Remind me" preview → Me → Reminders · "Not now" on the reminder → "No thanks" on the message · library download page → background · Room to move → "Add sprints?" in the preview and Me → Equipment · "Continue without an account" → the normal way, no button needed.

---

## 5. Decisions for the owner

All are **NEEDS OWNER OK**. Before deciding on 1 to 5, please look at the recorded first run `shots/fresh/fresh-en` 001 to 061. Those decisions are only a week old and the reasons are in the pictures.

| # | Change | Earlier decision | Why it confuses newcomers | I recommend | On a no |
|---|---|---|---|---|---|
| 1 | One still Welcome card | Three swiped looks, 2026-12-15 | They turn by themselves and show 72 % recovery nobody has yet | Yes | Three looks that turn only by finger |
| 2 | Account leaves setup | 2026-12-15 | Asks to save something that doesn't exist yet | Yes | A quiet row "Save your progress" on page 7 |
| 3 | Picture pages leave setup | 2026-12-15 | They explain an app nobody has seen | Yes | Keep one: "Every day is decided fresh" |
| 4 | Device, look and reminder later | 2026-12-15 | The answers change nothing on day 1 | Yes | Device as a row on page 5 |
| 5 | No count to 100 %, no tutorial before the app | 2026-12-15 | About 400 words between the athlete and the first workout | Yes | Offer the tutorial after the first workout |
| 6 | Gender page gone | None found in CLAUDE.md | It asks something and says it doesn't matter | Yes | Me → Profile, optional |
| 7 | Two questions on page 6 and on page 8 | One question at a time, 2026-11-28 | It doesn't confuse; splitting costs two pages | Yes, both are short facts | Split both: 8 pages to the plan, 10 with safety |
| 8 | Safety page instead of the check-in on day 1, with "By a doctor, athletic trainer or coach." under the second question | Check-in leads the day; pain texts are fixed | Eight more pages directly after setup | Yes, read by a clinician first | Check-in first, with "Skip for now" |
| 9 | Terms line on page 2 after the age, no "you agree" for under 16 in the region | Legal pass, 2026-12-14 | Its page disappears | Yes, after a lawyer looked at it | Terms line on page 7 above Start |
| 10 | Careful plan until the season is known: 2 days, 30 minutes | 3 or 6 gym days off-season, 2026-11-27 | Six days for someone who only tapped "regularly" | Yes, only without saved dates and never against own settings | 3 days instead of 2 |
| 11 | Google sign-in only on "Welcome back" until Google's review is done | 2026-12-15 | Everyone else sees a button that fails | Yes | Show it everywhere, with an honest error |
| 12 | First two workouts 30 minutes for everyone; under 14 always beginner; new session "Right here" | Gym lengths 2026-11-19; experience set by the athlete; one brain | 50 minutes and big doses on day 1 | Yes, after the simulation | Beginner rule in any case; "Right here" is replaced as in change 4 |
| 13 | Goal question after the first session, not in setup | Goal page in setup, 2026-12-15 | The old one changes nothing | Yes. If two testers miss it, it goes between Place and Week: 8 pages to the plan | Put it there now |
| 14 | Winter icon only after a yes | Automatic December to February, 2026-12-07 | The first thing seen is a system message | Yes | Automatic, but not before day 3 |
| 15 | No What's new on a new install, no Health page over the first Home | 2026-12-16; first-run Health ask | "New" means nothing to someone new | Yes | After the first workout |
| 16 | Coach's page shows "Joined today" | Coach page | He trained on day 1 and looks like he did nothing | Yes | An empty first day |

Not touched: 13 as the lower limit and the birthday as the first question, parental consent, pain, head injury and emergency paths, the medical sentence, privacy, prices, the free daily habit, one plan decision, no nutrition tracking.

---

## 6. Numbers

Old pages and words: counted from the recorded screens. Old taps: 27 recorded buttons plus sport, device and birthday, then estimated. New words: every word in the drawings of 2.1 to 2.9, buttons and lists included, without the drawing notes. New taps: counted; the birthday's 8 digits come on top.

| | Today | New |
|---|---|---|
| Pages to Home or to the plan | 27 to 28 | 7 |
| Pages before the first set | about 37 (setup, Home, check-in, workout) | 8 |
| Words to that point | about 1,430 to Home | 265 to the plan, 298 with the safety page |
| Pages that only explain | 12 | 0 |
| Taps to Home or the plan | about 31 | 13 |
| Taps to the first finished set | about 50 | 18 |
| Answers that must be given in setup | 3: birthday, sport, device | 6: birthday, sport, experience, place, practice days, game |
| Safety answers before the first set | in the check-in, which can be bypassed | 2, can't be bypassed |
| Answers that change nothing | 5: gender, goal, reason, device, look | 0 |
| Things that open by themselves on day 1 | icon alert, tutorial, Health page | 0 |
| Lost when the app closes in setup | everything | nothing |

**By path**
| Path | Pages old → new | Words old → new | Taps old → new | Must answer old → new |
|---|---|---|---|---|
| New athlete | 27 → 7 | 1,370 → 265 | 29 → 13 | 3 → 6 |
| Watch owner | 28 → 7 | 1,430 → 265 | 31 → 13 | 3 → 6 |
| Under 16, EU | 27 → 7 | 1,390 → 272 | 29 → 13 | 3 → 6 |
| Sport not among the eight tiles | 27 → 7 | 1,370 → about 265 | 29 → 15 and typing | 3 → 6 |
| Invited, with the link | 27 and My team → 8 | 1,370 and the join form → about 336 | about 38 → 17 | 3 and code, name, OK → 6 and name, OK |
| Returning | 2 → 2 | not counted → about 17 | 2 → 2 | sign-in |

Pages to the plan; page 8 is the same for all. Pain adds "Where does it hurt?". Taps in Apple's own sign-in aren't counted.

**By kind of day**
| | Free day | Practice or game day, game tomorrow |
|---|---|---|
| Ends in | first workout, 15 or 30 min | easy movement, 10 to 12 min |
| Pages and taps to the first finished set | 8 and 18 | 8 and 18 |
| Goal question | at the end | at the end |
| After 21:00 | page 7 names the day, no session | the same |

**Honest: what is asked in the first five days**
| When | Asked |
|---|---|
| Setup and page 8 | 6 answers and 2 safety questions |
| After the first session | effort, goal (can be skipped), reminder message |
| Day 2 | short check-in (3 pages instead of 8), season message, evening question |
| Day 3 | check-in, 3 questions about you, evening question |
| Day 4 | check-in, watch message if none is connected, evening question |
| Day 5 | check-in, account message, evening question |

Some questions are gone for good (gender, the look, the old goal). Season, goal, room, reminder, device and account are **moved, not removed**. The gain is that each comes with its reason, one a day, and none stands before the first set. Setup itself asks for 6 answers instead of 3; all six change the plan or keep it safe.

**Time, estimate:** 265 words at 200 a minute are about 80 seconds if everything is read, including small print, all tiles and an example nobody has to read. 13 taps take about 20, the date about 6, building up to 5: about 110 seconds. Someone who reads only titles and the answers he needs, about 120 words, comes to about 65. So 90 is reachable but not safe. If the measured median is above 90, the game question on page 6 goes first (the question then stands on page 7: "Game today or tomorrow?"), not the explanations on page 4: without them a 13-year-old can't answer.

---

## 7. Before and after: the end of setup

The most important screen is page 7, because it replaces eight pages.

**Before** (fresh-en 028 to 035). A strip of eight small phone frames. First: white mist, a big thin "50 %", under it "Building your plan" and four lines with ticks. Then six almost equal frames: a violet, red or yellow card with a headline such as "Your day in one message", a paragraph of 30 words, three numbered lines, six dots, a black button "Next". Last: a sheet "Connect Apple Health?" with five icons and five paragraphs, so full that it touches the button. Above the strip: "8 pages, about 500 words, no training yet."

**After.** One large phone frame. Light mist, at the top left only a round back button. Large title "Your first workout". Under it one lemon card, the only colour: "Full body · 15 min" in large thin type, "Right here, no equipment. It starts light." in normal type, then three rows, each with a small flat figure on the left, the name, and "2 x 8" on the right, then a quiet "2 more". Under the card one plain row with an arrow: "At the gym right now? 30 min". At the bottom, fixed, a black button "Start" across the full width, below it quietly "Look around first". No bar, no dots, no icons.
Beside it two small frames with an arrow: page 8 with its two questions, and the first exercise with "8 times" and "Done". Under them: "1 tap", "3 taps", "1 tap".

**The same page on a practice day**, small, below: title "Practice today", one line "Practice is your training today. First workout: Thursday.", a black button "Easy movement · 12 min", quiet "Go to Home".

---

## 8. Small stuff

### What was decided about the objections
| Objection | Answer |
|---|---|
| A1 to A5 | Accepted: change 3, 2.2, medical sentence unchanged, 2.8 with the texts of home-final, flag in change 2. |
| H1 counts stop too early | Accepted: table in section 6, room question moved, short check-in first. |
| H1 reminder only after the day-2 check-in | Not taken: home-final shows it as a message after the first session. It can be ignored, and without it nothing invites a newcomer back on day 2. |
| H2, H3, H4 | Accepted: easy movement on practice and game days, workout after practice named, no leg strength the day before a game. |
| H5, H6, H7, H8 | Accepted: changes 4, 6 and 17; "Right here" is large work. |
| H8 keep the old tag for old builds | Accepted, and turned round: the app rule comes first, the content later. |
| H9, H10 | Accepted: 2.13, and the date shown back. |
| M1 to M9 | Accepted, each at its place in section 2. |
| M10 page 8 after the workout was shown | Kept with "We changed it.": asking about illness before anyone wants to train would hit people who only look around. |
| M11 "I already trained today" on page 7 | Not taken: a fourth choice on the most important page. Home → Change today → "I already trained" does it. |
| M12, L1 to L5 | Accepted: a range instead of a wish, "7 and one more", bar counts five questions, new example card, hints count from the reset, device lists kept. |
| "No practice today?" on page 7 (merged) | Dropped: the athlete tapped it seconds ago, Back changes it, and Home has the link. |
| "Tell my coach when I'm hurt" at joining | Not asked there; stays off in Me → My team, as today. |
| Live card above every question, sport tiles on Welcome (proposal 3) | Dropped: two things to look at, and the birthday must come first. |

### Four lines for home-final, so both files say the same
1. Page "Anything wrong today?": add "By a doctor, athletic trainer or coach." under the second question. German title "Kurz vor dem Start" instead of "Ist heute etwas nicht okay?", because Yes and No get mixed up there.
2. First day with a game tomorrow: "Game tomorrow / Just a little today. First workout: Sunday." with "Easy movement, 12 min". On practice and game days Home keeps its cards; easy movement is the row in Today. After easy movement the card says "Done for today / First workout: Thursday."
3. Messages: season before watch before account, one a day (2.10). New: "Get a message when your coach sends something?" in the reminder's place on the joining day.
4. New row in Today: "What do you want to get better at? · 1 min", until answered or refused. In the first week it counts as the one extra row.

### Details
- Setup doesn't ask for a name. Home then shows only the date; Me → "Add your name" stays.
- A game added in setup has no time. Home offers "Add the time".
- The second practice of a day still can't be entered. Not solved here either.
- Search in setup accepts typing errors and the old names of sports.
- A failed team join never blocks page 7.
- Hints are stored under `tip.`, which is backed up; the draft is not backed up and is deleted when setup is finished.
- Counted on the phone only, without answers: page left, setup finished, first set, first session.

### Tests
- All cases of 2.7 for every joining weekday; page 7 never empty, never wrong about the next day.
- Age 13, 15, 17, 21 × three experience levels × three places: nothing that wasn't named, no jumps or sprints, two sets at most, 30 minutes at most.
- Every start without a check-in shows page 8, from every door. "Sick: Yes" has "When to get help" one tap away.
- Under 16, EU phone: a network log of the whole setup shows nothing personal going up.
- Team joined in setup: no system question before the first session.
- All seven languages at 320 pt and the largest text. Critical: pages 2, 3, 6, 7, 8 and the join page.

**With 5 to 8 people from 13 to 22, new phone, no help, minors with a parent's OK**
1. Welcome for 3 seconds: "What is this app for?" Good: 4 of 5 say training.
2. "Do your first exercise." On a free day and on a practice day. Good: 4 of 5 within 3 minutes.
3. "Your knee hurts. What do you do?" Good: all of them.
4. "Why did it pick this one?" Good: they name one of their answers.
5. "What did you want to tell the app that it never asked?"
This finds problems. It doesn't prove numbers.

### German
| English | German |
|---|---|
| Know what to train today. / Made for your sport and your next game. / Get started | Wissen, was du heute trainierst. / Gemacht für deinen Sport und dein nächstes Spiel. / Los geht's |
| Example / Upper body / Game on Friday, legs rest | Beispiel / Oberkörper / Freitag Spiel, Beine haben Pause |
| I already have an account / I have a team code | Ich habe schon ein Konto / Ich habe einen Team-Code |
| When's your birthday? / We use it to set safe training for your age. | Wann hast du Geburtstag? / Damit dein Training zu deinem Alter passt. |
| March 4, 2010 · 16 years old / That date doesn't exist. Check the day and month. | 4. März 2010 · 16 Jahre alt / Dieses Datum gibt es nicht. Prüf Tag und Monat. |
| You can start now. Your training stays on this phone unless a parent says yes. | Du kannst gleich loslegen. Dein Training bleibt auf diesem Handy, außer ein Elternteil sagt Ja. |
| What's your sport? / Search 60 sports / All sports / Your position (optional) | Was ist dein Sport? / 60 Sportarten durchsuchen / Alle Sportarten / Deine Position (optional) |
| How long have you done strength training? / It sets how much you start with. | Wie lange machst du schon Krafttraining? / Danach richtet sich, wie viel du am Anfang machst. |
| I'm new to it, less than 6 months / I know the basics, 6 months to 2 years / I train regularly, more than 2 years | Ist neu für mich, weniger als 6 Monate / Ich kenne die Grundlagen, 6 Monate bis 2 Jahre / Ich trainiere regelmäßig, mehr als 2 Jahre |
| Where can you do strength training? / In a gym, weights and machines / At home, with what I have there / No equipment, just my body | Wo kannst du Krafttraining machen? / Im Gym, Gewichte und Maschinen / Zu Hause, mit dem, was da ist / Ohne Geräte, nur mein Körper |
| Got any of these? / Pick from the full list | Hast du etwas davon? / Aus der ganzen Liste wählen |
| When do you practice? / Which days do you run or train? / Which days do you train for your sport? / Your workouts go around it. / No fixed days | Wann hast du Training? / An welchen Tagen läufst oder trainierst du? / An welchen Tagen trainierst du deinen Sport? / Deine Workouts richten sich danach. / Keine festen Tage |
| Game today or tomorrow? / No · Today · Tomorrow / Build my plan / Building your plan | Spiel heute oder morgen? / Nein · Heute · Morgen / Plan erstellen / Dein Plan entsteht |
| Your first workout / Full body · 15 min / Right here, no equipment. It starts light. | Dein erstes Workout / Ganzkörper · 15 Min. / Direkt hier, ohne Geräte. Es fängt leicht an. |
| A bit of everything. / Built for your sport, with your equipment. | Von allem etwas. / Für deinen Sport, mit deinen Geräten. |
| At the gym right now? 30 min / Not there right now? 15 min, no equipment / More time? 30 min / Look around first | Gerade im Gym? 30 Min. / Gerade nicht dort? 15 Min., ohne Geräte / Mehr Zeit? 30 Min. / Erst mal umsehen |
| Practice today / Practice is your training today. First workout: Thursday. / Easy movement · 12 min | Heute ist Training / Mehr brauchst du heute nicht. Erstes Workout: Donnerstag. / Leichte Bewegung · 12 Min. |
| Game day / Save your energy. / Game tomorrow / Just a little today. | Spieltag / Spar dir die Kraft. / Morgen ist Spiel / Heute nur ein bisschen. |
| You're all set / First workout: Tuesday, full body. / You're offline. This one works anyway. | Alles bereit / Erstes Workout: Dienstag, Ganzkörper. / Du bist offline. Dieses hier geht trotzdem. |
| Anything wrong today? / Does anything hurt? Not normal sore muscles. / Are you sick, or told to rest? By a doctor, athletic trainer or coach. | Kurz vor dem Start / Tut dir etwas weh? Muskelkater zählt nicht. / Bist du krank, oder sollst du dich schonen? Laut Ärztin, Arzt, Physio oder Coach. |
| Go to workout / Answer both questions first. / We changed it. It leaves out what hurts. | Zum Workout / Beantworte erst beide Fragen. / Wir haben es geändert. Es lässt aus, was wehtut. |
| 8 times / Do it 8 times, then tap Done. / First set done · Undo | 8-mal / Mach es 8-mal, dann tippe auf Fertig. / Erster Satz geschafft · Rückgängig |
| Hold until the clock shows 0. / Catch your breath. The next set comes up by itself. | Halte, bis die Uhr 0 zeigt. / Hol Luft. Der nächste Satz kommt von allein. |
| Don't have this? Swap it. / Pick one you could lift 4 more times. Not sure? Go lighter. | Hast du das nicht? Tausch es. / Nimm eins, das du noch 4-mal mehr schaffen würdest. Unsicher? Nimm weniger. |
| Something hurts? Stop and tap here. / Tap a number to see more. / Faster next time: write "game on Saturday". | Tut was weh? Stopp und hier tippen. / Tipp auf eine Zahl für mehr. / Nächstes Mal schneller: Schreib „Spiel am Samstag“. |
| How hard was the workout? / Very easy · Easy · Medium · Hard · As hard as I can | Wie anstrengend war das Workout? / Sehr leicht · Leicht · Mittel · Hart · So hart es geht |
| First workout done. / What do you want to get better at? Pick up to 3. | Erstes Workout geschafft. / Worin willst du besser werden? Wähl bis zu 3. |
| Faster · Stronger · Jump higher · Last longer · Move better · Sport skills | Schneller · Stärker · Höher springen · Länger durchhalten · Besser bewegen · Technik im Sport |
| Is your season on right now? Your workouts stay short until ATHLE knows. / Yes, until · Not yet, starts · Not sure | Läuft deine Saison gerade? Deine Workouts bleiben kurz, bis ATHLE das weiß. / Ja, bis · Noch nicht, ab · Weiß nicht |
| Kept short until you say when your season is. Add it | Bleibt kurz, bis du sagst, wann deine Saison ist. Eintragen |
| Do you wear a watch, band or ring? Your sleep can fill in by itself. | Trägst du Uhr, Band oder Ring? Dann trägt sich dein Schlaf von allein ein. |
| Save your progress. New phone? Your plan and workouts come back. | Sichere deine Daten. Neues Handy? Plan und Workouts kommen zurück. |
| Welcome back / Sign in the way you did before. / Getting your training back… | Willkommen zurück / Melde dich an wie beim letzten Mal. / Dein Training wird geladen… |
| No ATHLE account with this sign-in. / We couldn't load your training yet. Nothing on our side is lost. / We can't reach ATHLE. Check your connection. | Mit dieser Anmeldung gibt es kein ATHLE-Konto. / Wir konnten dein Training noch nicht laden. Bei uns ist nichts verloren. / Wir erreichen ATHLE nicht. Prüf deine Verbindung. |
| Ask a parent / They get an email and decide there. / Email sent to {address}. It can take 10 minutes. Keep training. | Eltern fragen / Sie bekommen eine E-Mail und entscheiden dort. / E-Mail an {Adresse} ist raus. Das kann 10 Minuten dauern. Trainier ruhig weiter. |
| Your parent said yes. Save your progress? / Your parent said no. Everything stays on this phone, and training works the same. | Deine Eltern haben Ja gesagt. Daten sichern? / Deine Eltern haben Nein gesagt. Alles bleibt auf diesem Handy, und dein Training läuft genauso. |
| Join your team. / Your coach invited you. / What's your team code? / No team has that code. Check it with your coach. | Komm in dein Team. / Dein Coach hat dich eingeladen. / Wie heißt dein Team-Code? / Kein Team hat diesen Code. Frag deinen Coach. |
| Your coach sees: / Every day, for the last 14 days: if you checked in, and if you're ready, steady or should go easy / This week: how many workouts and minutes | Dein Coach sieht: / Jeden Tag, für die letzten 14 Tage: ob du den Check-in gemacht hast und ob du bereit bist, normal oder es ruhig angehen sollst / Diese Woche: wie viele Workouts und Minuten |
| Never what you write. Pain only if you turn it on later. Leave any time. / I'm OK with that | Nie, was du schreibst. Schmerzen nur, wenn du es später einschaltest. Du kannst jederzeit gehen. / Das ist okay für mich |
| A parent has to say yes before you join. We'll keep your code. / Waiting for a parent · Send again | Erst muss ein Elternteil Ja sagen. Wir merken uns deinen Code. / Wartet auf Eltern · Nochmal senden |
| Get a message when your coach sends something? | Nachricht bekommen, wenn dein Coach etwas schickt? |

"Handy" everywhere, never "Telefon" (today both appear). The word for the coach's three states must be the one the team page uses. Safety, consent and parent texts need a native speaker, and the pain texts a clinician, in every language before they ship.

END
