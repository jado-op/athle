# Open: Me and data (25)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/me.md](../hooks/me.md).

### F248 · Head: same behaviour everywhere and an honest way out of a wrong tap

- **Status:** open
- **Package:** 0c, pain, head, illness · **Kind:** bugfix
- **Files:** `app/Shared/Sources/SafetyViews.swift`, `app/Shared/Sources/CheckInCard.swift`, `app/Shared/Sources/LiveSessionView.swift`, `app/ATHLEWatch/Sources/WatchSessionView.swift`, `app/Shared/Sources/MindsetViews.swift`
- **Note:** part of CH10

- **Screen:** All pain pickers and the paused card
- **Problem:** Workout, evening, Tell and Watch pause training at once; the check-in only offers a button on its last page. The label is 'Head — a knock or feeling dizzy' in the workout and only 'Head' elsewhere. The only way out is 'A doctor has cleared me', one tap with no question, sent to the team as cleared. A wrong tap forces a false statement.
- **Solution:** Use one label and pause on Next in the check-in too. Clearing asks once. On the same day only, a separate 'I tapped this by mistake' asks about knock, dizziness and headache and tells the team 'entered by mistake', never 'cleared'.
- **Text before:** Head / [A doctor has cleared me]
- **Text after:** Head: knock or dizzy / [A doctor has cleared me] -> Did a doctor say you can train again? [Yes, a doctor cleared me] [Not yet] / I tapped this by mistake -> No knock to your head, no dizziness, no headache? [Right, wrong tap] [Keep the pause]
- **Who it hits:** Everyone; worst for team athletes and Watch users
- **Seen:** code:SafetyViews.swift:229-233; code:CheckInCard.swift:752-757; code:LiveSessionView.swift:1112-1115; code:WatchSessionView.swift:246; code:MindsetViews.swift:261-270
- **Effort:** small
- **Effect:** high
- **Risk:** The mistake exit could be misused to skip a real pause; limited to the same day with a direct question. The team note needs a small server change.
- **Better if:** No 'cleared' note within minutes of a pause

### F253 · Plain words for who to ask, and a shorter low-energy card

- **Status:** open
- **Package:** 0d, safety texts · **Kind:** copy
- **Files:** `app/Shared/Sources/Safety.swift`, `app/Shared/Sources/SafetyViews.swift`, `l10n/de.json`
- **After:** NP02, NP03

- **Screen:** All safety texts; Home low-energy notice
- **Problem:** 'Athletic trainer' is a US medical role. In German it became 'Athletiktrainer', a fitness coach, in many pain and head texts, so it sends people to the wrong person. The low-energy card shows about 140 words at once on Home (estimate).
- **Solution:** Use 'physio' outside the US and Canada, 'Physio oder Arzt' in German. Keep the card's message, put the four tips behind one tap, with their doctor signs unchanged.
- **Text before:** Low energy while training hard / You've felt drained on 6 of your last 10 check-ins, while training on 9 of the last 14 days. That can mean your body isn't getting enough food or sleep for the training. Worth talking about with a parent, coach or doctor. + four tips
- **Text after:** You've been low on energy / Drained on 6 of 10 check-ins while training a lot. You may need more food or sleep. Talk to a parent, coach or doctor. [What helps] Hide for a week
- **Who it hits:** Users outside the US and Canada; tired athletes
- **Seen:** code:SafetyViews.swift LowEnergyCard; code:Safety.swift:46-51; code:l10n/de.json ('Athletiktrainer')
- **Effort:** small
- **Effect:** medium
- **Risk:** The warning signs in the last tip are read less often behind a tap; the talk-to-someone line stays visible
- **Moves to:** The four tips: 'What helps' on the same card
- **Better if:** No safety text in German uses 'Athletiktrainer' for a medical question

### B181 · A guest who signs in to an existing account loses this phone's games, sports, goals and reflections

