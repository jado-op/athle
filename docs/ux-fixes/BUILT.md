# Built on this branch

Built and read by a second agent, now in `claude/ux-fixes`. Not on master, not translated completely, not tried on a device. Full texts in `findings.json`.

| Id | Finding | Same finding |
|---|---|---|
| B001 | Home pager: message card (page 1) is on screen but dot 2 is selected and the "Check in" button does nothing | F011, F013 |
| B002 | Sick, travelling or on holiday: "Check in" leads to a page that has no check-in button |  |
| B004 | Home pager throws away the page the athlete swiped to when they come back to Home |  |
| B005 | Live workout: tapping the exercise figure does nothing | KL04 |
| B007 | Campus lesson: the next card opens already scrolled down | B137 |
| B008 | The phone locks itself in the middle of breathing and visualization |  |
| B009 | Week strip does not move to today after the day changes |  |
| B010 | Health charts for daily totals: touching just right of a dot shows the next day |  |
| B011 | Morning check-in: the progress bar jumps backwards |  |
| B013 | Welcome looks keep turning while VoiceOver is on |  |
| B016 | Home keeps the old day status after training is paused or cleared in Me > Safety Center |  |
| B017 | Home ignores 'Game' chosen or removed in 'What's on today?' |  |
| B018 | An unfinished workout is shown as done and as not finished on the same screen |  |
| B019 | Game without a time is announced as 'match day at 12:00 AM' |  |
| B020 | 'When is practice?' card stays after the schedule was set in Me or through search |  |
| B022 | Tomorrow, next game, plan changes and 'after practice' stay English in other languages |  |
| B023 | Health workout question is requested while another sheet or a live workout is open |  |
| B025 | The line 'Changed: 45 → 30 min' never appears after a new check-in |  |
| B026 | With two games on one day Home may show the wrong one |  |
| B027 | 'Yes, at 7:15' on the reminder offer does nothing when notifications are blocked |  |
| B029 | 'Train as planned instead' does not reach the widget |  |
| B032 | A lesson picked at the end of a long read or in Tell ATHLE starts under the page that is still closing | B133 |
| B036 | On a new day the week's plan stays yesterday's until the server sync is finished | B028, B164 |
| B037 | "What's new" can pop up over a check-in, or be lost for that build |  |
| B039 | Last night's reflection reminder, tapped in the morning, records today's reflection |  |
| B041 | Endless spinner after Back from the first setup page |  |
| B042 | Closing the app during setup or the tour loses every answer | B006, F025, F053 |
| B043 | A returning athlete whose restore fails is sent through the whole setup without a word |  |
| B044 | Google sign-in shows no progress and leaves the other buttons live, so two athletes can be created |  |
| B046 | Setup can save a season that ends before it starts |  |
| B047 | Going back to the sport page wipes position, format and season dates | B014 |
| B048 | Back from the account page forgets the birthday |  |
| B049 | Under 16: after sending the email to a parent nothing on the page changes |  |
| B050 | Under 16 with a parent's yes: on a new phone the parent has to agree again and backup stops | F010 |
| B051 | 'Not now' does not switch off a reminder that was just accepted |  |
| B053 | The Health sheet opens on Home although the athlete just answered 'No, not right now' |  |
| B054 | The season line under every sport is English in all languages, and reads 'Year Round season' |  |
| B055 | Welcome pages are cut off with large text or on small phones | B012 |
| B056 | Check-in stuck after "Fill in from Apple Health": Next and Back do nothing |  |
| B057 | Evening reflection or check-in left open overnight saves on the wrong day, or its Next button goes dead |  |
| B058 | Correcting pain in the evening reflection never removes the first answer |  |
| B059 | The check-in brings back a practice the athlete already cancelled |  |
| B060 | The short check-in saves "today's plan" without asking, so a game added later is ignored |  |
| B061 | "Skip today" wipes a reflection already saved, and tonight's reminder still comes |  |
| B062 | Phone still reminds about the check-in after it was done on the Watch |  |
| B063 | Watch stops offering the evening reflection after the first one |  |
| B064 | After midnight Home leads with the "Morning check-in" and saves it for the new day |  |
| B065 | Closing the check-in loses pain the athlete already reported | F058 |
| B066 | Correcting "Very tired" in the evening still lightens tomorrow and asks about it |  |
| B067 | Result says "You're feeling good — train as planned" right after the athlete said they are ill | F057 |
| B068 | Second and third check-in come pre-answered with yesterday's values | F059 |
| B070 | Unticking an item on "What's different this morning?" keeps its answer |  |
| B071 | Evening insight says "this week" about answers that can be weeks old |  |
| B072 | Watch answer "Beaten up" becomes "Something hurt" on the phone |  |
| B073 | A skipped exercise can never be done later: going back to it shows "Every set done." |  |
| B075 | After closing the swap list, "Add an exercise" swaps instead, or does nothing |  |
| B076 | Swapping while a timed set runs: the pick is ignored or replaces the next exercise |  |
| B077 | Going back to a half-done exercise resets the weight and reps to last time |  |
| B078 | A tap on "Skip rest" just as the rest ends logs a set; double taps can log two | F104, F152 |
| B079 | Saying "one more set" or "that was heavy" after an exercise's last set changes the next exercise |  |
| B080 | Resuming or finishing hours later saves the whole gap as training time | F107, F154 |
| B081 | Rest clock and voice keep running behind "How hard was that?" | KL05 |
| B082 | Tapping the current exercise in the list cancels the rest or the running hold |  |
| B083 | Skipping everything gives "Every set done." and saves an empty workout | F106, F153 |
| B084 | After a head knock the effort question still lets the athlete return to the workout |  |
| B085 | The big set values stay English in every other language | F155 |
| B086 | Lock Screen stays on "Rest 0:00" after the rest is over |  |
| B087 | "Talk to ATHLE" says it is listening when the microphone is not allowed |  |
| B091 | Logging practice for a second sport overwrites the first sport's log of that day |  |
| B092 | "Edit exercises" opens a different workout than the one shown in the preview (After practice, Mobility, Travel) | F087, F160 |
| B093 | Just opening the Gym sheet, or closing it with X, changes today's plan and fixes the gym length for all later days | F092, F163 |
| B094 | Edit week: a removed team-calendar game comes back, and Undo creates a duplicate and loses the result |  |
| B096 | Scheduled practice is missing from the strip, calendar, Edit week and tomorrow's plan until the season starts | B155 |
| B097 | "Log a team practice on this day" from the week strip opens the calendar instead of the log and forgets the day | F083 |
| B098 | Editing a practice log silently drops data and adds invented numbers |  |
| B099 | After editing a shared workout, "Share" still shows the old code, so friends get the old version |  |
| B100 | Push-ups done in a workout don't appear on the push-up card when the workout closes |  |
| B101 | Deleting a workout leaves its push-ups in the counter, and push-up sets added with the pencil are never counted |  |
| B102 | Today's game stays "Still to come" after it was played and rated |  |
| B103 | After a night in the background the Workout tab can still show yesterday's status and strip position |  |
| B104 | "Training done" stands above another workout's minutes and a Start button |  |
| B105 | "1 gym days a week" in Your plan |  |
| B107 | Strain says "Rest 0.0" and "Nothing logged yet today" after a rated game or a practice told to ATHLE |  |
| B109 | Recovery keeps saying "Check in to see it" after you have checked in |  |
| B110 | Twin shows the night before last as if it were last night |  |
| B111 | Sleep and HRV widgets show weeks-old data as current |  |
| B112 | Tapping HRV opens a chart of resting heart rate | F173 |
| B113 | HRV in the Health cards compares one single reading with a usual made of daily averages |  |
| B114 | Results of a performance without a unit are listed as "yes" |  |
| B116 | The same lift appears twice side by side, in kg and in lb |  |
| B119 | Skipping the whole interview leaves an instruction without a button |  |
| B121 | Links to "what I know" and "learning" open the wrong place |  |
| B122 | The same night shows as 7 h 43 min and 7 h 45 min |  |
| B123 | One page says your usual sleep is known and still being learned |  |
| B124 | "Checking it against your next 3 rated games" never counts down |  |
| B125 | "No workouts logged" although one was logged |  |
| B127 | The green "Got it, I've hidden it" note never goes away |  |
| B129 | With very large text the HRV and Strength widgets are cut off |  |
| B130 | Bedtimes ignore the phone's 12-hour clock |  |
| B131 | Campus lists show a different title and length than the lesson that opens |  |
| B132 | Dark mode: lesson text and the "Not quite" panel are dark on dark |  |
| B134 | "Open my check-in" inside a lesson asks for the check-in while the lesson still covers the screen | B030 |
| B135 | Reading a lesson to the end and closing with X does not count it as learned | KL24 |
| B136 | Help lessons use up the free daily lessons |  |
| B138 | With large text the lesson result or answer panel can push its only button off the screen |  |
| B139 | The lesson result shows a wrong "Right first time" percentage and time |  |
| B140 | Campus keeps yesterday's recommendation and allowance when the app is reopened on that tab |  |
| B141 | Search does not find most unread lessons |  |
| B143 | Parts of older lessons, quizzes and labels stay in English in the other languages |  |
| B144 | "Listen to this lesson" reads English text with the phone's own voice |  |
| B145 | After changing the language, many lesson titles stay in the old one |  |
| B146 | The recommendation says "an hour under your usual" for any larger gap |  |
| B147 | A wrong match turns four tiles red and gives away the right pairs |  |
| B148 | The chart/table button does nothing with accessibility text sizes |  |
| B149 | "What you've told Campus" does not appear after the first answer |  |
| B151 | New phone: all upcoming games from a phone calendar are deleted, then also on the old phone |  |
| B154 | A game without a start time shows as "12:00 AM" |  |
| B158 | A game added by hand appears twice after connecting the calendar |  |
| B162 | Connect a calendar: button goes dead after changing Team to School |  |
| B163 | Correcting a saved score keeps the wrong Won or Lost |  |
| B165 | Game time is one hour off on clock-change Sundays |  |
| B166 | Calendar games titled "Game at 5 PM" are marked Away |  |
| B167 | Practice times from the team calendar are missing in the week and for bedtime |  |
| B168 | "1 games (1 away)", "1 practices", "1 exams" in the calendar rows | KL18 |
| B170 | Logging out permanently deletes every workout from Apple Health and every workout told to ATHLE, although the dialog promises to bring everything back |  |
| B171 | 'Change sport' deletes all of a Pro athlete's other sports without warning |  |
| B172 | Delete account and Log out leave the emergency card, the old plan and the Fitbit sign-in on the phone |  |
| B173 | Athletes who signed in with Google are told to sign in with Apple to get their data back |  |
| B175 | After switching the language, dates stay in the old language and time pickers can change their format |  |
| B176 | 'Like your iPhone' names the language you picked, not the iPhone's |  |
| B177 | Widgets and the Watch ignore the language picked in the app |  |
| B178 | The pencil in Me can give an athlete the same sport twice and gets around the monthly sport-change limit |  |
| B179 | In dark mode the cards of inactive sports are unreadable (dark text on a dark card) |  |
| B180 | Opening Parent summary with bad reception offers 'Create the link', which kills the link the parent already has |  |
| B182 | Reminders are saved as 'On' although iOS blocks notifications |  |
| B183 | Leaving or reporting a team fails silently, and a failed report still says thanks |  |
| B184 | Closing the emergency card while editing throws away everything typed |  |
| B185 | 'Allow in Apple Health' does nothing once the question was answered | F271 |
| B186 | 'Export my data' shares plain text instead of a file and leaves out most of what was logged |  |
| B187 | Without an account Me shows 'N waiting to upload' forever |  |
| B188 | Account error alerts have an English title in every language |  |
| B189 | After logging out, iOS texts and dates fall back to the iPhone's language while the app keeps the chosen one |  |
| B190 | The red 'Couldn't reach the server' stays on My team and Coach mode after the teams have loaded |  |
| B192 | Tired legs or a hard practice get last week's date when the sentence also names a coming day |  |
| B194 | Only one day is read per sentence, so items land on the wrong day |  |
| B195 | Times written with a dot are read as dates (4.30pm becomes 30 April) |  |
| B196 | "24. November" and "vs. Central" are cut in half |  |
| B197 | "Next" pushes the day one week too far | B153 |
| B198 | "Pre-season" and "off-season" are read as the season starting |  |
| B199 | "Samstag Morgen" is read as tomorrow |  |
| B200 | "The day before yesterday" is saved as yesterday |  |
| B201 | "I was sick yesterday" and "I'm not sick" mark today as sick |  |
| B202 | "Legs aren't sore anymore" and "heavy leg day" are saved as tired legs |  |
| B203 | "Hurts every time I run" is reported as severe pain |  |
| B204 | "ATHLE remembers" still says "today" on later days |  |
| B205 | "Forget" does not remove the told workout or practice |  |
| B206 | Some sentences get no reaction at all |  |
| B207 | A cancelled game stays today's plan if the check-in said "game" |  |
| B209 | Telling about a workout the watch already saved creates a second workout |  |
| B211 | A start time without "at" is dropped |  |
| B212 | "The game was brutal" is saved as a hard team practice |  |
| B213 | "My legs are beat after the game" is read as a win |  |
| B214 | The weekday becomes part of the opponent's name |  |
| B216 | Practice, runs and gym tracked with the Watch's "Track an activity" never reach the iPhone |  |
| B217 | A workout finished on the Watch is still offered on the iPhone for up to 4 hours, or forever without an account |  |
| B219 | On a practice day the widget, Lock Screen, Watch and Siri say "Rest day" |  |
| B221 | The Watch never shows muscle readiness |  |
| B222 | Recovery says "Low" on the body and "Recovered" one tap deeper |  |
| B224 | Home says "No night yet" while the Health card already shows last night |  |
| B226 | Home keeps an old recovery while the Watch already shows the new one |  |
| B228 | Siri reads out today's workout although it is already done |  |
| B229 | In the morning the Morning card knows today's plan, but the Today widget and the Watch say they don't |  |
| B230 | The Watch complication always says "Game", also for runners, swimmers and tennis players |  |
| B231 | The widget's "this week" ring starts a new week on Sunday, the app's "This week" on Monday |  |
| B232 | Muscle readiness says "Ready" for a region the plan holds back because its week is full |  |
| B233 | Watch: "Saved · Undo" covers Skip rest and Finish for 6 seconds after every set |  |
| B234 | Live workout does not fit small iPhones when the weight steppers are open |  |
| B235 | Timed test results cannot be typed as 6:12, the keyboard has no colon |  |
| B236 | Paywall: Terms, Privacy and Restore Purchases are tiny targets, and cut off in German and French |  |
| B237 | Text fields ignore taps on their edge |  |
| B238 | Coach "Send a workout": search results are hard to hit |  |
| B239 | Edit workout: set rows do not fit narrow iPhones, "reps" and "Set 10" break |  |
| B240 | Campus: type-in cards cannot be reached with VoiceOver |  |
| B241 | Library "Filter by muscle": the body says "Pick a body area" but does not react to taps |  |
| B242 | Watch: "Skip exercise" and "Log without the clock" are thin text lines right next to the main button |  |
| B243 | All reminders and the rest-over alert are always English | B033, B174 |
| B244 | In race sports, "race" is shown as "ein Rennen gefahren" (you raced) |  |
| B246 | Counted words stay English everywhere: "3 sets of 8 reps", "12 sessions", "5 weeks" | DE03 |
| B247 | 65 translated-looking sentences have no key: "3 days", "Soccer today", "12 exercises", "30 min" |  |
| B248 | Words chosen inside a sentence are never collected, so German sentences end in English |  |
| B250 | Home greeting is always English: "11. Dez. · Good afternoon, Sam" | B021 |
| B252 | In any language but English, ATHLE forgets that a practice came from the watch and asks again |  |
| B253 | Pain dates in the twin are English: "tut wieder weh: 3 Dec and 9 Dec" |  |
| B254 | Body areas inside pain sentences stay English: "Schmerz: knee" |  |
| B255 | "Add" and "Easy" are never translated |  |
| N001 | 'Not sure' about sleep has the fullest bar icon | N047, KL09 |
| N002 | Season start and end use two date formats | N029, N051, KL13 |
| N003 | Season chart marks a finished season as still running | N028 |
| N004 | Home cuts text in English on a normal-size iPhone |  |
| N005 | Position page describes roles in coach jargon |  |
| N006 | Soccer player is offered bat, puck, racket and skates | KL10 |
| N007 | Tour shows the wrong icon for the sun button |  |
| N008 | Building your plan ticks off 'game days' that were never asked |  |
| N009 | Preview button is called 'View workout' for VoiceOver |  |
| N010 | An opened workout without a visible saved set counts as a workout and starts a streak | N017, N078 |
| N011 | Campus lesson: text runs under the clock, the Wi-Fi sign and the close button | N062 |
| N012 | Twin body: Recovery hint and Strain label run into each other | N043 |
| N013 | Twin still says 'Start with the five-minute interview' after it was started |  |
| N014 | 'Campus asks' counter does not move after Skip |  |
| N015 | Me: 'Shared workouts' shows the value 'Stop sharing' although nothing was shared | KL25 |
| N016 | Coach mode row has no icon | N024, N088, KL26 |
| N019 | Reason says 'Throws' above a push-up | KL07 |
| N020 | Cool-down says 'after running' although the athlete was on a bike |  |
| N021 | Push-up is called 'Dumbbell Bench Press (push-up)' | KL06 |
| N023 | My team names only Apple although Google sign-in exists |  |
| N025 | Push-up chart with one day is one huge block | KL08 |
| N026 | Team form: 'Your name on the team', then 'not your real name' |  |
| N030 | Home says the plan is built from the check-in, but already shows a finished plan |  |
| N031 | '1 of 4 done' does not say which four things |  |
| N032 | 'Kit you can carry' lists a goal, a bench and a sled |  |
| N033 | Check-in pages have no button until an answer is picked |  |
| N035 | Bike intervals tell the athlete to "Hold" |  |
| N036 | The last exercise announces a rest that never comes | KL01 |
| N038 | "Then" names the next exercise, but a rest comes first |  |
| N039 | "Something hurts?" disappears when every set is done |  |
| N040 | The figure card changes size at every step of a set | KL02 |
| N048 | Account page: the third benefit stops in mid-sentence on a small iPhone |  |
| N049 | German sentences cut with '…' outside Me and Campus |  |
| N050 | VoiceOver labels are English on a German phone, and some buttons have an extra unlabeled one |  |
| N053 | Home's Campus door names one reading, Campus recommends another | N066, N085 |
| N054 | 'Tomorrow' on Home opens today's workout | KL15 |
| N055 | Past game days hide the result | KL16 |
| N057 | 'Nothing on this day.' directly above a check-in from that day | N064 |
| N059 | Coming game repeats 'Away' | N089, KL19 |
| N061 | Home rows cut or break their short values |  |
| N063 | Briefing talks about bars, but the picture is a line without any numbers |  |
| N065 | Practice shows 'effort 3/5 · went 4/5' without explanation | KL17 |
| N067 | Nutrition page repeats itself and sounds contradictory about the review |  |
| N068 | Soccer guide speaks of 'a game or race' and 'each role' above one role |  |
| N069 | HRV is 60 on the tile and 52 one tap deeper | KL23 |
| N070 | Shared workouts gives two contradicting messages |  |
| N071 | Parent summary: the email card is narrower than the card above |  |
| N072 | Smart timing is on although every reminder is off | KL27 |
| N073 | Pain card writes dates in a different order from the rest of the English app |  |
| N074 | Mobility session loads the sore knee the app says it leaves out |  |
| N075 | Travel workout says 'no equipment' and 'Push-ups' but gives a Dumbbell Bench Press | KL11 |
| N079 | Weights in pounds have two decimals | KL21 |
| N080 | Exercise names contain two different tools |  |
| N081 | Word 'usual' is printed over the data line in the Recovery chart |  |
| N082 | Skill plans: step icons look like buttons, skill icons do not fit the skill |  |
| N084 | 'What's on today?' says nothing is planned although a workout is planned |  |
| N086 | Same lift, same unit, two different gains side by side | KL22 |
| N087 | German: 'Record' became 'Aufnehmen' (to record), plus other wrong words | KL20 |
| N090 | Empty new workout shows a time and a Reorder button |  |
| N091 | Body page shows '2.9 weeks' without saying what it means |  |
| F001 | Remove the gender question | F302 |
| F002 | Welcome: one still page instead of three self-turning looks |  |
| F003 | Birthday: quick number entry and two short lines |  |
| F005 | Under 16: one clear page that shows when the email was sent |  |
| F006 | Ask-a-parent sheet: two fields, one button, a real confirmation, and a corrected privacy sentence |  |
| F008 | Remove the library download page |  |
| F009 | Welcome back: give a button instead of 'Go back and tap' |  |
| F012 | Parent email and consent page in the family's language |  |
| F014 | One scrolling Home with one now card instead of pager plus doors |  |
| F016 | Now-card texts for every moment of the day |  |
| F017 | Day 1 without empty scores, unexplained twin or an update sheet |  |
| F018 | First evening asks to reflect on a day the app never saw |  |
| F019 | Sick, travel and holiday days lead to a dead end |  |
| F020 | Bring back the day as a tick list |  |
| F021 | One notice at a time |  |
| F022 | Make 'one tap' really one tap, and count honestly | B003 |
| F023 | Home that grows with age and experience |  |
| F027 | Don't show What's new to people for whom everything is new |  |
| F029 | Rewrite Help: true, short, with buttons that go there | B015, F242 |
| F030 | One name for the main workout button: Done |  |
| F031 | 'Show screen tips again' promises something that doesn't happen |  |
| F038 | Workout check in three pages, starting with what it is | F136 |
| F042 | Add game: only day, time and opponent first | F141 |
| F045 | Cut setup from 16 pages to at most 6 that all change the plan |  |
| F050 | Replace the goal and motivation pages that change nothing |  |
| F063 | Watch check-in skips illness and invents stress |  |
| F064 | One-tap button names all it saves |  |
| F065 | Bug: Recovery says "Check in to see it" even after you checked in | F168, F314 |
| F066 | Day 1: three honest pins and one button instead of eight empty readouts | F167, F313 |
| F067 | One language on the body: words first, numbers in the detail | F169, F325 |
| F068 | Header: drop the big name and season line, lead with one sentence | F174 |
| F069 | "Extra information" becomes "What I know about you" with a live preview | F111, F177 |
| F070 | Widgets only when they have data, and "Improvements" becomes "Biggest change" | F172 |
| F071 | The HRV tile opens a resting-heart chart; move HRV into Recovery |  |
| F072 | Do not claim muscles are ready when nothing was logged |  |
| F073 | "Talk to ATHLE" becomes "Tell ATHLE" with an example |  |
| F074 | Score details: the answer first, the method behind "How this works" | F176 |
| F076 | One clear today card for every kind of day | F122 |
| F077 | Show the whole week on one line, directly under today | F123 |
| F078 | Edit week: next 7 days, with practice, game and 'can't train' in one place | F125 |
| F082 | Practice log: three answers, nothing chosen beforehand |  |
| F084 | Replace trainer words and one false sentence | F164 |
| F085 | A workout left open can only be continued from Home |  |
| F086 | Preview: show the workout first and pin Start to the bottom | F156 |
| F089 | 'Why?' gives three answers, the rest under 'All details' | F157 |
| F090 | Gym setup: one screen, two choices, plain words | F129, F158 |
| F091 | ATHLE claims 'not trained in two weeks' when it has no data | F162 |
| F093 | German label says the opposite: 'Du wählst' on ATHLE's own pick | KL12 |
| F095 | One line for what the twin changed instead of a second card | F165 |
| F096 | Plain names for workout parts |  |
| F097 | Open less for beginners, more for experienced athletes |  |
| F100 | "How to do it" shows the actual steps | F144 |
| F101 | Show sets and reps as dots, with one plain sentence for the first three workouts | F145 |
| F102 | Help choose the first weight | F147 |
| F103 | Effort question: nothing preselected, then the result on its own page | F149 |
| F105 | Say how hard in words a 13-year-old uses | F148 |
| F108 | Give timed exercises a three-second start | F151 |
| F110 | Day 1: one 'getting to know you' card instead of empty sections | F178 |
| F114 | One page 'Your changes' instead of three lists plus three more pages | F182 |
| F115 | 'Improvements' tile: correct it, rename it, stop it moving | F183 |
| F116 | Health page: 4 cards first, the rest in named groups | F184 |
| F117 | No Health data yet: a picture and one button instead of three paragraphs | F185 |
| F118 | The week-by-muscle view has no way in | F186 |
| F120 | Check on a phone: one health page may give two different mornings |  |
| F121 | Sick or head injury: pause the whole tab, not only the card |  |
| F130 | Day 1 should say what it doesn't know yet |  |
| F150 | Name the part of the workout, not the trained quality |  |
| F166 | Bug: the same question can appear twice in the why panel |  |
| F175 | Say what is behind the last two rows |  |
| F189 | Safety bug: pain without a named body part is dropped |  |
| F190 | Help pills lead straight into an error, or into an empty workout |  |
| F192 | New first screen: tap or type, with a real send button |  |
| F193 | One confirm page instead of a live preview that says it three times |  |
| F194 | Ask one question instead of saying "can't" |  |
| F196 | Closing the sheet loses text, even a pain report |  |
| F197 | Done page says what changed today, and mistakes can be taken back |  |
| F198 | Privacy line promises more than is true |  |
| F200 | Research: one plain sentence first, statistics behind 'How do we know?' |  |
| F201 | A clear ending: takeaway, one next step, Done, and a true close message |  |
| F204 | Lesson depth follows age, and the athlete can change it |  |
| F205 | Say the real time, and make the first lesson the easiest |  |
| F206 | Split the Recovery and Strain lesson: how to read it, then the formula |  |
| F207 | Plain labels and one 'Example' tag instead of repeated disclaimers |  |
| F208 | Review questions should have three answers, not two |  |
| F209 | Rebuild the schedule page as "My week", with days and times in one place | F234 |
| F211 | Games hub: show only what is due |  |
| F213 | Connect a calendar: phone first, link second |  |
| F215 | Every past game can get a result, and the record says what it means |  |
| F217 | One lesson, four tiles, one More list |  |
| F220 | Lessons: two minutes first, the rest behind Read more | F199 |
| F221 | Lesson titles a 13-year-old understands |  |
| F222 | First lessons should cover different topics |  |
| F223 | Say in plain words why a lesson was picked |  |
| F224 | Area page lists lessons directly |  |
| F225 | One sport guide, with your position first |  |
| F228 | Show the daily limit only when it matters |  |
| F229 | Rebuild Me: 11 rows and 2 safety tiles instead of 26 rows |  |
| F230 | One Settings page that holds everything rarely needed |  |
| F231 | Day 1: show what is missing instead of 'Not set' and a zero streak |  |
| F232 | Make values fit: never cut off, in every language |  |
| F233 | One Sport page; remove the pencil that skips the monthly limit |  |
| F235 | Goals in plain words, six first |  |
| F236 | Gym experience and coach question together, in words you can answer |  |
| F237 | Equipment: three big choices, the long list behind one tap |  |
| F239 | Watch & Health: ask which device, show only its steps |  |
| F241 | My team: code first, details at the moment of joining |  |
| F246 | Pain that still hurts disappears from view |  |
| F251 | Stop prompt: shorter, and no 'It's fine, keep going' |  |
| F252 | Say on the workout that an area is easing back in |  |
| F254 | Join a team in three small pages with a picture of what the coach sees |  |
| F256 | My team becomes a team page for members |  |
| F257 | The coach's workout looks like a side note and drops the coach's message |  |
| F258 | Invite page: get the app first, then join; and a code door on the welcome page |  |
| F259 | Parent update: say honestly what they see, one choice, no web address |  |
| F261 | One word for each state, and plain words for team terms |  |
| F266 | Replace 14 ticks with a five-line Free / Pro table |  |
| F267 | Free-trial button must not say a zero price |  |
| F269 | Two gates explain the wrong feature |  |
| F275 | Plain words in the subscription row |  |
| F277 | One DayCard text for every place outside the app |  |
| F279 | Watch shows a dash every new morning until the phone is opened |  |
| F280 | Watch home shows pages when they have something to say |  |
| F284 | Reminders page: say what arrives, not what it is called |  |
| F294 | Safety words that fit the country and the age |  |
| F295 | New phone makes a long-time athlete look brand new |  |
| F300 | "New to lifting" never ends |  |
| F303 | One shared adaptation source instead of checks in every view |  |
| F305 | Three help texts tell people the wrong thing |  |
| F309 | Set a text budget and check it automatically |  |
| F315 | One new thing a day: a first week driven by what the athlete has done |  |
| F320 | System alert about a changed icon covers the first screen | F318 |
| F329 | Check in on Home does nothing visible, and text runs under the clock |  |
| F332 | Sport question: common sports first, compact list |  |
| F333 | Search only understands English for app functions |  |
| F335 | Exercise page: how to do it comes first |  |
| F336 | Easier, harder and swap lines are dead text in English |  |
| F338 | Skill plan appears after one tap, not three pages |  |
| CH01 | Änderung 1: Der tote Knopf "Check in" geht wieder |  |
| CH04 | Änderung 4: Home: eine Seite, eine Karte |  |
| CH05 | Änderung 5: Der erste Satz sagt, was zu tun ist |  |
| CH06 | Änderung 6: Beim ersten Start geht nichts von selbst auf |  |
| CH07 | Änderung 7: Nach Krafterfahrung fragen, unter 14 vorsichtig |  |
| CH12 | Änderung 12: Body am ersten Tag ohne Striche und Nullen |  |
| CH15 | Änderung 15: Eine Vorschau, aus der du starten kannst |  |
| CH16 | Änderung 16: Ende: nichts vorgewählt, dann das Ergebnis |  |
| CH17 | Änderung 17: Hilfe beim ersten Gewicht |  |
| CH18 | Änderung 18: Tauschen oder auslassen mit zwei Tipps |  |
| CH19 | Änderung 19: "Change today" statt "Normal day" |  |
| CH21 | Änderung 21: Campus: eine Lektion zuerst, Antwort im ersten Satz |  |
| DEC03 | Entscheidung 3: Home als eine Seite mit einer Karte |  |
| DEC12 | Entscheidung 12: Das Workout vom Coach steht an seinem Tag vorn |  |
| K2 | K2: Liegestütze unter der Woche, sieben kleine Tage |  |
| K4 | K4: Hinweis vom Twin im Workout als eine Zeile |  |
| K5 | K5: Anstrengung pro Körperteil nur auf Wunsch |  |
| K7 | K7: Eine Lektion ist auf Home nie das Wichtigste |  |
| K9 | K9: Frage nach dem Ziel nach der ersten Einheit |  |
| K10 | K10: Bedingungen auf Seite 2, nach dem Alter |  |
| K12 | K12: "Hide this line" und "This isn't right for me" statt "delete it" |  |
| K13 | K13: Körperbild der Woche über Muscles und Trained today |  |
| K15 | K15: "Your chance" in "Get ready", in Worten, nichts vorgewählt |  |
| K16 | K16: Eine Seite für Pro, "Pro" vor dem Tipp |  |
| K18 | K18: "Share pain with the team"; Joined today; Ready, Steady, Go easy |  |
| K19 | K19: Bei sehr großer Schrift Werte über der Figur |  |
| BT01 | Large text, dark, small iPhone: Season: label above the date instead of beside it |  |
| BT02 | Large text, dark, small iPhone: "Every day is decided fresh" wider than the iPhone (page leaves setup) |  |
| BT03 | Large text, dark, small iPhone: Watch or band page: Yes and No below the edge |  |
| BT04 | Large text, dark, small iPhone: Account page: text cut, button "Continue without an accou..." |  |
| BT05 | Large text, dark, small iPhone: Welcome: card cut at the top |  |
| BT06 | Large text, dark, small iPhone: Sport: only one sport visible |  |
| BT08 | Large text, dark, small iPhone: Home: torn words on the doors, bar covers text |  |
| BT09 | Large text, dark, small iPhone: Me: rows cut, name and value one under the other |  |
| BT10 | Large text, dark, small iPhone: Tutorial: text cut on all six pages, must scroll under Help |  |
| DE01 | German Workout tab: Edit week: Thursday is "Machen" ("Do" translated as an English word) |  |
| DE02 | German Workout tab: Reason on the workout card mixes German and a whole English sentence |  |
| DE04 | German Workout tab: Training by muscle: English muscle names, back view "Zurück" |  |
| DE05 | German Workout tab: Skill plans: every explanation line is English |  |
| XD02 | D2: remove "up 40 % on your four-week average"; show "This week 4 h 10 min. A usual week for you is about 3 h." |  |
| XD07 | D7: Building your plan names only steps that really happen; later a thin bar without percent |  |
| XD09 | D9: tired muscles leave the practice form |  |
| XS01 | Pain message to the team is dropped silently without internet: queue it with its day |  |
