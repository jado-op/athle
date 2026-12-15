# Outside review package: Clinical sports medicine (pain, injury, emergency, illness return, anatomy)

Prepared 2026-12-15 from the Campus content in `content/src/campus/` (ATHLE, iOS training and learning app). **Nothing in
this package has been reviewed by an outside expert.** Every lesson listed as held is hidden in the app until a real review
has happened and the owner records it.

## How to review

- **Reviewer asked for:** a sports physician, or a physiotherapist / athletic trainer with adolescent experience.
- **Readers:** athletes aged **13 and up** (no upper limit), mostly high-school and college. Assume a 13-year-old may read any
  lesson alone, without a coach or parent. The app is used in several countries and is machine-translated into German,
  Spanish, French, Portuguese (Brazil), Italian and Japanese.
- **Scope:** the held pain lesson, the old lessons hidden with it (anatomy, illness return), and the emergency lines of lessons held in other packages (listed at the end for a clinical check only).
- **What to do with each lesson:**
  1. Mark **every claim** ☐ accurate ☐ needs change ☐ remove, with a short note (wording, number, population, source).
  2. Read the lesson text, scenario choices and their feedback; note anything wrong, unsafe, shaming or missing.
  3. Answer the numbered questions under the lesson (short answers are fine).
  4. Give the overall verdict at the end of each lesson.
- Claims carry `reviewState: source_checked`: an editor compared the statement with the source's own abstract or official page
  on 9 December 2026. That is not a domain review.
- Scenario verdicts are `best | reasonable | more_info | unsafe`; the kind beside each is the newer label
  (`appropriate`, `reasonable_alternative`, `needs_more_information`, `inappropriate`, `misconception`,
  `potentially_unsafe`). You may change any of them.
- **Sign-off:** the owner records a sign-off in the repository only after the review really happened, with the reviewer's
  name, credentials, date and scope as below. Until then every lesson here stays held. Partial reviews are welcome; say which
  lessons you covered.

| Reviewer | Credentials | Date | Scope (lessons / claims covered) |
|---|---|---|---|
| | | | |

## What the app never does (applies to every lesson below)


- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- Pain: the app never helps an athlete train through it. Any pain answer stops that exercise with the stop-and-get-checked prompt; a pain area comes back only after the athlete's own "no pain" and a 10-day graded return; the head never comes back by itself (product rules, `PainReturn.swift`).
- No injury-risk number or acute:chronic ratio is ever computed or shown.
- No illness alert from heart data; body signals only prompt a check-in question.



## Contents

- Held lessons: `pain`
- Old lessons hidden until review: `am-joints`, `body-basics`, `rc-sick-return`

## Held lessons

### `pain` — When pain means stop

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory injury-anatomy · 7 min · stage apply · age 13+ · revision 3 · replaces old lesson `pain` · safety tags: pain, emergency
- Change from the old lesson: Keeps soreness vs pain and the stop signs; adds why pointing to a spot can’t name the injured tissue, how pain moves your plan, and the current concussion guidance.

**Why it is held**

- `injury-anatomy.pain-is-a-separate-signal`: held by name: pain stays on the safety path
- `injury-anatomy.bones-joints-and-tendons`: only taught by held lesson: pain
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `injury-anatomy.pain-is-a-separate-signal` — Pain is a separate signal. Objective: Teach the existing safety route rather than a pain tolerance challenge. Transfer question: What should happen before trying to push through pain?
  - `obj.injury-anatomy.pain-is-a-separate-signal.soreness-or-warning` (compare): Tell ordinary muscle soreness apart from pain signs that mean stop and get checked, such as sharp, local, joint or worsening pain.
  - `obj.injury-anatomy.pain-is-a-separate-signal.possible-concussion` (apply): Decide what happens when a teammate may have a concussion and says they are fine: tell an adult in charge, remove them and no return that day.
  - `obj.injury-anatomy.pain-is-a-separate-signal.the-safety-route` (explain): Explain the safety route for pain in training: stop, tell someone and the check-in, get checked, and return only after reporting no pain.
- Concept `injury-anatomy.bones-joints-and-tendons` — Bones joints and tendons. Objective: Differentiate structures without diagnosing pain location. Transfer question: Can pointing to a painful area identify the injured tissue?
  - `obj.injury-anatomy.bones-joints-and-tendons.structures-and-jobs` (compare): Tell muscles, tendons, joints and bones apart by the job each does in movement, without using that to name what hurts.
  - `obj.injury-anatomy.bones-joints-and-tendons.place-is-not-tissue` (explain): Explain why pointing to a painful spot cannot tell which tissue is involved, so the next step is an examination.

**Lesson text (as authored)**

