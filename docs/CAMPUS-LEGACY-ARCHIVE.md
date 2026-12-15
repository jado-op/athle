# Campus legacy archive: 33 old lessons (Phase 3.1b)

The 12 old Swift lessons that `classifyLegacy` (content/src/campus/legacy.js) marks `duplicate` and the 21 it marks
`unmapped`, with the decision proposed in `content/src/campus/legacy-decisions.js` and each lesson's complete original
text, copied word for word from the Swift sources on 2026-12-15 (app/Shared/Sources). Nothing here is lost if a lesson is
retired.

How an old lesson is put together: `lesson(…)` in CampusContent.swift adds its hook from `campusHooks` and its example
from `campusExamples`; `campusLesson(…)` (CampusLibrary.swift) takes the hook and example inline. Takeaways are the
last string list. Quiz questions are keyed by the same id; some lessons also have a fact card in CampusGrowth.swift.
Source lines are given so the original can be found in git history.

Decisions: map · merge (unique knowledge → `target`, then retire) · migrate (later a modern lesson, shown meanwhile) ·
rewrite · hold (hidden pending outside review) · retire (nothing unique). **Owner** = left for the owner (`needsOwner`).

| Old id | Class now | Decision | Concept | Target | Owner |
|---|---|---|---|---|---|
| `am-coordination` | duplicate | merge | `injury-anatomy.balance-and-coordination` | `am-single-leg` |  |
| `am-locomotion` | unmapped | merge | `training-science.maximum-velocity` | `ts-acceleration` |  |
| `check-ins` | duplicate | merge | `training-science.why-this-plan-today` | `tr-practice-counts` |  |
| `dg-intentional` | duplicate | merge | `digital.attention-has-a-direction` | `dg-attention` |  |
| `dg-recovery-time` | unmapped | merge | `sleep.recovery-and-relationships` | `sr-downshift` |  |
| `force` | unmapped | merge | `injury-anatomy.trunk-roles` | `am-trunk` |  |
| `mistakes` | duplicate | retire | `psychology.after-a-mistake` | `ps-reset` |  |
| `overtraining` | duplicate | retire | `psychology.burnout-signals-and-support` | `ps-burnout` |  |
| `pressure` | duplicate | retire | `psychology.acting-with-nerves` | `confidence` |  |
| `ps-emotions` | unmapped | merge | `psychology.acceptance-and-action` | `ps-acceptance` |  |
| `ps-mental-health` | duplicate | merge | `psychology.when-mental-skills-are-not-enough` | `ps-burnout` |  |
| `ps-motivation` | duplicate | merge | `psychology.enjoyment-and-commitment` | `ps-keep-it-fun` |  |
| `ps-nerves-excitement` | duplicate | merge | `psychology.acting-with-nerves` | `confidence` |  |
| `qualities` | duplicate | retire | `training-science.strength-and-skill` | `ts-specificity` |  |
| `rc-sick-return` | unmapped | hold | – | – |  |
| `rc-sleep-bank` | unmapped | merge | `sleep.sleep-is-an-opportunity` | `sr-how-much` |  |
| `sc-adjusting` | unmapped | merge | `long-term.motivation-changes` | `sc-low-energy` |  |
| `sc-own-session` | unmapped | migrate | – | – | yes |
| `sc-reading-body` | unmapped | merge | `sleep.soreness-is-not-the-objective` | `ts-soreness` | yes |
| `sc-season-plan` | unmapped | migrate | – | – | yes |
| `sleep-power` | unmapped | merge | `sleep.sleep-is-an-opportunity` | `sr-how-much` | yes |
| `specialise` | unmapped | merge | `long-term.opportunity-cost` | `balance` |  |
| `sr-after-games` | unmapped | hold | – | – | yes |
| `sr-routine` | unmapped | merge | `sleep.sleep-regularity` | `sr-consistency` | yes |
| `technique-load` | duplicate | retire | `injury-anatomy.technique-feedback` | `feedback` |  |
| `tr-how-fitness-fades` | unmapped | merge | `training-science.stimulus-recovery-adaptation` | `adaptation` |  |
| `tr-more-than-one-sport` | unmapped | merge | `long-term.patience-and-time-horizons` | `years` |  |
| `ts-fatigue` | unmapped | merge | `sleep.rest-days-are-training-decisions` | `rest-days` |  |
| `ts-frequency` | unmapped | merge | `training-science.stimulus-recovery-adaptation` | `adaptation` |  |
| `ts-off-season` | unmapped | migrate | – | – | yes |
| `ts-relative-strength` | unmapped | hold | – | – | yes |
| `warm-up` | unmapped | migrate | – | – | yes |
| `what-matters` | duplicate | merge | `training-science.testing-and-measurement-noise` | `ts-testing-noise` |  |

---

## `am-coordination`

- Class now: **duplicate** (injury-anatomy.balance-and-coordination); topic `injury-anatomy`
- Decision: **merge** → `am-single-leg` (concept `injury-anatomy.balance-and-coordination`)
- Why: am-single-leg teaches balance as task-specific but never defines coordination as a learned timing skill; "learn fresh, then add speed and load" is already in feedback. The variety sentence has no source in the content; carry it only as a hedged explanation or with a checked source.
- Unique knowledge to carry:
  - Coordination is your brain timing your muscles: the right ones, in the right order, with the right amount of force; it is learned through lots of quality repetitions.
  - Young athletes who play several sports or practise many different movements often develop better coordination and transfer it to their main sport.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsAnatomy.swift:70`

```swift
campusLesson("am-coordination", "Coordination and movement quality", 4,
             hook: ("Good movement looks easy", "The best athletes don't look like they're working hard. That's coordination."), [
    ("What coordination is", "Your brain timing your muscles: the right ones, in the right order, with the right amount of force. It's learned through practice — lots of quality repetitions."),
    ("Quality first", "Practising a movement badly under fatigue teaches the bad version. Learn new skills and exercises fresh, with good form, then add speed and load."),
    ("Variety helps", "Young athletes who play several sports or practise many different movements often develop better coordination — and transfer it to their main sport."),
], example: "Sami, 14, played soccer and in winter did a gymnastics class. His soccer coach noticed his balance and body control improved more than his teammates'.",
             ["Coordination is learned with quality repetitions.", "Learn fresh; add speed and load later.", "Variety builds a better-moving athlete."]),
```

Quiz questions — `CampusLessonsAnatomy.swift:106`

```swift
"am-coordination": [
    .trueFalse(statement: "Practising a new skill while exhausted is the best way to learn it.", answer: false, explain: "Learn fresh with good form."),
],
```

---

## `am-locomotion`

- Class now: **unmapped**; topic `injury-anatomy`
- Decision: **merge** → `ts-acceleration` (concept `training-science.maximum-velocity`)
- Why: ts-acceleration already teaches force into the ground, the forward lean when accelerating and running tall with stiff contacts at top speed. Drop the unsourced claim that drills and strength "help prevent hamstring and calf injuries" (injury claim with no claim record).
- Unique knowledge to carry:
  - Arms drive from the shoulders, with a relaxed face and hands.
  - Sprint drills such as A-skips and B-skips, plus short sprints with good form, are ways to practise running technique.
  - Running is a series of jumps: each stride is a push into the ground.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsAnatomy.swift:54`

```swift
campusLesson("am-locomotion", "How running works", 4,
             hook: ("Running is a series of jumps", "Each stride is a push into the ground. How you push decides how fast you go."), [
    ("Force into the ground", "Faster runners don't move their legs dramatically faster — they push harder into the ground in a short time. Strength and stiffness in the ankles and legs help."),
    ("Posture", "A slight forward lean when accelerating, tall when running fast, arms driving from the shoulders, relaxed face and hands."),
    ("Practise it", "Sprint drills (A-skips, B-skips), short sprints with good form, and strength training all improve running — and help prevent hamstring and calf injuries."),
], example: "Isaiah, 14, a football player, ran with tense shoulders and short steps. Twice-weekly sprint drills and short accelerations made his running look smoother and his 20-metre time dropped.",
             ["Speed comes from force into the ground.", "Lean to accelerate, run tall at top speed.", "Drills, sprints and strength all help."]),
```

Quiz questions — `CampusLessonsAnatomy.swift:100`

```swift
"am-locomotion": [
    .choice(prompt: "What mainly makes runners faster?", options: ["Moving legs dramatically faster", "Pushing harder into the ground", "Longer arms"], answer: 1, explain: "Force into the ground."),
],
```

---

## `check-ins`

- Class now: **duplicate** (training-science.why-this-plan-today); topic `long-term`
- Decision: **merge** → `tr-practice-counts` (concept `training-science.why-this-plan-today`)
- Why: tr-practice-counts explains the chain from what you told the app to the session, but not that check-in answers are read against your own usual, nor that you can override. "Check in every day, even on rest days" should not be carried as a duty (no streak guilt); the one-tap and per-item usual rules in the app also differ from "a week or two".
- Unique knowledge to carry:
  - Sleep, soreness, energy and stress mean most compared with your own normal; after a week or two of check-ins the app knows that normal and notices when you are off.
  - When readiness is low the plan lightens the session; when you are fresh it keeps it as planned. You can always override it.

### Original text

Hook (shown as the first section) — `CampusContent.swift:62`

```swift
"check-ins": ("Ten seconds every morning", "Your check-in is how the plan knows when to push and when to ease off."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:273`

```swift
lesson("check-ins", "Why the morning check-in matters", 3, [
    ("Your baseline", "Sleep, soreness, energy and stress mean most compared with your own normal. After a week or two of check-ins, the app knows your baseline and spots when you're off."),
    ("Consistency is the point", "Checking in every day — even on rest days — is what makes the numbers useful. It takes ten seconds."),
    ("It adapts your plan", "When your readiness is low the plan lightens the session; when you're fresh it keeps it as planned. You can always override it."),
], ["Check in every morning.", "Your normal is what counts.", "Low readiness lightens the plan."]),
```

Example (shown as the last section) — `CampusContent.swift:97`

```swift
"check-ins": "Grace, a 15-year-old swimmer, checked in every morning for two weeks. When exams hit and her sleep dropped, the plan lightened her sessions before she felt run down.",
```

Quiz questions — `CampusQuiz.swift:262`

```swift
"check-ins": [
    .choice(prompt: "Your check-in numbers mean most compared with…", options: ["Your own normal", "Your teammates", "Pro athletes"], answer: 0,
            explain: "The app learns your baseline."),
    .trueFalse(statement: "You only need to check in on training days.", answer: false,
               explain: "Every day — consistency is what makes the numbers useful."),
    .choice(prompt: "When your readiness is low, the plan…", options: ["Gets harder", "Lightens the session", "Deletes your week"], answer: 1,
            explain: "And you can always override it."),
    .fill(before: "A check-in takes about", after: "seconds.", options: ["ten", "sixty", "three hundred"], answer: "ten",
          explain: "Ten seconds a day."),
],
```

