# From foundation (fix/foundation): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Not normal sore muscles. | Pain page, start questions |
| Head: a knock, or feeling dizzy · Chest pain, or trouble breathing | Pain page, first two rows |
| Stop training now / A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now. (existing) · Pause my training · Tapped by mistake | Pain page, head |
| Stop training now / Chest pain needs checking. Tell an adult now. + the existing list "When to stop training" | Pain page, chest |
| Saved. / Today's workout leaves out what hurts. / Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away. | Pain page, after Save |
| How is it now? · Still hurts · Gone · Gone means no pain at all, not just better. | Pain update, start questions |
| Anything wrong today? · Does anything hurt? · Anything else that hurts? · Are you sick, or told to rest? · By a doctor, athletic trainer or coach. | Before a workout |
| We changed it. It leaves out what hurts. · Light today. Tell a coach, athletic trainer or parent how you feel. | Before a workout, card |
| Training is paused / Until a doctor clears you. | Card, head injury page |
| Rest up / No training until you feel better. Told to rest? Wait until you're cleared. | Card, sick |
| Do you feel well again? · Did a doctor, athletic trainer or coach tell you to rest? · Yes, and I'm cleared · Yes, still resting | "I feel better" |
| Take it slow / Light movement only. Fever or feeling worse? Stop and rest. | Card, days 1 and 2 after illness |
| No training today / You reported a lot of pain. Tell a coach, athletic trainer or parent. | Card, a lot of pain |
| No training today / Chest pain needs checking. Tell an adult now. | Card, chest |
| It leaves out what hurts. · We took out what loads the sore spot. · Stop here for today / What you did is saved. · No workout today / Give it time. | Card, pain |
| Tell your coach what hurts before you start. · Tell your coach you were sick. Go easy, or skip it. | Card, practice and games |
| Easy start for the sore spot. · Easy start after being sick. | Reason lines |
| Hit your head? / 1 Stop now. No more sport today, even if you feel fine. 2 Tell an adult now. 3 See a doctor. | Head injury page (all eight emergency signs, the steps and the rules are unchanged) |
| Call 112 · Emergency number in Germany. In another country? Use the number there. · Call your local emergency number. | Safety & help, chest, head, When to stop, Heat |
| Struggling or thinking about hurting yourself? … Free help in your country stands under Need to talk. (the US number moved to the country page) | Talk to an adult |
| Tap Something hurts, and today's workout leaves out what hurts. · Tap Change today, then I'm sick, and your plan rests too. | Pain, Returning after illness |
| {Team} staff can see where it hurts and how much. Tell them yourself too. · Your team can't see this. Tell your coach yourself. | Pain page |
| Something hurts? Stop and tap here. | First three workouts |
Behaviour to confirm: chest pain is saved at the strictest level without asking how much, so nothing can start that day.

## Tell ATHLE (group tell, branch fix/tell)
| Key | English text | Where |
|---|---|---|
| TellSafety.emergency | Fainting, chest pain or trouble breathing: stop now and tell an adult. If it doesn't pass quickly, call the emergency number. | From Dominik's c2eac8a, text unchanged. Now also shown for collapse, seizure, asthma attack, chest tightness or pressure, a heart that skips, and dizziness without a knock (`TellGuard.mentionsEmergency`, `isDizzy`). Below it: [Call 112 / 911 …] and "When to stop training" |
| rule | "Day off · today" is offered, ticked, and training or practice from the same message is not | After an emergency sentence by the athlete |
| TellSafety.head | Hit your head? Stop training and tell an adult. A doctor clears you to play again. | Unchanged. "I don't know if I have a concussion", "not cleared yet" now pause |
| headHit | Did you hit your head? / Or did somebody or something hit it? / Yes, or I'm not sure / No | Asked for a headache without a known knock, or "no concussion, just a headache". Yes or not sure = training paused |
| headHit, more cases | "Did you hit your head?" is also asked after a hit in the face, jaw, nose or eye; with dizziness or a headache training pauses at once. "Cleared, but I hit my head again" pauses. | Added in the review |
| clearedElsewhere | A pause after a head injury ends in the Safety Center, once a doctor cleared you. | "The doctor cleared me" written in Tell changes nothing by itself |
| pain question | Where does it hurt? / Not normal sore muscles. / Head: a knock, or feeling dizzy / Chest pain, or trouble breathing / How much? | Pain without a place, and the tile "Something hurts" |
| TellSafety.pain | Sharp pain, swelling, or pain that gets worse: stop and get it checked. | Existing sentence, now also under the pain question and for pain without a place |
| painOver | Good. Say it's gone in your check-in too. Training then comes back step by step. | "My knee doesn't hurt anymore", when pain is still open |
| closing | Save the pain first? / Your workout will leave it alone. · Pause your training first? / No training until a doctor clears you. Tell a parent or coach today. | Closing Tell with unsaved pain or a possible head injury |
| sick row | Sick · today / No training. Rest up. | Confirm page |
| well again | Feeling better / Easy first days. Still feeling off? Rest longer. | Confirm page |
| support | Need to talk to someone? / You don't have to sort it out alone. Talking helps — to a parent, a coach, a teacher, or someone at a helpline. / Free, confidential help | Existing texts (SupportSheet, helpline by country). Shown for sentences about self-harm, not wanting to live, "I'm depressed", "I hate myself", panic attacks (`TellGuard.needsSomeoneToTalkTo`); nothing in the plan changes from that sentence |

## Foundation review: added
| Key / question | Where |
|---|---|
| Light movement only. Fever or feeling worse? Stop and rest. | Now also on the changed workout after the start questions, days 1 and 2 after being sick |
| Question: chest pain said yesterday and not yet "Gone". Today only a report from the same day stops everything; the next day the plan only leaves out what loads the chest. Should chest pain hold all training until it is said gone or was checked? | `DayFacts.Pain.chest`, `PlanningRules` SAFE-PAIN-03 |

## Live workout (group live, branch fix/live)
| Key (English) | Where |
|---|---|
| Where does it hurt? · Not normal sore muscles. · Head: a knock, or feeling dizzy · Chest pain, or trouble breathing | "Something hurts?" in a workout, head and chest first |
| Stop training now / A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now. · Pause my training · Tapped by mistake | Head, in a workout (text unchanged) |
| Stop training now / Chest pain needs checking. Tell an adult now. + the list "When to stop training" · End the workout · Tapped by mistake | Chest, in a workout. New: the workout ends |
| Stop this exercise / Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away. Today's plan will leave it alone. · Skip this exercise · End the workout · **It's fine, keep going** | Every other place (text unchanged). Question for NP02: is "It's fine, keep going" right? |
| Something hurts? / Stop and tap here. | Under every set, first three workouts |
| Easing back in: Knee. 40 kg at most. Not sure? Take less. · Easing back in: Knee. 40 kg at most. · Easing back in: Knee. Stop if it hurts. | Before set 1, days 1 to 10 after pain. Days 1 to 3 the weight field is empty |
| Easing back in: Knee. Stop when you could still do 4 or more. / … 3 or 4 more. / … Weights you know, nothing heavier yet. | Every set, days 1-3 / 4-7 / 8-10 |
| Still easing back in: Knee. Last time: 40 kg. · Stay at 40 kg · Use 45 kg | A higher number on such a day, asked once |
| Same weight as before the pain. Take less if it feels heavy. · Same as before the pain. Stop earlier if it feels hard. | From day 11 |
| You reported pain, so no more weight today. Stop if it hurts. · You reported pain, so nothing goes up today. Stop if it hurts. | Another place hurts, before set 1 |
| Knee: stays out until you say it's gone. · Knee: day 3 of 10. No more weight on it yet. | Result page |
| Sore muscles tomorrow or the day after are normal. Sharp pain isn't. Then tap Something hurts. | Result page, first two strength workouts |
Behaviour to confirm: after head or chest the workout ends at once, is saved without an effort rating, shows no result and no next date, and opens the help page.
For the strength coach (NP06, NP13), not a doctor: `WeightHelp.isApprovedByCoach` is false until the first-weight texts and the "too light / too heavy" rule are read.

# From workouttab (fix/workouttab): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Leaves out what hurts: %@ | See exercises, line under the minutes |
| Knee: day 2 of 10 back. … (the engine's three short lines, see "Engine") | See exercises, one line per place, days 1 to 10 after pain |
| Left out: %@ | See exercises, on each exercise that is left out today |
| Your watch saved … › Did anything hurt? Not normal sore muscles. | Workout check, last page (the pain itself is told on the pain page) |
| All of these leave out what hurts. | Train something else, with pain today |
| ATHLE stops changing its exercises. What hurts still stays out. | Keep this workout |
| Training is paused until a doctor clears you. Tell a parent or coach now. | After the workout check, head injury |
| Workouts are back when you are. | Workout tab while sick, paused or with strong pain |
| Stop and tap “Something hurts?”. | First time in a gym?, Pain |

## Engine (group engine, branch fix/engine)
| English text | Where |
|---|---|
| Training is paused until a doctor clears you. | Any start while paused after a head knock (was: "…after the head injury") |
| You're resting while you're sick. | Any start on a day the athlete said "sick, or told to rest" |
| You reported a lot of pain. Tell a coach, athletic trainer or parent. No training today. | Any start on a day with a lot of pain |
| Chest pain needs checking. Tell an adult now. No training today. | Any start on a day with chest pain, at any level (new: "a little" chest pain used to change nothing but the exercises) |
| Take it slow. Light movement only. Fever or feeling worse? Stop and rest. | Days 1 and 2 after being sick |
| Left out today: Knee. Train around it, not through it — if it's sharp, swelling or getting worse, stop and get it checked. | "Why this one?", first line with open pain. Only the place moved in front of the sentence, the advice is unchanged |
| It leaves out what hurts. · Easy start for the sore spot. · Easy start after being sick. · Something hurt last night, so today is gentle. | Reason lines on the card and in "Why this one?" |
| Knee: day 2 of 10 back. Light work only. / …One set fewer, nothing at full effort. / …Normal work, no more weight yet. | One line above the exercises while an area eases back in (days 1 to 3, 4 to 7, 8 to 10) |
| Knee: day 2 of 10 back. Light work only: nothing heavy, no jumps, no sprints. If it hurts again, stop and say so in the check-in. (and the two like it for days 4 to 7 and 8 to 10) | The whole sentence behind a tap and in "Why this one?" |
| Easing back in: Knee. Stop when you could still do 4 or more. / …3 or 4 more. / Weights you know, nothing heavier yet. | On the exercise, days 1 to 3, 4 to 7, 8 to 10 |
| Easing back in: Knee. Last time's weight at most. Not sure? Take less. / Nothing more than last time. Stop if it hurts. | Weight note, days 1 to 10 |
| No endurance work fits today, so this is easy movement. | When every endurance exercise would load what hurts |

Behaviour to confirm: (1) a sore knee, ankle, hip or leg also keeps out stretches on a bent leg (deep squat hold, lunge stretches, pigeon, couch stretch, knee to the wall); (2) chest pain at any level closes every start that day; (3) `TrainingGate.sickClosesStretching` is OFF: on a sick day easy stretching stays open until a doctor has decided (decision 7).

## Body page (group body, branch fix/body)
| Key (English) | Where |
|---|---|
| Training is paused until a doctor clears you. · Chest pain needs checking. Tell an adult now. | Line above the figure, first; Recovery page while paused |
| No training today. You reported a lot of pain. Tell a coach, athletic trainer or parent. | Line above the figure |
| Today's workout leaves out what hurts. · Still hurts: Knee. If it doesn't go away, get it checked. | Line above the figure, opens Safety & help |
| You're resting while you're sick. · You're sick, so rest comes first. | Line above the figure · Recovery page (no word and no percent while sick or paused) |
| Knee: day 2 of 10 back. Light work only. · One set fewer. (days 4 to 7) · No new bests yet. (days 8 to 10) | Line above the figure |
| You've felt flat for a few days, and your body signs agree. If it keeps going, talk to your athletic trainer or a doctor. | Line above the figure |
| Your recovery is low, but you said you feel normal. Today stays as planned. | Line above the figure |
| Two of your body signs are outside your usual. How do you feel? (existing) | Recovery page, before the check-in |
| In danger, or thinking about hurting yourself? + [Call 112] | Need to talk?, directly under the helpline |
| It counts as higher after two mornings in a row, at least 3 beats over your normal. · Hard training, short sleep, stress or a cold starting can push it up for a few days. | Resting heart rate page, How this works |

## outside group (#40)
- `Are you sick, or told to rest?` (Watch check-in, new question; answers No / Not sure / Yes) - app/ATHLEWatch/Sources/WatchCheckInView.swift. Phone twin (hook F061): CheckInCard illness question, same words.
- `Open ATHLE on your iPhone for today's numbers.` / `No sleep data yet. Wear your watch at night.` - Watch Body page (not clinical, listed for completeness).
- Hooked, wording for the phone's check-in (F061): `Does it still hurt?` + `Gone means no pain at all, not just better.`; `You said something hurts, so today is lighter.`; `Your resting heart rate is up: %@, usually %@. How do you feel?` + `Often after hard training, short sleep, stress or a cold starting.`
- Pain body part `Back` (key unchanged, now translated as the body part: de Ruecken, es Espalda, fr Dos, it Schiena, pt-BR Costas, ja 背中) - safety path pain picker.

## What ATHLE knows about you (group twin, branch fix/twin)
Who to go to now follows the phone's region and the age; when (same place on 2 separate occasions in 8 weeks, or on and off for 10 days) is unchanged.
| Key (English) | Where |
|---|---|
| Your knee hurt again: Nov 9 and Nov 30. (one sentence for each place) | Pain line, always first, never hidden |
| Your knee has hurt on and off since Nov 9. (one sentence for each place) | The same, when it never really stopped |
| Pain that comes back is worth showing to a physio or doctor. / …to an athletic trainer or doctor. | Behind it, from 16; the second in the US |
| Pain that lasts is worth showing to a physio or doctor. / …to an athletic trainer or doctor. | Behind "on and off", from 16 |
| Tell a parent and show it to a physio or doctor. / …to an athletic trainer or doctor. | Under 16, both cases |
| The last few days you've felt flatter than usual, and your body signs agree. An easier few days may help. | Flat days line |
| If it keeps going, talk to a doctor. / …talk to your athletic trainer or a doctor. / …tell a parent and talk to a doctor. / …tell a parent and talk to your athletic trainer or a doctor. | Behind it, by region and age |
| This is a note for you. If something hurts now, tell us in the check-in. | Under the question about past injuries |

# From team (fix/team): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Share pain with the team · <Team>'s coach and athletic trainer see where it hurts, how much, and if a head injury stopped your training. Never what you write. | My team, the switch for sharing pain (was "Share pain and training pauses") |
| The person who looks after injuries. Enter the trainer code the coach gave you. You'll see the pain reports and training pauses athletes choose to share. | My team, "I'm the athletic trainer" form (German "Physio / medizinische Betreuung") |
| Anything a helper should know (e.g. asthma, inhaler in bag) · Who should we call? · Also fill in Medical ID in Apple's Health app. Helpers can open it from a locked phone. | Emergency card, form and footer |
| Touch and hold your Lock Screen, then tap Customize. / Tap the area under the time and choose the ATHLE widget Emergency. / Helpers can then open your card without unlocking your phone. | Emergency card, "Show it on your Lock Screen" |
| Go easy (third readiness word for the coach: Ready · Steady · Go easy) | Coach board, sideline, what the coach sees |

# From setup (fix/setup): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| General training information, not medical advice. Talk to your coach or athletic trainer before changing how you train. Stop and tell an adult if something hurts. | Birthday page, under the date (unchanged wording, new place) |
| Practice is your training today. / Save your energy. / Just a little today. + "Easy movement · 12 min" | Page 7 on a practice day, a game day, the day before a game |
| Right here, no equipment. It starts light. | Page 7, first workout of a new lifter |

# From safetyrel (fix/safetyrel, live-app candidate): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Not today · Easy mobility is still there if you feel like moving. If you answered by mistake, change it in your check-in. | Every workout start and performance test while ill or on the first days back |
| You can still look at every exercise and everything you've logged. / You can still look at every exercise. | The same page after a head injury, on a sick day, with a lot of pain |
| Only easy movement today | Adding or swapping an exercise while ill |
| Everything in this workout loads the area that hurts. Leave it for today. | Watch, start refused |
| 1 exercise left out: %@ / %@ exercises left out: %@ | Live workout, after pain |
| Easing your %@ back in: no step up. Last time's weight at most — start lighter if you're not sure. / … Stop if it hurts. | Live workout and Watch, ten days after pain |
| Last time was before the pain: no step up yet. Go lighter if it feels heavy. / No step up on this one today. | Live workout, after pain |

# From checkin2 (fix/checkin2): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Does it hurt, or is it tired? If it hurts, tap Yes below. | Check-in page 1, after a "worse" follow-up |
| Rest up / No training until you feel better. Told to rest? Wait until you're cleared. (existing) | Check-in result, sick; Watch before a workout |
| Your workout leaves out what hurts / Stop anything that hurts. | Check-in result, pain with a workout left |
| Light today / Tell a coach, athletic trainer or parent how you feel. | Check-in result, not sure if sick; Watch |
| Take it easy today · Go lighter today + "Short sleep · Low energy", "You said you're very sore." and the like | Check-in result |
| Your heart was a little off its usual. How is your energy? | Check-in, one body sign |
| Hard day. We'll keep tomorrow in mind. · Harder than your usual. Tomorrow is planned with that in mind. · You've been very tired for days. Tomorrow is lighter. | Evening, last page |
| %@: go easy until %@ (Legs: go easy until Saturday) | After a watch workout |
| Pain is saved, and tomorrow stays lighter around it until you say it's gone. Tell a coach or parent. (existing) | Evening, last page |

## Joined from Dominik's branch (2026-12-28), not read by a clinician yet

`PlanExplanation.swift`, why a day is lighter or only easy movement:

- "Because you reported pain, your training is reduced today."
- "You're not sure if you're ill, so today stays light."
- "What this session would train either loads what hurts or needs kit you don't have today, so this is easy movement instead."

# From campus2 (fix/campus2): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Sharp pain or swelling: stop and get it checked. | Sport guide, always open under the closed rows; long read "Confidence" |
| Sharp pain, swelling or one sore spot isn't soreness. Stop and get it checked. After a knock to the head: stop and tell an adult. | Long read "The two days after a game", always open |
| Steps with training wait until you feel well and nothing hurts. | Long reads, instead of training steps while pain, illness or a pause is open |
| Sleeping badly most nights? Talk to someone you trust, your coach or a doctor. · Worry that follows you into school or sleep? Talk to someone you trust. · If something hurts, or something feels heavy for a while, talk to a parent, your coach or a doctor. | Long reads, help lines, always open. The last sentence stands under every long read, as before |
| This page teaches. It can't tell you what's wrong. | Lessons and long reads |
| Something hurts? Stop. That comes first. | First lesson "Why practice counts as training" |
| Worry that keeps going and gets in the way of your days needs more than a lesson. Get help from someone trained for it. · Mental health deserves proper help. This lesson can't tell you whether it's burnout, depression or something else. | Plain line above the research, Confidence and Burnout lessons |

# From the safety merge (fix/safety-in-ux): for a doctor's reading before release
| Key (English) | Where |
|---|---|
| Stop training now / Chest pain needs checking. Tell an adult now. No training today. (existing words) | Watch, chest pain, also in a workout. New: the workout ends |
| Training is paused. (existing words) | Check-in result, head. New: paused as soon as the pain page is confirmed, no second tap |