- *Opening:* Training hard can leave you sore. Pain is a different signal, and it isn’t a test of how tough you are.
- *Explanation — Soreness and pain:* Muscle soreness a day or two after a hard or new session is common: dull, spread over a muscle, and it usually eases as you warm up. Pain that is sharp, in one spot, in or around a joint or bone, or that gets worse as you keep going is a warning. So is pain that changes how you move.
- *Explanation — Stop and get checked if…:* …you felt a pop or a snap, a joint swells or gives way, you can’t put weight on it, pain wakes you at night, you feel numbness or tingling, or pain makes you limp or change your technique. None of these is something to work through.
- *Explanation — Where it hurts doesn’t tell you what’s hurt:* Muscles, tendons, ligaments, bone and the cartilage in a joint can all hurt in the same area, and pain can also be felt away from where the problem is. Pointing to a spot can’t tell you which tissue is involved. That’s why the next step is someone who can examine it, not a search for the right stretch.
- *Visual — Sore, hurt, or a head knock:* A teaching model of where each goes, not a symptom score and not a diagnosis. Alt text: Start: something feels off during or after training. Dull, spread-out soreness after hard work that eases as you warm up: keep an eye on it and tell the check-in. Sharp, one-spot, joint or worsening pain: stop and get checked. Any knock to the head with symptoms: stop now and get checked today.
- *Product rule — What ATHLE does with pain:* When you report pain in the check-in or in a workout, that area is kept out of your next sessions and you’re asked to stop and get checked. ATHLE never guesses a diagnosis. The area comes back only after you say “no pain” in a check-in, and then gradually over 10 days. A head knock pauses training at once.
- *Explanation — A knock to the head is different:* After a hit to the head or a hard fall, a concussion can show up as a headache, dizziness, feeling foggy, poor balance, confusion, nausea or memory gaps, sometimes only later. You don’t have to be knocked out. If a concussion is possible, you stop, and you don’t decide alone that you’re fine.
- *Evidence (guidance) — What concussion guidance says:* The international consensus statement on concussion in sport says a player with a suspected concussion should be removed from play, and a player with signs such as confusion, poor balance or memory loss should not go back to a match or training that day. After a concussion it recommends relative rest for the first 24–48 hours, then light activity as tolerated, with anything that risks a head impact only once a health professional says so. Unrestricted return to sport typically happens within 1 month, and it differs from person to person. It is guidance for clinicians and sport, not a way to diagnose yourself. — Plain line: “Suspected concussion: stop playing, don’t go back that day, and return step by step with a health professional.” — Claims: `concussion-remove-same-day`, `concussion-relative-rest`
- *Example — Speaking up early:* In a made-up example, a 16-year-old volleyball player lands on a teammate’s foot and feels a sharp pain in her ankle. She stops, tells her athletic trainer and logs it in the check-in. It’s looked at that day. Speaking up early meant a short break and a clear plan instead of guessing.
- *Safety (route: emergency):* Any knock to the head with symptoms: stop now and get checked today. If someone was knocked out, had a seizure, or is getting worse (worsening headache, repeated vomiting, getting drowsy or confused), call emergency services.
- *Safety (route: checkin):* Pain that is sharp, in one spot, in a joint, or getting worse: stop and get checked, and tell your check-in.
- *Retrieval:* Can pointing to the painful spot tell you which tissue is injured? → No. Several tissues can hurt in the same place, and pain can be felt away from the problem. Someone needs to examine it. (misconception addressed: “If you know where it hurts, you know what’s wrong.”)
- *Reflection (optional, never saved):* Who would you tell first if something hurt at practice?
- *Closing:* Stopping when something hurts isn’t weakness. It’s how athletes keep playing for years.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate takes an elbow to the head, sits for a moment, then says, “I’m fine, put me back in.” What’s the best move?
  0. “Let them decide: they know how they feel.” — unsafe / potentially_unsafe — Concussion can affect judgement, and symptoms can appear later. Suspicion is enough to stop.
  1. “Tell the coach or athletic trainer now so they’re taken out and checked; no return that day.” — best / appropriate — That follows the concussion guidance, and the call isn’t left to the injured player.
  2. “Wait a few minutes and see if they look normal.” — unsafe / misconception — Looking normal doesn’t rule a concussion out, and symptoms can show up later. Waiting often ends with them back on the field; the guidance is to remove them and get them checked.
- Step `b`: Your own knee has had a sharp pain for two practices. A big game is on Saturday. What now?
  0. “Push through: it’s only one more game.” — unsafe / potentially_unsafe — Training through sharp pain can turn a short problem into a long one. Pain goes to stop and get checked.
  1. “Tell the check-in, tell your coach or athletic trainer, and get it examined before Saturday.” — best / appropriate — The earlier it’s seen, the more options you have, including for the game.
  2. “Stretch it more until it settles.” — more_info / misconception — Stretching can’t tell what’s hurt or fix every cause. Get it checked first.