- **Status:** open
- **Package:** 1, nothing gets lost · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c5fa388`, `d15145b`, `4d5dc6e`
- **Files:** `app/Shared/Sources/MeView.swift`

- **Where:** app/Shared/Sources/MeView.swift:680
- **Severity:** annoying
- **Second check:** confirmed
- **Steps:** Use the app for some weeks without an account: add games, reflections, practice days. In Me > Account sign in with an Apple or Google account that already has ATHLE data.
- **What happens:** Sports, games, skill plans and all settings groups on this phone are replaced by the older server copy. Anything the server doesn't have is deleted. Nothing asks or warns.
- **Expected:** The data is merged (the code comment above linkAccount says 'merged with what's already there'), or the athlete chooses which copy to keep.
- **Cause:** A guest has no token, so sync never saved any meta and localStamp is nil. CloudSync then takes the server's copy for every document that exists there. apply() deletes sports, games and skill blocks missing on the server, and applySettings removes missing keys. Nothing warns. Limits: check-ins and workouts are merged and stay, and sealed groups are left alone if this phone lacks the key.
- **Fix:** Smallest safe step: after sign-in, fetch the state before the first sync. If the account already has documents, ask whether to use the account's data or this phone's. For 'this phone', push the local documents with a fresh timestamp. A real merge has to combine sports by slug and games by date and kind.
- **First proposal (the fix above wins):** For a guest signing in to an account that already has data, union the lists by id (sports by slug, games by date and kind) instead of deleting, keep local keys the server lacks, and push the result. Smallest safe step: ask first 'This account already has data. Use the account's data or this phone's?'

### F048 · Fix the default season dates: wrong year in winter, no roll-over

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** bugfix
- **Files:** `app/Shared/Sources/SetupComponents.swift`, `app/Shared/Sources/SeasonPhase.swift`, `content/src/sports.js`
- **Note:** partly at 0f4eecb: right year; season roll-over and Home's question still open

- **Screen:** Setup season page, Me season dates, add a sport
- **Problem:** The start is always in the current calendar year. A basketball player signing up in February gets next November to March and is planned as off-season in the middle of the season. Dates also never move on: a spring sport set up in December gets the past spring and stays off-season the next March.
- **Solution:** Pick the window that contains today, else the one that ended up to 4 weeks ago, else the next one. When a season has been over for 4 weeks, Home asks once and moves both dates a year ahead. Until answered, the plan uses the moved dates.
- **Text before:** February 2027, basketball: Nov 1, 2027 to Mar 31, 2028 (off-season)
- **Text after:** February 2027, basketball: Nov 1, 2026 to Mar 31, 2027 (in season). Later on Home: Next season Nov 1 – Mar 31? [Yes] [Change]
- **Who it hits:** Winter sports signing up January to March, and everyone after their first season
- **Seen:** code:SetupComponents.swift:34-40, SeasonPhase.swift:32-57, content/src/sports.js monthRange (22 of 60 sports cross New Year). A search for code assigning seasonStart or seasonEnd found only setup, editors, Tell, restore and demo data.
- **Effort:** small
- **Effect:** high
- **Risk:** Changing dates changes running plans. Never overwrite dates the athlete set for a season still ahead.
- **Better if:** Tests for every sport and every month give the right phase, also one year later.

### F056 · Result says what to do and opens the workout

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Files:** `app/Shared/Sources/CheckInCard.swift`, `app/Shared/Sources/ReadinessRule.swift`, `app/Shared/Sources/MeView.swift`
- **Note:** part of CH09

- **Screen:** Check-in result
- **Problem:** The payoff is an abstract label: 'Today's readiness: Normal / Reduced / Recovery Focus'. It does not show today's workout, and the only button is Done. The history uses three different words for the same thing.
- **Solution:** The title is the instruction: 'Train as planned', 'Go lighter today', 'Take it easy today', 'No extra workout today' or 'Game day'. Below it one reason line, then a row with the workout ('Upper body · 30 min') and a row 'Practice at 4:00 PM · Change'. Main button 'See today's workout', quiet 'Done'; with no workout only 'Done'. Day 1 only: 'From your 4th check-in, a normal day is one tap.' The pain card stays unchanged and comes first when pain was reported. Check-in history uses the same set: As planned / Lighter / Easy.
- **Text before:** Today's readiness · Reduced · 'Below your usual for this time of the season, so today is lighter.' · Done
- **Text after:** Go lighter today · 'You feel lower than your usual, so today is lighter.' · Upper body · 30 min · See today's workout · Done
- **Who it hits:** New users; anyone who asks 'and now?'
- **Seen:** code:CheckInCard.swift:738-760, ReadinessRule.swift:12-18, MeView.swift:975-981; screenshot:shots/all/iPhone109ProMax-me-checkIns.png shows other words (Ready / Go easier)
- **Effort:** medium
- **Effect:** high
- **Risk:** The plan is recalculated after saving; show the workout row only once the new plan is ready, taken from TodayEngine.todaysPick, never a second decision.
- **Better if:** Many athletes go straight from the result to the workout

### F296 · Ask lifting experience and stop guessing "Some experience"

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `47fa79f`
- **Files:** `app/Shared/Sources/TrainingExperience.swift`, `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/WorkoutEngine.swift`
- **Same finding:** F046, F099, F143 (closed with this one)
- **Note:** partly at 0f4eecb: question, Not sure and storage built; open: rule under 14, ask after a workout instead of the Home card, wording of canon p4; part of CH07

**From F296**
- **Screen:** Setup, first Start, Me
- **Problem:** Experience sets sets, reps, jumps, exercise versions, gym days and weight steps, but setup never asks. No answer counts as "Some experience". A 14-year-old who never lifted gets the middle stage. Me says "Not set" while the sheet shows an answer ticked.
- **Solution:** Add a required setup page with nothing ticked (page 3 in the setup notes). While unanswered: no finished workout counts as New; athletes who already have workouts keep today's value so the plan doesn't jump. Ask those once when they tap Start. The new level counts from the next workout.
- **Text before:** Me: "Training experience: Not set". Sheet: "Some experience" already ticked.
- **Text after:** "How long have you done strength training?" / "Your workouts will fit you better." / [Less than 6 months] [6 months to 2 years] [More than 2 years] / quiet: Not now
- **Who it hits:** Every new athlete, above all beginners aged 14 and up
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-experience.png (sheet with "Some experience" ticked); code:TrainingExperience.swift:21, MeView.swift:127,869,886, WorkoutEngine.swift:208-212
- **Effort:** medium
- **Effect:** high
- **Risk:** Too low a level bores athletes. The Me row and the later step-up question cover that. Put the rule in one place (TrainingExperience.current), because about ten callers read it, and add an unanswered athlete to the simulation lab.
- **Moves to:** Setup page 3; stays editable in Me > Gym experience
- **Better if:** No athlete who joins after the change has an empty experience value after the first workout

**From F046**
- **Screen:** Setup, new page 3
- **Problem:** Setup never asks. Everyone starts as "Some experience", so a true beginner gets more sets, a higher jump limit and explosive or one-leg versions the app would otherwise hold back. The only place to fix it is Me, Training experience.
- **Solution:** One required page with three rows, nothing preselected. Saves TrainingExperience directly. A quiet "Not sure" saves the beginner level.
- **Text before:** (never asked; Me shows "Training experience: Not set")
- **Text after:** How long have you been doing strength training? / It sets how much you start with. / I'm new to it: less than 6 months / I know the basics: 6 months to 2 years / I train regularly: more than 2 years / Not sure
- **Who it hits:** Beginners first, but also experienced athletes, who get too little
- **Seen:** code:TrainingExperience.swift:14-21 (default intermediate), WorkoutEngine.swift:207-211 and 1189-1201; screenshot:screenshot all/iPhone109ProMax-me-experience.png
- **Effort:** small
- **Effect:** high
- **Risk:** Some overrate themselves. The engine's age limits and coached-exercise rules still apply.
- **Moves to:** Still editable in Me, Training experience
- **Better if:** No new athlete has "Not set" in Me.

**From F099**
- **Screen:** Onboarding, felt in the first live workout
- **Problem:** A 14-year-old who never trained is planned as "6 months to 2 years". He gets one-leg and explosive versions, no two-set limit, and "2-3 good reps left". The brake on adding weight for new lifters is off, even for a 13-year-old.
- **Solution:** One onboarding page; the wording comes from the setup area's proposal so both match. Nothing is preselected. Existing users without an answer are asked once at their next Start. It stays editable in Me. Until answered, under 16 counts as beginner.
- **Text before:** (never asked; Me shows "Some experience" ticked)
- **Text after:** "How long have you been doing strength training?" / "It sets how much you start with." / "I'm new to it - Less than 6 months" / "I know the basics - 6 months to 2 years" / "I train regularly - More than 2 years"
- **Who it hits:** Every new user who never trained
- **Seen:** code: TrainingExperience.saved is set only in Me (MeView:886), and nil means .intermediate. screenshot:screenshot all/iPhone109ProMax-me-experience.png shows "Some experience" ticked, and the code uses .current as the start value even when nobody chose it.
- **Effort:** small
- **Effect:** high
- **Risk:** One more onboarding page. Beginners get two sets instead of three, so plans change for existing users who answer "new".
- **Better if:** Nearly all new accounts have an experience the athlete chose.

**From F143**
- **Screen:** Onboarding (after sport); for existing users with no answer, the next Start
- **Problem:** The one answer that decides how a first workout is dosed and explained is never asked. A 14-year-old who never trained gets the 'development' stage. Even a 13-year-old, who does get the foundation dose, misses the beginner brake on adding weight. The live screen also cannot know whom to explain things to.
- **Solution:** Add one onboarding page after sport, nothing preselected, using the wording from the setup area (w1-area-setup.md, page 3). Existing users with no saved answer get the same page once at their next Start. Until it is answered, treat anyone under 16 as a beginner. Newcomer mode in the live workout = beginner, or fewer than 3 finished workouts.
- **Text before:** Not asked. Me shows 'Training experience: Not set'; the plan assumes 'Some experience'.
- **Text after:** 'How long have you been doing strength training?' / 'It sets how much you start with.' / 'I'm new to it - Less than 6 months' / 'I know the basics - 6 months to 2 years' / 'I train regularly - More than 2 years'
- **Who it hits:** Every new user who never opens Me > Training experience, above all 13-16-year-olds who never trained
- **Seen:** code:TrainingExperience.swift (saved is nil until picked, current = saved ?? .intermediate); code:MeView.swift:886 is the only place found that writes it; code:WorkoutEngine.swift TrainingStage.of (foundation only if beginner or under 14); code:LiveSessionView.swift prefill passes learning: TrainingExperience.current == .beginner
- **Effort:** small
- **Effect:** high
- **Risk:** Plans become lighter for new users under 16 who are not beginners until they answer. Re-run the engine harness and the simulation suite.
- **Moves to:** Stays changeable in Me > Training experience
- **Better if:** Almost no new account has an empty experience value after onboarding

### F299 · Age changes safety and who to turn to, nothing else

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `47fa79f`
- **Files:** `app/Shared/Sources/PlanGenerator.swift`, `app/Shared/Sources/Safety.swift`, `app/Shared/Sources/WorkoutEngine.swift`, `app/Shared/Sources/ExerciseEligibility.swift`, `app/Shared/Sources/MeView.swift`

- **Screen:** Safety lines, Me
- **Problem:** Adults read "Tell an adult" and see a parent summary row. The opposite mistake would be a children's version for 13-year-olds, or text written for "college athletes", which the app cannot know.
- **Solution:** One AgeBand (under 16, 16-17, 18+) used only for: who to tell in non-emergency lines, whether the parent row sits on Me or in Settings, and consent as today. Text length, tone, look and functions stay the same for all ages. Never write "because you are under 16"; give the reason instead. "Athletic trainer" only in the US and Canada, "physio" elsewhere.
- **Text before:** "… stop training and tell an adult today." for everyone
- **Text after:** Under 16: "a parent or another adult you trust". 16-17: "an adult you trust". 18+: "your coach, a physio or a doctor". Limited exercise: "Good form first. Heavier comes later."
- **Who it hits:** 18+ athletes today; younger athletes if age-based versions were built
- **Seen:** code:WorkoutEngine.swift:581, PlanGenerator.swift:126, ExerciseEligibility.swift:60-77, Safety.swift:50,96,173, MeView.swift:151
- **Effort:** small
- **Effect:** medium
- **Risk:** Pain and emergency texts are fixed. Leave the under-18 meaning and every emergency sign untouched, and add only the 18+ wording.
- **Moves to:** Parent summary for 18+: Me > Settings, unless it is already on
- **Better if:** No age check inside any view outside AgeBand; the emergency texts are identical for all ages in a test

### N045 · Position page: striker is called 'Vorwärts' and all position descriptions are English

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Files:** `app/Shared/Sources/SetupComponents.swift`, `app/Shared/Sources/SetupFlowView.swift`
- **Same finding:** KL14 (closed with this one)

- **Problem:** 'Vorwärts' is a direction, not a position (should be Stürmer). The lines that should help a 13-year-old choose are English trainer words.
- **Fix:** Translate Forward per sport as a position ('Stürmer') and give the trait lines translated plain words, or drop them.
- **Seen:** 012: 'Vertical power · Stiffness', 'Braking · Cutting', 'Aerobic base · Repeat sprint'. Text file 012: 'Vorwärts' with 'Acceleration · Rotational power' (just below the fold).
- **Severity:** annoying

### N046 · Equipment chips mix English and German, and 'Schläger' appears twice

- **Status:** open
- **Package:** 3, honest from day 1 · **Kind:** l10n
- **Files:** `app/Shared/Sources/SetupComponents.swift`, `app/Shared/Sources/SetupFlowView.swift`

- **Problem:** A German 13-year-old has to know English gym words, and two chips cannot be told apart.
- **Fix:** Translate all equipment names; use 'Baseballschläger' and 'Tennis-/Badmintonschläger'. Better, show only what fits the chosen sport.
- **Seen:** 018: Bench, Blocks, Cones, Foam Roller, Goal, Jump Rope, Low Bar beside Schläger and Hürde. Text file: a second 'Schläger' chip further down (bat and racket share one German word in l10n/de.json).
- **Severity:** annoying

### F243 · Country helpline inside the Safety Center, honest export text

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1a4c35f`
- **Files:** `app/Shared/Sources/SafetyViews.swift`, `app/Shared/Sources/Safety.swift`, `app/Shared/Sources/AcademyHomeView.swift`, `app/Shared/Sources/MeView.swift`
- **After:** N042, NP02