---

## `dg-intentional`

- Class now: **duplicate** (digital.a-personal-attention-experiment); topic `digital`
- Decision: **merge** → `dg-attention` (concept `digital.attention-has-a-direction`)
- Why: dg-attention covers the idea that a phone has jobs and that use can push out what you value, but not the intentional/automatic distinction or the one-question habit. Both are framing, no numbers.
- Unique knowledge to carry:
  - Intentional use: you open the phone for a reason and close it when done (texting your coach, checking practice time, one technique video, music for the bus).
  - Automatic use: you open it without deciding to, after a notification, a spare second or boredom, and one short video becomes forty minutes.
  - A question to ask before opening it: "Why am I opening this?"

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsDigital.swift:7`

```swift
campusLesson("dg-intentional", "Intentional vs automatic use", 3,
             hook: ("You picked up your phone. Why?", "Most phone use isn't a decision. It's a reflex. Noticing the difference is the whole skill."), [
    ("Intentional use", "You open the phone for a reason and close it when you're done: texting your coach, checking the practice time, watching one technique video, putting on music for the bus."),
    ("Automatic use", "You open it without deciding to: a notification, a spare second, boredom. One short video becomes forty minutes. Nothing about it was a choice."),
    ("The real issue", "Phone use isn't bad. The problem is when uncontrolled use quietly replaces something more valuable — sleep, homework, a proper meal, talking with friends, getting ready to compete."),
], example: "Isaac, 16, tracked one evening: 12 minutes of messages he needed, then 70 minutes of short videos he couldn't remember. He kept the messages and moved the phone out of reach after 9 p.m.",
             ["Ask 'why am I opening this?' before you open it.", "Intentional use is fine — that's what phones are for.", "Watch for use that replaces sleep, food, homework or people."]),
```

Quiz questions — `CampusLessonsDigital.swift:67`

```swift
"dg-intentional": [
    .choice(prompt: "Which is intentional phone use?", options: ["Opening an app because you're bored", "Checking tomorrow's practice time", "Scrolling until you fall asleep"], answer: 1,
            explain: "You opened it for a reason and can close it when you're done."),
    .trueFalse(statement: "All phone use is bad for athletes.", answer: false, explain: "The problem is uncontrolled use replacing something more valuable."),
],
```

---

## `dg-recovery-time`

- Class now: **unmapped**; topic `digital`
- Decision: **merge** → `sr-downshift` (concept `sleep.recovery-and-relationships`)
- Why: sr-downshift teaches that recovery includes calm and people and that downtime shouldn't be optimised. The old lesson's fixed "two-hour limit on rest days" is a rule that clashes with sr-downshift ("don't turn it into homework") and with digital lessons that use small experiments; don't carry the number. The meal sentence stays general (no nutrition advice).
- Unique knowledge to carry:
  - Hours of fast, stimulating content keep your brain busy while your body is trying to recover; lying on the couch scrolling for two hours can leave you more tired than before.
  - Scrolling pushes other things later: meals get rushed, homework moves late, which moves sleep late, and time with people shrinks.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsDigital.swift:49`

```swift
campusLesson("dg-recovery-time", "Recovery time, not scroll time", 3,
             hook: ("Rest isn't the same as being on your phone", "Lying on the couch scrolling for two hours can leave you more tired than when you started."), [
    ("What recovery needs", "Sleep, food, calm and some time with people. A bit of fun screen time can be part of relaxing. But hours of fast, stimulating content keep your brain busy while your body is trying to recover."),
    ("What it pushes out", "Meals eaten while scrolling are often rushed or skipped. Homework gets pushed late, which pushes sleep late. Time with friends and family gets shorter."),
    ("Make a plan", "Pick the screen time you actually enjoy and give it a time limit. Protect meals, homework and the hour before bed."),
], example: "Hana, 16, noticed she felt worse after rest days spent mostly on her phone. Now she keeps a two-hour limit on rest days and spends the rest outside, with friends, or reading — and feels fresher for practice.",
             ["Choose your screen time; don't drift into it.", "Protect meals, homework and the hour before bed.", "Real rest includes calm and people."]),
```

Quiz questions — `CampusLessonsDigital.swift:87`

```swift
"dg-recovery-time": [
    .trueFalse(statement: "Hours of fast, stimulating content count as full recovery.", answer: false, explain: "Recovery needs sleep, food, calm and people too."),
],
```

---

## `force`

- Class now: **unmapped**; topic `injury-anatomy`
- Decision: **merge** → `am-trunk` (concept `injury-anatomy.trunk-roles`)
- Why: am-trunk teaches the trunk passing force from legs to arms and ts-acceleration the push into the ground; neither names the hips-before-shoulders sequence. The stiff-trunk section is fully covered by am-trunk.
- Unique knowledge to carry:
  - Throws, swings and kicks are fastest when the hips turn before the shoulders and each body segment passes speed to the next (the kinetic chain).
  - Sprinting fast is less about moving your legs quickly and more about hitting the ground hard, under your hips, in the right direction (for ts-acceleration).

### Original text

Hook (shown as the first section) — `CampusContent.swift:55`

```swift
"force": ("Speed starts at the ground", "Fast athletes don't move their legs faster. They push the ground harder."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:224`

```swift
lesson("force", "Force, levers and the ground", 3, [
    ("Push the ground", "Nearly every sport movement starts by pushing into the ground. Sprinting fast is less about moving your legs quickly and more about hitting the ground hard, under your hips, in the right direction."),
    ("The kinetic chain", "Power flows from the ground through legs, hips and trunk into arms or a stick. Throws, swings and kicks are fastest when the hips turn before the shoulders and each segment passes speed to the next."),
    ("Stiff where it counts", "A strong, stable trunk lets force pass through instead of leaking away — that's why core work that resists movement (planks, anti-rotation) matters."),
], ["Push the ground hard, under your body.", "Hips lead, shoulders follow.", "A stable trunk transfers power."]),
```

Example (shown as the last section) — `CampusContent.swift:90`

```swift
"force": "Ava, a 16-year-old sprinter, focused on pushing the ground back instead of moving her legs quickly. Her first ten metres got noticeably faster.",
```

Quiz questions — `CampusQuiz.swift:191`

```swift
"force": [
    .trueFalse(statement: "Sprinting fast is mostly about moving your legs quickly in the air.", answer: false,
               explain: "It's about pushing the ground hard, under your hips."),
    .choice(prompt: "In a throw or swing, what should turn first?", options: ["The shoulders", "The hips", "The hands"], answer: 1,
            explain: "Hips lead, shoulders follow — each part passes speed to the next."),
    .fill(before: "A stable", after: "transfers power from legs to arms.", options: ["trunk", "wrist", "neck"], answer: "trunk",
          explain: "That's why planks and anti-rotation work matter."),
    .choice(prompt: "Why do planks and anti-rotation exercises matter?", options: ["They make you taller", "They stop force leaking away", "They replace cardio"], answer: 1,
            explain: "A stiff trunk lets force pass through instead of leaking."),
],
```

---

## `mistakes`

- Class now: **duplicate** (psychology.after-a-mistake); topic `psychology`
- Decision: **retire** → `ps-reset` (concept `psychology.after-a-mistake`)
- Why: Fully covered: ps-reset teaches the reset (notice, orient, one action, a physical cue or tap) and ps-bad-games the calm debrief later with one thing that went well and one experiment. Nothing left.
- Unique knowledge: none.

### Original text

Hook (shown as the first section) — `CampusContent.swift:54`

```swift
"mistakes": ("Everyone makes mistakes. The best reset fast.", "What you do in the five seconds after a mistake matters more than the mistake."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:212`

```swift
lesson("mistakes", "Bouncing back after mistakes", 3, [
    ("Mistakes are data", "Every athlete makes mistakes. The difference is how fast you reset. Treat a mistake as information: what happened, what's the fix, next play."),
    ("A reset ritual", "Pick a physical reset — a clap, wiping your hands, touching your shoe — plus a word like \"next\". It tells your brain the last play is over."),
    ("After the game", "Reflect once, calmly: two things that went well, one thing to improve. Then let it go. Dwelling for days doesn't make you better — practice does."),
], ["Next play — reset fast.", "Use a physical reset ritual.", "Reflect once, then move on."]),
```

Example (shown as the last section) — `CampusContent.swift:89`

```swift
"mistakes": "Leo, a 16-year-old hockey player, used to replay his turnovers for the rest of the shift. Now he taps his stick on the ice, says \"next\", and is back in the play.",
```

Quiz questions — `CampusQuiz.swift:180`

```swift
"mistakes": [
    .choice(prompt: "After a mistake, the best move is to…", options: ["Replay it all game", "Reset and play the next play", "Argue with the referee"], answer: 1,
            explain: "Next play. The fastest reset wins."),
    .fill(before: "Say a reset word like", after: "after a mistake.", options: ["\"next\"", "\"why\"", "\"again\""], answer: "\"next\"",
          explain: "Pair it with a physical reset, like a clap."),
    .trueFalse(statement: "Dwelling on a loss for days makes you better.", answer: false,
               explain: "Reflect once, then let practice do the work."),
    .choice(prompt: "A good post-game reflection:", options: ["Two things that went well, one to improve", "Only list your mistakes", "Don't think about it at all"], answer: 0,
            explain: "Balanced and short — then move on."),
],
```

---

## `overtraining`

- Class now: **duplicate** (psychology.burnout-signals-and-support); topic `sleep`
- Decision: **retire** → `ps-burnout` (concept `psychology.burnout-signals-and-support`)
- Why: Warning signs (weeks of worse performance, tired, ill often, losing interest) are in rest-days' safety block and ps-burnout; "life stress adds up" and "the check-in lets the plan ease off" are in ps-burnout, balance and rest-days. The short-vs-stacked fatigue idea lives in ts-fatigue, which merges into rest-days.
- Unique knowledge: none.

### Original text

Hook (shown as the first section) — `CampusContent.swift:51`

```swift
"overtraining": ("When more stops working", "Training harder usually helps, until it doesn't. Learn the signs before it costs you weeks."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:190`

```swift
lesson("overtraining", "Spotting too much fatigue", 3, [
    ("Warning signs", "Performance dropping for weeks, always feeling heavy, poor sleep, low mood, getting sick often or losing motivation can mean you're doing too much or recovering too little."),
    ("What to do", "Tell your coach, pull back for a few days, sleep more and eat enough. Your morning check-in tracks sleep, soreness, energy and stress so the plan can ease off before you dig a hole."),
    ("Stress adds up", "Exams, family and friendships are stress too. Your body doesn't separate school stress from training stress — busy weeks may need lighter training."),
], ["Weeks of worse performance = warning sign.", "Check in every morning — it lets the plan adapt.", "Life stress counts as training stress."]),
```