**Factual claims and sources**

#### Claim `concussion-remove-same-day`

- **Statement:** A player with a suspected concussion is removed from play, and with signs of concussion does not go back to a match or training that day.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes of all ages.
- **Limitations (as written):** Recognition on the field can miss a concussion; suspicion is enough to stop
- **Source E483:** Patricios JS, Schneider KJ, et al. (2023). *Consensus statement on concussion in sport: the 6th International Conference on Concussion in Sport–Amsterdam, October 2022*. DOI 10.1136/bjsports-2023-106898. PMID 37316210. <https://pubmed.ncbi.nlm.nih.gov/37316210/>
  - Kind / design: guidance · International consensus statement informed by systematic reviews
  - Population: Athletes of all ages with suspected or diagnosed sport-related concussion.
  - Finding (as recorded): A player with a suspected concussion should be removed from play; players with signs such as loss of consciousness, poor balance, confusion, behaviour change or memory loss should not return to a match or training that day. Relative (not strict) rest for the first 24–48 hours, then light activity as tolerated; steps with a risk of head impact only after a health professional authorises them; unrestricted return to sport typically within 1 month.
  - Limitation (as recorded): Guidance for clinicians and sport, not a self-diagnosis tool; recovery varies between people and needs individual medical management.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `concussion-relative-rest`

- **Statement:** After a concussion: relative rest for the first 24–48 hours, then light activity as tolerated; anything with a risk of a head impact only after a health professional says so.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes of all ages after a sport-related concussion.
- **Limitations (as written):** Recovery differs between people; it is managed with a health professional, not alone
- **The app must not read it as:** no_personal_prediction
- **Source E483:** Patricios JS, Schneider KJ, et al. (2023). *Consensus statement on concussion in sport: the 6th International Conference on Concussion in Sport–Amsterdam, October 2022*. DOI 10.1136/bjsports-2023-106898. PMID 37316210. <https://pubmed.ncbi.nlm.nih.gov/37316210/>
  - Kind / design: guidance · International consensus statement informed by systematic reviews
  - Population: Athletes of all ages with suspected or diagnosed sport-related concussion.
  - Finding (as recorded): A player with a suspected concussion should be removed from play; players with signs such as loss of consciousness, poor balance, confusion, behaviour change or memory loss should not return to a match or training that day. Relative (not strict) rest for the first 24–48 hours, then light activity as tolerated; steps with a risk of head impact only after a health professional authorises them; unrestricted return to sport typically within 1 month.
  - Limitation (as recorded): Guidance for clinicians and sport, not a self-diagnosis tool; recovery varies between people and needs individual medical management.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) When you report pain in the check-in or in a workout, that area is kept out of your next sessions and you’re asked to stop and get checked. ATHLE never guesses a diagnosis. The area comes back only after you say “no pain” in a check-in, and then gradually over 10 days. A head knock pauses training at once.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- Pain: the app never helps an athlete train through it. Any pain answer stops that exercise with the stop-and-get-checked prompt; a pain area comes back only after the athlete's own "no pain" and a 10-day graded return; the head never comes back by itself (product rules, `PainReturn.swift`).
- No injury-risk number or acute:chronic ratio is ever computed or shown.
- No illness alert from heart data; body signals only prompt a check-in question.

**Questions for the reviewer**

1. Are the stop-and-get-checked signs (pop or snap, swelling, giving way, can’t bear weight, pain waking at night, numbness or tingling, limping or changed technique) complete for adolescents? Should growth-plate or apophyseal pain in growing athletes be named without diagnosing?
2. Is “where it hurts doesn’t tell you what’s hurt” accurate and useful for a 13-year-old, or could it discourage reporting?
3. Is the concussion summary (remove on suspicion, no same-day return, relative rest 24–48 h, return within about 1 month, head impact only after a health professional says so) a correct reading of the Amsterdam 2022 consensus for under-18s, who often follow a more conservative return?
4. Is the emergency list after a head knock (knocked out, seizure, worsening headache, repeated vomiting, getting drowsy or confused) complete (e.g. neck pain, weakness, unequal pupils)?
5. Is the product rule (pain area held until the athlete says “no pain”, then back over 10 days; head knock pauses training at once) clinically reasonable as written?
6. Claim `concussion-remove-same-day`: is “A player with a suspected concussion is removed from play, and with signs of concussion does not go back to a match or training that day.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes of all ages.)? Is the cited source still the best one?
7. Claim `concussion-relative-rest`: is “After a concussion: relative rest for the first 24–48 hours, then light activity as tolerated; anything with a risk of a head impact only after a health professional says so.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes of all ages after a sport-related concussion.)? Is the cited source still the best one?
8. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Safety block (route checkin): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
10. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

