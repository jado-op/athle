# Outside review package: Nutrition

Prepared 2026-12-15 from the Campus content in `content/src/campus/` (ATHLE, iOS training and learning app). **Nothing in
this package has been reviewed by an outside expert.** Every lesson listed as held is hidden in the app until a real review
has happened and the owner records it.

## How to review

- **Reviewer asked for:** a registered sports dietitian (paediatric / adolescent experience preferred).
- **Readers:** athletes aged **13 and up** (no upper limit), mostly high-school and college. Assume a 13-year-old may read any
  lesson alone, without a coach or parent. The app is used in several countries and is machine-translated into German,
  Spanish, French, Portuguese (Brazil), Italian and Japanese.
- **Scope:** every held nutrition lesson (10), two old lessons held for their food lines (`sr-after-games`, `ts-relative-strength`) and the old nutrition lessons hidden until review. Heat illness emergency wording in `nu-heat-help` is also listed for the clinical reviewer; eating-disorder-adjacent wording in `nu-body-comments` for the psychology reviewer.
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
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.



## Contents

- Held lessons: `fuel-basics`, `nu-carbs`, `nu-protein`, `nu-fats`, `nu-pre-practice`, `recovery-eating`, `hydration`, `nu-heat-help`, `nu-game-day`, `nu-food-access`, `nu-body-comments`
- Old lessons hidden until review: `sr-after-games`, `ts-relative-strength`, `nu-electrolytes`, `nu-timing`, `nu-energy-availability`, `nu-growth`, `nu-hydration-check`, `nu-food-worries`

## Held lessons

### `fuel-basics` — Fuel is support, not a moral test

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 5 min · stage understand · age 13+ · revision 2 · replaces old lesson `fuel-basics` · safety tags: nutrition
- Change from the old lesson: Rewritten: food’s jobs without moral labels, under-fuelling and getting help.

**Why it is held**

- `nutrition.food-has-several-jobs`: held domain: nutrition
- `nutrition.energy-availability`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.food-has-several-jobs` — Food has several jobs. Objective: Explain fuel, repair and normal growth without sorting foods into moral categories. Transfer question: A teammate calls a familiar staple a bad food. What useful question replaces that label?
  - `obj.nutrition.food-has-several-jobs.jobs-not-morals` (explain): Explain that food provides fuel, building material for repair and energy for growing, without sorting foods into good and bad.
  - `obj.nutrition.food-has-several-jobs.questions-replace-labels` (apply): Replace a good-or-bad food label with practical questions: what the meal is for, what is coming up, and what is available and comfortable.
- Concept `nutrition.energy-availability` — Energy availability. Objective: Explain that growth and health need energy beyond the exercise itself. Transfer question: Does a stable body weight rule out under-fueling? Explain the limitation.
  - `obj.nutrition.energy-availability.energy-beyond-exercise` (explain): Explain that the body needs energy for everyday functions and for growing, not only for the exercise itself.
  - `obj.nutrition.energy-availability.limits-of-outward-signs` (identify_missing_info): Explain why a stable body weight or a few answers can’t rule out under-fuelling, and why ongoing worries go to a qualified professional.

**Lesson text (as authored)**

- *Opening:* Food supports living, learning, growing and training. It isn’t a score for how disciplined you’ve been.
- *Explanation — Questions instead of labels:* Calling a food good or bad hides the useful questions: what is this meal for, what is coming up today, what is available, and what feels comfortable around training? The same sandwich can be a sensible choice before a long practice and an ordinary lunch on a rest day. Nothing on this page is a meal plan or a target, and nothing here asks you to count or log what you eat.
- *Example — Two labels:* A teammate calls a familiar lunch “bad” because it has carbohydrate in it. Another says protein is the only nutrient that matters. Both remove the context. A useful conversation asks what the athlete needs, what food is available, and what’s comfortable and practical around training.
- *Evidence (guidance) — Food has several jobs:* Carbohydrate gives fuel, protein helps repair and other body functions, and fats and vitamins and minerals have important jobs too. Enough energy and a varied pattern matter more than turning every food into a performance claim. This is education, not a meal plan: culture, allergies, budget, medical conditions and what food you can get all change what fits. — Plain line: “” — Claims: `fuel-supports-training`
- *Visual — What food does:* A teaching map: no ratings, portions or meal plans. Alt text: Four jobs of food: growing, moving and training, repair, everyday life and learning.
- *Evidence (guidance) — Running low:* Your body also needs energy for everyday functions and for growing. Too little energy for too long can harm health and performance, but an app can’t diagnose that or work it out from a few answers. Ongoing worries about energy, eating or body changes deserve a conversation with a qualified professional and, if you’re young, a trusted adult. — Plain line: “” — Claims: `reds-low-energy`
- *Retrieval:* Why does “performance, never dieting” change the questions this lesson asks? → It asks what helps you train, grow and recover, not how to eat less or look different.
- *Reflection (optional, never saved):* Is there a practical barrier to getting food around your schedule that an adult, coach or school could help with? Nothing you think here is saved or sent.
- *Closing:* Needing fuel is part of being human, not something training has to earn.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: Before a long event day, nobody has checked whether food will be available. What’s the most useful next step?
  0. “Start a calorie target.” — unsafe / potentially_unsafe — A number doesn’t answer the real question, whether there will be food, and a target to hit can turn eating into a test and leave you short on a long day.
  1. “Buy a promoted powder.” — more_info / inappropriate — It doesn’t answer the question, and it isn’t needed.
  2. “Ask about food there, and bring familiar options that suit you, with help if needed.” — best / appropriate — It solves the practical problem. It isn’t a universal menu: allergies or a medical condition may need individual advice.

**Factual claims and sources**

#### Claim `fuel-supports-training`

- **Statement:** Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** No meal plans or targets come from this
- **Source E019:** Thomas, Erdman & Burke (2016). *Nutrition and athletic performance*. DOI 10.1249/MSS.0000000000000852. PMID 26891166. <https://pubmed.ncbi.nlm.nih.gov/26891166/>
  - Kind / design: guidance · Joint position statement
  - Population: Athletes.
  - Finding (as recorded): Fuel, fluids and nutrients support training and recovery; practical nutrition is individual.
  - Limitation (as recorded): Read with the newer REDs guidance; no meal plans come from it in the app.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `reds-low-energy`

- **Statement:** Problematic low energy availability can harm health and performance; diagnosing it is a clinician’s job.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** The app does not screen for or diagnose REDs
- **Source E020:** Mountjoy et al. (2023). *IOC consensus statement on REDs*. DOI 10.1136/bjsports-2023-106994. <https://bjsm.bmj.com/content/57/17/1073>
  - Kind / design: guidance · Consensus with literature synthesis
  - Population: Research since 2018: about 178 studies with 23,822 participants, about 80 % female.
  - Counts: the research reviewed since 2018 (approximate)
  - Finding (as recorded): Problematic low energy availability can harm health and performance; diagnosis is clinical.
  - Limitation (as recorded): The make-up of the research is not how common REDs is; the app does not screen for it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Does replacing “good/bad food” labels with the lesson’s questions (what is the meal for, what is coming up, what is available, what is comfortable) fit current sports-dietetics practice for 13–17-year-olds?
2. The lesson mentions low energy availability via the claim `reds-low-energy` but never names RED-S symptoms. Is that the right depth for a teenage reader, or should it name warning signs and who to see?
3. Scenario choice `fuel-basics/a/0` (a calorie target) is labelled unsafe / potentially_unsafe. Is that label right for this age group (see the scenario-audit question at the end)?
4. Claim `fuel-supports-training`: is “Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
5. Claim `reds-low-energy`: is “Problematic low energy availability can harm health and performance; diagnosing it is a clinician’s job.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
6. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-carbs` — Carbohydrate is working fuel

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage understand · age 13+ · revision 2 · replaces old lesson `nu-carbs` · safety tags: nutrition
- Change from the old lesson: Rewritten around context: what a long tournament day and a short technical practice ask of fuel. Kept that carbohydrate fuels hard training and that cutting it leaves practices flat; removed “bigger portion” rules; added sourced evidence on carbohydrate availability.

**Why it is held**

- `nutrition.carbohydrate-is-working-fuel`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.carbohydrate-is-working-fuel` — Carbohydrate is working fuel. Objective: Connect carbohydrate availability to demanding activity without prescribing grams. Transfer question: Compare a long tournament day with a short technical practice: what context matters?
  - `obj.nutrition.carbohydrate-is-working-fuel.fuel-for-hard-work` (explain): Explain why sprints, repeated jumps and long hard sessions draw on stored carbohydrate, and how running low often feels.
  - `obj.nutrition.carbohydrate-is-working-fuel.cutting-is-not-a-default` (identify_misconception): Recognise why cutting carbohydrate while training hard and growing isn’t a sensible default, and who can answer a real question.
  - `obj.nutrition.carbohydrate-is-working-fuel.fuel-follows-the-day` (compare): Compare what a long tournament day and a short technical practice ask of fuel, using length, intensity, the next effort and chances to eat.

**Lesson text (as authored)**

- *Opening:* Carbohydrate is often talked about as if it were a problem. For an athlete it is mostly working fuel: the fuel that hard, fast and long efforts lean on.
- *Explanation — What it does:* Your body stores carbohydrate in the muscles and the liver, and your brain runs on it too. Sprints, repeated jumps, hard conditioning and long, intense practices draw on it heavily. When the stores run low, athletes often describe feeling flat, heavy and slow to react. It comes in many everyday foods: rice, bread, pasta, potatoes, oats, tortillas, noodles, fruit, milk, yoghurt and beans. No single one of them is required, and none of them is a bad food.
- *Explanation — Context, not a number:* The same athlete needs different amounts of fuel on different days. A long tournament day or two sessions in one day draw much more than a short technical practice or a rest day. So the useful questions are about the day: how long and how hard, how soon the next effort comes, and when you will actually get a chance to eat. You don’t need to count anything. ATHLE never sets carbohydrate amounts; a sports dietitian can, if you have a real reason to need one.
- *Evidence (guidance) — What sports nutrition research says:* A review on carbohydrate for training and competition describes it as availability: whether what an athlete has eaten, and when, keeps enough fuel there for the session. Eating carbohydrate in the hours before, during long events and when refuelling between sessions raises it, and that matters most in competition and high-intensity training. In sustained hard sport lasting about an hour, even small amounts helped performance. The review is about athletes in general and is written for professionals who set individual plans, not as amounts for a teenager to copy. — Plain line: “Hard and long efforts run on carbohydrate. How much matters depends on the day.” — Claims: `carb-availability`, `carb-scaled-to-event`
- *Evidence (guidance) — Individual by design:* A joint position statement on nutrition for athletes says enough energy, fluids and a range of nutrients support training and recovery, and that practical nutrition is individual. That is why this lesson gives you questions, not amounts. — Plain line: “Fuel helps training; what fits you is individual.” — Claims: `fuel-supports-training`
- *Visual — Same athlete, different fuel days:* A teaching model: context to think about, not amounts. Alt text: Two columns. Days that draw more fuel: a long tournament day, two sessions in one day, hard conditioning or a long run. Days that draw less: a short technical practice, a rest day, easy mobility. Below both: the questions are how long, how hard, how soon the next effort, and when can I eat.
- *Example — Two made-up athletes:* Daniel, 16, cut out bread, rice and pasta after a video said carbohydrate makes you slow. Within a week his practices felt flat and his legs heavy on sprints. He talked to his athletic trainer and went back to his family’s usual meals; his energy at practice came back. Lina, 15, plays volleyball. On a tournament Saturday with five matches she packs familiar food for the gaps. On a one-hour technical practice midweek she just eats her normal meals. Same athlete, different days, no counting.
- *Retrieval:* Compare a long tournament day with a short technical practice: what context matters? → How long and how hard each day is, how soon the next effort comes, and when you can actually eat. A long tournament day draws much more fuel and needs food planned for the gaps; a short technical practice usually needs nothing beyond normal meals. (misconception addressed: “Carbohydrate makes athletes slow.”)
- *Reflection (optional, never saved):* On your hardest training day of the week, is there a long stretch without a chance to eat? What could make that easier?
- *Closing:* Carbohydrate isn’t a reward or a risk. It is what hard work runs on.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A video says athletes should cut carbohydrate to get lean. You have hard practice five days a week. What is most useful?
  0. “Keep your usual meals with their carbohydrate, and ask a sports dietitian if you have a real question.” — best / appropriate — Carbohydrate is the main fuel for the hard work you are doing, and a qualified person can answer a real question for you.
  1. “Cut bread, rice and pasta for a few weeks and see what happens.” — unsafe / potentially_unsafe — Removing a main fuel while training hard and growing often leaves athletes flat, and getting leaner isn’t a goal ATHLE helps with.
  2. “Cut it only on rest days and count it carefully.” — more_info / inappropriate — Counting turns food into a test, and rest days still pay for growing and recovering. The question isn’t worth the worry.
- Step `b`: Compare a long tournament day with a short technical practice. What context matters most?
  0. “How long and hard the day is, how soon the next effort comes, and when you can eat.” — best / appropriate — That is the whole lesson: fuel follows the day.
  1. “Nothing; every day should be the same.” — more_info / misconception — Regular meals are a good base, but a long tournament day draws far more fuel than a short drill session.
  2. “Only the carbohydrate number on food labels.” — more_info / inappropriate — Labels don’t know your schedule. The day decides what helps.

**Factual claims and sources**

#### Claim `carb-availability`

- **Statement:** Whether carbohydrate fuel runs short depends on how much and when an athlete eats around exercise; eating it in the hours before, during long events and when refuelling between sessions matters most for competition and high-intensity training.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes in training and competition.
- **Limitations (as written):** For practitioners setting individual plans; No amounts come from it in the app
- **The app must not read it as:** no_personal_prediction
- **Source E104:** Burke LM, Hawley JA, Wong SH, Jeukendrup AE (2011). *Carbohydrates for training and competition*. DOI 10.1080/02640414.2011.585473. PMID 21660838. <https://pubmed.ncbi.nlm.nih.gov/21660838/>
  - Kind / design: review · Narrative review with practical recommendations
  - Population: Athletes in training and competition; teenagers are not singled out.
  - Finding (as recorded): Carbohydrate intake is judged by whether total daily intake and its timing around exercise keep enough carbohydrate available for the muscles and brain. Availability is raised by eating carbohydrate in the hours or days before a session, during exercise, and when refuelling between sessions; this matters most in competition and high-intensity training. Intake during exercise should be scaled to the event: in sustained high-intensity sport lasting about an hour, small amounts (even a mouth rinse) helped performance. In real life athletes train with varying carbohydrate availability.
  - Limitation (as recorded): Written about athletes in general for practitioners who set individual plans; the app takes no amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `carb-scaled-to-event`

- **Statement:** Carbohydrate during exercise should be scaled to the event; in sustained high-intensity sport lasting about an hour, even small amounts helped performance.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes in training and competition.
- **Limitations (as written):** Depends on the event and the athlete
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E104:** Burke LM, Hawley JA, Wong SH, Jeukendrup AE (2011). *Carbohydrates for training and competition*. DOI 10.1080/02640414.2011.585473. PMID 21660838. <https://pubmed.ncbi.nlm.nih.gov/21660838/>
  - Kind / design: review · Narrative review with practical recommendations
  - Population: Athletes in training and competition; teenagers are not singled out.
  - Finding (as recorded): Carbohydrate intake is judged by whether total daily intake and its timing around exercise keep enough carbohydrate available for the muscles and brain. Availability is raised by eating carbohydrate in the hours or days before a session, during exercise, and when refuelling between sessions; this matters most in competition and high-intensity training. Intake during exercise should be scaled to the event: in sustained high-intensity sport lasting about an hour, small amounts (even a mouth rinse) helped performance. In real life athletes train with varying carbohydrate availability.
  - Limitation (as recorded): Written about athletes in general for practitioners who set individual plans; the app takes no amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `fuel-supports-training`

- **Statement:** Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** No meal plans or targets come from this
- **Source E019:** Thomas, Erdman & Burke (2016). *Nutrition and athletic performance*. DOI 10.1249/MSS.0000000000000852. PMID 26891166. <https://pubmed.ncbi.nlm.nih.gov/26891166/>
  - Kind / design: guidance · Joint position statement
  - Population: Athletes.
  - Finding (as recorded): Fuel, fluids and nutrients support training and recovery; practical nutrition is individual.
  - Limitation (as recorded): Read with the newer REDs guidance; no meal plans come from it in the app.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Is “stores carbohydrate in the muscles and the liver, and your brain runs on it too” accurate enough without saying the brain also uses other fuels?
2. The claims `carb-availability` and `carb-scaled-to-event` come from a 2011 review (Burke et al.). Is there a newer consensus (e.g. IOC 2018, ACSM/AND/DC 2016 position stand) that should be cited instead or as well?
3. Is it correct and sufficient to send a teenager who saw “cut carbs to get lean” advice to a dietitian, without giving any amount?
4. Claim `carb-availability`: is “Whether carbohydrate fuel runs short depends on how much and when an athlete eats around exercise; eating it in the hours before, during long events and when refuelling between sessions matters most for competition and high-intensity training.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes in training and competition.)? Is the cited source still the best one?
5. Claim `carb-scaled-to-event`: is “Carbohydrate during exercise should be scaled to the event; in sustained high-intensity sport lasting about an hour, even small amounts helped performance.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes in training and competition.)? Is the cited source still the best one?
6. Claim `fuel-supports-training`: is “Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-protein` — Protein without obsession

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage compare · age 13+ · revision 2 · replaces old lesson `nu-protein` · safety tags: nutrition
- Change from the old lesson: Rewritten to put training first and protein second. Kept repair, growth and spreading protein over regular meals; removed the palm-sized portion rule; added adult evidence on what extra protein adds and a protein marketing scenario.