Example (shown as the last section) — `CampusContent.swift:86`

```swift
"overtraining": "Mia, a 17-year-old cross-country runner, got slower for three weeks, slept badly and caught two colds. Her check-ins showed it early; a lighter week and more sleep got her back.",
```

Quiz questions — `CampusQuiz.swift:149`

```swift
"overtraining": [
    .choice(prompt: "Which can signal too much fatigue?", options: ["Weeks of worse performance and poor sleep", "One tough practice", "Being hungry after training"], answer: 0,
            explain: "A pattern over weeks is the warning, not one hard day."),
    .trueFalse(statement: "Exam stress has no effect on your training.", answer: false,
               explain: "Your body doesn't separate school stress from training stress."),
    .choice(prompt: "What helps your plan ease off before you dig a hole?", options: ["Skipping check-ins", "Your daily morning check-in", "Training more"], answer: 1,
            explain: "Daily check-ins let the plan spot fatigue early."),
    .fill(before: "Life stress counts as", after: "stress.", options: ["training", "no", "good"], answer: "training",
          explain: "Busy weeks may need lighter training."),
],
```

---

## `pressure`

- Class now: **duplicate** (psychology.acting-with-nerves); topic `psychology`
- Decision: **retire** → `confidence` (concept `psychology.acting-with-nerves`)
- Why: Routine → ps-routines; one slow breath out → ps-breathing (which deliberately drops the "in four, out six" count); "say I'm excited" reappraisal is carried by ps-nerves-excitement's merge into confidence. Nothing left that isn't carried elsewhere.
- Unique knowledge: none.

### Original text

Hook (shown as the first section) — `CampusContent.swift:53`

```swift
"pressure": ("Butterflies mean you're ready", "Nerves are your body preparing to perform. You can use them."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:207`

```swift
lesson("pressure", "Handling pressure and nerves", 3, [
    ("Nerves are normal", "A faster heartbeat and butterflies are your body getting ready to perform. Many top athletes say \"I'm excited\" instead of \"I'm nervous\" — it's the same feeling pointed forward."),
    ("Breathe to reset", "Slow breathing — in for about four seconds, out for about six — calms the body in under a minute. Use it before a free throw, a serve or a start."),
    ("Routines", "A short pre-performance routine (same breath, same cue word, same movement) gives your mind something familiar to lock onto when the moment gets big."),
], ["Reframe nerves as readiness.", "Long exhales calm you down.", "Build a short routine and use it every time."]),
```

Example (shown as the last section) — `CampusContent.swift:88`

```swift
"pressure": "Sofia, a 15-year-old basketball player, used to rush free throws. Now she takes one slow breath, says \"smooth\", and uses the same routine every time.",
```

Quiz questions — `CampusQuiz.swift:170`

```swift
"pressure": [
    .trueFalse(statement: "Butterflies before a game mean you're not ready.", answer: false,
               explain: "They're your body getting ready to perform."),
    .choice(prompt: "A calming breathing pattern:", options: ["In for 4, out for 6", "In for 6, out for 1", "Hold your breath"], answer: 0,
            explain: "Long exhales calm your body in under a minute."),
    .fill(before: "A short pre-performance", after: "helps you lock in under pressure.", options: ["routine", "argument", "snack"], answer: "routine",
          explain: "Same breath, same cue word, same movement — every time."),
    .choice(prompt: "Reframe \"I'm nervous\" as…", options: ["\"I'm excited\"", "\"I'm doomed\"", "\"I'm tired\""], answer: 0,
            explain: "Same feeling, pointed forward."),
],
```

---

## `ps-emotions`

- Class now: **unmapped**; topic `psychology`
- Decision: **merge** → `ps-acceptance` (concept `psychology.acceptance-and-action`)
- Why: ps-acceptance teaches noticing a thought as a thought; feelings and naming them aren't there, and no concept in the 156 covers emotion regulation. The calming effect of naming needs a checked source (research on putting feelings into words) before it becomes an evidence block; otherwise keep it as explanation. Long exhale is covered by ps-breathing.
- Unique knowledge to carry:
  - Putting a name on a feeling ("I'm frustrated") helps calm it and moves you from reacting to noticing.
  - Anger can become energy for the next play or a foul that hurts your team; nerves can become sharpness or a frozen moment. A breath creates the gap where you choose.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsPsychology.swift:62`

```swift
campusLesson("ps-emotions", "Emotional control", 4,
             hook: ("Emotions aren't the problem", "Feeling angry, nervous or frustrated is normal. What you do next is what matters."), [
    ("Name it", "Putting a name on a feeling ('I'm frustrated') helps calm it. It moves you from reacting to noticing."),
    ("Change the body first", "Slow breathing — longer out than in — lowers your heart rate and steadies you within a minute. Relaxing your shoulders and hands helps too."),
    ("Choose the response", "Anger can become energy for the next play, or a foul that hurts your team. Nerves can become sharpness, or a frozen moment. A breath creates the gap where you choose."),
], example: "Kai, 17, a rugby player, used to argue with referees. He started using a long exhale and the word 'job' — his next task — whenever he felt it rising. His penalties dropped, and his coach trusted him with more minutes.",
             ["Name the emotion.", "Breathe out longer than you breathe in.", "Create a gap, then choose your response."]),
```

Quiz questions — `CampusLessonsPsychology.swift:113`

```swift
"ps-emotions": [
    .choice(prompt: "Which breathing calms you fastest?", options: ["Short, fast breaths", "Breathing out longer than in", "Holding your breath"], answer: 1,
            explain: "A long exhale slows the heart rate."),
],
```

---

## `ps-mental-health`

- Class now: **duplicate** (psychology.burnout-signals-and-support, psychology.when-mental-skills-are-not-enough); topic `psychology`
- Decision: **merge** → `ps-burnout` (concept `psychology.when-mental-skills-are-not-enough`)
- Why: ps-burnout covers who helps, the IOC 2026 consensus, safety and helplines, but not how common symptoms are, the stigma barrier or "you can keep playing". Each number needs a claim from its own study (the old CampusFact cites Gouttebarge et al., BJSM 2019; the survey and stigma studies have no source record yet). Population figures teach, never describe the athlete.
- Unique knowledge to carry:
  - Across studies of elite athletes, symptoms ranged from 19 % for alcohol misuse to 34 % for anxiety or depression.
  - In a survey of more than 23,000 US college athletes, 35 % in women's sports and 16 % in men's felt mentally exhausted; only 40 % and 54 % said they'd feel comfortable asking for help.
  - Young elite athletes name stigma (looking weak, losing a spot) as the biggest barrier; encouragement from a trusted person, often a coach, made the difference.
  - The IOC says that with the right support, many athletes with mental-health symptoms keep training and competing; asking usually means you keep playing.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsResearch.swift:163`

```swift
campusLesson("ps-mental-health", "Mental health is health", 4,
             hook: ("Common, not weak", "Strong athletes struggle too — about a third of elite athletes report anxiety or depression symptoms."), [
    ("How common it is", "Across studies of thousands of elite athletes, symptoms ranged from 19 % for alcohol misuse to 34 % for anxiety or depression. In a survey of more than 23,000 US college athletes, 35 % in women's sports and 16 % in men's felt mentally exhausted. The International Olympic Committee's 2026 statement says these symptoms are common, can come from sport itself, and affect performance."),
    ("Why athletes don't ask", "Young elite athletes say stigma is the biggest barrier — worry about looking weak or losing a spot. Only 40 % of college athletes in women's sports and 54 % in men's said they'd feel comfortable asking for help. Encouragement from someone they trust, often a coach, made the difference."),
    ("Who to tell", "Start with one person you trust: a parent, coach, athletic trainer, school counsellor or doctor. If you ever think about hurting yourself, contact your country's helpline or emergency number now — \"Need to talk to someone?\" in the app lists yours."),
    ("You can keep playing", "The IOC says that with the right support and treatment, many athletes with mental health symptoms keep training and competing safely. Asking usually means you keep playing, not that you stop."),
], example: "Leo, 17, a soccer midfielder, stopped sleeping well and snapped at teammates. He was sure telling anyone would cost him minutes. He told his athletic trainer, got connected to a counsellor, and kept playing while he worked on it.",
             ["Struggling is common among athletes.", "One trusted adult is enough to start.", "Getting help usually means you keep playing."]),
```

Fact card (CampusFacts) — `CampusGrowth.swift:146`

```swift
"ps-mental-health": CampusFact(value: "34", unit: "%", label: "of elite athletes reported anxiety or depression symptoms",
                               share: 0.34, source: "Gouttebarge et al., British Journal of Sports Medicine, 2019"),
```

Quiz questions — `CampusLessonsResearch.swift:195`

```swift
"ps-mental-health": [
    .trueFalse(statement: "Athletes are mentally tough, so they rarely have anxiety or depression symptoms.", answer: false,
               explain: "About a third of elite athletes report them."),
    .choice(prompt: "What do young athletes name as the biggest barrier to getting help?", options: ["Cost", "Stigma", "No time"], answer: 1,
            explain: "Worry about looking weak — which is why one trusted person matters."),
],
```

---

## `ps-motivation`

- Class now: **duplicate** (psychology.enjoyment-and-commitment, long-term.motivation-changes); topic `psychology`
- Decision: **merge** → `ps-keep-it-fun` (concept `psychology.enjoyment-and-commitment`)
- Why: sc-low-energy reuses the Lena example and teaches action before motivation and that weeks of low motivation are worth talking about; ps-keep-it-fun covers enjoyment. Only the two-kinds-of-motivation contrast is new, and it needs a source on motivation types (self-determination research) if stated as a finding.
- Unique knowledge to carry:
  - Motivation from enjoying the sport, getting better and belonging tends to last; motivation only from trophies, approval or fear of letting people down tends to burn out.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsPsychology.swift:14`

```swift
campusLesson("ps-motivation", "Motivation that lasts", 3,
             hook: ("Motivation comes and goes. Habits stay.", "Even the best athletes don't feel motivated every day. They show up anyway."), [
    ("Two kinds", "Motivation that comes from enjoying the sport, getting better and being part of a team tends to last. Motivation that comes only from trophies, approval or fear of letting people down tends to burn out."),
    ("Don't wait for it", "Waiting to feel motivated is unreliable. Make the next step small and specific — 'pack my bag', 'do the warm-up' — and motivation often follows action."),
    ("Low motivation is information", "A short dip is normal. Weeks of not wanting to play at all can mean too much training, stress, or something else going on — worth talking about with someone you trust."),
], example: "Lena, 15, a swimmer, dreaded 5 a.m. practice. She stopped asking herself whether she felt like going and set one rule: get to the pool. Once there, she almost always swam well.",
             ["Enjoyment and getting better make motivation last.", "Action often comes before motivation.", "Long-lasting low motivation is worth talking about."]),