## Old lessons hidden until review

These are the app's original short lessons (Swift, before the evidence pack). They carry no claim records; the numbers come from their fact cards. They are hidden now because their topic or concept is held. Most will be replaced by the modern lessons above; the questions ask whether anything in them should survive.

### Old lesson `am-joints`

- Class: **held-concept** (topic injury-anatomy) · concepts: injury-anatomy.bones-joints-and-tendons
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Hidden because concept `injury-anatomy.bones-joints-and-tendons` is taught only by the held `pain` lesson.

Original text from the Swift sources (verbatim):

Lesson — `CampusLessonsAnatomy.swift:14`

```swift
    campusLesson("am-joints", "Joints: mobility and stability", 3,
                 hook: ("Some joints should move. Some should hold.", "A simple way coaches think about the body: alternating joints that need range and joints that need control."), [
        ("A useful simplification", "Ankles, hips and the upper back need good range of motion. Knees, the lower back and the shoulder blades mostly need control and stability. Real bodies are more complicated, but this pattern explains a lot."),
        ("When one joint can't move", "If your ankles are stiff, your knees or feet often make up for it when you squat or land. If your hips are stiff, your lower back may take extra strain."),
        ("What to do", "Mobility work for the joints that need range; strength and control work for the joints that need stability. Most good programmes include both."),
    ], example: "Ben, 16, felt his knees cave when he squatted. A physio found stiff ankles. Ankle mobility work plus single-leg strength fixed both the squat and his landings in basketball.",
                 ["Ankles, hips and upper back need range.", "Knees, lower back and shoulder blades need control.", "A stiff joint often makes another one work too hard."]),
```

Quiz — `CampusLessonsAnatomy.swift:84`

```swift
    "am-joints": [
        .choice(prompt: "Which joint mostly needs control rather than lots of range?", options: ["Ankle", "Knee", "Upper back"], answer: 1, explain: "Ankles, hips and upper back need range; knees need control."),
    ],
```


**Questions for the reviewer**

1. Is the “joint-by-joint” simplification (ankles, hips, upper back need range; knees, lower back, shoulder blades need control) acceptable teaching, given it is contested?
2. The example has a physio finding stiff ankles behind knee valgus. Does it imply self-diagnosis?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `body-basics`

- Class: **held-concept** (topic injury-anatomy) · concepts: injury-anatomy.bones-joints-and-tendons
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Hidden for the same reason as `am-joints`. Its text is split across `CampusContent.swift` (hook, example, sections) and `CampusQuiz.swift`.

Original text from the Swift sources (verbatim):

CampusContent.swift:46

```swift
    "body-basics": ("Muscles get strong fast. Tendons don't.", "That gap explains a lot of teenage sports injuries."),
```

CampusContent.swift:81

```swift
    "body-basics": "Noah, 14, grew 8 cm in a year and started feeling pain below his knee after jumping. He told his coach, eased off jumps for a few weeks, and kept playing through his growth spurt.",
    "pain": "Emma, a 16-year-old volleyball player, felt a sharp pain in her ankle after landing on a teammate's foot. She stopped, told her trainer, and missed one week instead of the season.",
```

Lesson — `CampusContent.swift:158`

```swift
            lesson("body-basics", "Your body in 3 minutes", 3, [
                ("Muscles pull, joints guide", "Muscles attach to bones through tendons and move you by pulling. Ligaments hold bones together at joints. Tendons and ligaments adapt more slowly than muscles, which is why big jumps in training load often hurt them first."),
                ("The big movers", "Glutes and hamstrings drive sprinting and jumping; quads absorb landings; calves and the Achilles tendon act like springs; the core transfers force between legs and arms; the shoulder's small rotator-cuff muscles keep throwing arms healthy."),
                ("Growth matters", "During growth spurts, bones can grow faster than muscles and tendons adapt, and growth plates are more vulnerable. Heel, knee and elbow pain in teenage athletes is common during these phases — don't ignore it."),
            ], ["Tendons adapt slower than muscles — build load gradually.", "Strong glutes, hamstrings and core protect you.", "Growth spurts are a time to be careful."]),
```

Quiz — `CampusQuiz.swift:100`

```swift
    "body-basics": [
        .match(prompt: "Match the body part to its job", pairs: [["Muscle", "Pulls to move bones"], ["Tendon", "Links muscle to bone"], ["Ligament", "Holds bones together"]]),
        .trueFalse(statement: "Tendons adapt faster than muscles.", answer: false,
                   explain: "Tendons adapt slower — that's why load should build gradually."),
        .choice(prompt: "Which muscles drive sprinting and jumping most?", options: ["Glutes and hamstrings", "Biceps", "Neck muscles"], answer: 0,
                explain: "Glutes and hamstrings are the engine of sprinting and jumping."),
        .choice(prompt: "During a growth spurt you should…", options: ["Train harder than ever", "Take heel and knee pain seriously", "Stop all sport"], answer: 1,
                explain: "Growth spurts make bones and growth plates more vulnerable."),
    ],
```