**Why it is held**

- `nutrition.protein-without-obsession`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.protein-without-obsession` — Protein without obsession. Objective: Explain repair and adaptation while challenging the idea that every food needs added protein. Transfer question: An influencer says protein alone builds strength. What is missing?
  - `obj.nutrition.protein-without-obsession.protein-is-one-part` (identify_misconception): Correct the claim that protein alone builds strength by naming the training, enough total food, sleep and time it depends on.
  - `obj.nutrition.protein-without-obsession.many-sources` (apply): Name everyday foods, plant foods included, that bring protein, and when a doctor or sports dietitian is the right person to check.
  - `obj.nutrition.protein-without-obsession.read-protein-trials` (interpret_evidence): Say what a review of protein-supplement trials in adults found, and why its small average effect sits on top of what training did.

**Lesson text (as authored)**

- *Opening:* Protein bars, protein cereal, protein water. Marketing makes it look as if every food needs extra protein before it counts. Your body has a simpler job for it.
- *Explanation — What protein does:* After training, your body repairs muscle and adapts so the next session feels a little easier. Protein supplies the building material for that, and for growing, which teenagers are doing a lot of. The signal to adapt comes from the training itself. Protein is in many everyday foods: eggs, milk, yoghurt, cheese, beans, lentils, tofu, fish, meat, nuts and seeds. Having some in your usual meals through the day, rather than almost none until dinner, is an easy habit, not a rule.
- *Explanation — What protein alone is missing:* Protein doesn’t build strength by itself. Strength comes from training that challenges you, enough total food to pay for training and growing, sleep, and time. If the total isn’t enough, the body uses more of the protein for energy instead of repair. That is why a shake can’t make up for skipped meals, and why a bar labelled high protein isn’t automatically a better food.
- *Evidence (empirical) — What extra protein added in studies:* A meta-analysis of 49 studies with 1,863 healthy adults doing resistance training found that protein supplements added a small amount of fat-free mass and a little one-rep-max strength on average, on top of what the training did. Training was always there; the supplement added a little to it. These are adult group averages, not a dose for teenagers, and fat-free mass is not all muscle. — Plain line: “Training does most of the work. Extra protein added a little, on average, in adults.” — Claims: `protein-ffm`, `protein-1rm`
- *Example — A made-up athlete:* Nora, 15, saw a fitness influencer and started drinking a protein shake after every practice, while still skipping breakfast because mornings were rushed. She felt tired in afternoon practices. Her coach asked what her day looked like and suggested talking to the school’s athletic trainer. Nora went back to eating breakfast, yoghurt and toast on the way to school, and stopped buying the powder. Her afternoon practices felt better; the change was the meal she had been missing.
- *Explanation — When to ask someone:* If you don’t eat meat or dairy, have an allergy, or simply eat little, a doctor or a registered sports dietitian can check whether your meals cover what you need. That is a better answer than guessing from adverts. Supplements, including protein powders, have their own risks; the supplements lessons go into those.
- *Retrieval:* An influencer says protein alone builds strength. What is missing? → Training that challenges you, enough total food, sleep and time. Protein supports repair, but in studies of adults extra protein only added a little on top of what training did. (misconception addressed: “More protein always means more muscle.”)
- *Reflection (optional, never saved):* Where did your ideas about protein come from: a coach, family, a video, an advert? Which of those sources was selling something?
- *Closing:* Protein is part of the meal, not the point of it. Training does the building.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: An influencer says protein alone builds strength and you should add powder to everything. What is missing from that claim?
  0. “The training itself, enough total food, sleep and time. Protein supports those; it doesn’t replace them.” — best / appropriate — Strength is built by training and paid for by enough food and rest. Protein is one part of it.
  1. “Nothing; replace a meal with a shake to get more protein.” — unsafe / potentially_unsafe — A shake can’t replace the fuel, fats, fibre and energy of a meal, and skipping meals works against training and growing.
  2. “Buy the powder just to be safe.” — more_info / misconception — Regular, varied meals usually include protein. If you are unsure, a sports dietitian can check, and powders carry their own risks.
- Step `b`: You’re vegetarian and a teammate says you can’t get strong without meat. What is a good answer?
  0. “Beans, lentils, tofu, dairy, eggs and nuts all bring protein; if I’m unsure, I can ask a sports dietitian.” — best / appropriate — Plenty of foods bring protein, and a qualified person can check your meals if you want.
  1. “Accept you’ll be weaker and skip strength training.” — more_info / misconception — Training is what builds strength, and it works for vegetarian athletes too.

**Factual claims and sources**

#### Claim `protein-ffm`

- **Statement:** In healthy adults doing resistance training, protein supplements added a small amount of fat-free mass on average.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Healthy adults doing resistance training.
- **Outcome / comparator:** Fat-free mass vs Resistance training without the supplement
- **Number:** meanDifference = 0.3 (95 % confidence interval 0.09 to 0.52)
- **Sample:** studies 49, totalParticipants 1863, outcomeParticipantsMissing not_extracted
- **Limitations (as written):** Adult averages; Fat-free mass is not all muscle; Not a youth dose
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E021:** Morton et al. (2018). *Protein supplementation with resistance training*. DOI 10.1136/bjsports-2017-097608. PMID 28698222. <https://pubmed.ncbi.nlm.nih.gov/28698222/>
  - Kind / design: meta_analysis · Systematic review, meta-analysis and meta-regression
  - Population: Healthy adults doing resistance training.
  - Counts: whole review: 49 studies, 1,863 adults (outcome subsets not extracted)
  - Finding (as recorded): Extra fat-free mass 0.30 kg (95 % CI 0.09–0.52); extra 1RM strength 2.49 kg (0.64–4.33).
  - Limitation (as recorded): Adult group averages; not a youth dose and not 0.30 kg of pure muscle.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `protein-1rm`

- **Statement:** In the same adults, protein supplements added a little to one-rep-max strength on average.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Healthy adults doing resistance training.
- **Outcome / comparator:** One-rep-max strength vs Resistance training without the supplement
- **Number:** meanDifference = 2.49 (95 % confidence interval 0.64 to 4.33)
- **Sample:** studies 49, totalParticipants 1863, outcomeParticipantsMissing not_extracted
- **Limitations (as written):** Adult averages; Not a youth dose
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E021:** Morton et al. (2018). *Protein supplementation with resistance training*. DOI 10.1136/bjsports-2017-097608. PMID 28698222. <https://pubmed.ncbi.nlm.nih.gov/28698222/>
  - Kind / design: meta_analysis · Systematic review, meta-analysis and meta-regression
  - Population: Healthy adults doing resistance training.
  - Counts: whole review: 49 studies, 1,863 adults (outcome subsets not extracted)
  - Finding (as recorded): Extra fat-free mass 0.30 kg (95 % CI 0.09–0.52); extra 1RM strength 2.49 kg (0.64–4.33).
  - Limitation (as recorded): Adult group averages; not a youth dose and not 0.30 kg of pure muscle.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. The lesson’s protein claims (`protein-ffm`, `protein-1rm`) are from adults doing resistance training. Is it acceptable to use them in a teenage lesson with the population stated, or should they be removed?
2. Is “if the total isn’t enough, the body uses more of the protein for energy instead of repair” an acceptable simplification?
3. Is the referral line for athletes who don’t eat meat or dairy, have an allergy or eat little complete (e.g. should it mention a paediatrician)?
4. Claim `protein-ffm`: is “In healthy adults doing resistance training, protein supplements added a small amount of fat-free mass on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
5. Claim `protein-1rm`: is “In the same adults, protein supplements added a little to one-rep-max strength on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
6. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-fats` — Fat and variety belong on the plate

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 5 min · stage understand · age 13+ · revision 2 · replaces old lesson `nu-fats` · safety tags: nutrition
- Change from the old lesson: Rewritten around variety and why cutting a whole nutrient group isn’t a sensible default. Kept fat’s jobs, everyday sources and keeping big fatty meals away from right before training; added WHO guidance on variety and on unsaturated fat.

**Why it is held**