```

Quiz questions — `CampusLessonsPsychology.swift:93`

```swift
"ps-motivation": [
    .trueFalse(statement: "You should wait until you feel motivated before training.", answer: false, explain: "Action often comes first; motivation follows."),
],
```

---

## `ps-nerves-excitement`

- Class now: **duplicate** (sleep.pre-game-nerves-at-night, psychology.acting-with-nerves); topic `psychology`
- Decision: **merge** → `confidence` (concept `psychology.acting-with-nerves`)
- Why: confidence teaches "start the routine and let the feeling be there" and sr-night-before the night before; reappraisal is a different, complementary strategy that no modern lesson teaches. The two experiments have no source records in the content yet (reappraisal studies in adults; a stress-reappraisal cardiovascular study) and need checked claims before merging. "Worry that lasts" is already in confidence.
- Unique knowledge to carry:
  - Nerves and excitement come with the same body signals; the label changes how the moment feels.
  - Going from wired to calm is a big jump; going from nervous to excited keeps the energy. In experiments, people who said "I am excited" before singing, speaking or a maths test did better than people who tried to calm down (not athletes).
  - When people were told their stress response helps them perform, their heart and blood vessels responded more efficiently.
  - If worry ruins sleep, eating or school for weeks, or you dread the sport itself, that is more than nerves: tell a parent, athletic trainer, counsellor or doctor.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsResearch.swift:145`

```swift
campusLesson("ps-nerves-excitement", "Nerves or excitement? Same feeling, your call", 4,
             hook: ("Your body can't tell", "A pounding heart before a big moment feels the same whether you call it nerves or excitement. The name you give it changes what happens next."), [
    ("Same signals", "A fast heart, quick breathing and butterflies come with nerves and with excitement alike. What differs is the label you put on them — and the label changes how the moment feels."),
    ("\"Calm down\" is a big jump", "Going from wired to calm is hard. Going from nervous to excited keeps the energy and points it forward. In experiments, people who said \"I am excited\" before singing, speaking or a maths test did better than people who tried to calm down. They weren't athletes, but the idea carries to a free throw or a start line."),
    ("Your racing heart is fuel", "When people were told their stress response helps them perform, their heart and blood vessels actually responded more efficiently. Your body is getting ready, not breaking down."),
    ("When it's more than nerves", "If worry ruins sleep, eating or school for weeks, or you dread the sport itself, that's more than pre-game nerves. Tell a parent, your athletic trainer, a school counsellor or a doctor."),
], example: "Maya, 15, a volleyball server, used to tell herself \"relax\" at the line and felt tighter every time. Now she bounces the ball twice, notices her heart and says \"I'm excited — this is my serve.\" Her hands still shake a little. Her serve goes in more often.",
             ["Nerves and excitement feel the same in the body.", "Name it excited rather than fighting it.", "Worry that lasts outside sport deserves a real conversation."]),
```

Quiz questions — `CampusLessonsResearch.swift:183`

```swift
"ps-nerves-excitement": [
    .trueFalse(statement: "The best way to handle nerves is always to calm down completely.", answer: false,
               explain: "In experiments, calling the feeling excitement beat trying to calm down."),
    .choice(prompt: "A fast heartbeat before a race usually means…", options: ["Something is wrong", "Your body is getting ready to perform", "You aren't ready"], answer: 1,
            explain: "Arousal is your body preparing."),
],
```

---

## `qualities`

- Class now: **duplicate** (training-science.strength-and-skill); topic `training-science`
- Decision: **retire** → `ts-specificity` (concept `training-science.strength-and-skill`)
- Why: Strength supports other qualities (ts-specificity), power fresh with full rest (ts-power), aerobic vs repeated hard bursts (ts-conditioning). "Supervised strength training is safe and effective for teenagers" is in feedback's evidence (with qualified supervision). Nothing left.
- Unique knowledge: none.

### Original text

Hook (shown as the first section) — `CampusContent.swift:41`

```swift
"qualities": ("Strong isn't the same as fast", "Two athletes can squat the same weight and still be very different on the field. Here's why."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:119`

```swift
lesson("qualities", "Strength, power, speed, endurance", 4, [
    ("Strength first", "Strength is how much force you can make. It underpins almost everything: sprinting, jumping, changing direction and resisting injury. For teenagers, supervised strength training with good technique is safe and effective — major sports-medicine bodies agree on this."),
    ("Power and speed", "Power is strength made fast: jumps, throws, sprints. It's trained with low reps done with full effort and full rest, while you're fresh — not at the end of a tiring session."),
    ("Endurance comes in two kinds", "Aerobic fitness lets you keep going and recover between efforts; it's built mostly with easy to moderate work. Anaerobic fitness handles repeated hard bursts. Most team sports need both."),
], ["Strength supports every other quality.", "Train power fresh, with full rest between reps.", "Most easy aerobic work should feel conversational."]),
```

Example (shown as the last section) — `CampusContent.swift:76`

```swift
"qualities": "Jordan, a 15-year-old basketball guard, got stronger in the gym but not quicker on court. Adding a few short jump sets at the start of each session, while fresh, made his first step faster.",
```

Quiz questions — `CampusQuiz.swift:50`

```swift
"qualities": [
    .choice(prompt: "Which quality supports almost every other one?", options: ["Flexibility", "Strength", "Balance"], answer: 1,
            explain: "Strength underpins sprinting, jumping, cutting and resisting injury."),
    .trueFalse(statement: "Supervised strength training with good technique is safe for teenagers.", answer: true,
               explain: "Major sports-medicine bodies agree it's safe and effective."),
    .choice(prompt: "When should you train power — jumps, throws, sprints?", options: ["At the end of a tiring session", "Fresh, with full rest", "It doesn't matter"], answer: 1,
            explain: "Power needs full effort, so train it fresh with full rest between reps."),
    .fill(before: "Most easy aerobic work should feel", after: ".", options: ["conversational", "exhausting", "painful"], answer: "conversational",
          explain: "If you can talk in sentences, it's easy enough."),
],
```

---

## `rc-sick-return`

- Class now: **unmapped**; topic `sleep`
- Decision: **hold**
- Why: Illness and return-to-training advice is medical content: hide until outside review. No concept in the 156 covers illness; a future held concept (e.g. "training when ill and coming back") would take it. Today it is shown (unmapped), so this is a change in what athletes see.
- Unique knowledge to carry:
  - Whole-body signs (fever, aches, chills, a racing heart, feeling wiped out) are the ones to take seriously; a mild cold in the head is different, but easy is still the word.
  - In a study of race runners, those with a whole-body illness were about 5 times as likely not to finish; when it started less than a day before, about 7 times (CampusFact: Gordon et al., SAFER, BJSM 2017).
  - Restart easy and shorter and build over a few days; after a fever, chest pain, trouble breathing or a racing heart, check with an athletic trainer or doctor before hard training.
  - Regularly sleeping under 7 hours goes with catching more colds.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsResearch.swift:105`

```swift
campusLesson("rc-sick-return", "Training when you're sick, and coming back", 4,
             hook: ("Where the symptoms are", "A stuffy nose and a fever are not the same thing — your body treats them very differently."), [
    ("Above the neck, below the neck", "Whole-body signs — fever, aches, chills, a racing heart, feeling wiped out — are the ones to take seriously. A mild cold in the head is a different story, but easy is still the word."),
    ("What pushing through costs", "In a study of race runners, those with a whole-body illness were about 5 times as likely not to finish; when it started less than a day before the race, about 7 times. Fever and hard exercise don't mix."),
    ("Coming back", "Restart easy and shorter, then build over a few days as you feel normal again. After a fever, chest pain, trouble breathing or a racing heart, check with your athletic trainer or a doctor before hard training. ATHLE eases you back in when you tell it you're well again."),
    ("Sleep protects you", "Regularly sleeping under 7 hours goes with catching more colds. Sleep isn't only recovery — it's part of staying healthy."),
], example: "Jonas, 14, a cross-country runner, had a fever two days before a meet and wanted to race anyway. His athletic trainer told him to sit it out, and he did. The next week he did two easy runs first, then raced feeling like himself.",
             ["Whole-body symptoms mean rest.", "Come back easy and build up.", "Anything off in your chest or heart: get checked first."]),
```

Fact card (CampusFacts) — `CampusGrowth.swift:133`

```swift
"rc-sick-return": CampusFact(value: "4.9", unit: "×", label: "as likely not to finish a race when running with a whole-body illness",
                             source: "Gordon et al., SAFER study, British Journal of Sports Medicine, 2017"),
```

Quiz questions — `CampusLessonsResearch.swift:134`

```swift
"rc-sick-return": [
    .trueFalse(statement: "A fever is a sign to rest, not to push through.", answer: true,
               explain: "Runners with a whole-body illness were far less likely to finish their race."),
    .choice(prompt: "After an illness, what's the best way back?", options: ["A max test to see where you are", "Easy, shorter sessions that build up", "Double training to catch up"], answer: 1,
            explain: "Build back over a few days as you feel normal."),
],
```

---

## `rc-sleep-bank`

- Class now: **unmapped**; topic `sleep`
- Decision: **merge** → `sr-how-much` (concept `sleep.sleep-is-an-opportunity`)
- Why: sr-how-much already cites the Stanford basketball study (Mah 2011) with the caveat that it can't promise gains. The 69-study meta-analysis has no source record yet. The old CampusFact ("111 min… faster sprints and about 9 % better shooting") states the uncontrolled result as a gain; if the lesson retires, retire the fact card too or reword it to the modern caveat.
- Unique knowledge to carry:
  - Across 69 studies, a night of 6 hours or less cut physical performance by about 7.5 % on average; afternoon sessions suffered most, and each extra hour awake before training took a little more off.
  - If you want to try more sleep before a big week: start one to two weeks before, go to bed 30–60 minutes earlier and keep your wake-up time the same; compare with your own usual sleep.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsResearch.swift:78`