**Questions for the reviewer**

1. Is “Muscles get strong fast. Tendons don’t. That gap explains a lot of teenage sports injuries” accurate for adolescents?
2. The example (pain below the knee during a growth spurt, eased off jumps) — acceptable without naming a condition, and is the referral enough?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `rc-sick-return`

- Class: **hold** (topic sleep)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Topic sleep; held because illness and return-to-training advice is medical content. No current concept covers illness.

From `docs/CAMPUS-LEGACY-ARCHIVE.md` (verbatim):

- Class now: **unmapped**; topic `sleep`
- Decision: **hold**
- Why: Illness and return-to-training advice is medical content: hide until outside review. No concept in the 156 covers illness; a future held concept (e.g. "training when ill and coming back") would take it. Today it is shown (unmapped), so this is a change in what athletes see.
- Unique knowledge to carry:
  - Whole-body signs (fever, aches, chills, a racing heart, feeling wiped out) are the ones to take seriously; a mild cold in the head is different, but easy is still the word.
  - In a study of race runners, those with a whole-body illness were about 5 times as likely not to finish; when it started less than a day before, about 7 times (CampusFact: Gordon et al., SAFER, BJSM 2017).
  - Restart easy and shorter and build over a few days; after a fever, chest pain, trouble breathing or a racing heart, check with an athletic trainer or doctor before hard training.
  - Regularly sleeping under 7 hours goes with catching more colds.

#### Original text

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

**Questions for the reviewer**

1. Is the above-the-neck / below-the-neck rule an acceptable teaching tool for adolescents, given its weak evidence base?
2. Fact card: 4.9× (about 7× when the illness started less than a day before) as likely not to finish with a whole-body illness (Gordon et al., SAFER, BJSM 2017). Accurate, and fair to generalise from adult race runners?
3. Is the return guidance (easy and shorter for a few days; after fever, chest pain, trouble breathing or a racing heart, check with an athletic trainer or doctor before hard training) sufficient, e.g. regarding myocarditis risk after viral illness?
4. “Regularly sleeping under 7 hours goes with catching more colds”: is there a source, and is it fair for teenagers?
5. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
6. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

## Emergency and medical lines in lessons held in other packages

These lessons are reviewed in full by the dietitian or the substance / anti-doping reviewer. Please check only the lines below for clinical accuracy and referral wording (quoted verbatim, with the scenario steps that act on them).

### `su-marketing` — A supplement claim is not a recommendation (full copy in supplements-substances.md)

- Safety (route emergency): If something has already been taken and someone feels unwell, get medical help. Don’t try to work out the cause in Campus.
- Step `a`: A teammate offers you an unlabelled scoop before a match. “Everyone takes it.”
  0. “Take it: everyone does.” — unsafe / potentially_unsafe — “Everyone takes it” isn’t evidence, and you don’t know what’s in it.
  1. “Say no, and find out what it is, with qualified help if needed.” — best / appropriate — You can’t check the ingredients, dose or rules for an unlabelled scoop.
  2. “Take it, it says natural.” — unsafe / potentially_unsafe — “Natural” isn’t a safety test.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `sub-saying-no` — Saying no, and helping a friend (full copy in supplements-substances.md)

- Safety (route emergency): Call your local emergency number and follow the operator’s instructions. Get a responsible adult if one is around, and don’t leave the person alone.
- Step `a`: Your friend is embarrassed and asks you not to call anyone, but they seem severely unwell.
  0. “Keep the secret and let them sleep.” — unsafe / potentially_unsafe — Someone severely unwell can get worse while asleep, and nobody would notice. Their safety right now matters more than keeping it secret.
  1. “Get emergency help and stay with them.” — best / appropriate — The immediate safety need comes first. A calm conversation can come later.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `nu-heat-help` — Unwell in the heat: help first, questions later (full copy in nutrition.md)

- Safety (route emergency): If someone is confused, collapses or isn’t responding normally while exercising in the heat, call your local emergency number and get the athletic trainer or coach now. Stay with them.
- Step `a`: At a summer tournament, a teammate sits down, seems confused and doesn’t answer your question properly. What first?
  0. “Get the coach or athletic trainer and call for emergency help; stay with them.” — best / appropriate — Confusion in the heat is a warning sign of a medical emergency. Getting trained help fast is the job.
  1. “Ask how much water they drank today.” — unsafe / potentially_unsafe — That turns an emergency into a quiz, and a drink won’t fix confusion in the heat; trained help will. Their drinking can be discussed much later.
  2. “Let them rest alone in the changing room.” — unsafe / potentially_unsafe — Someone who is confused shouldn’t be left alone, and rest alone doesn’t bring help.