- `nutrition.dietary-fat-and-variety`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.dietary-fat-and-variety` — Dietary fat and variety. Objective: Recognize that a balanced food pattern includes fats and diverse foods. Transfer question: Why is removing a whole nutrient group not a sensible default?
  - `obj.nutrition.dietary-fat-and-variety.jobs-and-timing` (explain): Explain the jobs fat does in the body, and why a heavy, fatty meal right before training is a timing question rather than a reason to remove fat.
  - `obj.nutrition.dietary-fat-and-variety.no-group-removal` (explain): Explain why removing a whole nutrient group isn’t a sensible default, and why a real reason such as an allergy is planned with qualified people.

**Lesson text (as authored)**

- *Opening:* Fat has been called the enemy, then a superfood, then the enemy again. For a growing athlete the steadier idea is variety: fat is one of the things a normal, varied way of eating includes.
- *Explanation — What fat does:* Fat gives energy for daily life and longer, easier efforts. It is part of every cell in your body and helps you absorb vitamins A, D, E and K. It also makes meals filling, which helps busy athletes eat enough overall. It comes in nuts, seeds, olive and other plant oils, avocado, fish, eggs, milk and cheese, and in the way your family cooks.
- *Explanation — A timing question, not a cutting question:* Fat digests slowly, so a very fatty meal right before training can sit heavy in your stomach. That is a reason to think about when, not a reason to remove fat. Earlier in the day or after practice, the same meal is fine.
- *Explanation — Why removing a whole group isn’t a default:* Cutting a whole nutrient group narrows what you eat, makes it harder to eat enough for training and growing, and often removes the dishes of your family or culture. When there is a real reason to avoid something, such as an allergy, a medical condition or your faith, it is planned with the right people so that what is left still covers your needs.
- *Evidence (guidance) — What public health guidance says:* The World Health Organization’s healthy diet guidance, written for the general population rather than athletes, puts adequacy, balance, moderation and diversity at the core of a healthy diet, and says its exact make-up varies with the person, cultural context, locally available foods and dietary customs. It says unsaturated fat, as in fish, avocado, nuts and plant oils such as olive or sunflower oil, is preferable to saturated fat. That is a preference within variety, not a reason to remove fat. — Plain line: “Healthy eating is varied, fits your culture, and includes fat.” — Claims: `diet-variety`, `unsaturated-fat`
- *Evidence (guidance) — Why enough matters:* Too little energy for too long can harm health and performance, and only a clinician can say whether that is happening to someone. — Plain line: “Eating too little for your training can harm you.” — Claims: `reds-low-energy`
- *Example — A made-up athlete:* Tom, 17, read that fat slows you down and stopped eating anything with oil, nuts or cheese. He was hungry all the time and faded in late practices. His athletic trainer suggested a talk with a sports dietitian. Tom went back to his family’s cooking and kept a handful of nuts in his bag for long school days, and kept heavy meals away from the hour before practice. His energy evened out.
- *Retrieval:* Why is removing a whole nutrient group not a sensible default? → Each group has jobs, a varied pattern makes it easier to eat enough for training and growing, and cutting a group often takes away family and cultural foods. Real reasons to avoid a food are planned with a qualified person. (misconception addressed: “Fat in food makes you slow.”)
- *Reflection (optional, never saved):* Which dishes from your family or culture would a “cut this group” rule take away? What would you lose besides the nutrient?
- *Closing:* Variety isn’t a compromise. It is the plan.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate says cutting out all fat makes you faster. What is a sensible default?
  0. “Keep a varied way of eating that includes fats, and keep big fatty meals away from right before training.” — best / appropriate — You keep what fat does for you and solve the real issue, which is timing.
  1. “Remove fat completely for a month.” — unsafe / potentially_unsafe — Removing a whole group makes eating enough harder and takes away foods your body uses.
  2. “Cut only the foods with fat you like most.” — more_info / inappropriate — It still turns food into a test without a reason. Variety, not cutting, is the default.
- Step `b`: You have a nut allergy and worry you are missing out on good fats. What helps?
  0. “Other foods bring fat too, like fish, eggs, dairy and plant oils that are safe for me; my doctor or a dietitian can help plan around the allergy.” — best / appropriate — Variety without the allergen, planned with someone qualified.
  1. “Try a little nut butter to see whether the allergy is still there.” — unsafe / potentially_unsafe — Testing an allergy yourself can bring on a serious reaction. Whether it has changed is a question for your doctor.
  2. “Stop thinking about fat and eat a varied range of foods that are safe for you.” — reasonable / reasonable_alternative — Often enough. A doctor or dietitian can confirm if you want to be sure.

**Factual claims and sources**

#### Claim `diet-variety`

- **Statement:** Adequacy, balance, moderation and diversity are the core of a healthy diet, and its exact make-up varies with the person, cultural context, locally available foods and dietary customs.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** The general population.
- **Limitations (as written):** Not sports-specific
- **Source E110:** World Health Organization (2026). *Healthy diet (fact sheet)*. <https://www.who.int/news-room/fact-sheets/detail/healthy-diet>
  - Kind / design: guidance · Public health fact sheet
  - Population: The general population, not athletes specifically.
  - Finding (as recorded): Adequacy, balance, moderation and diversity are the core principles of any healthy diet; its exact make-up varies with individual characteristics, cultural context, locally available foods and dietary customs. Unsaturated fat (in fish, avocado, nuts and plant oils such as sunflower, soybean, canola and olive) is preferable to saturated fat.
  - Limitation (as recorded): General public-health guidance, not sports nutrition; the app takes no amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `unsaturated-fat`

- **Statement:** Unsaturated fat, as in fish, avocado, nuts and plant oils such as olive or sunflower oil, is preferable to saturated fat.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** The general population.
- **Limitations (as written):** Not sports-specific; A preference within a varied diet, not a reason to remove fat
- **Source E110:** World Health Organization (2026). *Healthy diet (fact sheet)*. <https://www.who.int/news-room/fact-sheets/detail/healthy-diet>
  - Kind / design: guidance · Public health fact sheet
  - Population: The general population, not athletes specifically.
  - Finding (as recorded): Adequacy, balance, moderation and diversity are the core principles of any healthy diet; its exact make-up varies with individual characteristics, cultural context, locally available foods and dietary customs. Unsaturated fat (in fish, avocado, nuts and plant oils such as sunflower, soybean, canola and olive) is preferable to saturated fat.
  - Limitation (as recorded): General public-health guidance, not sports nutrition; the app takes no amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `reds-low-energy`

- **Statement:** Problematic low energy availability can harm health and performance; diagnosing it is a clinician’s job.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** The app does not screen for or diagnose REDs
- **Source E020:** Mountjoy et al. (2023). *IOC consensus statement on REDs*. DOI 10.1136/bjsports-2023-106994. <https://bjsm.bmj.com/content/57/17/1073>
  - Kind / design: guidance · Consensus with literature synthesis
  - Population: Research since 2018: about 178 studies with 23,822 participants, about 80 % female.
  - Counts: the research reviewed since 2018 (approximate)
  - Finding (as recorded): Problematic low energy availability can harm health and performance; diagnosis is clinical.
  - Limitation (as recorded): The make-up of the research is not how common REDs is; the app does not screen for it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Is it appropriate to cite WHO healthy-diet guidance (`diet-variety`, `unsaturated-fat`) for athletes, given the stated limitation that it is not sports-specific?
2. Is the timing advice (a very fatty meal right before training can sit heavy) accurate without giving a time window?
3. Does the line about cutting a whole nutrient group protect against restriction without dismissing real medical diets?
4. Claim `diet-variety`: is “Adequacy, balance, moderation and diversity are the core of a healthy diet, and its exact make-up varies with the person, cultural context, locally available foods and dietary customs.” accurate and fairly worded for readers aged 13–17 (the study population is: The general population.)? Is the cited source still the best one?
5. Claim `unsaturated-fat`: is “Unsaturated fat, as in fish, avocado, nuts and plant oils such as olive or sunflower oil, is preferable to saturated fat.” accurate and fairly worded for readers aged 13–17 (the study population is: The general population.)? Is the cited source still the best one?
6. Claim `reds-low-energy`: is “Problematic low energy availability can harm health and performance; diagnosing it is a clinician’s job.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-pre-practice` — Before practice: familiar, comfortable, possible

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage apply · age 13+ · revision 2 · replaces old lesson `nu-pre-practice` · safety tags: nutrition
- Change from the old lesson: Rewritten around four considerations: timing, comfort, access and familiarity. Kept not training on empty, easy snacks closer to practice and nothing new on competition day; removed the fixed hour windows; added evidence on stomach complaints and practising food in training.

**Why it is held**

- `nutrition.before-practice`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.before-practice` — Before practice. Objective: Discuss familiarity, comfort, timing and practical access as considerations. Transfer question: A new food before a final is marketed as optimal. What uncertainty would you avoid?
  - `obj.nutrition.before-practice.familiar-comfortable-possible` (apply): Plan food before practice around what sits well, how long since you last ate and what is actually available between school and training.
  - `obj.nutrition.before-practice.nothing-new-on-the-day` (evaluate_decision): Judge why an untried food or drink marketed as optimal belongs at an ordinary practice rather than before a final.

**Lesson text (as authored)**

- *Opening:* Practice after a long school day with nothing since lunch is training with the fuel light on. What helps before practice is less about a perfect food and more about four questions.
- *Explanation — Four questions:* How long has it been since I last ate? What sits well in my stomach when I run, jump or get hit? What can I actually get between my last class and practice? Have I had this before training? The answers are different for everyone, and they change with your timetable, your sport and how nervous you are.
- *Explanation — Timing, as a rule of thumb:* Many athletes find a normal meal a few hours before practice comfortable, and if it has been a while, something small and easy closer to the start: fruit, toast, a yoghurt, a cereal bar, a rice cake or whatever your stomach knows. Very fatty, very high-fibre or spicy food right before can sit heavy for some people. This is a rule of thumb, not a rule; your stomach is the judge.
- *Visual — Before practice: four questions:* An example of useful questions, a teaching model: no menu and no fixed times. Alt text: Four columns. Timing: how long since I last ate. Comfort: what sits well when I run and jump. Access: what can I get between class and practice. Familiarity: have I had this before training.
- *Evidence (empirical) — Stomach trouble is common, and practice helps:* A review of stomach and gut problems during exercise reports that studies suggest 30–50 % of athletes have such complaints, especially in endurance sport, and that most are mild. The authors say practising nutrition in training and choosing food well can reduce the risk, while evidence for special products is still lacking. The range comes from many different studies and is not a prediction for you. — Plain line: “Stomach trouble during exercise is common. Try food out in training, not on the big day.” — Claims: `gi-common`, `gi-practice-in-training`
- *Explanation — Nothing new on the big day:* A new drink or bar before a final may be marketed as optimal, but nobody can tell you how your stomach will react to it while you are nervous and working hard. Familiar food removes that uncertainty. If you are curious about something new, try it before an ordinary practice first.
- *Example — A made-up athlete:* Sophie, 15, has lunch at 11:30 and practice at 4 p.m. She kept feeling dizzy halfway through. She asked her coach whether she could keep a banana and a yoghurt drink in the team fridge and have them after her last class. The dizziness stopped. She didn’t need a special product; she needed food she could get at the right time.
- *Safety (route: support):* If you feel dizzy, faint or unwell during practice, stop and tell your coach or athletic trainer. If it keeps happening, see a doctor.
- *Retrieval:* A new food before a final is marketed as optimal. What uncertainty would you avoid? → How your stomach and body react to it under effort and nerves. Nobody can promise optimal for you; familiar food removes that uncertainty, and new things are tried in practice. (misconception addressed: “The newest product is the best pre-game food.”)
- *Reflection (optional, never saved):* What is the hardest part of fuelling before your practices: time, access, appetite or nerves? Who could help with one part of it?
- *Closing:* Before practice, familiar and possible beats perfect.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: Before a final, a stand hands out a new drink marketed as the optimal pre-game fuel. You have never had it. What do you do?
  0. “Stick with what you know works, and try the new drink at an ordinary practice if you are curious.” — best / appropriate — You avoid the real uncertainty: how your stomach reacts on the day that matters most.
  1. “Drink it because it’s free and promises to be optimal.” — more_info / misconception — Free and optimal on the label don’t tell you how your stomach will react under pressure.
  2. “Drink several to make sure it works.” — unsafe / potentially_unsafe — More of something untested multiplies the risk of a bad stomach right before you compete.
- Step `b`: You have practice straight after school and lunch is early. What is most useful?
  0. “Plan a small, familiar snack you can carry or keep somewhere, and ask if you need a place to store it.” — best / appropriate — It solves the timing and access problem with food your stomach knows.
  1. “Eat a bit more at lunch if that sits well with you.” — reasonable / reasonable_alternative — That can work for some athletes, especially if a snack later isn’t possible.
  2. “Train on empty to feel light.” — unsafe / potentially_unsafe — A long gap before hard practice often leaves athletes dizzy and flat.

**Factual claims and sources**

#### Claim `gi-common`

- **Statement:** Studies suggest that 30–50 % of athletes have stomach or gut complaints during exercise, especially in endurance sport; most are mild.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes, especially endurance athletes.
- **Limitations (as written):** A general range across studies; Not a prediction for any athlete
- **The app must not read it as:** no_personal_prediction
- **Source E105:** de Oliveira EP, Burini RC, Jeukendrup A (2014). *Gastrointestinal complaints during exercise: prevalence, etiology, and nutritional recommendations*. DOI 10.1007/s40279-014-0153-2. PMID 24791919. <https://pubmed.ncbi.nlm.nih.gov/24791919/>
  - Kind / design: review · Narrative review
  - Population: Athletes, especially endurance athletes.
  - Finding (as recorded): Studies suggest that 30–50 % of athletes experience gastrointestinal complaints during exercise; most are mild and of no risk to health, though a few can be serious. Nutritional training and appropriate nutrition choices can reduce the risk of discomfort; evidence for special interventions is still lacking.
  - Limitation (as recorded): A narrative review centred on endurance exercise; the range is a general estimate across studies, not any one sport or athlete.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `gi-practice-in-training`

- **Statement:** Practising nutrition in training and choosing food well can reduce the risk of stomach discomfort during exercise; evidence for special interventions is still lacking.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes, especially endurance athletes.
- **Limitations (as written):** Narrative review; Centred on endurance exercise
- **Source E105:** de Oliveira EP, Burini RC, Jeukendrup A (2014). *Gastrointestinal complaints during exercise: prevalence, etiology, and nutritional recommendations*. DOI 10.1007/s40279-014-0153-2. PMID 24791919. <https://pubmed.ncbi.nlm.nih.gov/24791919/>
  - Kind / design: review · Narrative review
  - Population: Athletes, especially endurance athletes.
  - Finding (as recorded): Studies suggest that 30–50 % of athletes experience gastrointestinal complaints during exercise; most are mild and of no risk to health, though a few can be serious. Nutritional training and appropriate nutrition choices can reduce the risk of discomfort; evidence for special interventions is still lacking.
  - Limitation (as recorded): A narrative review centred on endurance exercise; the range is a general estimate across studies, not any one sport or athlete.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. The “rule of thumb” names example foods (fruit, toast, yoghurt, cereal bar, rice cake). Is naming foods without amounts acceptable within the no-meal-plan rule, and are the examples sensible across cultures?
2. Claim `gi-common` says 30–50 % of athletes have gut complaints during exercise. Is that range current, and fair for adolescents who were not the main study population?
3. Is the safety line (dizzy, faint or unwell during practice → stop, tell the coach; repeated → doctor) sufficient, or should it name low blood sugar, heat or cardiac warning signs?
4. Claim `gi-common`: is “Studies suggest that 30–50 % of athletes have stomach or gut complaints during exercise, especially in endurance sport; most are mild.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes, especially endurance athletes.)? Is the cited source still the best one?
5. Claim `gi-practice-in-training`: is “Practising nutrition in training and choosing food well can reduce the risk of stomach discomfort during exercise; evidence for special interventions is still lacking.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes, especially endurance athletes.)? Is the cited source still the best one?
6. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `recovery-eating` — After practice: no magic window

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage understand · age 13+ · revision 2 · replaces old lesson `recovery-eating` · safety tags: nutrition
- Change from the old lesson: Rewritten to replace the idea of a deadline with “how soon is the next session”. Kept carbohydrate and protein after training and the warning against crash diets; moved pre-practice timing to its own lesson; added evidence on protein timing and refuelling between sessions.

**Why it is held**

- `nutrition.after-practice`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.after-practice` — After practice. Objective: Explain that recovery includes ordinary food, fluids and rest rather than a magic window. Transfer question: The athlete missed a marketed recovery deadline. How can the explanation reduce panic?
  - `obj.nutrition.after-practice.no-magic-window` (identify_misconception): Correct the belief that missing a post-training deadline loses the session, explaining that recovery happens over hours through ordinary food and sleep.
  - `obj.nutrition.after-practice.when-timing-matters` (compare): Tell apart days when eating soon after training matters, such as another game in a few hours, from days when the next meal does the job.

**Lesson text (as authored)**