```swift
campusLesson("rc-sleep-bank", "Banking sleep before a big week", 5,
             hook: ("Weeks, not one night", "Basketball players who slept almost two hours more a night for several weeks got faster and shot better."), [
    ("What sleep extension is", "Sleep extension means more time in bed than usual for weeks, not one long night. Stanford basketball players aimed for 10 hours in bed for 5–7 weeks and ended up sleeping about 111 minutes more a night."),
    ("What changed", "Their timed sprint dropped from 16.2 to 15.5 seconds, and free throws and three-pointers each went up about 9 %. They also said they felt more alert and less tired. It was a small study of 11 players, so treat it as a strong hint, not a promise."),
    ("Why short nights cost you", "Across 69 studies, a night of 6 hours or less cut physical performance by about 7.5 % on average. Afternoon sessions suffered most, and every extra hour awake before training took a little more off."),
    ("How to try it", "Start one to two weeks before the event. Go to bed 30–60 minutes earlier and keep your wake-up time the same. Compare with your own usual sleep — ATHLE shows it — not with someone else's number."),
], example: "Marcus, 17, a sprinter, usually slept about 6½ hours on school nights. For the two weeks before the state meet he went to bed 45 minutes earlier and left his phone in the kitchen. His starts felt sharper, and his morning check-ins stopped saying tired.",
             ["Extra sleep over weeks can sharpen speed and skill.", "Earlier bedtimes work better than late sleep-ins.", "One bad night before a big event is normal — don't panic about it."]),
```

Fact card (CampusFacts) — `CampusGrowth.swift:127`

```swift
"rc-sleep-bank": CampusFact(value: "111", unit: "min", label: "more sleep a night for 5–7 weeks: faster sprints and about 9 % better shooting",
                            source: "Mah et al., Sleep, 2011"),
```

Quiz questions — `CampusLessonsResearch.swift:116`

```swift
"rc-sleep-bank": [
    .choice(prompt: "How long did the Stanford players extend their sleep?", options: ["One night", "One weekend", "5–7 weeks"], answer: 2,
            explain: "The gains came from weeks of extra sleep, not one long night."),
    .trueFalse(statement: "Sleep loss tends to hurt afternoon performance more than morning performance.", answer: true,
               explain: "Across 69 studies, morning tasks were largely unaffected; afternoon ones suffered."),
],
```

---

## `sc-adjusting`

- Class now: **unmapped**; topic `long-term`
- Decision: **merge** → `sc-low-energy` (concept `long-term.motivation-changes`)
- Why: sc-low-energy has full / shorter / smallest versions of a habit and rest when ill; it lacks the practical "keep the main lifts when time is short" rule, which is also how ATHLE recomposes a session for told time. The skip list is safety text already used across lessons.
- Unique knowledge to carry:
  - Short on time: do the main exercises and drop the extras; two good sets of the main lift beat a rushed full session.
  - Rough day: cut sets or weight, keep the movement (lighter, not nothing).
  - Some days the right session is no session: fever, sharp pain, a head knock, or a game tomorrow after a brutal practice.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsSelfCoaching.swift:15`

```swift
campusLesson("sc-adjusting", "Adjusting a plan yourself", 4,
             hook: ("No plan survives a real week", "Practice runs long, a test moves, you sleep badly. Good athletes adjust instead of quitting or forcing it."), [
    ("Keep the main thing", "If time is short, do the main exercises and drop the extras. Two good sets of the main lift beat a rushed full session."),
    ("Lighter, not nothing", "On a rough day, cut sets or weight, keep the movement. Showing up and moving well keeps the habit."),
    ("Know when to skip", "Illness with fever, sharp pain, a head knock, or a game tomorrow after a brutal practice — those are days the right session is no session."),
    ("Then tell the app", "Your check-in and reflection let the plan adjust with you, so tomorrow fits today."),
], example: "Isla, 16, had 20 minutes instead of 50 for a gym day. She did her warm-up, her two main lifts, and skipped the rest. Her coach said it was exactly the right call.",
             ["Short on time: keep the main exercises.", "Rough day: lighter, not nothing.", "Some days the right session is no session."]),
```

Quiz questions — `CampusLessonsSelfCoaching.swift:46`

```swift
"sc-adjusting": [
    .choice(prompt: "You have 20 minutes instead of 50. What do you do?", options: ["Skip it completely", "Do the main exercises, drop the extras", "Rush every exercise"], answer: 1,
            explain: "Keep the main thing."),
],
```

---

## `sc-own-session`

- Class now: **unmapped**; topic `long-term`
- Decision: **migrate** — **needs the owner**
- Why: Pieces exist (am-patterns: pick by pattern; ts-power and ts-acceleration: fast work fresh and early; ts-conditioning: strength before running) but no lesson or concept teaches building a whole session, which fits "develop independence". Needs a curriculum decision: a new concept (e.g. "training-science.building-a-session") or a merge into am-patterns.
- Unique knowledge to carry:
  - A session's shape: movement prep → fast and explosive work → main strength → secondary strength → trunk and small injury-prevention work → conditioning if needed.
  - A complete session: one lower-body main lift (squat or hinge), one upper push, one upper pull, a single-leg exercise and a trunk exercise.
  - Five or six exercises done with quality beat twelve done tired; add sets or weight over weeks, not more exercises.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsSelfCoaching.swift:24`

```swift
campusLesson("sc-own-session", "Building your own session", 5,
             hook: ("The order is the secret", "Most good sessions follow the same shape. Once you know it, you can build your own."), [
    ("The shape", "Movement prep → fast and explosive work → the main strength exercises → secondary strength → trunk and small injury-prevention work → conditioning if needed."),
    ("Pick by pattern", "One lower-body main lift (squat or hinge), one upper push and one upper pull, a single-leg exercise, a trunk exercise. That's a complete session."),
    ("Few, done well", "Five or six exercises done with quality beat twelve done tired. Add sets or weight over the weeks, not more exercises."),
], example: "Leo, 17, had to train on his own during a holiday. Using the session shape, he built a 45-minute workout with six exercises and kept his strength through the break.",
             ["Prep, fast, strong, secondary, trunk, conditioning.", "Choose by movement pattern.", "Few exercises, done well, progressed over weeks."]),
```

Quiz questions — `CampusLessonsSelfCoaching.swift:50`

```swift
"sc-own-session": [
    .choice(prompt: "What comes right after movement prep?", options: ["Conditioning", "Fast and explosive work", "Small accessory exercises"], answer: 1, explain: "Fast work while you're fresh."),
],
```

---

## `sc-reading-body`

- Class now: **unmapped**; topic `long-term`
- Decision: **merge** → `ts-soreness` (concept `sleep.soreness-is-not-the-objective`) — **needs the owner**
- Why: Soreness vs pain is fully in ts-soreness; feelings vs devices in bs-trends. The warm-up test is a readiness rule of thumb with no source, and bs-trends promises "Campus never adds a new readiness rule"; it also sits next to pain text. Owner to decide: carry the warm-up test (hedged, as a thing to notice, not a rule), or drop it and retire.
- Unique knowledge to carry:
  - Signals worth noticing: how you slept, how your legs feel on the stairs, mood, motivation, how warm-ups feel; patterns over a few days matter more than one bad morning.
  - Tiredness that lasts days means more recovery (distinct from soreness and pain).
  - Feeling flat in the morning often improves after a good warm-up; feeling worse as you warm up is a stronger signal to back off.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsSelfCoaching.swift:7`

```swift
campusLesson("sc-reading-body", "Reading your own body", 4,
             hook: ("The best data is you", "Watches and apps help. But learning what your own body is telling you is a skill that lasts a lifetime."), [
    ("Signals worth noticing", "How you slept, how your legs feel walking up stairs, your mood, your motivation, how warm-ups feel. Patterns over a few days matter more than one bad morning."),
    ("Soreness, tiredness, pain", "Soreness is normal after new training. Tiredness that lasts days means more recovery. Pain that's sharp, in a joint, or getting worse means stop and tell someone."),
    ("Check against reality", "Feeling flat in the morning often improves after a good warm-up. Feeling worse as you warm up is a stronger signal to back off."),
], example: "Nate, 17, felt tired most mornings but always good after warming up. He learned that for him, warm-up was the real test — and backed off only when warm-ups felt heavy too.",
             ["Patterns over days beat one bad morning.", "Know soreness, tiredness and pain apart.", "The warm-up is a useful test."]),
```

Quiz questions — `CampusLessonsSelfCoaching.swift:42`

```swift
"sc-reading-body": [
    .trueFalse(statement: "Feeling worse as you warm up is a stronger signal to back off than feeling flat in the morning.", answer: true,
               explain: "The warm-up is a useful test."),
],
```

---

## `sc-season-plan`

- Class now: **unmapped**; topic `long-term`
- Decision: **migrate** — **needs the owner**
- Why: No concept in the 156 covers the season's phases; ts-in-season covers only the taper and balance covers one plan for the week. Pairs with ts-off-season: owner to decide on one new concept (e.g. "training-science.the-season-has-phases") or merging the calendar-first idea into balance and the phases into ts-in-season.
- Unique knowledge to carry:
  - A year has phases: off-season (recover, then build), pre-season (get sport-ready), in-season (maintain and perform), post-season (rest and reflect).
  - Games, tournaments, exams and holidays go in the calendar first; training fits around them.
  - Every few weeks, look back: what worked, what didn't, how do you feel.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsSelfCoaching.swift:32`

```swift
campusLesson("sc-season-plan", "Planning your own season", 5,
             hook: ("A year has seasons", "Athletes who plan the whole year peak when it matters and get hurt less."), [
    ("The phases", "Off-season: recover, then build. Pre-season: get sport-ready. In-season: maintain and perform. Post-season: rest and reflect."),
    ("Put the big things in first", "Games, tournaments, exams and holidays go in the calendar first. Training fits around them."),
    ("Review and adjust", "Every few weeks, look back: what worked, what didn't, how do you feel? Season reviews turn experience into knowledge."),
], example: "Amelia, 16, mapped her soccer season, exam dates and summer holiday into one calendar in August. She knew in advance where her hard training weeks and her easy weeks would be.",
             ["Off-season, pre-season, in-season, post-season.", "Games and exams go in first.", "Review every few weeks."]),
```

Quiz questions — `CampusLessonsSelfCoaching.swift:53`

```swift
"sc-season-plan": [
    .trueFalse(statement: "Games and exams should go into your calendar before training.", answer: true, explain: "Training fits around the big things."),
],
```

---

## `sleep-power`

- Class now: **unmapped**; topic `sleep`
- Decision: **merge** → `sr-how-much` (concept `sleep.sleep-is-an-opportunity`) — **needs the owner**
- Why: Hours (8–10), same schedule, screens and naps are covered by sr-how-much, sr-consistency, dg-sleep and sr-naps. Two calls for the owner: the injury-risk figure is an observational relative risk that the modern lesson's tone ("be wary of a fixed amount better") avoids, and it currently shows as a fact card; the caffeine line belongs to the caffeine concept, which is held for review.
- Unique knowledge to carry:
  - Athletes who sleep less tend to react slower, make more mistakes, get sick more and get injured more (CampusFact: teenage athletes sleeping under 8 hours had 1.7× the injury risk, Milewski et al., J Pediatr Orthop 2014).
  - A dark, cool room helps.
  - Avoid caffeine in the afternoon and evening.

### Original text

Hook (shown as the first section) — `CampusContent.swift:49`

```swift
"sleep-power": ("The best recovery tool is free", "Nothing you can buy helps recovery as much as a full night of sleep."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:180`

```swift
lesson("sleep-power", "Sleep is your best recovery tool", 3, [
    ("How much", "Teenagers are generally recommended 8–10 hours of sleep a night. Athletes who sleep less tend to react slower, make more mistakes, get sick more and get injured more."),
    ("Better sleep habits", "Keep the same bed and wake time most days, make the room dark and cool, and put screens away 30–60 minutes before bed. Avoid caffeine in the afternoon and evening."),
    ("Naps", "A short nap of 20–30 minutes in the early afternoon can help after a poor night — but it doesn't replace a full night's sleep."),
], ["Aim for 8–10 hours.", "Same schedule, dark cool room, screens away.", "Short early naps only."]),
```

Example (shown as the last section) — `CampusContent.swift:84`

```swift
"sleep-power": "Zoe, a 16-year-old runner, slept six hours on school nights. Moving her phone out of her room and going to bed 45 minutes earlier made her easy runs feel easier.",
```

Fact card (CampusFacts) — `CampusGrowth.swift:81`

```swift
"sleep-power": CampusFact(value: "1.7", unit: "×", label: "the injury risk for teenage athletes who slept under 8 hours, compared with 8 or more",
                          source: "Milewski et al., Journal of Pediatric Orthopaedics, 2014"),
```

Quiz questions — `CampusQuiz.swift:129`

```swift
"sleep-power": [
    .choice(prompt: "How much sleep do teenagers generally need?", options: ["5–6 hours", "8–10 hours", "12–14 hours"], answer: 1,
            explain: "8–10 hours is the usual recommendation for teens."),
    .trueFalse(statement: "Screens right before bed can make sleep worse.", answer: true,
               explain: "Put screens away 30–60 minutes before bed."),
    .fill(before: "Keep your bedroom dark and", after: ".", options: ["cool", "hot", "bright"], answer: "cool",
          explain: "Dark and cool helps you fall and stay asleep."),
    .choice(prompt: "The best kind of nap:", options: ["20–30 minutes, early afternoon", "3 hours in the evening", "Never nap"], answer: 0,
            explain: "Short and early — long late naps wreck the night."),
],
```

---

## `specialise`

- Class now: **unmapped**; topic `long-term`
- Decision: **merge** → `balance` (concept `long-term.opportunity-cost`)
- Why: balance carries the AAP early-specialisation guidance and years the multi-sport history; "protect the fun" is ps-keep-it-fun. The hours-≤-age guide needs a checked source. The old CampusFact (1.81× overuse injuries, Bell et al., Pediatrics 2018) is injury content: carry it only with a claim record, or drop it.
- Unique knowledge to carry:
  - Sports-medicine groups suggest young athletes avoid training their main sport year-round without breaks and keep weekly training hours roughly in line with their age.

### Original text

Hook (shown as the first section) — `CampusContent.swift:68`

```swift
"specialise": ("One sport all year isn't the fastest path", "Playing more than one sport often builds a better, healthier athlete."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:317`

```swift
lesson("specialise", "Specialising too early", 3, [
    ("Play more than one sport", "Young athletes who play several sports tend to have fewer overuse injuries and less burnout, and many elite athletes specialised relatively late."),
    ("A simple guide", "Sports-medicine groups suggest young athletes avoid training their main sport year-round without breaks and keep weekly training hours roughly in line with their age."),
    ("Keep it fun", "Enjoyment is one of the strongest reasons athletes keep playing. Protect it."),
], ["Multiple sports build better athletes.", "Take breaks from your main sport.", "Protect the fun."]),
```

Example (shown as the last section) — `CampusContent.swift:103`

```swift
"specialise": "Lily, a 15-year-old soccer player, also plays basketball in winter. The different movements keep her fresh, and she comes back to soccer season excited.",
```

Fact card (CampusFacts) — `CampusGrowth.swift:159`

```swift
"specialise": CampusFact(value: "1.81", unit: "×", label: "the overuse injuries in highly specialised young athletes, against those who mixed sports",
                         source: "Bell et al., Pediatrics, 2018"),
```

Quiz questions — `CampusQuiz.swift:323`

```swift
"specialise": [
    .trueFalse(statement: "Playing several sports is linked to fewer overuse injuries.", answer: true,
               explain: "Variety builds better, healthier athletes."),
    .choice(prompt: "A simple guide for weekly training hours:", options: ["Roughly your age", "Double your age", "As many as possible"], answer: 0,
            explain: "A common guideline from sports medicine."),
    .fill(before: "One of the strongest reasons athletes keep playing is", after: ".", options: ["enjoyment", "pressure", "trophies"], answer: "enjoyment",
          explain: "Protect the fun."),
    .choice(prompt: "Training your main sport year-round with no breaks is…", options: ["Recommended", "Best avoided", "Required"], answer: 1,
            explain: "Planned breaks reduce overuse injuries and burnout."),
],
```

---

## `sr-after-games`

- Class now: **unmapped**; topic `sleep`
- Decision: **hold** — **needs the owner**
- Why: Its fuel and fluid timing is nutrition guidance, held for domain review everywhere else, so by the rule it is held. But most of it is plain recovery that sr-downshift (after a late game) and rest-days only partly cover. Owner to decide: hold as written, or rewrite without the fuel lines and merge the rest into rest-days.
- Unique knowledge to carry:
  - The next day, easy movement (a walk, an easy bike, mobility) usually feels better than complete rest; save hard training until you feel fresh.
  - At tournaments, between games: rest in the shade, keep moving lightly, plan ahead.
  - After a soccer match, soreness and muscle damage were still not fully back to normal at 72 h (CampusFact: Silva et al., Sports Med 2018).
  - An easy cool-down, fluid, and a meal or snack with carbs and protein within a couple of hours (nutrition guidance).

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsSleep.swift:54`

```swift
campusLesson("sr-after-games", "Recovering after games and tournaments", 3,
             hook: ("The next game starts after the last one ends", "What you do in the hours after competing decides how you feel next time."), [
    ("The first hours", "An easy cool-down, fluid, and a meal or snack with carbs and protein within a couple of hours."),
    ("The night", "Sleep is your strongest recovery tool. Late games make it hard; a calm routine and a dark room help you fall asleep after the excitement."),
    ("The next day", "Easy movement — a walk, an easy bike, mobility — usually feels better than complete rest. Save hard training until you feel fresh again."),
    ("Tournaments", "Between games: eat, drink, rest in the shade, keep moving lightly. Plan snacks and fluids before the day starts."),
], example: "Owen, 15, used to collapse on the couch after weekend tournaments and feel stiff until Wednesday. Eating soon after, sleeping well and doing an easy bike ride on Sunday had him fresh by Monday.",
             ["Fuel and fluid soon after competing.", "Sleep is the strongest recovery tool.", "Easy movement the next day."]),
```

Fact card (CampusFacts) — `CampusGrowth.swift:125`

```swift
"sr-after-games": CampusFact(value: "72", unit: "h", label: "after a soccer match, soreness and muscle damage were still not fully back to normal",
                             source: "Silva et al., Sports Medicine, 2018"),
```

Quiz questions — `CampusLessonsSleep.swift:92`

```swift
"sr-after-games": [
    .trueFalse(statement: "Easy movement the day after a game often helps you feel better than complete rest.", answer: true, explain: "A walk, an easy bike, some mobility."),
],
```

---

## `sr-routine`

- Class now: **unmapped**; topic `sleep`
- Decision: **merge** → `sr-consistency` (concept `sleep.sleep-regularity`) — **needs the owner**
- Why: The to-do list is in sr-night-before; wind-down options in sr-downshift; light and screens in dg-sleep. "Get up and come back when sleepy" is a technique from clinical insomnia care and sits uneasily next to sr-night-before ("your bed is for resting, whether sleep comes quickly or not"); no concept covers a bedtime routine. Owner to decide which message to keep and where.
- Unique knowledge to carry:
  - Wind down in the last 30–60 minutes: dim lights, calm activities, the same order every night (shower, reading, calm music, packing tomorrow's bag).
  - Cool, dark and quiet works best; keep the bed for sleep, not long phone sessions.
  - If you can't sleep, don't lie there stressed: get up, do something calm in dim light, and go back when sleepy.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsSleep.swift:22`

```swift
campusLesson("sr-routine", "A bedtime routine that works", 3,
             hook: ("Sleep starts an hour before bed", "Your brain needs a runway to slow down."), [
    ("Wind down", "The last 30–60 minutes: dim lights, calm activities, the same order every night. A shower, reading, calm music, preparing tomorrow's bag."),
    ("The bedroom", "Cool, dark and quiet works best. Keep the bed for sleep, not for long sessions on your phone."),
    ("If you can't sleep", "Don't lie there stressed. Get up, do something calm in dim light, and go back when you feel sleepy. Writing tomorrow's worries on paper can help clear your head."),
], example: "Callum, 17, lay awake thinking about games. He started writing a short to-do list and three things that went well each night before bed. Falling asleep got much easier.",
             ["Same calm routine every night.", "Cool, dark, quiet bedroom.", "Can't sleep? Get up, stay calm, come back sleepy."]),
```

Quiz questions — `CampusLessonsSleep.swift:80`

```swift
"sr-routine": [
    .choice(prompt: "Can't fall asleep after 20 minutes?", options: ["Scroll until you're tired", "Get up, do something calm, come back sleepy", "Do push-ups"], answer: 1, explain: "Calm and dim, then back to bed."),
],
```

---

## `technique-load`

- Class now: **duplicate** (injury-anatomy.technique-feedback); topic `injury-anatomy`
- Decision: **retire** → `feedback` (concept `injury-anatomy.technique-feedback`)
- Why: Learn light, film and add load when it repeats → feedback; sudden spikes → ts-more-less ("coaches avoid big sudden jumps"); prevention programmes, whole programme regularly → tr-prevention-programs. Nothing left.
- Unique knowledge: none.

### Original text

Hook (shown as the first section) — `CampusContent.swift:48`

```swift
"technique-load": ("Most injuries aren't bad luck", "Many follow a sudden jump in training or sloppy technique under load. Both are fixable."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:168`

```swift
lesson("technique-load", "Technique and load protect you", 3, [
    ("Quality first", "Good technique spreads force across the right muscles and joints. Learn movements light, film yourself, and add load only when the movement looks the same every rep."),
    ("Watch sudden spikes", "Injuries often follow sudden jumps in training — a new sport, a double-session camp, the first week back after a break. Try not to increase your weekly training by a lot at once."),
    ("Prevention programmes", "Short routines done 2–3 times a week — Nordic hamstring curls, Copenhagen side planks, landing drills, shoulder external-rotation work — are part of programmes that reduced common injuries in studies. The whole programme, done regularly, showed the effect; one exercise on its own doesn't carry that promise."),
], ["Master light before going heavy.", "Avoid big weekly jumps in training.", "Prevention work is small; doing it regularly is what counted in studies."]),
```

Example (shown as the last section) — `CampusContent.swift:83`

```swift
"technique-load": "Liam, a 17-year-old football player, went from no running to daily conditioning in one week of camp and got shin pain. Building up over three weeks the next year, he stayed healthy.",
```

Quiz questions — `CampusQuiz.swift:119`

```swift
"technique-load": [
    .choice(prompt: "When should you add weight to a lift?", options: ["When every rep looks the same", "After your first rep", "Never"], answer: 0,
            explain: "Consistent technique first, then load."),
    .trueFalse(statement: "Injuries often follow sudden jumps in training.", answer: true,
               explain: "New camps and first weeks back are classic spike moments."),
    .match(prompt: "Match the prevention exercise to the area it protects", pairs: [["Nordic curl", "Hamstrings"], ["Copenhagen plank", "Groin"], ["External rotation", "Shoulder"]]),
    .fill(before: "Learn a movement", after: "before going heavy.", options: ["light", "heavy", "tired"], answer: "light",
          explain: "Master it light, then add load."),
],
```

---

## `tr-how-fitness-fades`

- Class now: **unmapped**; topic `training-science`
- Decision: **merge** → `adaptation` (concept `training-science.stimulus-recovery-adaptation`)
- Why: adaptation's "When training stops" (103 studies) gives the direction but not the time course or the strength-vs-endurance difference; ts-in-season covers "keep the intensity, cut the amount". Both small studies need source records (the endurance one is not named in the Swift text) before merging.
- Unique knowledge to carry:
  - Power athletes who stopped lifting for 14 days changed squat by under 1 % and bench by under 2 %; only slow, lowering strength dropped (CampusFact: Hortobágyi et al., MSSE 1993).
  - Endurance athletes who stopped training lost about 7 % aerobic fitness in three weeks and about 16 % by eight weeks, then held there, still above untrained people.
  - Strength fades slowly, endurance faster; after a break ease in over a few sessions (ATHLE shortens the first two strength sessions after 14 days off).

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsResearch.swift:212`

```swift
campusLesson("tr-how-fitness-fades", "How fast fitness fades", 4,
             hook: ("Less than you fear", "Two weeks off with the flu feels like losing a season. The studies say otherwise."), [
    ("Strength is sticky", "In a study of power athletes who stopped lifting for 14 days, squat changed by under 1 % and bench by under 2 % — neither a real change. Only slow, lowering strength dropped. A short break, an illness or an exam week doesn't erase your work."),
    ("Endurance fades faster", "In endurance athletes who stopped training, aerobic fitness fell about 7 % in three weeks and about 16 % by eight weeks — and then held there, still above people who had never trained. Both studies were small, so read them as a guide, not a timetable."),
    ("Keep the intensity, cut the amount", "Detraining research agrees on one thing: a little hard work keeps most of what you built. In a busy or in-season week, train less often and with fewer sets, but keep some heavy or fast efforts in."),
    ("Coming back", "After a break, ease in over a few sessions. ATHLE makes the first two strength sessions after 14 days off shorter on purpose — that's how the fitness comes back without a setback."),
], example: "Theo, 17, a cross-country runner, was off for ten days with the flu and was sure his season was gone. Once well, he eased back in over a week. His first hard session felt rusty but close to normal, and two weeks later he ran a season best.",
             ["A week or two off costs little, especially strength.", "Endurance fades faster, and comes back fast too.", "In busy weeks, do less but keep some quality."]),
```

Fact card (CampusFacts) — `CampusGrowth.swift:169`

```swift
"tr-how-fitness-fades": CampusFact(value: "<1", unit: "%", label: "change in squat strength after 14 days without lifting",
                                   source: "Hortobágyi et al., Medicine & Science in Sports & Exercise, 1993"),
```

Quiz questions — `CampusLessonsResearch.swift:252`

```swift
"tr-how-fitness-fades": [
    .trueFalse(statement: "After 14 days without lifting, athletes lost most of their squat strength.", answer: false,
               explain: "Squat changed by under 1 % — no real change."),
    .choice(prompt: "Which fades faster during a break?", options: ["Maximal strength", "Endurance fitness"], answer: 1,
            explain: "Aerobic fitness fell about 7 % in three weeks while strength held."),
],
```

---

## `tr-more-than-one-sport`

- Class now: **unmapped**; topic `training-science`
- Decision: **merge** → `years` (concept `long-term.patience-and-time-horizons`)
- Why: years already reports the larger meta-analysis (71 reports, 9,241 athletes) with the same finding, so the Güllich figures are a second source, not new knowledge. The overuse ratio and the hours guide need source records. The "already chosen" advice is new and useful. Whether multi-sport deserves its own concept is open, but years and balance hold it well enough.
- Unique knowledge to carry:
  - Across 6,096 athletes, 772 world-class: the best adults had played more sports as kids, started their main sport later and improved more slowly at first (CampusFact: Güllich et al., Perspect Psychol Sci 2022).
  - Highly specialised young athletes had about 1.8 times the overuse injuries of those who mixed sports.
  - A rough guide: weekly hours of organised sport at or under your age in years, and more free play than half of that.
  - If you've already chosen one sport: give your body other movement and plan real breaks from the one motion you repeat most.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsResearch.swift:221`

```swift
campusLesson("tr-more-than-one-sport", "Play more than one sport", 4,
             hook: ("What the champions did", "The best adult athletes usually didn't start with one sport. They played several, and specialised later."), [
    ("The study", "Across 6,096 athletes, 772 of them world-class, the best adults had played more sports as kids, started their main sport later, and improved more slowly at first than national-level athletes."),
    ("Early stars, later surprises", "The top youth performers did specialise earlier — but that didn't predict who became world-class as an adult. A second sport builds movement skills your main sport never asks for."),
    ("Overuse comes from repetition", "Highly specialised young athletes had about 1.8 times the overuse injuries of those who mixed sports. One study offers a rough guide: weekly hours of organised sport at or under your age in years, and more free play than half of it. It's a guide for everyone, not a number about you."),
    ("If you've already chosen", "Playing one sport is fine. Give your body other movement too — the gym, a different activity in the off-season — and plan real breaks from the one motion you repeat most."),
], example: "Maya, 16, a swimmer, was offered year-round club swimming. She kept volleyball in the autumn instead. Her shoulders stopped aching by October, and her starts got sharper from all the jumping.",
             ["Several sports go with longer, healthier careers.", "Your main sport gains from skills learned elsewhere.", "Planned breaks from one motion protect your body."]),
```

Fact card (CampusFacts) — `CampusGrowth.swift:167`

```swift
"tr-more-than-one-sport": CampusFact(value: "772", unit: "of 6,096", label: "world-class athletes: they played more sports as kids and specialised later",
                                     share: 772.0 / 6096.0, source: "Güllich et al., Perspectives on Psychological Science, 2022"),
```

Quiz questions — `CampusLessonsResearch.swift:258`

```swift
"tr-more-than-one-sport": [
    .trueFalse(statement: "World-class adults mostly specialised in one sport earliest.", answer: false,
               explain: "They played more sports as kids and started their main sport later."),
    .choice(prompt: "Highly specialised young athletes had … overuse injuries than those who mixed sports.", options: ["Fewer", "About the same", "More"], answer: 2,
            explain: "About 1.8 times as many in a 2018 review."),
],
```

---

## `ts-fatigue`

- Class now: **unmapped**; topic `training-science`
- Decision: **merge** → `rest-days` (concept `sleep.rest-days-are-training-decisions`)
- Why: adaptation ("tired isn't better"), rest-days (overload plus recovery, ECSS/ACSM) and ps-burnout cover the consequences, but none names the two kinds of fatigue. "Not eating enough" stays out (nutrition).
- Unique knowledge to carry:
  - Short-term fatigue (during and right after training) usually resets with a night's sleep and food; accumulated fatigue builds over days or weeks when hard days stack up without enough recovery.
  - Fatigue isn't only training: school stress, short sleep, travel and games draw from the same account.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsTraining.swift:59`

```swift
campusLesson("ts-fatigue", "What fatigue really is", 3,
             hook: ("Tired comes in different kinds", "Feeling tired after one hard session is different from being worn down after weeks of too much."), [
    ("Short-term fatigue", "During and right after training, your muscles and nervous system are tired. A good night's sleep and food usually reset it."),
    ("Accumulated fatigue", "When hard days stack up without enough recovery, tiredness builds over days or weeks. Performance stalls, motivation drops, and injury and illness risk rise."),
    ("What adds up", "Fatigue isn't only training. School stress, short sleep, travel, games and not eating enough all draw from the same account."),
    ("Listen and adjust", "That's why your morning check-in and evening reflection matter: they show patterns before they become problems, and the plan adjusts."),
], example: "Aiden, 17, a lacrosse player, felt more tired every week during exams. His check-ins showed it, and his plan lightened for two weeks. After exams, his energy — and his sprint times — came back.",
             ["One hard day's fatigue resets with sleep and food.", "Stacked fatigue needs more recovery.", "School, sleep and stress count too."]),
```

Quiz questions — `CampusLessonsTraining.swift:135`

```swift
"ts-fatigue": [
    .trueFalse(statement: "School stress and short sleep add to the same fatigue as training.", answer: true, explain: "Your body has one recovery account."),
],
```

---

## `ts-frequency`

- Class now: **unmapped**; topic `training-science`
- Decision: **merge** → `adaptation` (concept `training-science.stimulus-recovery-adaptation`)
- Why: adaptation covers frequency research (22 studies: total work matters more than the number of sessions), tr-practice-counts that practice counts, ts-variation consistency. Don't carry "two or three strength sessions a week is enough for most": the planner gives experienced athletes 16+ up to six off-season gym days. The rest is covered.
- Unique knowledge to carry:
  - Leave at least a day between hard sessions for the same muscles.
  - Power and speed: short, sharp exposures, always fresh.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsTraining.swift:101`

```swift
campusLesson("ts-frequency", "How often to train", 3,
             hook: ("Twice a week, every week, beats five times in one week", "Consistency builds athletes. Bursts of motivation don't."), [
    ("Strength", "Two or three strength sessions a week works well for most young athletes, with at least a day between hard sessions for the same muscles."),
    ("Power and speed", "Short, sharp exposures one to three times a week, always fresh."),
    ("Everything else counts", "Practice, games and PE all count toward your week. More sessions only help if you can recover from them."),
    ("Consistency wins", "Small sessions done for months beat big sessions done for two weeks. Plan a routine you can keep."),
], example: "Emma, 15, did five gym sessions the first week of January and none by February. The next year she planned two sessions a week and kept them all year. She made more progress than ever.",
             ["Two or three strength sessions a week is enough for most.", "Count practice and games too.", "A routine you can keep beats a perfect one you can't."]),
```

Quiz questions — `CampusLessonsTraining.swift:150`

```swift
"ts-frequency": [
    .choice(prompt: "What usually builds the most progress?", options: ["Five sessions in one week, then none", "Two sessions a week for months", "One huge session a month"], answer: 1, explain: "Consistency wins."),
],
```

---

## `ts-off-season`

- Class now: **unmapped**; topic `training-science`
- Decision: **migrate** — **needs the owner**
- Why: No concept covers the off-season or the year's phases (ts-in-season covers the taper only). Pairs with sc-season-plan: one owner decision for both. Note the focus cut removed a separate Off-season program feature; a lesson is learning, not that feature.
- Unique knowledge to carry:
  - After a long season, a couple of easy weeks first, staying active with things you enjoy.
  - Then build: longer sessions, more sets, strength, power and fitness with real progression.
  - Pick one or two goals (e.g. acceleration or strength) and build the off-season around them.
  - As the season approaches, training gets more sport-like and less tiring so you arrive fresh.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsTraining.swift:84`

```swift
campusLesson("ts-off-season", "Making the off-season count", 3,
             hook: ("The season is where you perform. The off-season is where you improve.", "Most physical progress happens when there are no games to recover for."), [
    ("Rest first", "After a long season, a couple of easy weeks lets your body and mind recover. Stay active with things you enjoy."),
    ("Then build", "This is the time for longer gym sessions, more sets, and building strength, power and fitness — usually three sessions a week with real progression."),
    ("Pick a focus", "You can't improve everything at once. Choose one or two goals, like acceleration or strength, and build the off-season around them."),
    ("Get closer to the season", "As the season approaches, training gets more sport-like and less tiring, so you arrive fresh and sharp."),
], example: "Lucas, 15, played video games for most of his off-season and started the next season slower. The following year he took two easy weeks, then followed a six-week strength block — and started the season faster than ever.",
             ["Recover first, then build.", "Pick one or two goals.", "Arrive at the season fresh, not exhausted."]),
```

Quiz questions — `CampusLessonsTraining.swift:144`

```swift
"ts-off-season": [
    .choice(prompt: "What comes first after a long season?", options: ["The hardest training block", "A couple of easier weeks", "Nothing for three months"], answer: 1, explain: "Recover first, then build."),
],
```

---

## `ts-relative-strength`

- Class now: **unmapped**; topic `training-science`
- Decision: **hold** — **needs the owner**
- Why: Its third section is body-weight and eating guidance (nutrition domain, held elsewhere), so by the rule it is held. The first two ideas are plain training science that could go to ts-specificity and tr-growth-spurts. Owner to decide: hold, or rewrite without the weight lines (but the anti-diet sentence is protective, so dropping it has a cost too).
- Unique knowledge to carry:
  - Absolute strength is the total force you can make; relative strength is strength for your body weight, which drives jumping, sprinting, climbing and changing direction.
  - As you grow, body weight changes too, so relative strength can dip during growth spurts; that is normal.
  - Relative strength improves by getting stronger, not by trying to weigh less; for growing athletes, eating enough is part of getting stronger.

### Original text

Lesson: title, minutes, sections, takeaways — `CampusLessonsTraining.swift:23`

```swift
campusLesson("ts-relative-strength", "Strength vs relative strength", 3,
             hook: ("Strong for your size", "In most sports you move your own body. That's why strength relative to your body weight matters."), [
    ("Two kinds", "Absolute strength is the total force you can make — useful for linemen and throwers. Relative strength is how strong you are for your body weight — what lets you jump, sprint, climb and change direction quickly."),
    ("How it grows", "Strength training builds both. As you grow, your body weight changes too, so relative strength can dip during growth spurts. That's normal."),
    ("Not a reason to diet", "Relative strength is improved by getting stronger, not by trying to weigh less. For growing athletes, eating enough is part of getting stronger."),
], example: "Chris, 15, could squat more than his teammate but jumped lower. Adding single-leg and jumping work alongside his squats helped him use his strength faster.",
             ["Relative strength drives jumping, sprinting and agility.", "Growth spurts can shuffle the numbers — normal.", "Get stronger; don't try to get lighter."]),
```

Quiz questions — `CampusLessonsTraining.swift:121`

```swift
"ts-relative-strength": [
    .trueFalse(statement: "The best way to improve relative strength as a teenager is to eat less.", answer: false, explain: "Get stronger and eat enough to grow."),
],
```

---

## `warm-up`

- Class now: **unmapped**; topic `training-science`
- Decision: **migrate** — **needs the owner**
- Why: tr-prevention-programs covers FIFA 11+ (whole programme, done regularly) and am-mobility-stability covers stretching vs injury, but nothing teaches how to warm up or static-before-sprint. No concept in the 156 covers it. Owner to decide: a new concept (e.g. "training-science.warming-up") or a merge into tr-prevention-programs. The static-stretch and 79 % claims need source records.
- Unique knowledge to carry:
  - Four steps: raise heart rate and temperature, activate key muscles, move joints through full range, finish with a few fast, sport-like efforts.
  - Move dynamically before training; long static holds right before sprinting or jumping can make you briefly slower, so save them for after training.
  - Warm up for about 10–15 minutes before every session.
  - CampusFact: 79 % of performance measures studied improved after a proper warm-up (Fradkin et al., JSCR 2010).

### Original text

Hook (shown as the first section) — `CampusContent.swift:42`

```swift
"warm-up": ("Ten minutes that change your whole practice", "A good warm-up makes you faster in practice and less likely to get hurt. A lazy one does neither."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:124`

```swift
lesson("warm-up", "Warming up the right way", 3, [
    ("Raise, activate, mobilise, potentiate", "A good warm-up follows four steps: raise your heart rate and body temperature with light movement, activate key muscles (glutes, core, shoulders), move joints through their full range, then finish with a few fast, sport-like efforts."),
    ("Dynamic, not long static holds", "Before training, move through stretches (leg swings, lunges with a twist) rather than holding long static stretches — long holds right before sprinting or jumping can make you briefly slower. Save longer holds for after training or the evening."),
    ("Programmes, not single drills", "Structured team warm-ups done regularly, such as FIFA 11+, reduced injuries in studies of youth team sports. That effect belongs to the whole programme done consistently, not to any single drill."),
], ["Warm up for 10–15 minutes before every session.", "Move dynamically before; hold stretches after.", "End the warm-up with a few fast efforts."]),
```

Example (shown as the last section) — `CampusContent.swift:77`

```swift
"warm-up": "Lena, a 17-year-old soccer player, used to jog one lap and stretch. Her team now does a 12-minute warm-up that ends with fast strides, and she feels sharp from the first drill.",
```

Fact card (CampusFacts) — `CampusGrowth.swift:153`

```swift
"warm-up": CampusFact(value: "79", unit: "%", label: "of the performance measures studied improved after a proper warm-up",
                      share: 0.79, source: "Fradkin et al., Journal of Strength and Conditioning Research, 2010"),
```

Quiz questions — `CampusQuiz.swift:60`

```swift
"warm-up": [
    .match(prompt: "Match the warm-up step", pairs: [["Raise", "Light jog"], ["Activate", "Wake up glutes"], ["Mobilise", "Full-range movement"], ["Potentiate", "A few fast efforts"]]),
    .trueFalse(statement: "Long static stretches right before sprinting can make you briefly slower.", answer: true,
               explain: "Move dynamically before training; save long holds for after."),
    .choice(prompt: "How long should a good warm-up take?", options: ["2 minutes", "10–15 minutes", "45 minutes"], answer: 1,
            explain: "10–15 minutes gets your body ready without tiring you out."),
    .fill(before: "Hold longer stretches", after: "training.", options: ["after", "right before", "instead of"], answer: "after",
          explain: "Long holds fit best after training or in the evening."),
],
```

---

## `what-matters`

- Class now: **duplicate** (training-science.testing-and-measurement-noise); topic `long-term`
- Decision: **merge** → `ts-testing-noise` (concept `training-science.testing-and-measurement-noise`)
- Why: ts-testing-noise teaches trends over single days and fair repeats; healthy-data teaches dropping numbers that don't help; bs-recovery-strain explains minutes × effort (session RPE). Only "choose a few sport-linked measures" is new to ts-testing-noise. "Sudden load spikes are a warning sign" is in ts-more-less as a coaching rule; never turn it into a ratio or risk number.
- Unique knowledge to carry:
  - Pick a few measures linked to your sport (a sprint, a jump, a key lift, how you feel each morning) rather than tracking everything.
  - How hard and how long you trained (effort × minutes) is one of the most useful numbers.

### Original text

Hook (shown as the first section) — `CampusContent.swift:61`

```swift
"what-matters": ("Track less, learn more", "A few good numbers tell you more than a hundred random ones."),
```

Lesson: title, minutes, sections, takeaways — `CampusContent.swift:268`

```swift
lesson("what-matters", "Numbers that actually matter", 3, [
    ("Track a few things well", "A handful of meaningful measures — a sprint time, a jump height, a key lift, how you feel each morning — beats tracking everything. Pick ones linked to your sport."),
    ("Trends, not single days", "One bad test day means little; sleep, stress and food all swing results. Look at the trend over weeks."),
    ("Training load", "How hard and how long you trained (effort × minutes) is one of the most useful numbers. Big sudden jumps are a warning sign; steady build-ups are good."),
], ["Pick 3–5 measures linked to your sport.", "Judge trends over weeks.", "Watch for sudden load spikes."]),
```

Example (shown as the last section) — `CampusContent.swift:96`

```swift
"what-matters": "Owen, a 16-year-old lacrosse player, tracked only three things: his 10 m sprint, his jump, and his morning check-in. Seeing steady progress kept him motivated.",
```

Quiz questions — `CampusQuiz.swift:252`

```swift
"what-matters": [
    .choice(prompt: "How many measures should you track?", options: ["A handful linked to your sport", "Everything possible", "None"], answer: 0,
            explain: "A few meaningful numbers beat a pile of noise."),
    .trueFalse(statement: "One bad test day means you got worse.", answer: false,
               explain: "Look at the trend over weeks."),
    .fill(before: "Training load = effort ×", after: ".", options: ["minutes", "shoe size", "sleep"], answer: "minutes",
          explain: "How hard times how long."),
    .choice(prompt: "A warning sign in your training load:", options: ["A steady build-up", "A sudden big jump", "A rest day"], answer: 1,
            explain: "Sudden spikes are linked to injuries."),
],
```