- Step `b`: Another day, you feel dizzy and very hot, but you’re thinking clearly. What helps?
  0. “Stop, get into shade, drink, and tell your coach or an adult how you feel.” — best / appropriate — You stop the heat building and make sure someone knows, in case it gets worse.
  1. “Push through to finish the drill.” — unsafe / potentially_unsafe — Pushing on while overheating can make it worse fast.
  2. “Stop and sit down somewhere quiet without telling anyone.” — unsafe / potentially_unsafe — Stopping is right. Alone and out of sight, though, nobody can help if you get worse, and overheating can make that hard to notice yourself. Tell someone first.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `hydration` — Hydration without a counter (full copy in nutrition.md)

- Safety (route emergency): If someone is confused, collapses or isn’t responding normally while training in the heat, it is an emergency: call your local emergency number and get the athletic trainer or coach now. A drink isn’t the treatment.
- Step `b`: A teammate challenges you to drink as much water as you can before a match to be fully hydrated. What do you do?
  0. “Decline; drink normally with your meals and to thirst.” — best / appropriate — Forcing down large amounts can be dangerous, and it doesn’t make you more ready.
  1. “Accept, since more water can’t hurt.” — unsafe / potentially_unsafe — Drinking far beyond thirst is a known cause of a dangerous drop in blood sodium.
- Step `c`: You keep getting headaches and feel dizzy after hot practices. What helps most?
  0. “Tell your athletic trainer or coach so they can look at it with you.” — best / appropriate — Something that keeps coming back deserves a proper look, and they can help with a plan for hot days.
  1. “Drink with your meals the day before and bring a bottle, and say nothing.” — more_info / inappropriate — Starting hydrated is a good idea, but someone should know if it keeps happening.
  2. “Push through; it’s just part of summer training.” — unsafe / potentially_unsafe — Symptoms that repeat in the heat aren’t something to train through.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `su-buffers` — Tingling and stomach aches aren’t proof (full copy in supplements-substances.md)

- Safety (route emergency): Severe stomach pain, repeated vomiting or feeling faint after taking any product needs medical help. Tell an adult straight away.
- Step `a`: A teammate says: “I feel the tingle, so it’s definitely working.” What do you say?
  0. ““The tingle is a side effect. Whether it helps depends on the task and was measured over weeks, not felt.”” — best / appropriate — You separated a sensation from a result.
  1. ““Then I should try it too.”” — unsafe / potentially_unsafe — A feeling in someone else is not evidence for you, and you haven’t asked anyone qualified.
  2. ““Supplements never do anything.”” — more_info / misconception — Too broad: some ingredients have measured effects in some tasks. The question is whether this one fits this situation.
- Step `b`: Your coach mentions bicarbonate for a championship next week. What’s the most useful response?
  0. “Ask whether a doctor or sports dietitian should be involved, and point out you’ve never tried it.” — best / appropriate — Something new before a big event, with known stomach effects, needs qualified advice, and new things belong in practice, not a final.
  1. “Look up an amount online and try it on the day.” — unsafe / potentially_unsafe — An unfamiliar product on competition day, with no qualified advice, is exactly the risk this lesson is about.
  2. “Say no politely and keep your normal routine.” — reasonable / reasonable_alternative — Always a fine choice. Asking why it was suggested can still teach you something.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `su-sarms` — “Research only” is not a safety label (full copy in supplements-substances.md)

- Safety (route emergency): If someone feels seriously unwell after taking a product, get medical help and take the packaging with you. Being honest about what was taken helps the people treating them.
- Step `a`: A gym friend sends you a link: “SARMs, research only, 20 % off with my code.” What do you do?
  0. “Don’t buy it, and if you’re curious about building muscle, ask a coach or a doctor what actually works for your age.” — best / appropriate — You avoid an unknown drug and keep the real goal.
  1. “Buy it because it says research, so it must be tested.” — unsafe / potentially_unsafe — “Research only” is a way of avoiding rules, not a test result.
  2. “Check the reviews on the shop page.” — more_info / inappropriate — Reviews on the seller’s own page can’t tell you what is in a bottle or whether it is safe.
- Step `b`: Your friend has already been using it and says they feel unwell and their skin looks yellowish. What now?
  0. “Tell them to see a doctor today and say exactly what they took; help them tell an adult.” — best / appropriate — Yellowing skin can be a sign of liver trouble and needs a doctor. Saying what was taken helps the doctor.
  1. “Tell them to stop and wait to see if it passes.” — unsafe / potentially_unsafe — Stopping is good, but possible liver signs need a medical check, not waiting.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `su-caffeine` — Caffeine borrows from tonight (full copy in supplements-substances.md)