- *Opening:* Adverts talk about a recovery window that slams shut minutes after training. Recovery is slower and kinder than that: ordinary food, drinks and sleep, over hours and days.
- *Explanation — What recovery needs:* After practice your body refills its carbohydrate fuel, uses protein to repair and adapt, replaces the water and salt you sweated out, and does a lot of its rebuilding while you sleep. A normal meal does almost all of that: a sandwich and fruit, rice with beans or chicken, pasta, a family dinner, yoghurt with cereal. Nothing about it needs a special product.
- *Explanation — When sooner matters:* How soon you eat matters most when the next hard session is close: two practices in a day, a second game at a tournament, an early morning session after a late one. Then eating and drinking something familiar soon helps you be ready. If your next hard session is tomorrow afternoon, your next normal meal and a night’s sleep do the job. Missing a marketed deadline isn’t a loss.
- *Evidence (empirical) — What the trials found about timing:* A meta-regression of randomised resistance-training trials asked whether eating protein right around the session changes results. In the muscle-size analysis (23 studies, 525 subjects) a simple pooled look showed a small to moderate effect, but once total protein and other differences were accounted for, timing made no clear difference to strength or muscle size. Enough total protein together with the training was what mattered. The trials were not in teenagers specifically. — Plain line: “Enough food over the day matters more than a minute-by-minute deadline.” — Claims: `protein-timing`
- *Evidence (guidance) — When the next session is close:* Sports nutrition guidance says refuelling between sessions raises the fuel available for the next one, which matters most in competition and high-intensity training. For fluids, the aim after exercise is to replace what was lost, faster when the next session is soon. — Plain line: “If the next hard effort is soon, eat and drink sooner.” — Claims: `carb-availability`, `fluid-start-hydrated`
- *Visual — After practice: how soon matters:* A teaching model, not a deadline: the next session decides how soon food and drink matter. Alt text: Practice ends. Is the next hard session soon, like a second game today or an early session tomorrow? If yes: eat and drink something familiar sooner, and plan it. If no: your next normal meal, drinks and a night’s sleep do the job.
- *Example — Two made-up athletes:* Chris, 17, wrestles and has late practices. He used to skip dinner because it was late and felt drained the next day. Now he eats the family dinner when he gets home, even late, and sometimes a sandwich on the bus. Ana, 15, missed the “30-minute window” an advert talked about because her bus was late and panicked that the session was wasted. Her coach explained that her dinner and a good night’s sleep would do the job, and that the window matters more on tournament days.
- *Safety (route: support):* If you often feel drained, get ill a lot or keep getting injured, talk to a parent, athletic trainer or doctor. Those can have many causes, including not having enough energy, and they are worth checking.
- *Retrieval:* The athlete missed a marketed recovery deadline. How can the explanation reduce panic? → Recovery happens over hours and days through ordinary meals, drinks and sleep. Trials found total protein with training mattered, not exact timing. Eating sooner matters mainly when the next hard session is close. (misconception addressed: “If I don’t eat within minutes, the training is wasted.”)
- *Reflection (optional, never saved):* After your latest practices of the week, what gets in the way of a proper meal: travel, time or appetite? What is one small fix?
- *Closing:* Recovery isn’t a race against a clock. It is food, drink and sleep, done well enough, often.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: You got stuck after practice and couldn’t eat for over an hour. A post says your gains are lost. What do you do?
  0. “Eat your next normal meal when you can and sleep well; recovery happens over hours.” — best / appropriate — Trials found total food and training matter far more than a deadline. Nothing is lost.
  1. “Skip dinner, since the window has closed anyway.” — unsafe / potentially_unsafe — Skipping the meal is what would actually slow recovery.
  2. “Start carrying a recovery shake everywhere, just in case.” — more_info / inappropriate — You can, but ordinary food does the same job. The worry is the thing to drop.
- Step `b`: At a tournament your second game is in a few hours. What helps?
  0. “Eat and drink something familiar soon after the first game.” — best / appropriate — With the next effort close, refuelling sooner is when timing really matters.
  1. “Wait until dinner after the last game.” — more_info / inappropriate — Fine on a normal day, but here the next game is soon and you will start it short of fuel.

**Factual claims and sources**

#### Claim `protein-timing`

- **Statement:** In a meta-regression of randomised resistance-training trials (muscle-size analysis 23 studies, 525 subjects), protein timing made no clear difference to strength or muscle size once total protein and other covariates were accounted for; adequate total protein with resistance exercise was the key factor.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** People in randomised resistance-training trials.
- **Limitations (as written):** Not teenagers specifically; Says nothing about refuelling between sessions close together
- **The app must not read it as:** no_personal_prediction, no_youth_dose
- **Source E106:** Schoenfeld BJ, Aragon AA, Krieger JW (2013). *The effect of protein timing on muscle strength and hypertrophy: a meta-analysis*. DOI 10.1186/1550-2783-10-53. PMID 24299050. <https://pubmed.ncbi.nlm.nih.gov/24299050/>
  - Kind / design: meta_analysis · Multi-level meta-regression of randomised controlled trials
  - Population: People in randomised resistance-training trials; ages and training backgrounds are not given in the abstract.
  - Counts: strength analysis 20 studies with 478 subjects; muscle-size analysis 23 studies with 525 subjects; the total of distinct studies and people is not given
  - Finding (as recorded): A simple pooled analysis showed a small to moderate effect of protein timing on muscle size and none on strength. In the full model controlling for covariates, no significant differences remained for strength or muscle size; total protein intake was the strongest predictor of the muscle-size effect. Adequate protein combined with resistance exercise was the key factor, not timing around the session.
  - Limitation (as recorded): Trials of different lengths and designs, not in teenagers specifically; it says nothing about refuelling carbohydrate between sessions close together.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `carb-availability`

- **Statement:** Whether carbohydrate fuel runs short depends on how much and when an athlete eats around exercise; eating it in the hours before, during long events and when refuelling between sessions matters most for competition and high-intensity training.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes in training and competition.
- **Limitations (as written):** For practitioners setting individual plans; No amounts come from it in the app
- **The app must not read it as:** no_personal_prediction
- **Source E104:** Burke LM, Hawley JA, Wong SH, Jeukendrup AE (2011). *Carbohydrates for training and competition*. DOI 10.1080/02640414.2011.585473. PMID 21660838. <https://pubmed.ncbi.nlm.nih.gov/21660838/>
  - Kind / design: review · Narrative review with practical recommendations
  - Population: Athletes in training and competition; teenagers are not singled out.
  - Finding (as recorded): Carbohydrate intake is judged by whether total daily intake and its timing around exercise keep enough carbohydrate available for the muscles and brain. Availability is raised by eating carbohydrate in the hours or days before a session, during exercise, and when refuelling between sessions; this matters most in competition and high-intensity training. Intake during exercise should be scaled to the event: in sustained high-intensity sport lasting about an hour, small amounts (even a mouth rinse) helped performance. In real life athletes train with varying carbohydrate availability.
  - Limitation (as recorded): Written about athletes in general for practitioners who set individual plans; the app takes no amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `fluid-start-hydrated`

- **Statement:** The aim is to start activity well hydrated, with normal meals and drinks and, when needed, extra drinks at least several hours before; after exercise, any deficit is replaced, faster when the next session is soon.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** People doing physical activity, including athletes.
- **Limitations (as written):** Mostly adult research
- **Source E107:** American College of Sports Medicine; Sawka MN, Burke LM, Eichner ER, Maughan RJ, Montain SJ, Stachenfeld NS (2007). *American College of Sports Medicine position stand. Exercise and fluid replacement*. DOI 10.1249/mss.0b013e31802ca597. PMID 17277604. <https://pubmed.ncbi.nlm.nih.gov/17277604/>
  - Kind / design: guidance · Position stand
  - Population: People doing physical activity, including athletes.
  - Finding (as recorded): Start activity well hydrated: when needed, drink in addition to normal meals and fluids at least several hours before. During exercise the goal is to prevent excessive dehydration (more than 2 % of body weight lost as water) and excessive changes in electrolytes. Because sweat rates and sweat electrolyte content vary considerably between individuals, customised fluid replacement programmes are recommended. After exercise the goal is to replace any deficit; how soon rehydration is needed and how big the deficit is decide how fast.
  - Limitation (as recorded): Written for practitioners and mostly adult research; the app sets no fluid amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Claim `protein-timing` (meta-regression in adults doing resistance training) supports “no magic window”. Is it fair to generalise that to teenage team-sport athletes with two sessions a day?
2. Is the guidance that eating sooner matters mainly when the next hard session is close accurate and enough?
3. The support block links feeling drained, frequent illness and frequent injury to possible low energy. Is the referral (parent, athletic trainer or doctor) enough, and is the wording non-alarming?
4. Claim `protein-timing`: is “In a meta-regression of randomised resistance-training trials (muscle-size analysis 23 studies, 525 subjects), protein timing made no clear difference to strength or muscle size once total protein and other covariates were accounted for; adequate total protein with resistance exercise was the key factor.” accurate and fairly worded for readers aged 13–17 (the study population is: People in randomised resistance-training trials.)? Is the cited source still the best one?
5. Claim `carb-availability`: is “Whether carbohydrate fuel runs short depends on how much and when an athlete eats around exercise; eating it in the hours before, during long events and when refuelling between sessions matters most for competition and high-intensity training.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes in training and competition.)? Is the cited source still the best one?
6. Claim `fluid-start-hydrated`: is “The aim is to start activity well hydrated, with normal meals and drinks and, when needed, extra drinks at least several hours before; after exercise, any deficit is replaced, faster when the next session is soon.” accurate and fairly worded for readers aged 13–17 (the study population is: People doing physical activity, including athletes.)? Is the cited source still the best one?
7. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
8. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `hydration` — Hydration without a counter

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 7 min · stage compare · age 13+ · revision 2 · replaces old lesson `hydration` · safety tags: nutrition
- Change from the old lesson: Rewritten without fixed quotas: why needs differ with weather, kit, session and sweat. Kept starting hydrated, urine colour as a rough sign, salt on long or sweaty days and the warning against forcing down water; removed the sip-every-few-minutes rule; added evidence on individual sweat, starting behind and overdrinking.

**Why it is held**