- **Screen:** Me > Safety Center, Export my data
- **Problem:** Someone in Germany who opens 'Talk to an adult' reads a US number; the right local helpline exists but is linked from the Twin's footer. The export says 'Everything you've logged', but practice logs, reflections, results, push-ups and the twin are not in the file.
- **Solution:** Add one row to the Safety Center, 'Need to talk to someone?' with the line 'Free help in your country', opening the existing page. All other safety content stays as it is. Export: name exactly what is in the file now, then extend the file to everything. Move 'Share app usage with support' to Help > Contact us.
- **Text before:** Talk to an adult: Who to tell, and when. // Everything you've logged, in a file you own.
- **Text after:** Need to talk to someone? / Free help in your country // Your check-ins, workouts, games and pain notes in one file. [Save or share]
- **Who it hits:** Athletes in distress outside the US; anyone who wants their data
- **Seen:** code:Safety.swift:209 (only the US number is named) and AcademyHomeView.swift:977, 1047-1052 (country helpline reached from the Twin and search); screenshot:screenshot all/iPhone109ProMax-home-safety.png; code:MeView.swift:1040-1050 and 1062 for the export
- **Effort:** small
- **Effect:** medium
- **Risk:** Safety paths are fixed: this only adds a door and removes nothing.
- **Moves to:** App usage: Help > Contact us
- **Better if:** The helpline is reachable in two taps from Me

### F245 · Safety Center: actions first, reading below

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1a4c35f`
- **Files:** `app/Shared/Sources/SafetyViews.swift`, `app/Shared/Sources/AppSearch.swift`, `app/ATHLEWatch/Sources/WatchHomePages.swift`
- **After:** N042, NP02
- **Note:** part of CH10

- **Screen:** Safety Center
- **Problem:** Seven equal article rows. Someone in pain cannot report it, call or reach the helpline here. Outside a workout the phone has no 'Something hurts' button except in Tell ATHLE, while the Watch has one. Searching 'hurt' also lands on this list.
- **Solution:** Title 'Safety'. First any paused or open-pain card, then three big buttons, then the rows Need to talk? and Emergency card, then 'Good to know' with the articles by title only. 'Something hurts' opens the same picker as the workout and saves today's pain. The disclaimer stays in full.
- **Text before:** Safety Center / When something doesn't feel right. / Pain, Head injury, When to stop training, Heat, Returning after illness, Rest days and breaks, Talk to an adult, each with a detail line
- **Text after:** Safety / [Something hurts] [I hit my head] [Call 112, Emergency number in Germany] / Need to talk? · Emergency card / Good to know: Sore or pain? · When to stop · Heat · After being ill · Rest days · Tell an adult
- **Who it hits:** Anyone hurt outside a workout, newcomers and parents
- **Seen:** screenshot:screenshot all/iPhone109ProMax-home-safety.png; code:SafetyViews.swift:281-376; code:AppSearch.swift:92; code:WatchHomePages.swift:400
- **Effort:** medium
- **Effect:** high
- **Risk:** Accidental calls; iOS asks before dialling
- **Moves to:** All seven articles stay in Safety under 'Good to know'. Safety stays at Me > Health & safety, in search and behind the Home notice.
- **Better if:** Pain is reported from Safety and search; a tester finds 'Something hurts' within 3 seconds

### F247 · Head-injury page: what to do now first, no step preselected

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `1a4c35f`
- **Files:** `app/Shared/Sources/SafetyViews.swift`, `app/Shared/Sources/Safety.swift`
- **After:** N042, NP02
- **Note:** part of CH10

- **Screen:** Head injury guide
- **Problem:** About 370 words (estimate) on one page. 'Pause training' is the last element, below six recovery steps and the rules. Step 1 looks chosen for everyone, because an unset value becomes 1.
- **Solution:** Page one holds the three actions, the pause button and the full emergency signs with a call button. Recovery steps, rules and source move to their own page with nothing selected until the athlete taps a step or the trainer records one. While paused, that part is open.
- **Text before:** Head injury / What to do, and how athletes come back safely. / five tips / Get emergency help now if… / six steps / The rules / Hit your head? Pause all training until a doctor clears you. [Pause training]
- **Text after:** Hit your head? / Stop now. No more sport today, even if you feel fine. / Tell an adult now. / See a doctor. [Pause training] / Call 112 if you see any of these: (all 8 signs) / Coming back, step by step >
- **Who it hits:** Someone who has just hit their head, possibly confused, or a teammate
- **Seen:** code:SafetyViews.swift:14-103; code:Safety.swift:119-122
- **Effort:** small
- **Effect:** high
- **Risk:** All emergency signs must stay in full on the first page
- **Moves to:** Steps, rules and source: Safety > I hit my head > Coming back, step by step
- **Better if:** The pause button is visible without scrolling

### F334 · 'Try it now' and skill-plan starts skip the pain check

- **Status:** open
- **Package:** 4, one pain page · **Kind:** bugfix
- **Files:** `app/Shared/Sources/LibraryView.swift`, `app/Shared/Sources/Guidance.swift`, `app/Shared/Sources/ImproveView.swift`, `app/Shared/Sources/HomeView.swift`, `app/Shared/Sources/WorkoutTabView.swift`
- **Note:** partly at 0f4eecb: every start asks the gate (57a6b65); open: reason at the button and a safe alternative

- **Screen:** Exercise page, skill plan
- **Problem:** An athlete who reported knee pain this morning can start weighted jump squats from the exercise page without a word. Age (some items are 15+) and 'Do with a coach' are not checked either. The app elsewhere says 'it stays out until you say it's gone'.
- **Solution:** Run the same safety check used when adding an exercise. The button stays visible; a tap explains why not and offers a safe alternative.
- **Text before:** [Try it now] starts immediately
- **Text after:** Not today. This works your knee, and your knee hurts. [See something else] [Close]. Or: Do this one with a coach. Or: This one is for ages 15 and up.
- **Who it hits:** Athletes with open pain, under-15s, athletes without a coach
- **Seen:** code:LibraryView.swift:499 calls StartWorkoutButton(.single(item)); Guidance.swift:34-90 opens LiveSessionView directly. Same at ImproveView.swift:658. Other starts apply TodaysPain (HomeView.swift:209 and 217, WorkoutTabView.swift:71 and 285). Not run.
- **Effort:** small
- **Effect:** high
- **Risk:** Exercises without a profile are blocked under pain, as the add-exercise rule already does. The text must say so plainly.
- **Better if:** A test per pain area: no start path opens a session containing an exercise that loads it

### F007 · Shorten the consent card in all four states

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** copy
- **Files:** `app/Shared/Sources/ParentConsentViews.swift`, `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/TeamViews.swift`

- **Screen:** Consent card (Me, Team, Parent summary)
- **Problem:** Each state is a long sentence, and what to do next is buried. After a no or an expired request the button still says 'Ask a parent', as if it were the first time.
- **Solution:** One bold line for the state, one line for what it means, and buttons that fit the state.
- **Text before:** You're under 16, so a parent agrees before anything leaves this phone — backup, teams and sharing. Your training works the same. | Waiting for … to answer. Until then, everything stays on this phone. | The request ran out after 14 days. Everything stays on this phone until a parent agrees.
- **Text after:** Needs a parent's yes. You're under 16. Training works without it. [Ask a parent] | Waiting for parent@example.com. [Check again] [Use another email] | Your parent said no. Everything stays on this phone, and training works the same. [Ask again] | No answer in 14 days. You can ask again. [Ask again]
- **Who it hits:** Under-16s in the consent region
- **Seen:** code:ParentConsentViews.swift:37-72; used in MeView.swift:223,589 and TeamViews.swift:129,862
- **Effort:** small
- **Effect:** medium
- **Risk:** None beyond translating the new texts.
- **Better if:** State and next step readable at a glance

### F049 · Turn 45 equipment chips into one question

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `05d4005`
- **Files:** `app/Shared/Sources/SetupComponents.swift`, `content/src/schema.js`
- **After:** CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Setup, equipment
- **Problem:** About 36 chips in alphabetical order mix Puck, Skates and Bat with Barbell and Landmine, whatever the sport. Continue without a tap silently means bodyweight only. The room confirmations that unlock sprints, jumps and throws sit at the very bottom, so many plans will miss them.
- **Solution:** Three large rows. "In a gym" fills a cautious standard set. "At home" opens seven chips. "No equipment" is a real answer. Continue stays off until one is picked. Three room switches directly below, always off at first. The link "Change the list" opens today's full chooser with the own sport's kit first.
- **Text before:** What can you train with? / Only pick what you actually have access to. Nothing is fine too. / No equipment? No problem — there's always a bodyweight option. / Sprints, jumps and throws only come into your plan once you tell ATHLE you have room for them.
- **Text after:** Where do you train? / In a gym: weights, racks and machines / At home: a few things of my own / No equipment: just my body / Do you have safe room for this? / Sprinting: 20 m of clear, flat ground / Jumping: floor that doesn't slip, high ceiling / Throwing: a solid wall or open space / Change the list
- **Who it hits:** Everyone. A 13-year-old doesn't know Landmine, Low Bar or Slider.
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-equipment.png; code:SetupComponents.swift:202-300, content/src/schema.js:39-85
- **Effort:** medium
- **Effect:** high
- **Risk:** A gym may lack an item from the standard set. Swapping in the workout covers it, and rare machines stay out of the set.
- **Moves to:** Full list: Me, Equipment and the link on this page
- **Better if:** Fewer athletes end up with "Bodyweight only" by accident, and more confirm room to sprint and jump.

### F054 · Make the sport and position pages quicker and use the sport's own words

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `05d4005`
- **Files:** `app/Shared/Sources/SetupComponents.swift`, `app/Shared/Sources/SetupFlowView.swift`, `app/Shared/Sources/SportLanguage.swift`
- **After:** CH03, CH05, CH09
- **Note:** part of CH02

- **Screen:** Setup, sport and position
- **Problem:** Seven tall rows fit on a screen, each with "Winter season", which doesn't help choosing and is a US school season. Swimmers and runners are asked "What position do you play?" although the app knows the right word.
- **Solution:** Two-column tiles for eight common sports of the region, then one-line rows without the season. The page 2 title comes from the sport's position word. Drop the training-quality subtitles under positions.
- **Text before:** What's your sport? / Your plan is built around it. Add more sports later in Me. / What position do you play? / Each position needs different things — a goalkeeper trains differently from a midfielder. / No specific position: Train for the sport as a whole
- **Text after:** What's your sport? / Your position (swimming and track: Your events, snowboarding: Your discipline) / I play everywhere (events: A bit of everything)
- **Who it hits:** All, mainly athletes outside US team sports
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-sport.png (same chooser, older layout); code:SetupComponents.swift:66-125, SetupFlowView.swift:57-66, SportLanguage.swift:188-257
- **Effort:** small
- **Effect:** medium
- **Risk:** The regional top eight needs a small hand-made list with a fallback.
- **Moves to:** Season months: Me, Season dates. Add more sports: Me, Sports.
- **Better if:** Sport picked within a few seconds without scrolling for the common sports.

### N034 · Sport and position icons do not tell items apart

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `05d4005`
- **Files:** `app/Shared/Sources/SetupComponents.swift`, `app/Shared/Sources/SetupFlowView.swift`

- **Problem:** The icons take space in every row but do not help anyone find their sport or position faster.
- **Fix:** Use a distinct icon per sport and drop the icon from the position rows.
- **Seen:** first-en/009 and 011: Field Hockey and Rugby share the same court icon; 012: Goalkeeper, Defender, Midfielder and Forward all have the same person icon
- **Severity:** minor

### F297 · One switch: Detail, Short or Full

- **Status:** open
- **Package:** 11, Body instead of Twin · **Kind:** redesign
- **Files:** `app/Shared/Sources/MeView.swift`
- **After:** CH12
- **Note:** part of CH13

- **Screen:** Me > Settings, Body details, lesson menu; affects Home, Twin, Workout, preview, lessons
- **Problem:** Everyone gets the same amount of numbers and reasons. Beginners drown, and experienced athletes would lose something if the screens were simply cut.
- **Solution:** Two levels that describe the screen, never the person. Full adds numbers next to the same main word, so two friends still talk about the same thing. In Short every number stays one tap away. Start value: Full if experienced and 16+, or if an existing athlete has 14+ check-ins or 10+ finished workouts; Short for everyone else. Save it once; it never flips by itself. Offer once, after detail pages were opened on 3 different days or after 10 workouts: "Want the numbers right here?" [Show numbers] [Keep it short]. The full list of effects per screen is in section 6 of the notes.
- **Text before:** "Your recovery is 11 %." / "Upper body today: upper body not trained in two weeks. Pain in your knee — it stays out until you say it's gone. Pulling first: 34 pushing sets this week, 0 pulling."
- **Text after:** Setting: "Detail [Short | Full]" / "Short: the answer in plain words. Full: numbers and reasons too. Your training stays the same." Home, Short: "Slept well · Recovery: Low". Home, Full: "7 h 40 min · Recovery: Low, 11 %". Reason, Short: "Lighter today: you slept less than normal." Reason, Full: "Lighter today: 5 h 40 min sleep, normally 7 h 50 min."
- **Who it hits:** Newcomers of any age, and athletes who love numbers
- **Seen:** screenshot:screenshot fresh/demo-home/017-today-root.jpeg ("Your recovery is 11 %"), .../021-today-open-Twin.jpeg (hours, %, 0-10 and 1-3 on one body), .../028-today-open-Workout.jpeg ("34 pushing sets this week, 0 pulling")
- **Effort:** large
- **Effect:** high
- **Risk:** About 40 new texts in seven languages (estimate). Write two whole sentences each time, never one with a part cut out. The engine, Watch, widgets, pain, emergency, consent and prices must not read the switch.
- **Moves to:** In Short, numbers live on the detail page of the same reading or workout
- **Better if:** New athletes can say in 3 seconds whether they are rested; few switch back and forth; no complaints about lost numbers after the update

### F238 · Reminders: save at once and be honest when iPhone says no

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Files:** `app/Shared/Sources/SettingsSheets.swift`, `app/Shared/Sources/MeView.swift`
- **After:** CH04

- **Screen:** Me > Reminders
- **Problem:** Switches look finished when flipped, but only count after the check mark; closing with X loses them silently. If iPhone permission is declined, Me still says 'On'.
- **Solution:** Each switch saves at once; the first one asks iPhone for permission. If declined, the switch goes back and a card shows 'Notifications are off for ATHLE' with [Open iPhone Settings]. Me shows 'On' only when permission is really given. 'Smart timing' becomes 'Fit my day' and only shows while a check-in reminder is on.
- **Text before:** A nudge at the right moment — never spam. / Morning check-in: Four taps to start the day / Evening reflection: Tomorrow's plan and 45 seconds on today / Game eve / Bedtime: In the evening message, or a silent nudge before bed / Smart timing: Check-in near when you usually do it, reflection after practice
- **Text after:** Reminders / Morning check-in 7:15 · Evening check-in 8:30 PM · Evening before a game · Bedtime · Fit my day: 'Close to when you usually check in'
- **Who it hits:** Everyone who sets a reminder
- **Seen:** code:SettingsSheets.swift:18-19, 135-160 (settings saved at line 142, permission asked at 151); code:MeView.swift:162; screenshot:screenshot all/iPhone109ProMax-me-reminders.png
- **Effort:** small
- **Effect:** high
- **Risk:** Time changes must reschedule only when the picker closes, not on every turn of the wheel.
- **Moves to:** Me > Settings > Reminders
- **Better if:** Reminders really delivered to those who switched them on

### F240 · Tell guests the truth about backup and offer sign-in where they see it

- **Status:** open
- **Package:** 12, the rest · **Kind:** copy
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `3d55b8c`
- **Files:** `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/TeamViews.swift`

- **Screen:** Me, no account
- **Problem:** Without an account the row still reads 'Backed up online: 12 waiting to upload' or 'All saved', and right below it says everything is on this phone only. Sign-in is the last thing on a 3.5-screen page. Team and parent pages say 'sign in with Apple in Me → Account' with no button, although Google exists.
- **Solution:** Backup row for guests: 'Only on this phone'. After the first saved check-in or workout, a card under the name on Me. Team and parent pages show the same card with the button right there. Under 16 in the EU the existing 'Ask a parent' card takes its place, unchanged.
- **Text before:** Backed up online: 12 waiting to upload / You're using ATHLE without an account — everything is on this phone only. Sign in to back up everything, use it on a new phone, join your coach's team, send a parent summary and share workouts.
- **Text after:** Backup: Only on this phone / Save your progress / New phone? You get everything back. [Sign in]
- **Who it hits:** Everyone using ATHLE without an account
- **Seen:** code:MeView.swift:199-206 (row shown without checking isGuest), 218-219, 587-645; code:TeamViews.swift:273, 284, 866 (only mention Apple)
- **Effort:** small
- **Effect:** high
- **Risk:** Parental consent rules stay exactly as they are.
- **Moves to:** Sign-in: top of Me and Settings > Account
- **Better if:** More guests sign in; no guest believes the data is backed up

### F263 · Show team and parent rows by age and role

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `3d55b8c`
- **Files:** `app/Shared/Sources/MeView.swift`
- **After:** CH04

- **Screen:** Me → Team & family
- **Problem:** A 14-year-old, a 21-year-old and a coach see the same three rows with the same details. The rows never say whether something is on.
- **Solution:** No team: 'Join a team'. Member: the team's name. Coach: 'My teams' at the top of Me. Under 18: parent row second, with 'On' or 'Off'. 18 and over: last, renamed. No row is removed.
- **Text before:** "My team – Join with a code · Parent summary – Weekly · Coach mode – For coaches"
- **Text after:** New, 15: "Join a team" · "Weekly update for a parent – Off" · "I'm a coach". Member: "Varsity Soccer". 18+: "Join a team" · "I'm a coach" · "Weekly update for family – Off"
- **Who it hits:** Everyone; most useful for members, coaches and college athletes
- **Seen:** code:MeView.swift:147-155; screenshot:screenshot fresh/demo-de/018-today-open-Ich--Profil-und-Einstellungen-scroll2.jpeg
- **Effort:** small
- **Effect:** low
- **Risk:** Role and team name need a local copy so the rows are right offline.
- **Moves to:** All in the same Me section; coaches also get 'My teams' at the top of Me
- **Better if:** Fewer opens of Coach mode by athletes

### F270 · Health page shows only your current state

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `7f0d7d6`
- **Files:** `app/Shared/Sources/HealthConnectionView.swift`
- **After:** CH04

- **Screen:** Me → Apple Health
- **Problem:** An already connected Apple Watch owner still sees 'Set it up once' and Garmin instructions. '20 insights' counts tiles and means nothing. On day 1 the order is 'Nothing from Apple Health yet', an empty workouts card, a three-step manual and only then the button. The devices named in setup are saved but never read here.
- **Solution:** Three states. A, not asked: the Watch → Health → ATHLE picture, title, one line, one main button, and 'No watch? Your iPhone still counts your steps.' B, asked but empty: 'Nothing has arrived yet', [Check again], rows 'My device' and 'Check permission'. C, data: real values, source and time, [See my health data] opening the twin's health page, recent workouts with 'Count it', rows 'Add another device' and 'Privacy & access'. Steps appear only for the picked device (from TrackingDevice.saved). Rename the Me row to 'Watch & Health'; search still finds 'Apple Health'.
- **Text before:** 'Every watch, band and app, one way in.' 'Connected. 20 insights. This morning · Sleep · Heart · Activity · Body. From Apple Watch. They're in your twin, under More insights into your health.' plus setup, Garmin and privacy text (about 230 words)
- **Text after:** A: 'Let your watch fill things in' / 'Sleep, heart and workouts come in by themselves.' / [Connect Apple Health]. C: 'Last night 7 h 40 min · Resting heart 52 · 1 workout' / 'From Apple Watch, today 07:10' / [See my health data]. Always: 'Stays on this phone. Never sent to coaches or parents.'
- **Who it hits:** Everyone; worst for a 13-year-old on day 1
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-health.png (connected demo state); code:HealthConnectionView.swift:67-278 (day-1 state)
- **Effort:** medium
- **Effect:** high
- **Risk:** Show only values that exist; never fill gaps.
- **Moves to:** General steps, Garmin and Google cards: 'My device' / 'Add another device'. Permission path and long privacy text: 'Privacy & access'.
- **Better if:** New users connect without scrolling

### F307 · German labels are cut off on Me and Campus

- **Status:** open
- **Package:** 12, the rest · **Kind:** l10n
- **Files:** `app/Shared/Sources/MeView.swift`, `app/Shared/Sources/WorkoutCustomizeViews.swift`, `app/Shared/Sources/WeekBendView.swift`

- **Screen:** Me, Campus tiles; other buttons by length
- **Problem:** Seen: "Unter Anleitung eines...", "Nicht festg...", "Fußball · Mi...", "Wird von einer externen Fachperson gepr...". 235 of 1,221 short texts grow by half or more. 55 of 239 German buttons and chips are over 20 characters, against 31 in English.
- **Solution:** Use the shorter German texts in notes section 6. In rows, put the value under the title when both don't fit. Stack button pairs when a label needs two lines. Never shrink text below 85 %.
- **Text before:** Unter Anleitung eines Coaches trainieren (40) / Meine Änderungen rückgängig machen (34) / Ich kann an diesem Tag nicht trainieren (39)
- **Text after:** Mit Coach trainieren (20) / Änderungen verwerfen (20) / Kein Training möglich (21)
- **Who it hits:** German users; Spanish, French and Portuguese not measured
- **Seen:** screenshot:shots/fresh/demo-de/016-today-open-Ich--Profil-und-Einstellungen.jpeg, 008-today-open-Campus.jpeg; code: metrics/german-short.tsv for those not seen
- **Effort:** small
- **Effect:** medium
- **Risk:** The other proposed German texts are judged by length only, not seen on screen.
- **Better if:** No "..." on the German root tabs and Me on a 375 pt phone.

### F331 · Remove hidden and misleading taps

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `3d55b8c`
- **Files:** `app/Shared/Sources/MeView.swift`
- **After:** CH04

- **Screen:** Me, Twin, Workout, live workout, calendar
- **Problem:** The pencil at the top of Me edits the sport, not the profile, while the name is tappable without any sign. 'Coach mode' has no icon (whistle.fill does not load). 'Season', 'Year' and 'Detailed Log' look free but open a purchase page. The Improvements tile changes every few seconds under the finger. 'Talk to ATHLE' opens 'Tell ATHLE'. A small slider icon on the workout card has no word.
- **Solution:** Drop the Me pencil and put a small pencil beside the name. Use a valid icon for Coach mode and add a test that every symbol loads. Put a small word 'Pro' in those segments. Improvements shows the biggest change and stands still. Use one name, 'Tell ATHLE'. Replace the slider icon with the word 'Change'. 'Something hurts?' becomes a white pill with a bandage icon in the same place.
- **Text before:** Month | Season | Year · Improvements (rotating) · Talk to ATHLE
- **Text after:** Month | Season Pro | Year Pro · "+16 reps Juggling · 5 changes >" · Tell ATHLE
- **Who it hits:** Newcomers and explorers
- **Seen:** screenshot:shots/fresh/demo-campus-me/{016,018,139}, demo-home/{075,086}, demo-twin/{002,052}, demo-workout/001, shots/all/iPhone109ProMax-workout-live.png; code:MeView.swift:99,153,165
- **Effort:** medium
- **Effect:** medium
- **Risk:** Low; the pain path keeps its place and its one tap.
- **Moves to:** Sport editing: Me > Sport row
- **Better if:** No purchase page opened by surprise; no empty icons

### F337 · Exercises open as shelves, not a 350-row alphabet

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c68a175`, `6d2ad52`
- **Files:** `app/Shared/Sources/LibraryView.swift`
- **After:** CH04

- **Screen:** Exercise library
- **Problem:** The first exercises are unknown words. Two unlabelled icon buttons hide the muscle and equipment filters. The equipment filter ignores what the athlete said they have. While loading, it claims '0 exercises and drills, all offline.' and 'Nothing downloaded yet.' There is no close button.
- **Solution:** Start page: search field, then shelves 'In your workouts' (pictures), '<Sport> drills', 'Pick a muscle' (a body you can tap, chips below), 'More' (Strength, Speed, Jumps, Fitness, Control). A shelf opens the present list with its filter set. The 'My equipment' filter is on by default. Rows show picture, name and one line. Use the same row and filters in both add-exercise pickers. Show grey rows while loading, and add a close button.
- **Text before:** Library / 352 exercises and drills, all offline. / Every move, step by step - Tap an exercise to see its key positions. / chips / 352 results / rows with Exercise · 3 sets of 8 reps + Power · glutes, quads
- **Text after:** Exercises / Search: squat, knees, dribbling / In your workouts / Soccer drills · 27 / Pick a muscle / Strength · Speed · Jumps · Fitness · Control. Row: Goblet squat / Legs · 3 x 8
- **Who it hits:** Newcomers; anyone looking for 'something for legs at home'
- **Seen:** code:LibraryView.swift:62-128. Counted from the catalogue: soccer 352, football 336, basketball 345, swimming 325 visible items; the general list starts '10-Metre Repeat Shuttles, 30-15 Intermittent Runs, 5-10-5 Pro Agility Shuttle'. No screenshot exists.
- **Effort:** medium
- **Effect:** high
- **Risk:** 'My equipment' on by default hides items; the header must say 'Fits your equipment · Show all'
- **Moves to:** The full list is behind any shelf or 'Show all'; type and place stay in the filter; the tip card goes
- **Better if:** Most opens lead to an exercise page within 2 taps; fewer visits end without opening one