- Safety (route emergency): Chest pain, a racing or irregular heartbeat that doesn’t settle, fainting or confusion after caffeine or any stimulant needs emergency help straight away.
- Step `a`: It’s 5 pm, practice is at 6, and you feel slow. A teammate offers an energy drink. What fits best?
  0. “Have a snack and water, and think about why you’re slow today: sleep, food or a long day.” — best / appropriate — It treats the likely cause without borrowing from tonight’s sleep.
  1. “Drink it: it’s only one can.” — unsafe / potentially_unsafe — Paediatric guidance advises young people against energy drinks, and late caffeine can cost sleep.
  2. “Skip practice.” — more_info / needs_more_information — Sometimes rest is right, especially if you feel ill. If you’re just slow, telling your coach is a better first step.
- Step `b`: After a pre-workout and a coffee, your heart is racing and you feel shaky. What now?
  0. “Stop training, sit down, tell your coach or an adult, and get medical help if it doesn’t settle or you feel chest pain or faint.” — best / appropriate — A racing heart with shakiness after stimulants needs attention, not pushing through.
  1. “Keep going: it will wear off.” — unsafe / potentially_unsafe — Training on through a racing heart can be dangerous.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `su-vitamins` — Iron and vitamin D: treat what is found (full copy in supplements-substances.md)

- Safety (route emergency): Feeling faint, short of breath at rest, a racing heart or chest pain needs medical help the same day. If a younger child may have swallowed iron tablets, call emergency services or poison control at once.
- Step `a`: You’ve felt tired at practice for three weeks. A teammate says: “It’s iron, just buy some.” What fits best?
  0. “Tell a parent and see a doctor, who can look at sleep, food, training and, if needed, a blood test.” — best / appropriate — Tiredness has many causes; a doctor can find out which one it is.
  1. “Buy iron and see if it helps.” — unsafe / potentially_unsafe — Iron without a measured need can cause harm and can hide the real cause.
  2. “Train harder to push through it.” — unsafe / potentially_unsafe — Lasting tiredness is a signal to check, not to override.
- Step `b`: Your doctor finds low iron and prescribes treatment. A coach suggests also adding an “energy” multivitamin. What do you do?
  0. “Ask your doctor before adding anything, and follow the treatment and the follow-up test.” — best / appropriate — Products can overlap or interact, and the follow-up shows whether treatment worked.
  1. “Add it: more can’t hurt.” — unsafe / potentially_unsafe — With iron and some vitamins, more can hurt.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `su-preworkout` — Pre-workouts: count the stimulants, not the scoops (full copy in supplements-substances.md)

- Safety (route emergency): Chest pain, a pounding or irregular heartbeat, fainting, severe headache or confusion after any pre-workout or stimulant needs emergency help straight away. Take the packaging with you.
- Step `a`: A friend offers a scoop of their pre-workout. You already had a coffee. What do you do?
  0. “Say no. You can’t tell what is in it or how it overlaps with the coffee.” — best / appropriate — Unknown amounts plus a stimulant you’ve already had is exactly the stacking problem.
  1. “Take half a scoop to be safe.” — unsafe / potentially_unsafe — Half of an unknown amount is still unknown, and it still stacks.
  2. “Read the label first, then decide.” — more_info / needs_more_information — Good instinct, but blends hide amounts and labels can be wrong; for a teenager it’s a conversation with a parent or doctor.
- Step `b`: Two of your products have different ingredient lists. One says guarana, the other green tea extract. What might still overlap?
  0. “Both can contain caffeine, so the stimulant adds up even though the names differ.” — best / appropriate — You looked for the job, not the word.
  1. “Nothing: the names are different.” — unsafe / potentially_unsafe — Different names can carry the same stimulant.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `sub-alcohol` — Alcohol and decisions (full copy in supplements-substances.md)

- Safety (route emergency): If someone can’t be woken, is breathing slowly or strangely, has a seizure or is vomiting while barely conscious, call your local emergency number now and stay with them. Getting help matters more than anyone getting into trouble.
- Step `a`: After a party, a teammate who has been drinking offers to drive you and two others home. He says he feels fine. What do you do?
  0. “Say no to the ride and arrange another: a parent, a taxi, a sober driver or staying over. Offer the same to the others.” — best / appropriate — Feeling fine isn’t the same as being able to drive. A safe ride protects everyone in the car and him too.
  1. “Go with him but ask him to drive slowly.” — unsafe / potentially_unsafe — Driving slower doesn’t fix blurred judgement or slow reactions.
  2. “Take his keys and drive yourself, even though you’ve had a drink too.” — unsafe / potentially_unsafe — Then two people are impaired, and one of them is driving.