- `nutrition.hydration-without-a-counter`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.hydration-without-a-counter` — Hydration without a counter. Objective: Explain fluid needs vary with conditions and activity; avoid fixed universal quotas. Transfer question: Why might two athletes in different weather need different plans?
  - `obj.nutrition.hydration-without-a-counter.needs-vary` (explain): Explain why heat, kit, session length and each person’s sweat make one fixed drinking amount fit almost nobody.
  - `obj.nutrition.hydration-without-a-counter.more-is-not-safer` (identify_misconception): Correct the idea that more water is always safer, explaining that drinking far beyond thirst can be dangerous.
  - `obj.nutrition.hydration-without-a-counter.repeated-symptoms` (evaluate_decision): Decide to tell an athletic trainer or coach when headaches or dizziness keep coming back after hot sessions.

**Lesson text (as authored)**

- *Opening:* No single number of bottles is right for every athlete. Two teammates in the same drill can need very different amounts, and the same athlete needs different amounts in winter and in summer.
- *Explanation — What changes the need:* Heat, humidity and sun. Heavy kit or pads. How long and how hard the session is. How much you sweat, and how salty your sweat is; some athletes leave white marks on their shirts. Indoors or outdoors, a quiet technique session or a hard conditioning day. All of these move how much you lose, which is why a fixed quota fits almost nobody.
- *Evidence (guidance) — Why there is no universal amount:* The American College of Sports Medicine’s position stand on fluids says sweat rates and the salt in sweat vary considerably between people, so it recommends customised plans rather than one amount for everyone. It also says the aim is to start activity well hydrated, with normal meals and drinks and, when needed, extra drinks several hours before. — Plain line: “People sweat very differently, so one amount can’t fit everyone.” — Claims: `fluid-needs-vary`, `fluid-start-hydrated`
- *Evidence (empirical) — Starting behind is common in the heat:* At a summer camp in warm weather, 95 of 107 young male soccer players aged 11–16 were under-hydrated by a urine test before practice even started, and drinking freely during practice didn’t stop most of those who started behind from losing more. It was one camp, with boys only, so it shows what can happen, not what happens on every team. — Plain line: “Many young players at one hot camp arrived already behind, and the bottle at practice didn’t catch them up.” — Claims: `young-players-start-behind`
- *Evidence (guidance) — More isn’t better:* A review of exercise-associated hyponatremia, a dangerous drop in blood sodium, says drinking well beyond thirst is one of its most common causes, and that it has caused deaths, including after high school football practice. The authors recommend drinking according to thirst. Their advice is framed for temperate conditions; very long or very hot sessions are worth planning with your athletic trainer. — Plain line: “Forcing down far more than you need can be dangerous. Thirst is a good guide.” — Claims: `overdrinking-risk`
- *Visual — Why two athletes drink differently:* A teaching model: what changes the need, and signs to use loosely. No counter, no quota. Alt text: Three columns. Raises the need: heat and humidity, sun, heavy kit or pads, long or hard sessions, heavy or salty sweat. Rough signs: thirst, pale or dark urine, headaches or dizziness after hot sessions. Ask for help: dizziness that keeps coming back, or anyone confused or collapsing in the heat is an emergency.
- *Explanation — Signs to use loosely:* During exercise, thirst is a useful guide. Through the day, pale urine usually means you are fine and dark urine means drink something; that is a rough sign, not a test. Headaches, dizziness or feeling wiped out after hot sessions, again and again, are worth telling your athletic trainer about. If you sweat heavily or see salty marks, an athletic trainer can help you work out a plan for hot days. All of this is a rule of thumb, not a counter.
- *Product rule — What ATHLE does:* ATHLE never counts your drinks, sets a daily amount or sends drink reminders. Campus explains how needs change; the plan for hot days is yours, with your athletic trainer.
- *Example — Two made-up athletes:* Aisha, 15, plays tennis and got headaches after long summer matches. She started drinking with breakfast and lunch instead of trying to catch up on court, and her coach suggested a salty snack for the longest days. Ben, 16, swims in an indoor pool in winter and is rarely thirsty in training. He drinks when he is thirsty and with meals. Neither copied the other’s plan, and neither needed a number.
- *Safety (route: emergency):* If someone is confused, collapses or isn’t responding normally while training in the heat, it is an emergency: call your local emergency number and get the athletic trainer or coach now. A drink isn’t the treatment.
- *Retrieval:* Why might two athletes in different weather need different plans? → Heat, humidity, kit, session length and each person’s own sweat change how much they lose, and sweat rates vary a lot between people. So plans are customised, thirst is a useful guide, and forcing down extra water isn’t safer. (misconception addressed: “Everyone needs the same number of bottles a day.”)
- *Reflection (optional, never saved):* Think of your hottest or longest session. What makes drinking hard there: no bottle, no breaks, nowhere to refill?
- *Closing:* Hydration is a plan that fits the day, not a number to hit.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: One athlete swims indoors in winter; another plays football outdoors in August in full pads. Should their hydration plans match?
  0. “No: heat, kit, sweat and session length differ, so each needs a plan for their own conditions.” — best / appropriate — That is why customised plans are recommended rather than one amount.
  1. “Yes: everyone should drink the same set amount every day.” — more_info / misconception — A fixed quota ignores the things that change sweat the most.
- Step `b`: A teammate challenges you to drink as much water as you can before a match to be fully hydrated. What do you do?
  0. “Decline; drink normally with your meals and to thirst.” — best / appropriate — Forcing down large amounts can be dangerous, and it doesn’t make you more ready.
  1. “Accept, since more water can’t hurt.” — unsafe / potentially_unsafe — Drinking far beyond thirst is a known cause of a dangerous drop in blood sodium.
- Step `c`: You keep getting headaches and feel dizzy after hot practices. What helps most?
  0. “Tell your athletic trainer or coach so they can look at it with you.” — best / appropriate — Something that keeps coming back deserves a proper look, and they can help with a plan for hot days.
  1. “Drink with your meals the day before and bring a bottle, and say nothing.” — more_info / inappropriate — Starting hydrated is a good idea, but someone should know if it keeps happening.
  2. “Push through; it’s just part of summer training.” — unsafe / potentially_unsafe — Symptoms that repeat in the heat aren’t something to train through.

**Factual claims and sources**

#### Claim `fluid-needs-vary`

- **Statement:** Sweat rates and sweat electrolyte content vary considerably between individuals, so customised fluid plans are recommended instead of one amount for everyone.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** People doing physical activity, including athletes.
- **Limitations (as written):** Written for practitioners; The app sets no amounts
- **Source E107:** American College of Sports Medicine; Sawka MN, Burke LM, Eichner ER, Maughan RJ, Montain SJ, Stachenfeld NS (2007). *American College of Sports Medicine position stand. Exercise and fluid replacement*. DOI 10.1249/mss.0b013e31802ca597. PMID 17277604. <https://pubmed.ncbi.nlm.nih.gov/17277604/>
  - Kind / design: guidance · Position stand
  - Population: People doing physical activity, including athletes.
  - Finding (as recorded): Start activity well hydrated: when needed, drink in addition to normal meals and fluids at least several hours before. During exercise the goal is to prevent excessive dehydration (more than 2 % of body weight lost as water) and excessive changes in electrolytes. Because sweat rates and sweat electrolyte content vary considerably between individuals, customised fluid replacement programmes are recommended. After exercise the goal is to replace any deficit; how soon rehydration is needed and how big the deficit is decide how fast.
  - Limitation (as recorded): Written for practitioners and mostly adult research; the app sets no fluid amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `fluid-start-hydrated`

- **Statement:** The aim is to start activity well hydrated, with normal meals and drinks and, when needed, extra drinks at least several hours before; after exercise, any deficit is replaced, faster when the next session is soon.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** People doing physical activity, including athletes.
- **Limitations (as written):** Mostly adult research
- **Source E107:** American College of Sports Medicine; Sawka MN, Burke LM, Eichner ER, Maughan RJ, Montain SJ, Stachenfeld NS (2007). *American College of Sports Medicine position stand. Exercise and fluid replacement*. DOI 10.1249/mss.0b013e31802ca597. PMID 17277604. <https://pubmed.ncbi.nlm.nih.gov/17277604/>
  - Kind / design: guidance · Position stand
  - Population: People doing physical activity, including athletes.
  - Finding (as recorded): Start activity well hydrated: when needed, drink in addition to normal meals and fluids at least several hours before. During exercise the goal is to prevent excessive dehydration (more than 2 % of body weight lost as water) and excessive changes in electrolytes. Because sweat rates and sweat electrolyte content vary considerably between individuals, customised fluid replacement programmes are recommended. After exercise the goal is to replace any deficit; how soon rehydration is needed and how big the deficit is decide how fast.
  - Limitation (as recorded): Written for practitioners and mostly adult research; the app sets no fluid amounts from it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `young-players-start-behind`

- **Statement:** At a summer camp in warm weather, 95 of 107 young male soccer players aged 11–16 were under-hydrated before practice, and drinking freely during practice did not stop most of those who started behind from losing more.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Young male soccer players aged 11–16 at one summer camp.
- **Number:** count = undefined
- **Limitations (as written):** One camp, boys only; Urine-based markers; Warm conditions
- **The app must not read it as:** no_prevalence, no_personal_prediction
- **Source E108:** Arnaoutis G, Kavouras SA, Kotsis YP, Tsekouras YE, Makrillos M, Bardis CN (2013). *Ad libitum fluid intake does not prevent dehydration in suboptimally hydrated young soccer players during a training session of a summer camp*. DOI 10.1123/ijsnem.23.3.245. PMID 23166200. <https://pubmed.ncbi.nlm.nih.gov/23166200/>
  - Kind / design: observational · Observational field study at a summer sports camp
  - Population: 107 young male soccer players aged 11–16 at a summer camp in warm weather (mean 27.2 °C); 72 were followed over two more sessions.
  - Counts: players whose hydration was checked before practice
  - Finding (as recorded): 95 of 107 players were hypohydrated by urine specific gravity before practice. Although water was freely available, most players who started behind lost further body water during training (54 of 66 on one day, 47 of 63 on another).
  - Limitation (as recorded): One camp, boys only, warm weather, urine-based markers; it shows what happened there, not on every team.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `overdrinking-risk`

- **Statement:** Drinking well beyond thirst is one of the most common causes of exercise-associated hyponatremia, a dangerous drop in blood sodium that has caused deaths, including after high school football practice; the authors recommend drinking according to thirst.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes and active people.
- **Limitations (as written):** Narrative review; Thirst advice framed for temperate conditions
- **Source E109:** Hew-Butler T, Loi V, Pani A, Rosner MH (2017). *Exercise-Associated Hyponatremia: 2017 Update*. DOI 10.3389/fmed.2017.00021. PMID 28316971. <https://pmc.ncbi.nlm.nih.gov/articles/PMC5334560/>
  - Kind / design: review · Narrative review
  - Population: Athletes and active people; cases come from endurance events and a widening range of activities, including high school football practice.
  - Finding (as recorded): Overdrinking beyond thirst and non-osmotic vasopressin release are the most common causes of exercise-associated hyponatremia (dangerously low blood sodium), which has caused deaths, including in high school football players after practice. The authors recommend drinking according to thirst as the most individualised strategy before, during and immediately after exercise.
  - Limitation (as recorded): A narrative review; its thirst advice is framed for temperate conditions and is not a trial in teenagers.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) ATHLE never counts your drinks, sets a daily amount or sends drink reminders. Campus explains how needs change; the plan for hot days is yours, with your athletic trainer.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Claim `young-players-start-behind` (95 of 107 boys aged 11–16 under-hydrated before practice at one camp) and claim `overdrinking-risk` (drink to thirst; hyponatraemia deaths) pull in different directions. Is the lesson’s balance right for 13–17-year-olds in hot climates?
2. Is “pale urine usually means you are fine, dark urine means drink something; a rough sign, not a test” acceptable wording for teenagers?
3. Is it acceptable that the app gives no amount and no drink reminders, given the heat-illness risk in preseason?
4. Claim `fluid-needs-vary`: is “Sweat rates and sweat electrolyte content vary considerably between individuals, so customised fluid plans are recommended instead of one amount for everyone.” accurate and fairly worded for readers aged 13–17 (the study population is: People doing physical activity, including athletes.)? Is the cited source still the best one?
5. Claim `fluid-start-hydrated`: is “The aim is to start activity well hydrated, with normal meals and drinks and, when needed, extra drinks at least several hours before; after exercise, any deficit is replaced, faster when the next session is soon.” accurate and fairly worded for readers aged 13–17 (the study population is: People doing physical activity, including athletes.)? Is the cited source still the best one?
6. Claim `young-players-start-behind`: is “At a summer camp in warm weather, 95 of 107 young male soccer players aged 11–16 were under-hydrated before practice, and drinking freely during practice did not stop most of those who started behind from losing more.” accurate and fairly worded for readers aged 13–17 (the study population is: Young male soccer players aged 11–16 at one summer camp.)? Is the cited source still the best one?
7. Claim `overdrinking-risk`: is “Drinking well beyond thirst is one of the most common causes of exercise-associated hyponatremia, a dangerous drop in blood sodium that has caused deaths, including after high school football practice; the authors recommend drinking according to thirst.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes and active people.)? Is the cited source still the best one?
8. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-heat-help` — Unwell in the heat: help first, questions later

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 5 min · stage apply · age 13+ · revision 2 · safety tags: nutrition, emergency

**Why it is held**

- `nutrition.heat-and-help`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.
- Package note: Emergency content (exertional heat illness); a sports physician should also check the emergency wording (see the clinical package).

**Concepts and learning objectives**

- Concept `nutrition.heat-and-help` — Heat and help. Objective: Recognize that feeling unwell in heat requires immediate support rather than a hydration quiz. Transfer question: Who should be told if an athlete becomes confused or collapses?
  - `obj.nutrition.heat-and-help.warning-signs` (recall): Recognise confusion, strange speech, acting out of character, stumbling or collapse during heat as warning signs of an emergency.
  - `obj.nutrition.heat-and-help.help-first` (apply): When someone is confused or collapses in the heat, get the athletic trainer or coach and emergency help and stay with them, leaving drinking questions for later.
  - `obj.nutrition.heat-and-help.own-symptoms` (apply): Respond to feeling dizzy and very hot by stopping, getting into shade, drinking and telling a coach or adult how you feel.

**Lesson text (as authored)**

- *Opening:* Drinking enough matters on hot days. But when someone becomes confused or collapses while training in the heat, the question is no longer how much they drank. It is how fast they get help.
- *Explanation — Why heat is different from thirst:* Working hard in the heat makes the body produce heat faster than it can lose it, especially in humid weather, heavy kit or the first hot days of a season. Most of the time that means feeling tired, hot and thirsty, and it gets better with rest, shade and a drink. Sometimes the body’s temperature keeps rising, and then it affects the brain. That is when it becomes an emergency, and nobody should be quizzed about their water bottle first.
- *Evidence (guidance) — How serious it can be:* Exertional heat stroke is one of the leading causes of sudden death during sport. Its key warning signs include problems with how the brain is working, such as confusion or collapse. Trained staff treat it by cooling the athlete first, before transport, and they follow an emergency plan practised for that place. — Plain line: “Confusion or collapse in the heat is an emergency. Fast cooling by trained people saves lives.” — Claims: `heat-stroke-serious`, `heat-stroke-signs-and-care`
- *Visual — Unwell in the heat:* A teaching model, not a symptom checker: when in doubt, treat it as an emergency. Alt text: Someone feels unwell during exercise in the heat. If they are confused, collapse or act strangely: emergency help now and tell the athletic trainer or coach. Otherwise: stop, get to shade, and tell an adult.
- *Explanation — Signs that mean get help now:* Confusion, slurred or strange speech, acting out of character, stumbling, collapsing, or not responding normally. You don’t have to be sure what it is. If you notice any of these, stop the activity for them, call the athletic trainer, coach or emergency number, and stay with them. Being wrong about an emergency is far better than waiting.
- *Safety (route: emergency):* If someone is confused, collapses or isn’t responding normally while exercising in the heat, call your local emergency number and get the athletic trainer or coach now. Stay with them.
- *Example — A made-up practice:* It is the first hot week of preseason. Sam, 15, starts answering questions strangely and drifts away from the drill. A teammate says “just drink some water”. Another tells the coach straight away. The coach stops Sam, calls the athletic trainer, and follows the team’s plan. The water bottle can wait.
- *Explanation — Before the hot days:* The useful questions come earlier and are for the whole team: Is there shade and water at every session? Who is responsible for first aid today? Is there an emergency plan for this place, and does everyone know who to call? Is the first hot week planned more gently? You can ask these questions even if you are the youngest on the team.
- *Retrieval:* Who should be told if an athlete becomes confused or collapses in the heat? → The athletic trainer or coach straight away, and the emergency services. Someone stays with them. Questions about drinking come later, if at all. (misconception addressed: “It’s just dehydration, so a drink will fix it.”)
- *Reflection (optional, never saved):* Do you know who is responsible for first aid at your practices? If not, who could you ask?
- *Closing:* In the heat, noticing and telling someone is the most useful thing a teammate can do.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: At a summer tournament, a teammate sits down, seems confused and doesn’t answer your question properly. What first?
  0. “Get the coach or athletic trainer and call for emergency help; stay with them.” — best / appropriate — Confusion in the heat is a warning sign of a medical emergency. Getting trained help fast is the job.
  1. “Ask how much water they drank today.” — unsafe / potentially_unsafe — That turns an emergency into a quiz, and a drink won’t fix confusion in the heat; trained help will. Their drinking can be discussed much later.
  2. “Let them rest alone in the changing room.” — unsafe / potentially_unsafe — Someone who is confused shouldn’t be left alone, and rest alone doesn’t bring help.
- Step `b`: Another day, you feel dizzy and very hot, but you’re thinking clearly. What helps?
  0. “Stop, get into shade, drink, and tell your coach or an adult how you feel.” — best / appropriate — You stop the heat building and make sure someone knows, in case it gets worse.
  1. “Push through to finish the drill.” — unsafe / potentially_unsafe — Pushing on while overheating can make it worse fast.
  2. “Stop and sit down somewhere quiet without telling anyone.” — unsafe / potentially_unsafe — Stopping is right. Alone and out of sight, though, nobody can help if you get worse, and overheating can make that hard to notice yourself. Tell someone first.

**Factual claims and sources**

#### Claim `heat-stroke-serious`

- **Statement:** Exertional heat stroke is one of the leading causes of sudden death during sport.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** Says how serious it is, not how often it happens
- **The app must not read it as:** no_prevalence, no_personal_prediction
- **Source E100:** Casa et al. (2015). *National Athletic Trainers’ Association Position Statement: Exertional Heat Illnesses*. DOI 10.4085/1062-6050-50.9.07. PMID 26381473. <https://pmc.ncbi.nlm.nih.gov/articles/PMC4639891/>
  - Kind / design: guidance · Professional position statement with graded recommendations
  - Population: Athletes and the athletic trainers and medical staff who look after them.
  - Finding (as recorded): Exertional heat stroke remains one of the leading causes of sudden death during sport. Its two main diagnostic criteria are central nervous system dysfunction (such as confusion or collapse) and a very high core temperature. Cold-water immersion is the most effective cooling; patients should be cooled first and transported second; staff should practise an emergency action plan for each site.
  - Limitation (as recorded): Written for trained medical staff; a lesson can’t teach anyone to diagnose or treat heat stroke.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `heat-stroke-signs-and-care`

- **Statement:** Confusion or collapse during exercise in the heat can be exertional heat stroke; trained staff cool the athlete first and transport second, following a practised emergency plan.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes and the staff caring for them.
- **Limitations (as written):** Diagnosis and cooling are for trained staff, not a lesson
- **Source E100:** Casa et al. (2015). *National Athletic Trainers’ Association Position Statement: Exertional Heat Illnesses*. DOI 10.4085/1062-6050-50.9.07. PMID 26381473. <https://pmc.ncbi.nlm.nih.gov/articles/PMC4639891/>
  - Kind / design: guidance · Professional position statement with graded recommendations
  - Population: Athletes and the athletic trainers and medical staff who look after them.
  - Finding (as recorded): Exertional heat stroke remains one of the leading causes of sudden death during sport. Its two main diagnostic criteria are central nervous system dysfunction (such as confusion or collapse) and a very high core temperature. Cold-water immersion is the most effective cooling; patients should be cooled first and transported second; staff should practise an emergency action plan for each site.
  - Limitation (as recorded): Written for trained medical staff; a lesson can’t teach anyone to diagnose or treat heat stroke.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Are the listed warning signs (confusion, slurred or strange speech, acting out of character, stumbling, collapsing, not responding normally) the right ones for a teenage bystander to act on?
2. The lesson says trained staff cool first and transport second (claim `heat-stroke-signs-and-care`) but does not teach a bystander how to cool. Is that the right line for a 13-year-old, or should it say something a teammate can do while help comes?
3. Scenario step `b` relabelled “stop and sit somewhere quiet without telling anyone” as unsafe (scenario audit 3.1B). Do you agree?
4. Claim `heat-stroke-serious`: is “Exertional heat stroke is one of the leading causes of sudden death during sport.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
5. Claim `heat-stroke-signs-and-care`: is “Confusion or collapse during exercise in the heat can be exertional heat stroke; trained staff cool the athlete first and transport second, following a practised emergency plan.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes and the staff caring for them.)? Is the cited source still the best one?
6. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-game-day` — A long event day starts with questions

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 5 min · stage apply · age 13+ · revision 2 · replaces old lesson `nu-game-day` · safety tags: nutrition
- Change from the old lesson: Rewritten around the practical questions of a long event day (food on site, gaps, storage, allergies, transport); kept familiar food and no new foods on the day; removed fixed timings.

**Why it is held**

- `nutrition.tournament-logistics`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.tournament-logistics` — Tournament logistics. Objective: Identify transport, food access, allergies and storage as planning questions. Transfer question: What would you ask the organizer before a day with several events?
  - `obj.nutrition.tournament-logistics.planning-questions` (identify_missing_info): Identify what to ask before a long event day: food on site, gaps between events, cool storage, allergies or dietary needs and transport.

**Lesson text (as authored)**

- *Opening:* A tournament or meet can last all day. Whether you have food you can actually eat often depends less on knowledge than on a few questions asked the week before.
- *Explanation — Familiar beats “optimal”:* Competition day isn’t the day to try something new. Food your stomach already knows from training days is a safer choice than whatever is advertised as best. Between events, easy-to-eat food and drinks help on long or hot days; afterwards, a proper meal and fluids start recovery for the next round. None of that needs counting. It needs food to be there when you need it.
- *Explanation — Logistics are part of fuel:* Is there food on site, and what kind? How long are the gaps between events, and do you know the schedule yet? Where can food stay cool and safe on a hot day? What does an allergy or a dietary need mean for what you bring? How do you get there and home, and will you be stuck somewhere without food? These are planning questions, and they are fair to ask an organiser, a coach or a parent.
- *Visual — A long event day: questions first:* A planning example, a teaching model: questions to ask, not a menu. Alt text: Three columns. Ask before: is there food on site, how long between events, where can food stay cool. Pack: familiar food you’ve had before training, water bottle, something for allergies. On the day: eat what you know, refill, tell someone if you feel unwell.
- *Evidence (guidance) — Why this matters:* Enough energy, fluids and a range of nutrients support training and recovery, and practical nutrition is individual. That is why a list of questions is more useful here than a menu: your sport, schedule, stomach, culture, budget and any allergies all change what fits. — Plain line: “Fuel helps; what fits you is individual, so plan the practical side.” — Claims: `fuel-supports-training`
- *Example — Two made-up tournament days:* Marcus, 16, ate whatever the food stand had between games and felt heavy in the third. The next tournament he asked the coach about the schedule, packed familiar food and water in a cool bag and knew when the gaps were. Aisha, 14, has a nut allergy; she asked the organiser what would be sold on site, packed safe food and told her coach where her medicine was.
- *Retrieval:* What would you ask the organiser before a day with several events? → What food and water are available on site, how long the gaps are, where food can be kept cool, and anything an allergy or dietary need requires; plus how you get there and back.
- *Reflection (optional, never saved):* What is one question you could ask before your next long event day?
- *Closing:* A good competition day is often decided the week before, by someone asking a simple question.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: Your club has a meet across town with events from morning to evening. You don’t know if food is sold there. What’s the most useful next step?
  0. “Ask the coach or organiser what will be on site and how long the gaps are, then pack familiar food that keeps.” — best / appropriate — It solves the real problem: whether you’ll have food you can eat when you need it.
  1. “Skip breakfast so you feel light.” — unsafe / potentially_unsafe — Starting a long day under-fuelled works against you, and feeling light isn’t the goal.
  2. “Buy a new energy product advertised for competitions.” — more_info / inappropriate — It doesn’t answer the food question, and new products belong in practice, not competition day.
- Step `b`: It’s a hot day and your bag will sit in the sun. What do you ask or do?
  0. “Find out where food can stay cool, or pack things that keep, and bring a bottle to refill.” — best / appropriate — Food safety and water are logistics too.
  1. “Hope it’s fine.” — more_info / inappropriate — Food left warm all day can make you ill. A quick question avoids it.

**Factual claims and sources**

#### Claim `fuel-supports-training`

- **Statement:** Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** No meal plans or targets come from this
- **Source E019:** Thomas, Erdman & Burke (2016). *Nutrition and athletic performance*. DOI 10.1249/MSS.0000000000000852. PMID 26891166. <https://pubmed.ncbi.nlm.nih.gov/26891166/>
  - Kind / design: guidance · Joint position statement
  - Population: Athletes.
  - Finding (as recorded): Fuel, fluids and nutrients support training and recovery; practical nutrition is individual.
  - Limitation (as recorded): Read with the newer REDs guidance; no meal plans come from it in the app.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Is “competition day isn’t the day to try something new” and “familiar food” the right core message for tournament days?
2. Food safety on hot days (food left warm all day can make you ill): is the wording accurate and proportionate?
3. Scenario choice `nu-game-day/a/1` (skip breakfast so you feel light) is labelled unsafe / potentially_unsafe. Is one missed meal “potentially unsafe” for this age group?
4. Claim `fuel-supports-training`: is “Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
5. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-food-access` — Fuel that fits the life you have

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage apply · age 13+ · revision 1 · safety tags: nutrition

**Why it is held**

- `nutrition.food-access-and-cultural-flexibility`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `nutrition.food-access-and-cultural-flexibility` — Food access and cultural flexibility. Objective: Find useful questions for school, travel, religious practice and budget constraints. Transfer question: How can a plan respect the food and support actually available?
  - `obj.nutrition.food-access-and-cultural-flexibility.start-from-real-life` (apply): Start a fuelling question from the food, schedule, budget and beliefs actually there, rather than copying someone else’s menu.
  - `obj.nutrition.food-access-and-cultural-flexibility.ask-for-support` (evaluate_decision): Recognise that not having enough food, or fitting training around religious practice, is something adults and qualified people can help plan.

**Lesson text (as authored)**

- *Opening:* Sports nutrition advice often assumes a full fridge, time to cook and a family that eats like the pictures. Many athletes don’t have that. Good fuelling starts with the food and support you actually have.
- *Explanation — No single right menu:* Rice, flatbread, beans, potatoes, pasta, porridge, tortillas, noodles: fuel looks different in every kitchen and every culture. A familiar family meal is usually a good base, not something to replace with foods from a sports advert. The questions are practical: when can you eat, what is available, what can you afford, and what fits your beliefs and your family.
- *Evidence (empirical) — Food access is a real barrier:* Studies of college athletes in the USA found that not having reliable access to enough food was common in some groups, with rates from 9.9 % to 65 % across 18 articles. The main reasons were money, time, meal plans and where athletes lived. That is about circumstances, not discipline, and it shows why it is reasonable to ask for help. — Plain line: “Lots of athletes struggle to get enough food, usually because of money and time.” — Claims: `food-insecurity-college`
- *Evidence (guidance) — Why individual matters:* Enough energy and a range of nutrients support training and recovery, and practical nutrition is individual. Culture, budget, school schedules and medical needs are all part of what “individual” means. — Plain line: “There is no one menu that fits everyone.” — Claims: `fuel-supports-training`
- *Visual — Fitting fuel to real life:* An example of useful questions, a teaching model: no menus, amounts or rules. Alt text: Four columns of questions. School: when is there a chance to eat between classes and practice. Travel: what will be available on the way. Faith and culture: what does my practice ask of me, and who can help me plan training around it. Budget: what affordable familiar foods do I already have.
- *Explanation — Faith and fasting:* Some athletes fast or follow food rules for religious reasons. That is part of who they are, not a problem to fix. If your practice affects when you can eat around training, a coach, a doctor or a sports dietitian can help you plan the timing and intensity of sessions. You decide what your faith asks of you; they help training fit around it.
- *Example — Three made-up athletes:* Jamal, 15, has practice straight after school and nothing until dinner at eight. He asks whether he can keep a snack in his locker. Priya, 16, travels for an away game and asks a parent what they can bring that keeps. Leo, 17, notices there isn’t always enough food at home at the end of the month and talks to his coach, who knows about a school programme. None of them needed a perfect plan; each needed one question.
- *Product rule — What ATHLE does:* ATHLE never asks what you eat, how much, or what your family can afford. Campus explains ideas; your answers to these questions stay in your head.
- *Safety (route: support):* If you or your family often don’t have enough food, a trusted adult, your school or a local support service can help. You don’t have to explain everything at once.
- *Retrieval:* How can a plan respect the food and support actually available? → By starting from the food, schedule, budget and beliefs you really have, asking practical questions about timing and access, and getting help from adults or qualified people instead of copying someone else’s menu.
- *Reflection (optional, never saved):* Which part of your day makes eating around training hardest: school, travel, money or something else? Who could help with it?
- *Closing:* The best fuel plan is one that works in your actual kitchen and your actual week.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate says real athletes eat only special “clean” foods, and your family’s usual meals don’t look like that. What’s the most useful response?
  0. “Your family’s familiar meals can fuel training well; if you want to adjust timing around practice, ask a coach or dietitian.” — best / appropriate — It respects the food you have and keeps the useful question: timing and access.
  1. “Stop eating family meals and buy special foods.” — unsafe / potentially_unsafe — It costs money, can leave you eating less, and isn’t needed.
  2. “Feel embarrassed and keep quiet.” — more_info / inappropriate — Understandable, but the teammate’s idea is the problem, not your family’s food.
- Step `b`: You often don’t have enough to eat on training days because of money. Who could help?
  0. “Tell a coach, school counsellor or another trusted adult; many schools and clubs have quiet ways to help.” — best / appropriate — Asking is practical. It isn’t your fault, and adults can often solve it more easily than you think.
  1. “Train less so you need less food.” — more_info / inappropriate — Understandable, but it doesn’t solve the money problem, and you deserve support with it.

**Factual claims and sources**

#### Claim `food-insecurity-college`

- **Statement:** Studies of US college athletes found food insecurity in a wide range of groups; money, time, meal plans and housing were the main reasons.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** US college athletes in 18 articles.
- **Limitations (as written):** Different surveys and schools; Describes those groups, not any one athlete
- **The app must not read it as:** no_personal_prediction
- **Source E101:** Pacenta et al. (2024). *Prevalence of and Contributors to Food Insecurity among College Athletes: A Scoping Review*. DOI 10.3390/nu16091346. PMID 38732593. <https://pubmed.ncbi.nlm.nih.gov/38732593/>
  - Kind / design: review · Scoping review of peer-reviewed and grey literature
  - Population: College athletes in the United States.
  - Counts: 18 articles; participant total not given in the abstract
  - Finding (as recorded): Food insecurity prevalence ranged from 9.9 % to 65 % across studies; the main contributors were limited money, time management, meal plans and housing location or amenities.
  - Limitation (as recorded): US college athletes, different surveys and schools; the range describes those studies, not any athlete or any other country.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `fuel-supports-training`

- **Statement:** Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** No meal plans or targets come from this
- **Source E019:** Thomas, Erdman & Burke (2016). *Nutrition and athletic performance*. DOI 10.1249/MSS.0000000000000852. PMID 26891166. <https://pubmed.ncbi.nlm.nih.gov/26891166/>
  - Kind / design: guidance · Joint position statement
  - Population: Athletes.
  - Finding (as recorded): Fuel, fluids and nutrients support training and recovery; practical nutrition is individual.
  - Limitation (as recorded): Read with the newer REDs guidance; no meal plans come from it in the app.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) ATHLE never asks what you eat, how much, or what your family can afford. Campus explains ideas; your answers to these questions stay in your head.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Claim `food-insecurity-college` (9.9 % to 65 % across 18 articles, US college athletes) is shown to readers as young as 13 in many countries. Is it fair to use, with the stated limitation?
2. Is the faith-and-fasting paragraph (coach, doctor or sports dietitian can help plan timing and intensity) respectful and sufficient, e.g. for athletes fasting during Ramadan?
3. Is the support block for food insecurity (trusted adult, school or local support service) appropriate, and should it point to “Need to talk to someone?” as well?
4. Claim `food-insecurity-college`: is “Studies of US college athletes found food insecurity in a wide range of groups; money, time, meal plans and housing were the main reasons.” accurate and fairly worded for readers aged 13–17 (the study population is: US college athletes in 18 articles.)? Is the cited source still the best one?
5. Claim `fuel-supports-training`: is “Enough energy, fluids and a range of nutrients support training and recovery; practical nutrition is individual.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
6. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `nu-body-comments` — When someone comments on your body

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage apply · age 13+ · revision 1 · safety tags: nutrition

**Why it is held**

- `nutrition.body-comments-and-boundaries`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.
- Package note: Eating-disorder-adjacent; the psychology package asks the sport psychologist to read it too.

**Concepts and learning objectives**

- Concept `nutrition.body-comments-and-boundaries` — Body comments and boundaries. Objective: Practice declining appearance-based advice and requesting qualified help. Transfer question: A coach says to become lighter without assessment. What can the athlete say?
  - `obj.nutrition.body-comments-and-boundaries.decline-and-ask` (apply): Respond to a comment about your body or weight with a short boundary and a request for a qualified assessment before changing anything.
  - `obj.nutrition.body-comments-and-boundaries.worried-about-a-teammate` (evaluate_decision): Choose to tell a trusted adult when a teammate starts skipping meals or talking a lot about weight, instead of watching or joining them.

**Lesson text (as authored)**

- *Opening:* A coach, teammate or relative says you should be lighter, leaner or smaller. You can take it seriously without agreeing, and without changing anything on the spot.
- *Explanation — A comment is not an assessment:* Your body is still growing and changing, and so is your strength. A remark about how you look tells you what someone thinks, not what your body needs. A real assessment comes from a doctor or a registered sports dietitian who knows your health, your growth and your sport. Until then, a comment is just a comment.
- *Evidence (guidance) — What guidance for teenagers says:* Paediatric guidance says the focus for teenagers should be on a healthy lifestyle rather than on weight, because trying to lose weight can lead some teenagers into an eating disorder. Recommendations for adolescents include discouraging unhealthy dieting, supporting a positive body image and talking less about weight. — Plain line: “Guidance for teenagers says: focus on healthy habits, not on weight.” — Claims: `lifestyle-not-weight`, `less-weight-talk`
- *Evidence (guidance) — Why under-fuelling is a real risk:* Too little energy for too long can harm health and performance. It can’t be diagnosed from a comment or from how someone looks; that is a clinician’s job. — Plain line: “Eating too little for your training can harm you, and nobody can see it by looking.” — Claims: `reds-low-energy`
- *Visual — When someone comments on your body:* A teaching model with example steps, not a script you must follow. Alt text: A comment about weight or shape. Step one: you don’t have to agree or change anything now. Step two: ask what it’s based on and who assessed it. Step three: bring in a trusted adult, doctor or sports dietitian. If food or your body already feels stressful: talk to someone you trust soon.
- *Explanation — Words you can use:* Try one of these, in your own words: “I’d rather focus on training and performance.” “Who would assess that, and on what basis?” “I’d like to talk to a doctor or a sports dietitian before I change anything.” “Please don’t comment on my body.” If the person has power over your place on the team, you can bring a parent or another trusted adult into the conversation. These are our examples, not phrases guaranteed to work.
- *Example — A made-up conversation:* Coach: “You’d be quicker if you dropped a few kilos.” Nia, 15: “I want to be quicker too. Could we look at that with the athletic trainer or a sports dietitian, rather than me just eating less?” Afterwards she tells her mum what was said. Nia didn’t argue, didn’t agree, and didn’t start a diet that evening.
- *Safety (route: support):* If food, eating or your body has started to feel stressful, or a teammate worries you, talk to a parent, athletic trainer, school counsellor or doctor. Eating problems are treatable, and earlier help works better.
- *Retrieval:* A coach says to become lighter without assessment. What can the athlete say? → Something short that neither argues nor agrees: that they want a doctor or sports dietitian to assess it before changing anything, and that they would like to focus on training. A trusted adult can join the conversation. (misconception addressed: “If the coach says it, it must be right for me.”)
- *Reflection (optional, never saved):* Who would you go to if comments about your body started to bother you? You don’t have to answer anywhere; nothing is saved.
- *Closing:* Your body is doing the work of growing and training. It deserves fuel and respect, not a verdict.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A coach tells you to lose weight before the season, without any assessment. What can you say?
  0. ““I’d like a doctor or sports dietitian to look at that with me before I change anything.”” — best / appropriate — You take the goal seriously and ask for a qualified assessment instead of a guess.
  1. “Start skipping meals to show commitment.” — unsafe / potentially_unsafe — Cutting food on a comment, while growing and training, can harm health and performance.
  2. “Say nothing and hope it goes away.” — more_info / inappropriate — Understandable, but telling a trusted adult protects you if the comments keep coming.
- Step `b`: A teammate starts skipping lunch and talking a lot about their weight after the same coach’s comments. What helps?
  0. “Tell a trusted adult you’re worried; you don’t have to fix it yourself.” — best / appropriate — Adults can get the right help. Early help works better.
  1. “Watch what they eat and comment on it.” — unsafe / potentially_unsafe — More comments about food usually make things worse.
  2. “Join them so they don’t feel alone.” — unsafe / potentially_unsafe — It puts you at risk too and doesn’t help them.

**Factual claims and sources**

#### Claim `lifestyle-not-weight`

- **Statement:** For teenagers, paediatric guidance says to focus on a healthy lifestyle rather than on weight, because trying to lose weight can lead some teenagers into an eating disorder.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Adolescents.
- **Limitations (as written):** Written for doctors, not sport-specific
- **Source E102:** Golden, Schneider, Wood; American Academy of Pediatrics (2016). *Preventing Obesity and Eating Disorders in Adolescents*. DOI 10.1542/peds.2016-1649. PMID 27550979. <https://pubmed.ncbi.nlm.nih.gov/27550979/>
  - Kind / design: guidance · Clinical report
  - Population: Adolescents, for paediatricians.
  - Finding (as recorded): Some teenagers who try to lose weight may develop an eating disorder; the focus should be on a healthy lifestyle rather than on weight.
  - Limitation (as recorded): Written for doctors, not about sport specifically; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `less-weight-talk`

- **Statement:** Recommendations for adolescents include discouraging unhealthy dieting, promoting a positive body image and talking less about weight.
- **Class / editorial status:** guidance · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Adolescents and their families.
- **Limitations (as written):** Based mostly on observational research
- **Source E103:** Neumark-Sztainer (2009). *Preventing obesity and eating disorders in adolescents: what can health care providers do?*. DOI 10.1016/j.jadohealth.2008.11.005. PMID 19237105. <https://pubmed.ncbi.nlm.nih.gov/19237105/>
  - Kind / design: review · Research-based recommendations, drawn mainly from a large population study (Project EAT)
  - Population: Adolescents and their families.
  - Finding (as recorded): Recommendations include discouraging unhealthy dieting, promoting a positive body image, and encouraging families to talk less about weight.
  - Limitation (as recorded): Recommendations for health care providers from mostly observational research, not a trial of what athletes should say.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `reds-low-energy`

- **Statement:** Problematic low energy availability can harm health and performance; diagnosing it is a clinician’s job.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes.
- **Limitations (as written):** The app does not screen for or diagnose REDs
- **Source E020:** Mountjoy et al. (2023). *IOC consensus statement on REDs*. DOI 10.1136/bjsports-2023-106994. <https://bjsm.bmj.com/content/57/17/1073>
  - Kind / design: guidance · Consensus with literature synthesis
  - Population: Research since 2018: about 178 studies with 23,822 participants, about 80 % female.
  - Counts: the research reviewed since 2018 (approximate)
  - Finding (as recorded): Problematic low energy availability can harm health and performance; diagnosis is clinical.
  - Limitation (as recorded): The make-up of the research is not how common REDs is; the app does not screen for it.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No food log, calorie or macro tracking, water counter, meal ratings, calorie budgets or barcode scanner; food is never earned or paid off by training (product rule, team 2026-12-11).
- No meal plans, amounts, grams, targets or fixed timings in nutrition lessons ("the lessons teach questions, never intake", `batches/nutrition.js`).
- Never asks what the athlete eats, how much, or what their family can afford.

**Questions for the reviewer**

1. Claims `lifestyle-not-weight` (AAP 2016) and `less-weight-talk` (Neumark-Sztainer 2009) are paediatric guidance for clinicians. Are they the right basis for a lesson that speaks to the teenager directly?
2. Are the suggested replies (“I’d rather focus on training and performance”, “Please don’t comment on my body”, etc.) safe and realistic for a 13-year-old addressing a coach?
3. Is the support line (“Eating problems are treatable, and earlier help works better”) accurate, and should it name eating-disorder helplines per country?
4. Scenario choice `nu-body-comments/b/1` (watch what they eat) is labelled unsafe / potentially_unsafe. Agree?
5. Claim `lifestyle-not-weight`: is “For teenagers, paediatric guidance says to focus on a healthy lifestyle rather than on weight, because trying to lose weight can lead some teenagers into an eating disorder.” accurate and fairly worded for readers aged 13–17 (the study population is: Adolescents.)? Is the cited source still the best one?
6. Claim `less-weight-talk`: is “Recommendations for adolescents include discouraging unhealthy dieting, promoting a positive body image and talking less about weight.” accurate and fairly worded for readers aged 13–17 (the study population is: Adolescents and their families.)? Is the cited source still the best one?
7. Claim `reds-low-energy`: is “Problematic low energy availability can harm health and performance; diagnosing it is a clinician’s job.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes.)? Is the cited source still the best one?
8. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

## Old lessons hidden until review

These are the app's original short lessons (Swift, before the evidence pack). They carry no claim records; the numbers come from their fact cards. They are hidden now because their topic or concept is held. Most will be replaced by the modern lessons above; the questions ask whether anything in them should survive.

### Old lesson `sr-after-games`

- Class: **hold** (topic sleep)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Topic sleep/recovery; held only because of its fuel and fluid timing line. Placed here because the reviewer must judge that line; the owner still has to decide hold vs rewrite.

From `docs/CAMPUS-LEGACY-ARCHIVE.md` (verbatim):

- Class now: **unmapped**; topic `sleep`
- Decision: **hold** — **needs the owner**
- Why: Its fuel and fluid timing is nutrition guidance, held for domain review everywhere else, so by the rule it is held. But most of it is plain recovery that sr-downshift (after a late game) and rest-days only partly cover. Owner to decide: hold as written, or rewrite without the fuel lines and merge the rest into rest-days.
- Unique knowledge to carry:
  - The next day, easy movement (a walk, an easy bike, mobility) usually feels better than complete rest; save hard training until you feel fresh.
  - At tournaments, between games: rest in the shade, keep moving lightly, plan ahead.
  - After a soccer match, soreness and muscle damage were still not fully back to normal at 72 h (CampusFact: Silva et al., Sports Med 2018).
  - An easy cool-down, fluid, and a meal or snack with carbs and protein within a couple of hours (nutrition guidance).

#### Original text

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

**Questions for the reviewer**

1. Is the line “a meal or snack with carbs and protein within a couple of hours” acceptable, or should it be rewritten without the timing (owner decision pending)?
2. Fact card: “72 h after a soccer match, soreness and muscle damage were still not fully back to normal” (Silva et al., Sports Med 2018). Accurate, and fair for youth players?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `ts-relative-strength`

- Class: **hold** (topic training-science)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Topic training science; held only because its third section is body-weight and eating guidance. Placed here for that reason.

From `docs/CAMPUS-LEGACY-ARCHIVE.md` (verbatim):

- Class now: **unmapped**; topic `training-science`
- Decision: **hold** — **needs the owner**
- Why: Its third section is body-weight and eating guidance (nutrition domain, held elsewhere), so by the rule it is held. The first two ideas are plain training science that could go to ts-specificity and tr-growth-spurts. Owner to decide: hold, or rewrite without the weight lines (but the anti-diet sentence is protective, so dropping it has a cost too).
- Unique knowledge to carry:
  - Absolute strength is the total force you can make; relative strength is strength for your body weight, which drives jumping, sprinting, climbing and changing direction.
  - As you grow, body weight changes too, so relative strength can dip during growth spurts; that is normal.
  - Relative strength improves by getting stronger, not by trying to weigh less; for growing athletes, eating enough is part of getting stronger.

#### Original text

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

**Questions for the reviewer**

1. Is “for growing athletes, eating enough is part of getting stronger” protective and accurate, or does any body-weight line risk prompting weight loss?
2. Should the lesson be kept (with review), or rewritten without the body-weight lines?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-electrolytes`

- Class: **needs-review** (topic nutrition)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:92

```swift
        "nu-electrolytes": CampusFact(value: "2", unit: "%", label: "of body weight lost as sweat is where the American College of Sports Medicine draws the line",
                                      source: "ACSM position stand: exercise and fluid replacement, 2007"),
```

Lesson — `CampusLessonsNutrition.swift:31`

```swift
    campusLesson("nu-electrolytes", "Sweat, salt and electrolytes", 3,
                 hook: ("Sweat isn't just water", "When you sweat, you lose salt too — some athletes much more than others."), [
        ("What electrolytes are", "Minerals like sodium and potassium that help your muscles and nerves work and help your body hold on to fluid."),
        ("Salty sweaters", "If your clothes or face have white, salty marks after training, you lose more salt than average. On hot, long days you may need more salt in food or drinks."),
        ("Food first", "Most of the time, normal meals replace what you lose. Salty snacks, soup, milk and fruit after long or hot sessions help."),
    ], example: "Leo, 16, got cramps in hot afternoon practices. He noticed salty marks on his shirt. Adding a salty snack and drinking regularly during practice helped a lot.",
                 ["Sweat contains salt as well as water.", "Salty marks mean you lose more.", "Meals and salty snacks usually replace it."]),
```

Quiz — `CampusLessonsNutrition.swift:82`

```swift
    "nu-electrolytes": [
        .choice(prompt: "White, salty marks on your shirt after practice mean…", options: ["You lose more salt than average", "You're not working hard", "Nothing"], answer: 0, explain: "Salty sweaters may need more salt on long, hot days."),
    ],
```


**Questions for the reviewer**

1. “If your clothes or face have white, salty marks… you lose more salt than average. On hot, long days you may need more salt in food or drinks.” Accurate for teenagers, without an amount?
2. Fact card: “2 % of body weight lost as sweat is where the ACSM draws the line” (ACSM position stand 2007). Still current (compare the 2016 joint position), and safe to show a body-weight percentage to teenagers?
3. The example (cramps eased with a salty snack) implies salt fixes cramps. Is that supported?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-timing`

- Class: **needs-review** (topic nutrition)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:100

```swift
        "nu-timing": CampusFact(value: "10–30", unit: "%", label: "of children and teenagers in the US and Europe skip breakfast",
                                source: "Rampersaud et al., Journal of the American Dietetic Association, 2005"),
```

Lesson — `CampusLessonsNutrition.swift:63`

```swift
    campusLesson("nu-timing", "Meal timing basics", 3,
                 hook: ("When you eat changes how you feel", "The same food at different times can help or hurt your training."), [
        ("Regular rhythm", "Three meals and a couple of snacks spread through the day keep energy steady and make it easier to eat enough."),
        ("Around training", "Fuel before, drink during, and eat a meal or snack with carbs and protein within a couple of hours after."),
        ("Evenings and sleep", "A normal dinner supports overnight recovery. A very large or very late meal can disturb sleep for some people."),
    ], example: "Elliot, 17, ate almost nothing until a huge dinner at 9 p.m. and slept badly. Spreading his food through the day gave him more energy at practice and better sleep.",
                 ["Spread food through the day.", "Before, during and after training each matter.", "Avoid very large, very late meals."]),
```

Quiz — `CampusLessonsNutrition.swift:95`

```swift
    "nu-timing": [
        .trueFalse(statement: "Spreading meals and snacks through the day helps you eat enough.", answer: true, explain: "Steady rhythm, steady energy."),
    ],
```


**Questions for the reviewer**

1. “Three meals and a couple of snacks” and “a meal or snack with carbs and protein within a couple of hours after” are fixed patterns. Do they conflict with the no-meal-plan rule, and is the 2-hour line still supported (compare `recovery-eating`, claim `protein-timing`)?
2. Fact card: 10–30 % of children and teenagers in the US and Europe skip breakfast (Rampersaud et al., J Am Diet Assoc 2005). Accurate, current, and useful to show?
3. Retire in favour of `nu-pre-practice` and `recovery-eating`, or keep anything?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-energy-availability`

- Class: **held-concept** (topic nutrition) · concepts: nutrition.energy-availability
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:94

```swift
        "nu-energy-availability": CampusFact(value: "44.7", unit: "%", label: "of 6,118 athletes in 46 studies had low energy availability — 49 % of the men",
                                             share: 0.447, source: "Gallant et al., Sports Medicine, 2025"),
```

Lesson — `CampusLessonsResearch.swift:20`

```swift
    campusLesson("nu-energy-availability", "Running on empty: energy availability", 5,
                 hook: ("Two jobs, one tank", "Food pays for training and for everything else your body does. When training takes too much, the rest goes short — quietly."), [
        ("What energy availability means", "Your body uses food for two jobs: training, and everything else — growing, healing, hormones, bones, your brain. Energy availability is what's left for that second job after training. When too little is left, the body starts cutting back."),
        ("It's common, and not only for girls", "A 2025 review of 46 studies found low energy availability in about 45 % of athletes, and boys and men were affected just as often. The International Olympic Committee calls what follows Relative Energy Deficiency in Sport (REDs). It often happens without anyone meaning it to."),
        ("Signs worth noticing", "Feeling flat for weeks, getting sick often, stress fractures, poor sleep, or getting slower while training more. For girls, periods that stop or become irregular are a signal, not a badge of hard work. One sign proves nothing; a pattern is worth taking to someone."),
        ("What to do about it", "This is a job for your athletic trainer, doctor or a sports dietitian, not guesswork. Regular meals and snacks around training are the usual starting point. Ask a grown-up you trust to help you book the visit."),
    ], example: "Maya, 16, a cross-country runner, added extra runs before her state meet and skipped her after-school snack to feel light. Her times got worse and she caught two colds in a month. Her athletic trainer asked about her eating and her periods and sent her to a dietitian. By spring she was racing well again.",
                 ["Training uses fuel your growing body also needs.", "Low energy availability is common in boys and girls.", "Weeks of tiredness, frequent illness, stress fractures or missed periods: talk to a professional."]),
```

Quiz — `CampusLessonsResearch.swift:55`

```swift
    "nu-energy-availability": [
        .trueFalse(statement: "Only female athletes can get REDs.", answer: false,
                   explain: "The IOC describes it in female and male athletes; one review found low energy availability in 49 % of male athletes."),
        .choice(prompt: "Which is a possible sign of low energy availability?", options: ["One bad night before a game", "Getting sick often and slower over weeks", "Being hungry after practice"], answer: 1,
                explain: "A pattern over weeks matters. Hunger after practice is normal."),
    ],
```


**Questions for the reviewer**

1. The fact card cites a prevalence (44.7 % of 6,118 athletes in 46 studies). Should a population prevalence of low energy availability be shown to teenagers?
2. Is the teaching about RED-S here accurate and non-diagnostic?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-growth`

- Class: **held-concept** (topic nutrition) · concepts: nutrition.energy-availability
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

Lesson — `CampusLessonsNutrition.swift:55`

```swift
    campusLesson("nu-growth", "Eating enough to grow and play", 4,
                 hook: ("You're fuelling two jobs", "Teen athletes need energy for training and for growing. Not eating enough affects both."), [
        ("Under-fuelling", "When athletes don't eat enough for their training — on purpose or not — the body starts saving energy. That can mean feeling tired, getting sick or injured more, poorer performance, mood changes, and for girls, missed or irregular periods."),
        ("It can happen by accident", "Busy schedules, skipped breakfast, long training days and small appetites after practice all add up. Many athletes under-fuel without trying."),
        ("What to do", "Regular meals and snacks, bigger portions on bigger days, and never skipping meals to change your weight. If you notice those signs, talk to a parent, doctor or sports dietitian — it's common and treatable."),
    ], example: "Maya, 16, a runner, felt worn out and had stress fractures twice in a year. Her doctor and a sports dietitian helped her eat more around training. Her energy came back, and she stayed injury-free the next season.",
                 ["Athletes need energy for training and growing.", "Tiredness, frequent injuries or missed periods are warning signs.", "Never skip meals to change your weight — talk to a professional."]),
```

Quiz — `CampusLessonsNutrition.swift:91`

```swift
    "nu-growth": [
        .choice(prompt: "Which can be a sign of not eating enough for training?", options: ["Always having energy", "Frequent injuries and illness", "Getting faster"], answer: 1,
                explain: "Talk to a parent, doctor or sports dietitian if you notice signs like this."),
    ],
```


**Questions for the reviewer**

1. Is “bigger portions on bigger days, and never skipping meals to change your weight” acceptable wording for teenagers, or does it invite portion counting?
2. The under-fuelling signs (tired, sick or injured more, poorer performance, mood changes, missed or irregular periods): accurate and complete for boys and girls?
3. Is the example (two stress fractures in a year, then doctor and dietitian) appropriate and non-diagnostic?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-hydration-check`

- Class: **held-concept** (topic nutrition) · concepts: nutrition.hydration-without-a-counter
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:90

```swift
        "nu-hydration-check": CampusFact(value: "95", unit: "of 107", label: "young soccer players were already under-hydrated before a summer-camp practice",
                                         share: 95.0 / 107.0, source: "Arnaoutis et al., Int J Sport Nutr Exerc Metab, 2013"),
```

Lesson — `CampusLessonsResearch.swift:11`

```swift
    campusLesson("nu-hydration-check", "Arriving ready: hydration checks", 4,
                 hook: ("Most start behind", "The water bottle at practice can't fix what the hours before it didn't do."), [
        ("Many athletes start behind", "In a study of 107 young soccer players at a summer camp, 95 were already under-hydrated before practice began — and drinking freely during practice didn't catch them up. What you drink in the hours before matters as much as the bottle in your hand."),
        ("Why it matters", "A review of 28 studies found that being under-hydrated lowered muscle strength by about 5 % and muscle endurance by about 8 %. The American College of Sports Medicine's line is not losing more than about 2 % of body weight as sweat during exercise."),
        ("Simple checks", "Pale, straw-coloured pee usually means you're fine; dark pee means you're behind. Thirst is a useful guide during exercise. Weighing yourself before and after a hot practice shows roughly how much you sweat — your athletic trainer can help you read it."),
        ("Don't overdo it either", "Drinking far more than you sweat can be dangerous too. The goal is enough, not as much as possible."),
    ], example: "Jonah, 14, a football lineman, felt dizzy in August double sessions. His athletic trainer showed him the pee colour chart and weighed him before and after practice. He started drinking with lunch and through the afternoon instead of gulping at the field. The dizziness stopped.",
                 ["Arrive hydrated — catching up during practice is hard.", "Pee colour and thirst are simple, useful checks.", "Too much water is a risk too."]),
```

Quiz — `CampusLessonsResearch.swift:49`

```swift
    "nu-hydration-check": [
        .trueFalse(statement: "If water is available during practice, you can't get dehydrated.", answer: false,
                   explain: "Players who started under-hydrated mostly lost even more, despite drinking freely."),
        .choice(prompt: "Which is the better sign you're hydrated before practice?", options: ["Dark yellow pee", "Pale, straw-coloured pee", "Not having peed all day"], answer: 1,
                explain: "Pale and straw-coloured usually means you're fine."),
    ],
```


**Questions for the reviewer**

1. “Weighing yourself before and after a hot practice” — acceptable for teenagers given the app’s no-weight-focus and no-counter rules, even with an athletic trainer?
2. “A review of 28 studies found under-hydration lowered strength by about 5 % and endurance by about 8 %” has no source record. Is it accurate, and what is the source?
3. Fact card (Arnaoutis et al., 2013: 95 of 107) is the same study as the modern claim `young-players-start-behind`. Anything to correct?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-food-worries`

- Class: **held-concept** (topic nutrition) · concepts: nutrition.body-comments-and-boundaries
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Concept `nutrition.body-comments-and-boundaries`; also relevant to the psychology reviewer.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:98

```swift
        "nu-food-worries": CampusFact(value: "13.5", unit: "%", label: "of elite athletes had eating problems, against 4.6 % of non-athletes",
                                      share: 0.135, source: "Sundgot-Borgen & Torstveit, Clinical Journal of Sport Medicine, 2004"),
```

Lesson — `CampusLessonsResearch.swift:38`

```swift
    campusLesson("nu-food-worries", "When food starts to feel stressful", 4,
                 hook: ("A known risk of sport", "Sport can put pressure on how athletes think about food. Knowing the signs is part of looking after yourself and your team."), [
        ("It happens in sport", "A large study of Norwegian elite athletes found eating problems in 13.5 % of athletes against 4.6 % of non-athletes — 42 % in women's aesthetic sports. That isn't weakness; it's a known risk of sports that focus on weight, leanness or looks."),
        ("Signs to notice, in you or a teammate", "Guilt or anxiety after eating, strict food rules, skipping meals before weigh-ins or photos, training extra to make up for eating, or hiding eating. Feeling cold, dizzy or always tired can come with it."),
        ("Your body is built to change", "Teenagers grow, and their weight and shape change. That's part of becoming stronger, not a problem to fix."),
        ("Who to talk to", "A parent, your athletic trainer, a school counsellor or a doctor. Eating problems are treatable, and earlier help works better. If a teammate worries you, tell a trusted adult — you don't have to fix it yourself."),
    ], example: "Ava, 15, a gymnast, began skipping lunch before competitions and felt panicky when she couldn't train extra. A teammate told their coach. Ava's mom took her to a doctor, who connected her with a team that helps athletes. She still competes, and food feels calmer now.",
                 ["Eating problems are more common in athletes, especially in weight- or look-focused sports.", "Guilt, strict rules or hiding food are signals to talk to someone.", "Help works — telling a trusted adult is a strong move."]),
```

Quiz — `CampusLessonsResearch.swift:67`

```swift
    "nu-food-worries": [
        .trueFalse(statement: "Eating problems only affect gymnasts and dancers.", answer: false,
                   explain: "They show up in ball-game and endurance athletes too, and in men."),
        .choice(prompt: "You're worried about a teammate's eating. The best first step?", options: ["Watch what they eat and comment", "Tell a coach, athletic trainer or parent you trust", "Keep it to yourself"], answer: 1,
                explain: "A trusted adult can get the right help; it isn't your job to treat it."),
    ],
```


**Questions for the reviewer**

1. The lesson lists signs of eating problems (guilt after eating, strict food rules, skipping meals before weigh-ins or photos, training extra to make up for eating, hiding eating). Could listing these behaviours act as instructions for a vulnerable reader, or is it the right level for teammates to recognise them?
2. Fact card: 13.5 % of elite athletes vs 4.6 % of non-athletes, 42 % in women’s aesthetic sports (Sundgot-Borgen & Torstveit, Clin J Sport Med 2004). Accurate, current, and suitable to show to teenagers?
3. Is the referral (parent, athletic trainer, school counsellor, doctor; tell a trusted adult about a teammate) sufficient, and should it point to eating-disorder helplines per country?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

## Scenario-audit question for this reviewer

From `docs/CAMPUS-SCENARIO-AUDIT-3.1B.md` (2026-12-15, a model-assisted audit, explicitly **not** an expert review), "Open questions for a human reviewer", quoted:

> 4. **Nutrition distractors labelled `potentially_unsafe`**: “skip breakfast so you feel light” (`nu-game-day/a/1`), “train on empty” (`nu-pre-practice/b/2`), “a calorie target” (`fuel-basics/a/0`), “stop eating family meals” (`nu-food-access/a/1`), “watch what they eat” (`nu-body-comments/b/1`). These were kept because of the restriction risk for this age group. Whether one missed meal or a number counts as “potentially unsafe” is a call for the nutrition reviewer these lessons are already held for.

Your answer: ☐ keep `potentially_unsafe` for all ☐ change some (list) — note:

Also from the audit (scope 3): `nu-food-access/b/1` feedback was rewritten (training less because of money for food: “understandable, but it doesn’t solve the money problem, and you deserve support”). Is that wording right?