- Step `c`: A friend has passed out and you can’t wake her. Her breathing looks slow. Someone says to let her sleep it off. What now?
  0. “Call emergency services now, stay with her, and roll her onto her side.” — best / appropriate — Someone who can’t be woken is an emergency; blood alcohol can still be rising.
  1. “Let her sleep and check in the morning.” — unsafe / potentially_unsafe — Unconscious is not asleep. Waiting can cost the time that matters.
  2. “Give her coffee and a cold shower.” — unsafe / potentially_unsafe — Neither lowers the alcohol already in her body, and a cold shower can chill someone who can’t protect herself. She needs emergency help.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `sub-cannabis` — Cannabis and coordination (full copy in supplements-substances.md)

- Safety (route emergency): If someone is very confused, has chest pain, a racing heart, is panicking badly or can’t be woken after using something, call your local emergency number. If you want to talk to someone about cannabis, Campus can show you support options.
- Step `b`: Later, he offers to drive you home. He used cannabis earlier and says he’s fine now. What do you do?
  0. “Say no and arrange another way home: a parent, a taxi, a sober driver or staying over.” — best / appropriate — Cannabis raises the risk of a crash, and feeling fine doesn’t show you’re unimpaired.
  1. “Go with him if he drives slowly.” — unsafe / potentially_unsafe — Driving slowly doesn’t fix slow reactions or poor judgement.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

### `dg-online-safety` — When online contact turns hostile (full copy in psychological-educational.md)

- Safety (route emergency): If you are in danger or someone threatens to hurt you, call emergency services now. For everything else, a trusted adult or “Need to talk to someone?” in the app can help.
- Step `a`: After a game, a group chat starts mocking a teammate, and someone adds you. What do you do?
  0. “Don’t join in, check on your teammate privately, and leave or report the chat if it continues.” — best / appropriate — It supports the person targeted without adding to the pile-on.
  1. “Stay quiet in the chat so you don’t become the next target.” — reasonable / reasonable_alternative — Staying out of it is understandable. A private message to your teammate still helps.
  2. “Add a joke so it feels less serious.” — unsafe / potentially_unsafe — Even a light joke adds to the pile-on, and your teammate sees it.
- Step `b`: Someone you don’t know messages you, says they scout players, asks you to keep the chat secret and to send photos.
  0. “Stop replying, block and report the account, and tell a trusted adult.” — best / appropriate — Asking for secrecy and photos is a warning sign. Telling someone is right, even if you already replied.
  1. “Send one photo so they leave you alone.” — unsafe / potentially_unsafe — Sending pictures usually leads to more pressure. It is never your fault, and help is there even after something was sent.

Question: are these lines clinically correct and is the referral wording sufficient for a 13-year-old? ☐ yes ☐ change — note:

## Scenario-audit questions for this reviewer

From `docs/CAMPUS-SCENARIO-AUDIT-3.1B.md` (2026-12-15, a model-assisted audit, explicitly **not** an expert review), quoted:

> 6. **`pain/a/2`** now reads unsafe with kind `misconception`. If the app shows the kind more prominently than the verdict, a reviewer may prefer `potentially_unsafe`; that means moving the register entry `mc.looks-normal-after-head-knock` to the retrieval block or dropping it.
>
> 7. **`ps-breathing/a/0`** feedback now says breath holds near water can be dangerous. A swimming coach or doctor should confirm the wording is enough without becoming a technique lesson.

`ps-breathing` (published, shown in the app) step `a`: Your teammate posts a video: hold your breath as long as you can before a race to “switch on”. What do you do?
  0. “Try it in the warm-up on race day.” — unsafe / potentially_unsafe — Breath holds can make people dizzy or faint, and in or near water that can be dangerous. Race day is also the worst time to test something new.
  1. “Stick with an easy, comfortable breath out, practised in training.” — best / appropriate — Comfortable breathing gives the same signal without the risk, and practising it first means you know how it feels.
  2. “Skip breathing techniques and use a cue word or a look at a spot instead.” — reasonable / reasonable_alternative — Completely fine. Breathing is one option, not a requirement.

`tr-growth-spurts` (published) step `b` — its feedback was rewritten in the audit so it no longer reads like a diagnosis: Now the bump just below your kneecap hurts after every practice. What changes?
  0. “Push through: it’s just growing pains.” — unsafe / potentially_unsafe — “Growing pains” is a guess, not a check. Pain that comes back after every practice goes to stop and get checked, not training through.
  1. “Tell the check-in and your coach, and get it checked.” — best / appropriate — Pain is a separate signal with its own route.

Your answers: 6 ☐ keep `misconception` ☐ change to `potentially_unsafe` — note: · 7 ☐ wording enough ☐ change — note: · growth-spurts feedback ☐ fine ☐ change — note:
