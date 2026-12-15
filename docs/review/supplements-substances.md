# Outside review package: Supplements and substances

Prepared 2026-12-15 from the Campus content in `content/src/campus/` (ATHLE, iOS training and learning app). **Nothing in
this package has been reviewed by an outside expert.** Every lesson listed as held is hidden in the app until a real review
has happened and the owner records it.

## How to review

- **Reviewer asked for:** a sports pharmacist or anti-doping specialist for the supplement lessons, and an adolescent substance-use specialist (or paediatrician with that focus) for the substance lessons; one person may cover both if qualified.
- **Readers:** athletes aged **13 and up** (no upper limit), mostly high-school and college. Assume a 13-year-old may read any
  lesson alone, without a coach or parent. The app is used in several countries and is machine-translated into German,
  Spanish, French, Portuguese (Brazil), Italian and Japanese.
- **Scope:** every held supplement lesson (11) and every held substance lesson (6), plus the old lessons on these topics hidden until review.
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
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.



## Contents

- Supplements: `su-marketing`, `su-evidence`, `su-creatine`, `su-caffeine`, `su-protein`, `su-vitamins`, `su-preworkout`, `su-buffers`, `su-nitrate`, `su-bcaa-blends`, `su-sarms`, `su-anti-doping`
- Substances: `sub-alcohol`, `sub-nicotine`, `sub-vapes-pouches`, `sub-cannabis`, `sub-saying-no`, `sub-after-a-lapse`
- Old lessons hidden until review: `su-what`, `su-risks`, `su-checklist`, `su-food-first`, `su-sports-drinks`, `nu-iron`, `rc-caffeine-sleep`, `sub-alcohol-recovery`

## Supplements

### `su-marketing` — A supplement claim is not a recommendation

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 7 min · stage compare · age 13+ · revision 2 · replaces old lesson `su-marketing` · safety tags: supplements
- Change from the old lesson: Rewritten: separating a sales claim from the research, with the protein evidence.

**Why it is held**

- `supplements.what-a-supplement-can-promise`: held domain: supplements
- `supplements.contamination-and-certification`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.what-a-supplement-can-promise` — What a supplement can promise. Objective: Separate an ingredient study from a finished-product sales claim. Transfer question: Does an impressive ingredient result prove a mixed product works?
  - `obj.supplements.what-a-supplement-can-promise.ingredient-vs-product` (interpret_evidence): Tell apart evidence for one ingredient from a sales claim for a finished product with other ingredients and amounts.
  - `obj.supplements.what-a-supplement-can-promise.three-questions` (compare): Keep three questions apart: could it help in some situations, is it right for this person, and is it allowed under their sport’s rules.
  - `obj.supplements.what-a-supplement-can-promise.popular-is-not-evidence` (identify_misconception): Reject “everyone takes it” and “it’s natural” as evidence that an unknown product is safe or useful.
- Concept `supplements.contamination-and-certification` — Contamination and certification. Objective: Explain third-party batch testing reduces some uncertainty but guarantees neither safety nor eligibility. Transfer question: What does a quality seal fail to prove?
  - `obj.supplements.contamination-and-certification.what-a-seal-cannot-prove` (explain): Explain that third-party batch testing can reduce some contamination worries but can’t prove a product is safe, effective or allowed.

**Lesson text (as authored)**

- *Opening:* A product can contain a studied ingredient and still make a claim the research doesn’t support. A convincing label is the start of a question, not the end of one.
- *Example — A made-up powder:* “Science-backed explosive performance.” The linked trial used a different amount, a different product and adults doing a lab task. The label lists a “proprietary blend” without amounts. You can’t fill those gaps by assuming the company picked the best version.
- *Explanation — A useful sequence:* Find the exact claim. Ask whether the ingredient or the finished product was tested. Check who took part, what changed and what side effects were looked at. Ask whether it applies to a growing athlete. Then keep three questions apart: could it help in some situations; is it right for this person; is it allowed under their sport’s rules.
- *Evidence (guidance) — Three different questions:* Benefits depend on the ingredient and the situation; contamination and safety need an expert. Whether something is allowed depends on the date, the substance and the sport, and only the current official list answers it. — Plain line: “” — Claims: `supplements-context`, `anti-doping-current-list`
- *Evidence (empirical) — An example from research:* In healthy adults doing resistance training, protein supplements added a small amount of fat-free mass on average (0.30 kg, 95 % confidence interval 0.09 to 0.52) and a little to one-rep-max strength (2.49 kg, 0.64 to 4.33). That doesn’t mean a teenager needs powder, that the gain is all muscle, or that a product makes you sprint faster. — Plain line: “Adults on average gained a little. That’s not a reason anyone needs a powder.” — Claims: `protein-ffm`, `protein-1rm`
- *Visual — Protein supplements in adults who lift:* Extra change on top of resistance training, in healthy adults (49 studies, 1,863 people in the whole review; each outcome used a subset). Not a youth target, and fat-free mass is not all muscle. Alt text: Two separate panels. Fat-free mass: 0.30 kilograms more on average, 95 % confidence interval 0.09 to 0.52. One-rep-max strength: 2.49 kilograms more, interval 0.64 to 4.33.
- *Explanation — Quality seals:* Third-party batch testing can reduce some contamination worries. It can’t guarantee a product is safe, effective or allowed for every athlete. Never stop or change a medicine because of a lesson; questions about what’s allowed go to qualified support and the current official resources.
- *Safety (route: emergency):* If something has already been taken and someone feels unwell, get medical help. Don’t try to work out the cause in Campus.
- *Retrieval:* Why doesn’t evidence for one ingredient prove that a mixture works? → The mixture has different amounts, other ingredients and wasn’t the thing tested; the study answered a different question.
- *Reflection (optional, never saved):* What would you want to know before trusting a product claim?
- *Closing:* You don’t need to buy something to prove you take your sport seriously.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate offers you an unlabelled scoop before a match. “Everyone takes it.”
  0. “Take it: everyone does.” — unsafe / potentially_unsafe — “Everyone takes it” isn’t evidence, and you don’t know what’s in it.
  1. “Say no, and find out what it is, with qualified help if needed.” — best / appropriate — You can’t check the ingredients, dose or rules for an unlabelled scoop.
  2. “Take it, it says natural.” — unsafe / potentially_unsafe — “Natural” isn’t a safety test.

**Factual claims and sources**

#### Claim `supplements-context`

- **Statement:** Supplement benefits depend on the ingredient and the situation; contamination and safety need an expert’s assessment.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes, often adults.
- **Limitations (as written):** No supplement suits everyone; A quality seal can’t guarantee zero risk
- **The app must not read it as:** no_youth_dose
- **Source E022:** Maughan et al. (2018). *IOC consensus statement: dietary supplements and the high-performance athlete*. DOI 10.1136/bjsports-2018-099027. PMID 29540367. <https://pubmed.ncbi.nlm.nih.gov/29540367/>
  - Kind / design: guidance · Consensus
  - Population: High-performance athletes.
  - Finding (as recorded): Benefits depend on the context; safety, contamination and an expert’s assessment matter.
  - Limitation (as recorded): No supplement is recommended for everyone; certification can’t guarantee zero risk.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known
- **Source E023:** NIH Office of Dietary Supplements (null). *Dietary Supplements for Exercise and Athletic Performance*. <https://ods.od.nih.gov/factsheets/ExerciseandAthleticPerformance-HealthProfessional/>
  - Kind / design: guidance · Government evidence fact sheet
  - Population: Many ingredients and study groups, often adults.
  - Finding (as recorded): Each ingredient has its own evidence and harms; marketing can claim more than the evidence shows.
  - Limitation (as recorded): A page that changes over time; the app never turns it into doses or stacks.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `anti-doping-current-list`

- **Statement:** What is banned depends on the date, the substance, how it is taken and the sport; only the current official list can answer it.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** A saved lesson can’t clear a medicine
- **Source E024:** World Anti-Doping Agency (null). *The Prohibited List*. <https://www.wada-ama.org/en/prohibited-list>
  - Kind / design: rules · Official rules resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): What is banned depends on the date, the substance, how it is taken and the sport; check the current official list.
  - Limitation (as recorded): A saved lesson can never tell whether a medicine is allowed.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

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
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is the five-step sequence (exact claim → ingredient or product tested → who, what changed, side effects → applies to a growing athlete → keep help/safe/allowed apart) a sound teaching frame for teenagers?
2. Is the third-party testing paragraph (can reduce some contamination worries; can’t guarantee safe, effective or allowed) accurate as stated?
3. The lesson uses adult protein-supplement claims as an example of a real but small effect. Is that a fair example for this age group?
4. Claim `supplements-context`: is “Supplement benefits depend on the ingredient and the situation; contamination and safety need an expert’s assessment.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes, often adults.)? Is the cited source still the best one?
5. Claim `anti-doping-current-list`: is “What is banned depends on the date, the substance, how it is taken and the sport; only the current official list can answer it.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
6. Claim `protein-ffm`: is “In healthy adults doing resistance training, protein supplements added a small amount of fat-free mass on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
7. Claim `protein-1rm`: is “In the same adults, protein supplements added a little to one-rep-max strength on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
8. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-evidence` — Reading a supplement study in six questions

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 9 min · stage compare · age 13+ · revision 2 · replaces old lesson `su-evidence` · safety tags: supplements
- Change from the old lesson: Rewritten as six questions (who, compared with what, measured what, how sure, how long, who paid), with real examples: youth creatine studies, adult-only trials, the sponsorship review and a contamination study. Kept: adults aren’t teenagers, placebo comparisons, a lab test isn’t a game, no harm found isn’t proof of safety.

**Why it is held**

- `supplements.reading-a-supplement-study`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.reading-a-supplement-study` — Reading a supplement study. Objective: Find population, comparator, outcome, uncertainty and conflicts of interest. Transfer question: Would a short adult trial answer long-term safety for a teenager?
  - `obj.supplements.reading-a-supplement-study.who-and-compared-with-what` (interpret_evidence): Find who was studied, what the product was compared with and which performance was measured before deciding whether a result applies.
  - `obj.supplements.reading-a-supplement-study.short-trials-and-safety` (interpret_evidence): Explain why a short adult trial that found no side effects can’t answer long-term safety for a teenager.
  - `obj.supplements.reading-a-supplement-study.who-paid` (interpret_evidence): Notice who paid for a study, and explain why manufacturer-funded research more often reports favourable results and conclusions.

**Lesson text (as authored)**

- *Opening:* “Clinically studied” sounds like an answer. It is really the start of six questions, and you can ask them about any study without a science degree.
- *Explanation — Who was studied?:* Age, sex, training level, sport and health all change results. Many supplement studies are in young adult men. A result in them is a reason to ask, not proof for a fifteen-year-old swimmer or a seventeen-year-old basketball player. When a group is missing from the research, the honest answer for that group is “we don’t know”.
- *Explanation — Compared with what, and measured what?:* A fair test compares the product with a look-alike placebo, with neither the athletes nor the testers knowing who got which. Without that, expecting a benefit can create one. Then look at the outcome: a lab cycling test, a blood marker or a strength test is not a game, a race or a skill. “Improved performance” always needs the follow-up: which performance?
- *Visual — Six questions for any supplement study:* A reasoning framework, a teaching model: it helps you read a study, it can’t tell you whether a product suits you. Alt text: Six questions in a row: who was studied, compared with what, what was measured, how sure are the results, for how long, and who paid.
- *Evidence (empirical) — How sure, and in whom: an example:* A review of creatine in young athletes found 13 studies with 268 participants, mean ages 11.5 to 18.2. Study quality was poor, results on performance were inconsistent, and none was designed to study safety. A 2026 review of 5 studies found no consistent short-term safety signals and asked for longer research. That is what thin evidence looks like: few people, short time, mixed results. — Plain line: “Few, small, short studies can’t answer long-term questions.” — Claims: `creatine-youth-gap`, `creatine-youth-short-term`
- *Explanation — How long?:* Most supplement trials last weeks. Growth, bones, hormones and habits play out over years. A short trial in adults can’t answer long-term safety for a teenager, and “no side effects were found” only means none were found in those people, in that time, with that product.
- *Evidence (empirical) — Who paid?:* A Cochrane review of drug and device research found that studies sponsored by the manufacturer more often reported favourable results (risk ratio 1.27, 95 % CI 1.17 to 1.37) and favourable conclusions (1.34, 1.19 to 1.51) than studies with other sponsors. That was about medicines and devices, not supplements, and it doesn’t mean any one sponsored study is wrong. It means funding is worth noticing, along with whether independent groups found the same. — Plain line: “Studies paid for by the maker lean favourable more often.” — Claims: `sponsorship-results`, `sponsorship-conclusions`
- *Visual — Who paid can tilt the result:* Risk ratios from a Cochrane review of drug and device studies: industry-sponsored versus other studies. 1 means no difference. About medicines and devices, not supplements, and not proof that any one study is wrong. Alt text: Two estimates on a ratio scale with 1 marked as no difference. Favourable efficacy results: risk ratio 1.27, 95 % confidence interval 1.17 to 1.37. Favourable conclusions: 1.34, interval 1.19 to 1.51. Both above 1.
- *Evidence (empirical) — The study tested an ingredient, not your tub:* Even a good study tested a specific product. In one international analysis, 94 of 634 supplements contained anabolic steroids that weren’t on the label. Those products are more than twenty years old, but the lesson holds: research on an ingredient can’t tell you what is in the product you are holding. — Plain line: “A study can’t check the contents of the tub in front of you.” — Claims: `undeclared-steroids`
- *Example — A made-up advert, taken apart:* “Clinically proven to boost power by 20 %.” Behind it: one study, ten men aged 22 to 30, a bike test in a lab, four weeks long, paid for by the brand, with no placebo group. Who? Not teenagers. Compared with what? Nothing. Measured what? A lab bike test. How sure? Ten people. How long? Four weeks. Who paid? The seller. Six answers, and none of them is about you.
- *Retrieval:* Would a short adult trial answer long-term safety for a teenager? → No. It studied different people over weeks, not a growing body over years, and it tested one product; “no side effects found” only describes that group in that time. (misconception addressed: “No side effects in a study means it’s safe for everyone.”)
- *Reflection (optional, never saved):* Think of a product claim you’ve seen recently. Which of the six questions would it struggle to answer?
- *Closing:* You don’t need to read every study. You need to know which questions a study can and can’t answer.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A post links a study: “Product X improved sprint times.” What is the first thing worth checking?
  0. “Who was studied, and what it was compared with.” — best / appropriate — Without those two answers you can’t know whether the result applies to you or is just expectation.
  1. “How many likes the post has.” — unsafe / misconception — Popularity isn’t evidence.
  2. “Whether the study is recent.” — more_info / needs_more_information — Useful, but a new study in the wrong people with no placebo still can’t answer your question.
- Step `b`: The study ran for six weeks in adults and found no side effects. Your friend says that proves it’s safe for you. What fits?
  0. ““It found none in adults over six weeks. It can’t tell us about teenagers over years, or about the product we’d buy.”” — best / appropriate — You named the limits: who, how long and what was tested.
  1. ““Then it’s safe.”” — unsafe / potentially_unsafe — No harm found in a short adult study is not proof of long-term safety for a teenager.

**Factual claims and sources**

#### Claim `creatine-youth-gap`

- **Statement:** A review of creatine in young athletes found 13 studies with 268 participants (mean ages 11.5 to 18.2), mostly soccer players or swimmers; study quality was poor, findings on performance were inconsistent, and no study was designed to address safety.
- **Class / editorial status:** empirical · insufficient · source_checked (sources checked against the source, not an expert review)
- **Population:** Children and teenage athletes in creatine studies.
- **Limitations (as written):** Missing evidence is not proof of harm; Adult benefit can’t settle what suits a teenager
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E039:** Metzger GA et al. (2023). *Creatine supplementation in the pediatric and adolescent athlete*. DOI 10.1016/j.jor.2023.03.010. PMID 37008451. <https://pubmed.ncbi.nlm.nih.gov/37008451/>
  - Kind / design: review · Literature review
  - Population: Research on children and teenage athletes.
  - Finding (as recorded): Points out gaps in what is known about safety and benefit for teenagers.
  - Limitation (as recorded): Missing evidence is not proof of harm; adult benefit can’t settle what suits a teenager.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `creatine-youth-short-term`

- **Statement:** A 2026 systematic review found 5 studies in adolescents and physically active youth (some with medical conditions) with no consistent short-term safety signals for kidneys, liver or heart-and-metabolism markers, and asked for larger and longer studies.
- **Class / editorial status:** empirical · insufficient · source_checked (sources checked against the source, not an expert review)
- **Population:** Adolescents and active young people, some with medical conditions.
- **Limitations (as written):** Only 5 studies; Short follow-up; No signal found is not proof of long-term safety
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E040:** Rubinchuk A et al. (2026). *Evaluating creatine monohydrate safety in adolescents*. DOI 10.7759/cureus.106808. PMID 42124755. <https://pmc.ncbi.nlm.nih.gov/articles/PMC13158627/>
  - Kind / design: review · Systematic review
  - Population: Teenage athletes and young people, some with medical conditions.
  - Finding (as recorded): No consistent short-term safety signals in the included studies.
  - Limitation (as recorded): Short follow-up and mixed groups; no signal found is not proof of long-term safety for every teenager.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `sponsorship-results`

- **Statement:** Drug and device studies sponsored by the manufacturer more often reported favourable efficacy results than studies with other sponsors.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Research papers on drugs and devices.
- **Outcome / comparator:** Favourable efficacy results vs Non-industry sponsorship
- **Number:** ratio = 1.27 (95 % confidence interval 1.17 to 1.37)
- **Sample:** studies 25, totalParticipantsMissing not_applicable, outcomeParticipantsMissing not_applicable
- **Limitations (as written):** Drugs and devices, not supplements; Not proof any single study is wrong
- **The app must not read it as:** no_percentage_conversion, no_causal_language
- **Source E162:** Lundh et al. (2017). *Industry sponsorship and research outcome*. DOI 10.1002/14651858.MR000033.pub3. PMID 28207928. <https://pmc.ncbi.nlm.nih.gov/articles/PMC8132492/>
  - Kind / design: meta_analysis · Cochrane methodology review
  - Population: Studies of drugs and medical devices (research papers, not people).
  - Counts: 75 papers comparing industry-sponsored with other studies
  - Finding (as recorded): Industry-sponsored studies more often had favourable efficacy results (RR 1.27, 95 % CI 1.17 to 1.37; 25 papers) and favourable conclusions (RR 1.34, 95 % CI 1.19 to 1.51; 29 papers) than studies with other sponsors.
  - Limitation (as recorded): About drug and device studies, not supplements; sponsorship is one thing to notice, not proof a study is wrong.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `sponsorship-conclusions`

- **Statement:** They also more often drew favourable conclusions.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Research papers on drugs and devices.
- **Outcome / comparator:** Favourable conclusions vs Non-industry sponsorship
- **Number:** ratio = 1.34 (95 % confidence interval 1.19 to 1.51)
- **Sample:** studies 29, totalParticipantsMissing not_applicable, outcomeParticipantsMissing not_applicable
- **Limitations (as written):** Low-quality evidence for this outcome; Drugs and devices, not supplements
- **The app must not read it as:** no_percentage_conversion, no_causal_language
- **Source E162:** Lundh et al. (2017). *Industry sponsorship and research outcome*. DOI 10.1002/14651858.MR000033.pub3. PMID 28207928. <https://pmc.ncbi.nlm.nih.gov/articles/PMC8132492/>
  - Kind / design: meta_analysis · Cochrane methodology review
  - Population: Studies of drugs and medical devices (research papers, not people).
  - Counts: 75 papers comparing industry-sponsored with other studies
  - Finding (as recorded): Industry-sponsored studies more often had favourable efficacy results (RR 1.27, 95 % CI 1.17 to 1.37; 25 papers) and favourable conclusions (RR 1.34, 95 % CI 1.19 to 1.51; 29 papers) than studies with other sponsors.
  - Limitation (as recorded): About drug and device studies, not supplements; sponsorship is one thing to notice, not proof a study is wrong.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `undeclared-steroids`

- **Statement:** Of 634 non-hormonal supplements bought in 13 countries, 94 contained anabolic steroids not declared on the label.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Supplements bought 2000–2001.
- **Number:** count = undefined
- **Limitations (as written):** More than twenty years old
- **The app must not read it as:** no_personal_prediction
- **Source E163:** Geyer et al. (2004). *Analysis of non-hormonal nutritional supplements for anabolic-androgenic steroids — results of an international study*. DOI 10.1055/s-2004-819955. PMID 14986195. <https://pubmed.ncbi.nlm.nih.gov/14986195/>
  - Kind / design: study · Laboratory analysis of supplements bought in shops and online
  - Population: 634 non-hormonal supplements from 215 suppliers in 13 countries, bought 2000–2001 (products, not people).
  - Counts: 634 products tested
  - Finding (as recorded): 94 of 634 (14.8 %) contained anabolic-androgenic steroids not declared on the label; no reliable result for 66 (10.4 %).
  - Limitation (as recorded): Products from more than twenty years ago; it shows that labels can be wrong, not how often they are wrong today.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Are the six questions (who, compared with what, measured what, how long, who paid, what’s in the product) the right ones? Anything missing (e.g. dose, effect size vs significance)?
2. Claim `undeclared-steroids` (94 of 634 non-hormonal supplements, 13 countries) comes from a study around 2004. Is it still a fair illustration, or is a newer contamination study needed?
3. Scenario choice `su-evidence/b/1` (“a short adult study shows it’s safe”): see the scenario-audit question at the end.
4. Claim `creatine-youth-gap`: is “A review of creatine in young athletes found 13 studies with 268 participants (mean ages 11.5 to 18.2), mostly soccer players or swimmers; study quality was poor, findings on performance were inconsistent, and no study was designed to address safety.” accurate and fairly worded for readers aged 13–17 (the study population is: Children and teenage athletes in creatine studies.)? Is the cited source still the best one?
5. Claim `creatine-youth-short-term`: is “A 2026 systematic review found 5 studies in adolescents and physically active youth (some with medical conditions) with no consistent short-term safety signals for kidneys, liver or heart-and-metabolism markers, and asked for larger and longer studies.” accurate and fairly worded for readers aged 13–17 (the study population is: Adolescents and active young people, some with medical conditions.)? Is the cited source still the best one?
6. Claim `sponsorship-results`: is “Drug and device studies sponsored by the manufacturer more often reported favourable efficacy results than studies with other sponsors.” accurate and fairly worded for readers aged 13–17 (the study population is: Research papers on drugs and devices.)? Is the cited source still the best one?
7. Claim `sponsorship-conclusions`: is “They also more often drew favourable conclusions.” accurate and fairly worded for readers aged 13–17 (the study population is: Research papers on drugs and devices.)? Is the cited source still the best one?
8. Claim `undeclared-steroids`: is “Of 634 non-hormonal supplements bought in 13 countries, 94 contained anabolic steroids not declared on the label.” accurate and fairly worded for readers aged 13–17 (the study population is: Supplements bought 2000–2001.)? Is the cited source still the best one?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-creatine` — Creatine: studied in adults, thin in teenagers

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 8 min · stage compare · age 13+ · revision 2 · replaces old lesson `su-creatine` · safety tags: supplements
- Change from the old lesson: Rewritten around what creatine was studied for (repeated short, hard efforts, mostly in adults), the youth reviews (few studies, no consistent short-term safety signals, safety not studied long term) and the details a qualified adviser needs. Kept: training, food and sleep come first; no dosing. Dropped the unsourced claim about what every paediatric organisation advises about creatine by name.

**Why it is held**

- `supplements.creatine-literacy`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.creatine-literacy` — Creatine literacy. Objective: Describe the studied role of creatine in repeated high-intensity activity without a dosing protocol. Transfer question: What age, health and sport details would a qualified adviser need?
  - `obj.supplements.creatine-literacy.studied-role` (explain): Describe creatine’s role in the muscle’s fastest energy system and why studied effects were small and larger for repeated short efforts.
  - `obj.supplements.creatine-literacy.adult-vs-teen-evidence` (interpret_evidence): Keep adult creatine evidence apart from the few short studies in teenagers, rejecting both “dangerous” and “proven for everyone”.
  - `obj.supplements.creatine-literacy.what-an-adviser-needs` (identify_missing_info): Name the details a qualified adviser would need first: age and growth, health conditions, medicines, eating, the sport’s demands and drug testing.

**Lesson text (as authored)**

- *Opening:* Creatine has more research behind it than almost any other supplement. That is exactly why the details matter: what it was studied for, in whom, and what is still unknown.
- *Explanation — What creatine is:* Your body makes creatine, and meat and fish contain it. Muscles use it to refill their fastest energy system, the one behind a sprint, a jump or a heavy lift. The idea behind creatine products is to top that store up, so short, hard efforts can be repeated a little better.
- *Evidence (empirical) — What it was studied for:* A meta-analysis of 100 placebo-controlled studies found small effects overall. They were larger for repeated short bouts (effect size 0.25) than single bouts (0.18), and larger for lab tasks (0.25) than for field tasks such as running and swimming (0.14), where creatine did not appear to help. Most participants were adults, and the abstract gives no intervals. — Plain line: “In adults: small effects, clearest in repeated short, hard efforts in the lab.” — Claims: `creatine-repeated-bouts`
- *Evidence (empirical) — What is known in teenagers:* A review of creatine in young athletes found 13 studies with 268 participants, mean ages 11.5 to 18.2, mostly soccer players and swimmers. Study quality was poor, performance findings were inconsistent, and no study was designed to look at safety. A 2026 review of 5 studies in adolescents and active young people found no consistent short-term safety signals for kidneys, liver or heart-and-metabolism markers, and asked for larger, longer studies. Both statements are true at once: no harm was found in short studies, and long-term safety in healthy teenagers hasn’t been studied well. — Plain line: “Few, small, short studies in teenagers: no clear benefit, no clear harm, and much still unknown.” — Claims: `creatine-youth-gap`, `creatine-youth-short-term`
- *Visual — What is known, what isn’t, who decides:* A teaching model: three separate boxes. A full first box doesn’t fill the other two. Alt text: Three columns. Adult research: small effects, clearest in repeated short hard efforts in the lab. Teen research: few small studies, short follow-up, safety not well studied. Who decides: a doctor or sports dietitian with your parents, knowing your age, health, medicines and sport rules.
- *Evidence (guidance) — What paediatricians weigh:* A paediatric society report points out that puberty itself brings large gains in strength and performance, and that for most young athletes performance-enhancing substances add no significant gains beyond puberty, sensible eating and training. It also raises concerns about contaminated products. — Plain line: “While you are growing, training, food and sleep do most of the work.” — Claims: `youth-pes-puberty`
- *Explanation — Neither alarm nor reassurance:* Two easy stories are both wrong. “Creatine is dangerous for teenagers” goes beyond the evidence: short studies didn’t find consistent harm. “Creatine is proven safe and effective for everyone” goes beyond it too: the strong evidence is in adults, the teen studies are few and short, and a product can contain things that aren’t on the label. The honest answer is that it depends on the person, the sport and the product, and that is a conversation, not a download.
- *Explanation — What a qualified adviser would ask:* A doctor or sports dietitian would want to know your age and how far through growing you are, any health conditions such as kidney problems, any medicines, what you eat, what your sport actually asks of you, and whether you are drug-tested. Those questions are why this lesson gives no amounts and no plan: the answer is personal, and for a teenager it includes a parent.
- *Example — A made-up conversation:* Jonas, 16, a football defender, saw a creatine video and asked his club’s sports dietitian. She asked about his training, sleep, meals, any kidney or other health problems and whether his league tests. He trained twice a week in the gym and often skipped breakfast. They agreed to sort out training consistency and breakfast first and to talk again with his parents later in the season.
- *Retrieval:* What age, health and sport details would a qualified adviser need before discussing creatine with you? → Your age and stage of growth, health conditions such as kidney problems, medicines, what you eat, what your sport demands, and whether you are drug-tested; and, as a teenager, a parent in the conversation. (misconception addressed: “Lots of studies in adults settle the question for teenagers.”)
- *Reflection (optional, never saved):* Which part of your sport is a short, repeated, hard effort, and which part is skill, decisions or endurance?
- *Closing:* Strength while you are growing is built by training, food, sleep and time. Questions about a product belong with someone who knows you.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate says: “Creatine is the most researched supplement, so it’s proven for us.” What is the most accurate reply?
  0. ““Most of that research is in adults. For teenagers there are only a few short studies, so it’s a question for a doctor or dietitian.”” — best / appropriate — You kept the adult evidence and the teen evidence apart.
  1. ““Creatine is dangerous, everyone knows that.”” — more_info / misconception — Short studies haven’t found consistent harm. Overstating risk is as unhelpful as overstating benefit.
  2. ““Then I’ll buy what the gym sells and work out the amount online.”” — unsafe / potentially_unsafe — An amount from the internet skips the person who knows your health, and the product may not match its label.
- Step `b`: You play basketball and want a quicker first step. What is the most useful next step?
  0. “Ask your coach what training would help, and bring any supplement question to a doctor or sports dietitian with a parent.” — best / appropriate — Training builds the first step; the supplement question goes to someone who can answer it for you.
  1. “Keep training as you are and drop the supplement idea.” — reasonable / reasonable_alternative — Always a fine choice. Asking your coach about training can still help.

**Factual claims and sources**

#### Claim `creatine-repeated-bouts`

- **Statement:** Across 100 placebo-controlled creatine studies, effects were small; they were larger for repeated short bouts (0.25) than single bouts (0.18) and for lab tasks (0.25) than field tasks such as running and swimming (0.14), where creatine did not appear effective.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Participants in creatine studies, largely adults.
- **Limitations (as written):** Mostly adults; Effect sizes given without intervals in the abstract; Lab tasks are not games
- **The app must not read it as:** no_percentage_conversion, no_youth_dose, no_personal_prediction
- **Source E150:** Branch (2003). *Effect of creatine supplementation on body composition and performance: a meta-analysis*. DOI 10.1123/ijsnem.13.2.198. PMID 12945830. <https://pubmed.ncbi.nlm.nih.gov/12945830/>
  - Kind / design: meta_analysis · Meta-analysis of randomised, placebo-controlled, blinded studies
  - Population: Human participants in creatine studies (men and women, trained and untrained), largely adults.
  - Counts: 96 peer-reviewed papers (100 studies); participant total not given in the abstract
  - Finding (as recorded): Small but significant effect sizes. Repetitive-bout tasks 0.25 versus single-bout 0.18; laboratory tasks 0.25 versus field tasks such as running and swimming 0.14. Effects were greatest for repeated laboratory tasks of 30 s or less and for upper-body exercise. Creatine did not appear effective for running and swimming performance. No differences between men and women or trained and untrained people.
  - Limitation (as recorded): Old (2003), mostly adult studies, reported as mean ± SE without confidence intervals in the abstract; lab tasks are not games; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `creatine-youth-gap`

- **Statement:** A review of creatine in young athletes found 13 studies with 268 participants (mean ages 11.5 to 18.2), mostly soccer players or swimmers; study quality was poor, findings on performance were inconsistent, and no study was designed to address safety.
- **Class / editorial status:** empirical · insufficient · source_checked (sources checked against the source, not an expert review)
- **Population:** Children and teenage athletes in creatine studies.
- **Limitations (as written):** Missing evidence is not proof of harm; Adult benefit can’t settle what suits a teenager
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E039:** Metzger GA et al. (2023). *Creatine supplementation in the pediatric and adolescent athlete*. DOI 10.1016/j.jor.2023.03.010. PMID 37008451. <https://pubmed.ncbi.nlm.nih.gov/37008451/>
  - Kind / design: review · Literature review
  - Population: Research on children and teenage athletes.
  - Finding (as recorded): Points out gaps in what is known about safety and benefit for teenagers.
  - Limitation (as recorded): Missing evidence is not proof of harm; adult benefit can’t settle what suits a teenager.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `creatine-youth-short-term`

- **Statement:** A 2026 systematic review found 5 studies in adolescents and physically active youth (some with medical conditions) with no consistent short-term safety signals for kidneys, liver or heart-and-metabolism markers, and asked for larger and longer studies.
- **Class / editorial status:** empirical · insufficient · source_checked (sources checked against the source, not an expert review)
- **Population:** Adolescents and active young people, some with medical conditions.
- **Limitations (as written):** Only 5 studies; Short follow-up; No signal found is not proof of long-term safety
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E040:** Rubinchuk A et al. (2026). *Evaluating creatine monohydrate safety in adolescents*. DOI 10.7759/cureus.106808. PMID 42124755. <https://pmc.ncbi.nlm.nih.gov/articles/PMC13158627/>
  - Kind / design: review · Systematic review
  - Population: Teenage athletes and young people, some with medical conditions.
  - Finding (as recorded): No consistent short-term safety signals in the included studies.
  - Limitation (as recorded): Short follow-up and mixed groups; no signal found is not proof of long-term safety for every teenager.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `youth-pes-puberty`

- **Statement:** A paediatric society report says puberty brings large gains in strength and performance and that, for most young athletes, performance-enhancing substances add no significant gains beyond puberty, appropriate nutrition and training; it raises concerns about contamination and a link with later steroid use.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children and adolescents.
- **Limitations (as written):** A US clinical report; Advice for doctors, not a study
- **The app must not read it as:** no_youth_dose
- **Source E151:** LaBotz, Griesemer; American Academy of Pediatrics Council on Sports Medicine and Fitness (2016). *Use of Performance-Enhancing Substances*. DOI 10.1542/peds.2016-1300. PMID 27354458. <https://pubmed.ncbi.nlm.nih.gov/27354458/>
  - Kind / design: guidance · Clinical report of a paediatric professional society
  - Population: Children and adolescents.
  - Finding (as recorded): Performance-enhancing substances, including legal over-the-counter supplements, are used by young people for sport and appearance. Concerns include high rates of product contamination, a link with later anabolic steroid use, and effects on the focus and experience of youth sport. Puberty brings large gains in strength and performance; for most young athletes these substances do not produce significant gains beyond puberty plus appropriate nutrition and training.
  - Limitation (as recorded): A US society report from 2016, checked at abstract level; it is advice for doctors, not a study.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is “neither alarm nor reassurance” the right stance for 13–17-year-olds given the youth evidence in `creatine-youth-gap` and `creatine-youth-short-term`?
2. Claim `creatine-youth-short-term` cites a 2026 systematic review. Please confirm it exists as described (5 studies, no consistent short-term safety signals) and is the right source.
3. Claim `youth-pes-puberty` (paediatric society report) says performance-enhancing substances add no significant gains beyond puberty, nutrition and training for most young athletes. Is the paraphrase accurate?
4. Are the questions a qualified adviser would ask (age, growth, kidney conditions, medicines, diet, sport, drug-testing) complete?
5. Claim `creatine-repeated-bouts`: is “Across 100 placebo-controlled creatine studies, effects were small; they were larger for repeated short bouts (0.25) than single bouts (0.18) and for lab tasks (0.25) than field tasks such as running and swimming (0.14), where creatine did not appear effective.” accurate and fairly worded for readers aged 13–17 (the study population is: Participants in creatine studies, largely adults.)? Is the cited source still the best one?
6. Claim `creatine-youth-gap`: is “A review of creatine in young athletes found 13 studies with 268 participants (mean ages 11.5 to 18.2), mostly soccer players or swimmers; study quality was poor, findings on performance were inconsistent, and no study was designed to address safety.” accurate and fairly worded for readers aged 13–17 (the study population is: Children and teenage athletes in creatine studies.)? Is the cited source still the best one?
7. Claim `creatine-youth-short-term`: is “A 2026 systematic review found 5 studies in adolescents and physically active youth (some with medical conditions) with no consistent short-term safety signals for kidneys, liver or heart-and-metabolism markers, and asked for larger and longer studies.” accurate and fairly worded for readers aged 13–17 (the study population is: Adolescents and active young people, some with medical conditions.)? Is the cited source still the best one?
8. Claim `youth-pes-puberty`: is “A paediatric society report says puberty brings large gains in strength and performance and that, for most young athletes, performance-enhancing substances add no significant gains beyond puberty, appropriate nutrition and training; it raises concerns about contamination and a link with later steroid use.” accurate and fairly worded for readers aged 13–17 (the study population is: Children and adolescents.)? Is the cited source still the best one?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-caffeine` — Caffeine borrows from tonight

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 7 min · stage compare · age 13+ · revision 2 · replaces old lesson `su-caffeine` · safety tags: supplements
- Change from the old lesson: Rewritten as a tradeoff: adult performance evidence (mostly young men), the sleep cost in adults, energy drinks in young people (associations with short sleep), and paediatric guidance on energy drinks. Kept: caffeine is a stimulant and needing it is a signal. Removed the unsourced claim that teenagers react more strongly per kilogram.

**Why it is held**

- `supplements.caffeine-and-energy-drinks`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.caffeine-and-energy-drinks` — Caffeine and energy drinks. Objective: Discuss alertness, sleep tradeoffs and variability without recommending youth use. Transfer question: Why is a late-session stimulant not simply free energy?
  - `obj.supplements.caffeine-and-energy-drinks.borrowed-alertness` (explain): Explain how caffeine makes you feel more awake, why it can still be working at bedtime, and why people differ in how it affects them.
  - `obj.supplements.caffeine-and-energy-drinks.look-for-the-cause` (evaluate_decision): Look for the likely cause of feeling slow before practice, such as sleep, food or a long day, instead of reaching for an energy drink.
  - `obj.supplements.caffeine-and-energy-drinks.stimulant-warning-signs` (apply): Treat a racing heart and shakiness after stimulants as a reason to stop, tell an adult and get medical help if it doesn’t settle.

**Lesson text (as authored)**

- *Opening:* Caffeine is so normal that it is easy to forget it is a stimulant drug. It can make you feel more alert, and it can quietly take something back the same night.
- *Explanation — What it is and where it hides:* Caffeine is in coffee, tea, cola, energy drinks, many pre-workouts, some gums and gummies, and “focus” products. It blocks a signal in the brain that builds up sleep pressure through the day, so you feel more awake. That same effect is why it can still be working at bedtime.
- *Evidence (empirical) — What adult studies show:* An umbrella review of 21 meta-analyses found that caffeine improved many kinds of exercise performance on average. Most of the people studied were young men, and not every analysis gave a clear direction once the spread between studies was considered: some people respond less, or not at all. None of this was in teenagers. — Plain line: “In adults, a small average boost; not everyone responds, and teenagers weren’t studied.” — Claims: `caffeine-adult-performance`
- *Evidence (empirical) — The cost the advert leaves out:* Across adult sleep studies, caffeine shortened the next night’s total sleep by 45.3 minutes on average (95 % CI 29.0 to 61.5 minutes less), based on 37 effects and 340 people. Amounts and timing varied, so it isn’t a personal cut-off, but it shows the trade: alertness now, sleep later. — Plain line: “Caffeine can cut the following night’s sleep.” — Claims: `caffeine-sleep`
- *Visual — Caffeine and the next night:* Total sleep time in adults (37 effects, 340 people), shown as a signed difference: the source says “45.3 minutes less”. No personal cut-off and no caffeine advice for teenagers. Alt text: One estimate of minus 45.3 minutes with a 95 % confidence interval from minus 61.5 to minus 29.0 minutes, below the zero line.
- *Evidence (empirical) — Energy drinks and young people:* A systematic review of 57 studies in young people up to 21 found energy drink use associated with short sleep, poor sleep quality and lower school performance. These are links; the authors say longer studies are needed to show cause. A paediatric society report says sports drinks and energy drinks are different products, and that the caffeine and other stimulants in energy drinks have no place in the diet of children and adolescents. — Plain line: “Energy drinks go with worse sleep in young people, and paediatricians advise against them.” — Claims: `energy-drinks-youth-sleep`, `energy-drinks-youth-aap`
- *Explanation — Why a late stimulant isn’t free energy:* A can before an evening practice can feel like extra energy. Part of it is borrowed: from tonight’s sleep, and so from tomorrow’s recovery, mood and focus. Tired the next day, it is tempting to reach for another can, and a loop starts. People also differ a lot in how strongly and how long caffeine affects them, so a friend who “sleeps fine” tells you little about you.
- *Explanation — Feeling you need it is information:* If you feel you can’t get through practice without caffeine, that is worth listening to. Short sleep, too little food before training, a hard week or stress are common reasons. Fixing the cause helps more than covering the symptom.
- *Example — A made-up week:* Mara, 15, a volleyball player, drank an energy drink before her 6 pm practices. She trained fine but lay awake late on those nights and felt flat in the mornings. She swapped the can for a snack and water after school, and kept a note of how she slept. She also mentioned the energy drinks to her doctor at a check-up.
- *Safety (route: emergency):* Chest pain, a racing or irregular heartbeat that doesn’t settle, fainting or confusion after caffeine or any stimulant needs emergency help straight away.
- *Product rule — What ATHLE does:* Campus explains caffeine; it never suggests an amount or a time, and nothing in your plan depends on it. If late practices or short nights keep coming up, the check-in and your sleep data are the places ATHLE uses, never a stimulant.
- *Retrieval:* Why is a late-session stimulant not simply free energy? → Because the alertness is partly borrowed: caffeine can still be working at bedtime and shorten sleep, which costs tomorrow’s recovery and focus; and people differ in how strongly it affects them. (misconception addressed: “If I can fall asleep eventually, caffeine didn’t affect my sleep.”)
- *Reflection (optional, never saved):* On which days do you most want something to wake you up, and what usually happened the night before?
- *Closing:* Sleep is the energy that doesn’t send a bill the next day.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: It’s 5 pm, practice is at 6, and you feel slow. A teammate offers an energy drink. What fits best?
  0. “Have a snack and water, and think about why you’re slow today: sleep, food or a long day.” — best / appropriate — It treats the likely cause without borrowing from tonight’s sleep.
  1. “Drink it: it’s only one can.” — unsafe / potentially_unsafe — Paediatric guidance advises young people against energy drinks, and late caffeine can cost sleep.
  2. “Skip practice.” — more_info / needs_more_information — Sometimes rest is right, especially if you feel ill. If you’re just slow, telling your coach is a better first step.
- Step `b`: After a pre-workout and a coffee, your heart is racing and you feel shaky. What now?
  0. “Stop training, sit down, tell your coach or an adult, and get medical help if it doesn’t settle or you feel chest pain or faint.” — best / appropriate — A racing heart with shakiness after stimulants needs attention, not pushing through.
  1. “Keep going: it will wear off.” — unsafe / potentially_unsafe — Training on through a racing heart can be dangerous.

**Factual claims and sources**

#### Claim `caffeine-adult-performance`

- **Statement:** An umbrella review of 21 meta-analyses found caffeine improved many kinds of exercise performance on average in adults, mostly young men; not every analysis gave a definite direction once the spread between studies was considered.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Adults, mostly young men.
- **Limitations (as written):** Not teenagers; Averages hide people who respond differently
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E152:** Grgic et al. (2020). *Wake up and smell the coffee: caffeine supplementation and exercise performance — an umbrella review of 21 published meta-analyses*. DOI 10.1136/bjsports-2018-100278. PMID 30926628. <https://pubmed.ncbi.nlm.nih.gov/30926628/>
  - Kind / design: review · Umbrella review of meta-analyses
  - Population: Mostly young men in the underlying studies.
  - Counts: 11 reviews containing 21 meta-analyses
  - Finding (as recorded): Caffeine improved performance across many exercise tasks on average, with evidence mostly of moderate quality (some low to very low). Not all analyses gave a definite direction when the 95 % prediction interval was considered. Most individual studies were in young men; more studies are needed in women and other groups.
  - Limitation (as recorded): Adults, mostly young men; says nothing about suitability for teenagers; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `caffeine-sleep`

- **Statement:** In studies of adults, caffeine shortened the following night’s total sleep on average.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Adults in caffeine and sleep studies.
- **Outcome / comparator:** Total sleep time vs No caffeine
- **Number:** meanDifference = -45.3 (95 % confidence interval -61.5 to -29)
- **Sample:** studies 24, effects 37, totalParticipants 340, outcomeParticipants 340
- **Limitations (as written):** Dose, timing and people vary; No personal cut-off and no caffeine advice for teenagers
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E038:** Gardiner et al. (2023). *The effect of caffeine on subsequent sleep*. DOI 10.1016/j.smrv.2023.101764. <https://doi.org/10.1016/j.smrv.2023.101764>
  - Kind / design: meta_analysis · Systematic review and meta-analysis
  - Population: Adults in caffeine and sleep studies.
  - Counts: total-sleep-time analysis: 37 effects, n = 340 (24 studies overall)
  - Finding (as recorded): Total sleep time was 45.3 minutes shorter than control (95 % CI 29.0–61.5 minutes shorter).
  - Limitation (as recorded): Dose, timing and people vary; no personal cut-off and no caffeine advice for teenagers.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `energy-drinks-youth-sleep`

- **Statement:** A systematic review of 57 studies in young people up to 21 found energy drink use associated with short sleep, poor sleep quality and lower school performance; the authors say longer studies are needed to show cause.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Children and young people up to 21.
- **Limitations (as written):** Associations, not proof of cause
- **The app must not read it as:** no_causal_language, no_personal_prediction
- **Source E154:** Ajibo et al. (2024). *Consumption of energy drinks by children and young people: a systematic review examining evidence of physical effects and consumer attitudes*. DOI 10.1016/j.puhe.2023.08.024. PMID 38228408. <https://pubmed.ncbi.nlm.nih.gov/38228408/>
  - Kind / design: review · Systematic review with narrative synthesis (weak studies excluded)
  - Population: Children and young people up to 21 years.
  - Counts: 57 studies published January 2016 to July 2022
  - Finding (as recorded): Energy drink consumption was associated with short sleep duration, poor sleep quality and low academic performance, among other adverse outcomes. The authors say longitudinal studies are needed to establish causality.
  - Limitation (as recorded): Mostly associations, not proof of cause; English-language studies only.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `energy-drinks-youth-aap`

- **Statement:** A paediatric society report says sports drinks and energy drinks are different products, and that the caffeine and other stimulants in energy drinks have no place in the diet of children and adolescents.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children and adolescents.
- **Limitations (as written):** A US report from 2011
- **Source E153:** American Academy of Pediatrics Committee on Nutrition and Council on Sports Medicine and Fitness (2011). *Sports drinks and energy drinks for children and adolescents: are they appropriate?*. DOI 10.1542/peds.2011-0965. PMID 21624882. <https://pubmed.ncbi.nlm.nih.gov/21624882/>
  - Kind / design: guidance · Clinical report of a paediatric professional society
  - Population: Children and adolescents.
  - Finding (as recorded): Sports drinks and energy drinks are different products and the names should not be used interchangeably. Caffeine and other stimulant substances in energy drinks have no place in the diet of children and adolescents.
  - Limitation (as recorded): A US clinical report from 2011; products and rules have changed since; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Campus explains caffeine; it never suggests an amount or a time, and nothing in your plan depends on it. If late practices or short nights keep coming up, the check-in and your sleep data are the places ATHLE uses, never a stimulant.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Claim `energy-drinks-youth-aap` says stimulants in energy drinks have no place in the diet of children and adolescents. The lesson’s adult performance claim sits beside it. Is the balance right for a 13-year-old?
2. Is the emergency list after stimulants (chest pain, racing or irregular heartbeat that doesn’t settle, fainting, confusion) complete and correctly worded?
3. Is “feeling you need it is information” (short sleep, too little food, stress) accurate and non-shaming?
4. Claim `caffeine-adult-performance`: is “An umbrella review of 21 meta-analyses found caffeine improved many kinds of exercise performance on average in adults, mostly young men; not every analysis gave a definite direction once the spread between studies was considered.” accurate and fairly worded for readers aged 13–17 (the study population is: Adults, mostly young men.)? Is the cited source still the best one?
5. Claim `caffeine-sleep`: is “In studies of adults, caffeine shortened the following night’s total sleep on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Adults in caffeine and sleep studies.)? Is the cited source still the best one?
6. Claim `energy-drinks-youth-sleep`: is “A systematic review of 57 studies in young people up to 21 found energy drink use associated with short sleep, poor sleep quality and lower school performance; the authors say longer studies are needed to show cause.” accurate and fairly worded for readers aged 13–17 (the study population is: Children and young people up to 21.)? Is the cited source still the best one?
7. Claim `energy-drinks-youth-aap`: is “A paediatric society report says sports drinks and energy drinks are different products, and that the caffeine and other stimulants in energy drinks have no place in the diet of children and adolescents.” accurate and fairly worded for readers aged 13–17 (the study population is: Children and adolescents.)? Is the cited source still the best one?
8. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-protein` — Protein powder is convenience, not a requirement

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 7 min · stage compare · age 13+ · revision 2 · replaces old lesson `su-protein` · safety tags: supplements
- Change from the old lesson: Rewritten around convenience versus necessity, with the adult meta-analysis shown as small averages and the finding that more stopped adding once total protein was enough. Kept: food first, total daily protein, a shake replaces nothing. Removed the unsourced claim about how much protein most teenagers get, and the per-meal prescription.

**Why it is held**

- `supplements.protein-powders`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.protein-powders` — Protein powders. Objective: Explain convenience versus necessity and the role of ordinary food. Transfer question: What would make convenience useful without making powder essential?
  - `obj.supplements.protein-powders.convenience-not-necessity` (explain): Explain that protein powder is food protein in a convenient form, not a requirement, and what meals bring that a shake doesn’t.
  - `obj.supplements.protein-powders.fill-a-real-gap` (apply): Judge when a convenient option fills a real gap in a day, such as a late practice, without letting it replace the meals around it.
  - `obj.supplements.protein-powders.what-a-tub-can-hide` (explain): Explain why a protein product can carry ingredients not on the label, and why that matters in drug-tested sport.

**Lesson text (as authored)**

- *Opening:* Protein powder is the most common product in many locker rooms. It can be handy. Handy is a different thing from necessary.
- *Explanation — What it is:* Protein powder is protein taken from milk (whey, casein), eggs, soy, peas or other plants, dried and flavoured. It is a food in a convenient form, sold with the rules of a supplement: some brands add stimulants, sweeteners or other ingredients, and nobody checks the tub before it reaches the shelf.
- *Explanation — Why muscles care about protein:* Training is the signal that makes muscles adapt; protein supplies the building blocks for the repair. That happens across the whole day, from all the meals and snacks you eat. Milk, yoghurt, eggs, fish, meat, beans, lentils, tofu and nuts all bring protein along with many other nutrients a powder doesn’t.
- *Evidence (empirical) — What adult studies found:* In a review of 49 studies with 1,863 healthy adults doing resistance training, protein supplements added a small amount of fat-free mass on average (0.30 kg, 95 % CI 0.09 to 0.52) and a little one-rep-max strength (2.49 kg, 0.64 to 4.33). Fat-free mass is not all muscle, and these are adult averages over weeks of training. — Plain line: “In adults who lifted, powders added a little on average.” — Claims: `protein-ffm`, `protein-1rm`
- *Visual — Protein supplements in adults who lift:* Extra change on top of resistance training, in healthy adults (49 studies, 1,863 people in the whole review; each outcome used a subset). Not a youth target, and fat-free mass is not all muscle. Alt text: Two separate panels. Fat-free mass: 0.30 kilograms more on average, 95 % confidence interval 0.09 to 0.52. One-rep-max strength: 2.49 kilograms more, interval 0.64 to 4.33.
- *Evidence (empirical) — Enough is enough:* The same review found that once total daily protein from all sources reached a certain level, supplements added no further fat-free mass. The effect was smaller with age and larger in people who were already trained. So the question is never “powder or not”, but whether your day already brings enough, and that is a question about food. — Plain line: “Once your day has enough protein, more from a tub adds nothing.” — Claims: `protein-plateau`
- *Explanation — When convenience can be useful:* A shake or a glass of milk can be handy when training ends late and dinner is far away, on travel days, or when appetite is low after hard sessions. Useful convenience fills a gap in a real day; it doesn’t replace the meals around it. If you notice a shake taking the place of lunch, the convenience is costing you nutrients.
- *Evidence (guidance) — The things a label can’t show:* Supplement benefits depend on the ingredient and the situation, and contamination and safety need an expert’s view. In drug-tested sport, a protein product can still carry a banned substance that isn’t on the label, and the athlete is responsible. — Plain line: “A tub can contain things its label doesn’t say, and in tested sport that’s your responsibility.” — Claims: `supplements-context`, `strict-liability`
- *Example — Two made-up days:* Sam, 15, drank two shakes a day and often skipped lunch; he felt flat in afternoon practice. With his dietitian he went back to lunch, kept a glass of milk after late practices and dropped the shakes. Ana, 17, trains until 8 pm twice a week and gets home at 9; a yoghurt in her bag bridges the gap until dinner. Neither needed a powder; both found something that fit their day.
- *Product rule — What ATHLE does:* ATHLE never asks what or how much you eat and never suggests a product. Campus explains how protein fits a training day; your meals stay yours.
- *Retrieval:* What would make convenience useful without making powder essential? → Using it, or a food like milk or yoghurt, to fill a real gap such as a late practice or travel, while meals still bring most of your protein and nutrients. (misconception addressed: “More protein from a shake always means more muscle.”)
- *Reflection (optional, never saved):* Is there a point in your training week where food is genuinely hard to fit in? What could fill that gap?
- *Closing:* Training asks the question; your meals answer it. A tub is one way to carry the answer, not the answer itself.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: An influencer says you are “wasting your gains” without a shake after every session. What’s the most useful response?
  0. “Ask whether your day already has enough protein from food, and treat a shake as an option for real gaps, not a rule.” — best / appropriate — That is the actual question: necessity versus convenience.
  1. “Buy the brand they link and use extra scoops to be sure.” — unsafe / potentially_unsafe — More than enough adds nothing, and a sponsored link isn’t evidence.
  2. “Stop eating protein at meals and rely on shakes.” — unsafe / potentially_unsafe — Food brings protein along with everything else your body needs.
- Step `b`: You train until late and dinner is two hours away. You don’t like eating straight after. What could make convenience useful without making powder essential?
  0. “Pack something easy you like, such as milk, yoghurt or a sandwich, and if you choose a shake, pick it with a parent or dietitian.” — best / appropriate — It solves the timing problem and keeps powder as one option among several.
  1. “Skip food until dinner.” — reasonable / reasonable_alternative — Fine now and then. If it happens often or you feel low, plan a small snack.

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

#### Claim `protein-plateau`

- **Statement:** In the same review of adults, once total daily protein from all sources reached a certain level, supplements added no further fat-free mass; the effect was smaller with age and larger in people already trained.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Healthy adults doing resistance training.
- **Limitations (as written):** Adult averages; The level is not used by the app and is not a youth target
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E021:** Morton et al. (2018). *Protein supplementation with resistance training*. DOI 10.1136/bjsports-2017-097608. PMID 28698222. <https://pubmed.ncbi.nlm.nih.gov/28698222/>
  - Kind / design: meta_analysis · Systematic review, meta-analysis and meta-regression
  - Population: Healthy adults doing resistance training.
  - Counts: whole review: 49 studies, 1,863 adults (outcome subsets not extracted)
  - Finding (as recorded): Extra fat-free mass 0.30 kg (95 % CI 0.09–0.52); extra 1RM strength 2.49 kg (0.64–4.33).
  - Limitation (as recorded): Adult group averages; not a youth dose and not 0.30 kg of pure muscle.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `supplements-context`

- **Statement:** Supplement benefits depend on the ingredient and the situation; contamination and safety need an expert’s assessment.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes, often adults.
- **Limitations (as written):** No supplement suits everyone; A quality seal can’t guarantee zero risk
- **The app must not read it as:** no_youth_dose
- **Source E022:** Maughan et al. (2018). *IOC consensus statement: dietary supplements and the high-performance athlete*. DOI 10.1136/bjsports-2018-099027. PMID 29540367. <https://pubmed.ncbi.nlm.nih.gov/29540367/>
  - Kind / design: guidance · Consensus
  - Population: High-performance athletes.
  - Finding (as recorded): Benefits depend on the context; safety, contamination and an expert’s assessment matter.
  - Limitation (as recorded): No supplement is recommended for everyone; certification can’t guarantee zero risk.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known
- **Source E023:** NIH Office of Dietary Supplements (null). *Dietary Supplements for Exercise and Athletic Performance*. <https://ods.od.nih.gov/factsheets/ExerciseandAthleticPerformance-HealthProfessional/>
  - Kind / design: guidance · Government evidence fact sheet
  - Population: Many ingredients and study groups, often adults.
  - Finding (as recorded): Each ingredient has its own evidence and harms; marketing can claim more than the evidence shows.
  - Limitation (as recorded): A page that changes over time; the app never turns it into doses or stacks.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `strict-liability`

- **Statement:** Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** Only where those rules apply
- **Source E147:** U.S. Anti-Doping Agency (null). *Anti-Doping 101: Athlete Information*. <https://www.usada.org/resources>
  - Kind / design: rules · Anti-doping agency athlete resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): An athlete is responsible for any prohibited substance found in their body, regardless of intent (strict liability).
  - Limitation (as recorded): Applies where anti-doping rules apply; not every school or youth competition tests.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) ATHLE never asks what or how much you eat and never suggests a product. Campus explains how protein fits a training day; your meals stay yours.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is the description of protein powder (“a food in a convenient form, sold with the rules of a supplement… nobody checks before it’s sold”) accurate across the US, EU and other markets?
2. Claim `protein-plateau` (no further gain once total protein reached “a certain level”) gives no level on purpose. Is that acceptable, or misleading without the number?
3. Scenario choices `su-protein/a/1` (extra scoops from a sponsored link) and `a/2` (replacing protein at meals with shakes): are the labels right?
4. Claim `protein-ffm`: is “In healthy adults doing resistance training, protein supplements added a small amount of fat-free mass on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
5. Claim `protein-1rm`: is “In the same adults, protein supplements added a little to one-rep-max strength on average.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
6. Claim `protein-plateau`: is “In the same review of adults, once total daily protein from all sources reached a certain level, supplements added no further fat-free mass; the effect was smaller with age and larger in people already trained.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy adults doing resistance training.)? Is the cited source still the best one?
7. Claim `supplements-context`: is “Supplement benefits depend on the ingredient and the situation; contamination and safety need an expert’s assessment.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes, often adults.)? Is the cited source still the best one?
8. Claim `strict-liability`: is “Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-vitamins` — Iron and vitamin D: treat what is found

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 8 min · stage apply · age 13+ · revision 2 · replaces old lesson `su-vitamins` · safety tags: supplements
- Change from the old lesson: Rewritten around iron and vitamin D: treating a deficiency found by a doctor versus taking extra for performance, with iron-treatment evidence in deficient athletes, vitamin D trials showing no clear performance gain, and why tiredness alone can’t choose a supplement. Kept: varied food, more is not better, a blood test decides.

**Why it is held**

- `supplements.iron-and-vitamin-d`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.iron-and-vitamin-d` — Iron and vitamin D. Objective: Separate treating a confirmed deficiency from taking extra for performance. Transfer question: Why is fatigue alone insufficient to choose a supplement?
  - `obj.supplements.iron-and-vitamin-d.treat-what-is-found` (compare): Tell apart treating a deficiency a doctor has found from taking extra iron or vitamin D in the hope of performing better.
  - `obj.supplements.iron-and-vitamin-d.tiredness-has-many-causes` (explain): Explain why tiredness alone can’t pick a supplement, and why lasting tiredness is a reason to see a doctor.
  - `obj.supplements.iron-and-vitamin-d.group-rates-not-a-diagnosis` (interpret_evidence): Read what studies of how often athletes have low iron or vitamin D can and can’t say about any one person.

**Lesson text (as authored)**

- *Opening:* Feeling tired is common in athletes. So is the advice to “take something for it”. Iron and vitamin D show why the order matters: first find out, then treat what is found.
- *Explanation — Two nutrients athletes hear about:* Iron helps your blood carry oxygen to working muscles; when its stores run low, hard efforts feel harder. Vitamin D is made in the skin from sunlight and helps bones and muscles; levels often drop in darker months. Both can genuinely run low, and both can do harm in excess.
- *Evidence (empirical) — Who runs low on iron:* At one US university, 30.9 % of women’s blood draws with both iron tests showed iron deficiency without anaemia, against 2.9 % of men’s. Periods, growth, lots of running and eating little iron-rich food are among the reasons. These are shares of blood draws at one college, not a forecast for you. — Plain line: “Low iron is much more common in female athletes.” — Claims: `iron-deficiency-college`
- *Evidence (empirical) — Treating a measured deficiency:* In endurance athletes who were already found to be iron deficient but not anaemic, iron treatment had a large effect on iron stores (Hedges’ g 1.088, 95 % CI 0.914 to 1.263) and a moderate effect on aerobic capacity (0.610, 0.399 to 0.821), across 17 studies. That is evidence for treating a deficiency that a test found, not for extra iron when levels are normal. — Plain line: “When a deficiency is found and treated, athletes improve. That’s different from taking extra.” — Claims: `iron-treatment-ferritin`, `iron-treatment-vo2`
- *Visual — Iron treatment when a deficiency was found:* Average effects in 17 studies of endurance athletes who had tested iron deficient but not anaemic. It says nothing about extra iron when levels are normal. Not a percentage and not a personal forecast. Alt text: Two estimates on a scale with zero marked as no difference. Iron stores (serum ferritin): Hedges g 1.088, 95 % confidence interval 0.914 to 1.263. Aerobic capacity (VO2max): 0.610, interval 0.399 to 0.821.
- *Evidence (guidance) — Why it takes a professional:* Iron status in athletes depends on food, periods, training, altitude and genes, and one blood marker on its own can mislead. A fuller assessment helps avoid both deficiency and iron overload. That is why iron is a doctor’s decision, with follow-up, not a guess. — Plain line: “Reading iron tests well is specialist work; too much iron is a problem too.” — Claims: `iron-assessment`
- *Evidence (empirical) — Vitamin D: common to be low, unclear to top up for performance:* Across 23 studies of 2,313 athletes (mostly young men), 56 % (44–67 %) had low vitamin D, more often in winter and spring and in indoor sports. Yet in 13 randomised trials with 532 athletes, supplements raised blood levels but none of the 7 trials that measured performance found a significant effect over 12 weeks. Low levels matter for health and are worth finding; extra vitamin D hasn’t been shown to make athletes perform better. — Plain line: “Low vitamin D is common, but topping it up hasn’t shown a performance boost.” — Claims: `vitamin-d-inadequacy`, `vitamin-d-performance`
- *Explanation — Why tiredness alone can’t choose a supplement:* Tiredness has many causes: short sleep, not eating enough for your training, a heavy block, illness, stress, low iron, and more. They feel alike from the inside. Picking a pill from the feeling means guessing, and a wrong guess can hide the real cause or add a new problem. Tiredness that lasts is a reason to see a doctor, who can ask the right questions and order a blood test if it is needed.
- *Visual — Tired is a question, not a diagnosis:* A reasoning framework, a teaching model: it can’t tell you what is causing your tiredness. Alt text: Four steps: feeling tired for a while; look at the usual causes such as sleep, food, training load, illness and stress; see a doctor who can order a blood test; treatment only if a deficiency is found, with follow-up.
- *Example — Two made-up runners:* Grace, 16, felt exhausted on every hill for weeks. Her mum took her to the doctor, who asked about her periods, food and training and ordered a blood test. Her iron stores were low; the doctor treated it and checked again later. Her teammate Lily, whose levels were normal, bought iron pills “just in case” and only got stomach aches; her tiredness turned out to be short sleep in exam season.
- *Safety (route: emergency):* Feeling faint, short of breath at rest, a racing heart or chest pain needs medical help the same day. If a younger child may have swallowed iron tablets, call emergency services or poison control at once.
- *Retrieval:* Why is fatigue alone insufficient to choose a supplement? → Because many different causes feel the same: sleep, food, training load, illness, stress or a real deficiency. Only an assessment, sometimes with a blood test, shows which one; treating a guess can miss the cause or add harm. (misconception addressed: “Tired means low iron.”)
- *Reflection (optional, never saved):* When you feel run down, what do you usually check first, and who could you ask if it lasts?
- *Closing:* Find out first, then treat what is found. That order protects both your health and your season.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: You’ve felt tired at practice for three weeks. A teammate says: “It’s iron, just buy some.” What fits best?
  0. “Tell a parent and see a doctor, who can look at sleep, food, training and, if needed, a blood test.” — best / appropriate — Tiredness has many causes; a doctor can find out which one it is.
  1. “Buy iron and see if it helps.” — unsafe / potentially_unsafe — Iron without a measured need can cause harm and can hide the real cause.
  2. “Train harder to push through it.” — unsafe / potentially_unsafe — Lasting tiredness is a signal to check, not to override.
- Step `b`: Your doctor finds low iron and prescribes treatment. A coach suggests also adding an “energy” multivitamin. What do you do?
  0. “Ask your doctor before adding anything, and follow the treatment and the follow-up test.” — best / appropriate — Products can overlap or interact, and the follow-up shows whether treatment worked.
  1. “Add it: more can’t hurt.” — unsafe / potentially_unsafe — With iron and some vitamins, more can hurt.

**Factual claims and sources**

#### Claim `iron-deficiency-college`

- **Statement:** At one US university, 30.9 % of women’s blood draws with both iron tests showed iron deficiency without anaemia, against 2.9 % of men’s.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** College athletes at one US university.
- **Limitations (as written):** One institution; Shares of blood draws, not of people
- **The app must not read it as:** no_personal_prediction, no_prevalence
- **Source E155:** Parks et al. (2017). *Iron Deficiency and Anemia among Collegiate Athletes: A Retrospective Chart Review*. DOI 10.1249/MSS.0000000000001259. PMID 28277407. <https://pubmed.ncbi.nlm.nih.gov/28277407/>
  - Kind / design: study · Retrospective medical record review at one US Division I university, 2002–2014
  - Population: College athletes at one institution (56 % female).
  - Counts: 5,674 blood draws from 2,749 athletes; ferritin and haemoglobin together in 1,059 draws from women and 411 from men
  - Finding (as recorded): Of draws with both values, 30.9 % from women and 2.9 % from men indicated iron deficiency without anaemia; 2.2 % from women and 1.2 % from men indicated iron deficiency anaemia.
  - Limitation (as recorded): One US college; percentages are of blood draws, not of people; testing was partly done because of symptoms.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `iron-treatment-ferritin`

- **Statement:** In endurance athletes already found to be iron deficient without anaemia, iron treatment had a large effect on iron stores (serum ferritin).
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Iron-deficient, non-anaemic endurance athletes.
- **Outcome / comparator:** Serum ferritin vs No iron treatment or placebo
- **Number:** g = 1.088 (95 % confidence interval 0.914 to 1.263)
- **Sample:** studies 17, totalParticipantsMissing not_reported, outcomeParticipantsMissing not_reported
- **Limitations (as written):** Only athletes with a measured deficiency; Mostly adults
- **The app must not read it as:** no_percentage_conversion, no_youth_dose, no_personal_prediction
- **Source E156:** Burden et al. (2015). *Is iron treatment beneficial in, iron-deficient but non-anaemic (IDNA) endurance athletes? A systematic review and meta-analysis*. DOI 10.1136/bjsports-2014-093624. PMID 25361786. <https://pubmed.ncbi.nlm.nih.gov/25361786/>
  - Kind / design: meta_analysis · Systematic review and meta-analysis
  - Population: Endurance athletes who were iron deficient but not anaemic.
  - Counts: 17 studies; participant total not given in the abstract
  - Finding (as recorded): Iron treatment had a large effect on serum ferritin (Hedges’ g 1.088, 95 % CI 0.914 to 1.263) and a moderate effect on VO2max (g 0.610, 95 % CI 0.399 to 0.821).
  - Limitation (as recorded): Only athletes already found to be iron deficient; mostly adults; treatment was chosen and followed in studies, not by the athletes themselves.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `iron-treatment-vo2`

- **Statement:** In the same athletes, iron treatment had a moderate effect on aerobic capacity (VO2max).
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Iron-deficient, non-anaemic endurance athletes.
- **Outcome / comparator:** VO2max vs No iron treatment or placebo
- **Number:** g = 0.61 (95 % confidence interval 0.399 to 0.821)
- **Sample:** studies 17, totalParticipantsMissing not_reported, outcomeParticipantsMissing not_reported
- **Limitations (as written):** Only athletes with a measured deficiency; Says nothing about extra iron when levels are normal
- **The app must not read it as:** no_percentage_conversion, no_youth_dose, no_personal_prediction
- **Source E156:** Burden et al. (2015). *Is iron treatment beneficial in, iron-deficient but non-anaemic (IDNA) endurance athletes? A systematic review and meta-analysis*. DOI 10.1136/bjsports-2014-093624. PMID 25361786. <https://pubmed.ncbi.nlm.nih.gov/25361786/>
  - Kind / design: meta_analysis · Systematic review and meta-analysis
  - Population: Endurance athletes who were iron deficient but not anaemic.
  - Counts: 17 studies; participant total not given in the abstract
  - Finding (as recorded): Iron treatment had a large effect on serum ferritin (Hedges’ g 1.088, 95 % CI 0.914 to 1.263) and a moderate effect on VO2max (g 0.610, 95 % CI 0.399 to 0.821).
  - Limitation (as recorded): Only athletes already found to be iron deficient; mostly adults; treatment was chosen and followed in studies, not by the athletes themselves.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `iron-assessment`

- **Statement:** Iron status in athletes depends on diet, periods, training, altitude and genes; single blood markers can mislead, and a fuller assessment helps avoid both deficiency and iron overload.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Female athletes.
- **Limitations (as written):** A narrative review for practitioners
- **The app must not read it as:** no_youth_dose
- **Source E159:** Pedlar et al. (2018). *Iron balance and iron supplementation for the female athlete: A practical approach*. DOI 10.1080/17461391.2017.1416178. PMID 29280410. <https://pubmed.ncbi.nlm.nih.gov/29280410/>
  - Kind / design: review · Narrative review
  - Population: Female athletes.
  - Finding (as recorded): Iron status depends on many factors, including diet, menstrual blood loss, training, altitude and genetics. Single blood markers can mislead in athletes; a fuller, repeated assessment helps direct interventions that avoid both iron deficiency and iron overload. Supplementation is often needed in deficiency, and food strategies can also be effective.
  - Limitation (as recorded): A narrative review by specialists; it is guidance for practitioners, not a do-it-yourself plan.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `vitamin-d-inadequacy`

- **Statement:** Across 23 studies of 2,313 athletes (mean age 22.5), 56 % (44–67 %) had low vitamin D, more often in winter and spring and in indoor sports.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes, mostly young adult men.
- **Limitations (as written):** Cut-offs differ; Not teenagers specifically
- **The app must not read it as:** no_personal_prediction, no_prevalence
- **Source E157:** Farrokhyar et al. (2015). *Prevalence of vitamin D inadequacy in athletes: a systematic-review and meta-analysis*. DOI 10.1007/s40279-014-0267-6. PMID 25277808. <https://pubmed.ncbi.nlm.nih.gov/25277808/>
  - Kind / design: meta_analysis · Systematic review and meta-analysis of prevalence studies
  - Population: Athletes, mean age 22.5 years, 76 % male.
  - Counts: 23 studies, 2,313 athletes
  - Finding (as recorded): 56 % (44–67 %) had vitamin D inadequacy, varying by location. Risk was higher in winter and spring (RR 1.85, 95 % CI 1.27 to 2.70) and in indoor sports (RR 1.19, 95 % CI 1.09 to 1.30).
  - Limitation (as recorded): Mostly young adult men; the cut-off for “inadequate” is one choice among several; not teenagers specifically.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `vitamin-d-performance`

- **Statement:** In 13 randomised trials with 532 athletes, vitamin D supplements raised blood levels, but none of the 7 trials that measured physical performance found a significant effect over 12 weeks.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes in randomised trials.
- **Limitations (as written):** Small, short trials; No significant effect is not proof of no effect
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E158:** Farrokhyar et al. (2017). *Effects of Vitamin D Supplementation on Serum 25-Hydroxyvitamin D Concentrations and Physical Performance in Athletes: A Systematic Review and Meta-analysis of Randomized Controlled Trials*. DOI 10.1007/s40279-017-0749-4. PMID 28577257. <https://pubmed.ncbi.nlm.nih.gov/28577257/>
  - Kind / design: meta_analysis · Systematic review and meta-analysis of randomised placebo-controlled trials
  - Population: Athletes in randomised trials, 2005–2016.
  - Counts: 13 trials, 532 athletes (433 with complete outcome data)
  - Finding (as recorded): Supplementation raised blood vitamin D levels, but of the 13 trials only 7 measured physical performance, and none showed a significant effect over 12 weeks of follow-up.
  - Limitation (as recorded): Small, short and varied trials; no significant effect is not proof of no effect; not teenagers specifically.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Claim `iron-deficiency-college` (30.9 % of women’s vs 2.9 % of men’s blood draws, one US university): is it fair to show to 13-year-olds, and does the lesson avoid implying the reader is deficient?
2. Is the message “treat what is found” (test before taking iron or vitamin D, via parent and doctor) correct for adolescents, including those with heavy periods?
3. Is the safety line about a younger child swallowing iron tablets (call emergency services or poison control) correctly placed and worded?
4. Claim `vitamin-d-performance` (no significant performance effect in 7 trials over 12 weeks): is the wording fair?
5. Claim `iron-deficiency-college`: is “At one US university, 30.9 % of women’s blood draws with both iron tests showed iron deficiency without anaemia, against 2.9 % of men’s.” accurate and fairly worded for readers aged 13–17 (the study population is: College athletes at one US university.)? Is the cited source still the best one?
6. Claim `iron-treatment-ferritin`: is “In endurance athletes already found to be iron deficient without anaemia, iron treatment had a large effect on iron stores (serum ferritin).” accurate and fairly worded for readers aged 13–17 (the study population is: Iron-deficient, non-anaemic endurance athletes.)? Is the cited source still the best one?
7. Claim `iron-treatment-vo2`: is “In the same athletes, iron treatment had a moderate effect on aerobic capacity (VO2max).” accurate and fairly worded for readers aged 13–17 (the study population is: Iron-deficient, non-anaemic endurance athletes.)? Is the cited source still the best one?
8. Claim `iron-assessment`: is “Iron status in athletes depends on diet, periods, training, altitude and genes; single blood markers can mislead, and a fuller assessment helps avoid both deficiency and iron overload.” accurate and fairly worded for readers aged 13–17 (the study population is: Female athletes.)? Is the cited source still the best one?
9. Claim `vitamin-d-inadequacy`: is “Across 23 studies of 2,313 athletes (mean age 22.5), 56 % (44–67 %) had low vitamin D, more often in winter and spring and in indoor sports.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes, mostly young adult men.)? Is the cited source still the best one?
10. Claim `vitamin-d-performance`: is “In 13 randomised trials with 532 athletes, vitamin D supplements raised blood levels, but none of the 7 trials that measured physical performance found a significant effect over 12 weeks.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes in randomised trials.)? Is the cited source still the best one?
11. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
12. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-preworkout` — Pre-workouts: count the stimulants, not the scoops

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 7 min · stage apply · age 13+ · revision 2 · replaces old lesson `su-preworkout` · safety tags: supplements
- Change from the old lesson: Rewritten around stacking: what 100 pre-workout labels listed, hidden amounts in blends, stimulant mixtures found in lab tests, and how different names can hide the same thing. Kept: mostly stimulants, sleep and heart effects, not designed for teenagers, a snack and a warm-up. Added an emergency path.

**Why it is held**

- `supplements.pre-workout-stacking`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.pre-workout-stacking` — Pre-workout stacking. Objective: Identify overlapping stimulants and unknown mixtures as reasons to seek qualified advice. Transfer question: Two labels use different ingredient names: what might still overlap?
  - `obj.supplements.pre-workout-stacking.names-can-overlap` (identify_missing_info): Spot how different ingredient names can carry the same stimulant, so products and drinks add up even when labels share no word.
  - `obj.supplements.pre-workout-stacking.ask-not-stack` (evaluate_decision): Decide against an unknown pre-workout on top of other caffeine, and take stimulant questions to a parent, doctor or other qualified person.

**Lesson text (as authored)**

- *Opening:* A pre-workout tub promises energy, focus and a pump. Behind the flavour is usually a mix of ingredients, often with more than one stimulant, and sometimes with amounts nobody can see.
- *Explanation — What “stacking” means:* Stacking is putting several products or ingredients together: a pre-workout plus an energy drink, plus coffee, plus a “fat burner”. Each label may look reasonable alone. Together, the same kind of ingredient can be counted twice or three times, and nobody has studied that combination in you.
- *Evidence (empirical) — What the labels said:* An analysis of the 100 top-selling pre-workout products found that they listed 18.4 ingredients on average, and that 44.3 % of all ingredients sat in proprietary blends with undisclosed amounts. 86 of the 100 listed caffeine, 87 beta-alanine and 49 creatine. So a pre-workout taken alongside coffee, a creatine tub or a beta-alanine product can double up without anyone noticing. — Plain line: “Most pre-workouts list caffeine, many hide amounts, and they overlap with other products.” — Claims: `preworkout-blends`, `preworkout-caffeine`, `preworkout-beta-alanine`, `preworkout-creatine`
- *Visual — What 100 pre-workout labels listed:* Labels of the 100 top-selling pre-workout products in one 2019 analysis: how many listed each ingredient. Labels, not lab tests, and not a guide to any product sold today. Alt text: Bars out of 100 product labels: 86 listed caffeine, 87 listed beta-alanine and 49 listed creatine.
- *Evidence (empirical) — What lab tests have found:* When researchers tested 17 brands of sports and weight-loss supplements labelled with one stimulant, they found nine prohibited stimulants in total, and 8 of the 17 brands contained more than one. The authors note these mixtures have never been tested in humans, so their safety is unknown. That was a small sample of already-suspect products, not every pre-workout, but it shows that a label can understate what is inside. — Plain line: “Some products contain several stimulants, including ones not allowed, that nobody has tested together.” — Claims: `stimulant-mixtures`
- *Explanation — Different names, same job:* Caffeine can appear as caffeine anhydrous, coffee or green coffee extract, guarana, yerba mate, kola nut or green tea extract. Other stimulants hide behind plant names or chemical names that sound like vitamins. Two labels with no word in common can still both push your heart rate up. When you can’t tell what overlaps, that itself is the reason to ask someone qualified.
- *Evidence (guidance) — Rules and responsibility:* Some stimulants are banned in competition, and the list changes every year. In tested sport, an athlete is responsible for anything found in their body, including from a product whose label was wrong. — Plain line: “If you’re drug-tested, a mislabelled tub is still your responsibility.” — Claims: `prohibited-list-yearly`, `strict-liability`
- *Example — A made-up evening:* Ryan, 17, had a coffee after school, a friend’s pre-workout before the gym and an energy drink on the way home. Three labels, three brand names: caffeine in all of them, under different names. His heart pounded during a set; he stopped, sat down and told the coach on duty, who stayed with him until it settled. Since then he trains after a snack and a proper warm-up, and he asked his doctor about the palpitations.
- *Safety (route: emergency):* Chest pain, a pounding or irregular heartbeat, fainting, severe headache or confusion after any pre-workout or stimulant needs emergency help straight away. Take the packaging with you.
- *Retrieval:* Two labels use different ingredient names: what might still overlap? → Stimulants such as caffeine can appear as coffee, guarana, yerba mate, kola nut or green tea extract; other stimulants hide behind plant or chemical names. Different words can mean the same effect on your heart and sleep, and blends may hide amounts.
- *Reflection (optional, never saved):* How many products with caffeine or other stimulants pass through your day, including drinks?
- *Closing:* The best pre-workout is the one you can name: a snack, water, a warm-up and last night’s sleep.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A friend offers a scoop of their pre-workout. You already had a coffee. What do you do?
  0. “Say no. You can’t tell what is in it or how it overlaps with the coffee.” — best / appropriate — Unknown amounts plus a stimulant you’ve already had is exactly the stacking problem.
  1. “Take half a scoop to be safe.” — unsafe / potentially_unsafe — Half of an unknown amount is still unknown, and it still stacks.
  2. “Read the label first, then decide.” — more_info / needs_more_information — Good instinct, but blends hide amounts and labels can be wrong; for a teenager it’s a conversation with a parent or doctor.
- Step `b`: Two of your products have different ingredient lists. One says guarana, the other green tea extract. What might still overlap?
  0. “Both can contain caffeine, so the stimulant adds up even though the names differ.” — best / appropriate — You looked for the job, not the word.
  1. “Nothing: the names are different.” — unsafe / potentially_unsafe — Different names can carry the same stimulant.

**Factual claims and sources**

#### Claim `preworkout-blends`

- **Statement:** The products listed 18.4 ingredients on average, and 44.3 % of all ingredients sat in proprietary blends with undisclosed amounts.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Pre-workout product labels.
- **Limitations (as written):** Labels only, not lab tests
- **The app must not read it as:** no_personal_prediction
- **Source E160:** Jagim et al. (2019). *Common Ingredient Profiles of Multi-Ingredient Pre-Workout Supplements*. DOI 10.3390/nu11020254. PMID 30678328. <https://pmc.ncbi.nlm.nih.gov/articles/PMC6413194/>
  - Kind / design: study · Label analysis of the top 100 commercially available pre-workout products
  - Population: 100 products (labels, not people).
  - Counts: 100 product labels
  - Finding (as recorded): Products listed on average 18.4 ingredients; 44.3 % of all ingredients were in proprietary blends with undisclosed amounts. Caffeine was listed in 86 of 100 products, beta-alanine in 87 and creatine in 49.
  - Limitation (as recorded): Reads labels only, not what was really inside; top sellers at one point in time.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `preworkout-caffeine`

- **Statement:** Of the 100 top-selling pre-workout products, 86 listed caffeine.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Pre-workout product labels.
- **Number:** count = undefined
- **Limitations (as written):** Labels only
- **The app must not read it as:** no_personal_prediction
- **Source E160:** Jagim et al. (2019). *Common Ingredient Profiles of Multi-Ingredient Pre-Workout Supplements*. DOI 10.3390/nu11020254. PMID 30678328. <https://pmc.ncbi.nlm.nih.gov/articles/PMC6413194/>
  - Kind / design: study · Label analysis of the top 100 commercially available pre-workout products
  - Population: 100 products (labels, not people).
  - Counts: 100 product labels
  - Finding (as recorded): Products listed on average 18.4 ingredients; 44.3 % of all ingredients were in proprietary blends with undisclosed amounts. Caffeine was listed in 86 of 100 products, beta-alanine in 87 and creatine in 49.
  - Limitation (as recorded): Reads labels only, not what was really inside; top sellers at one point in time.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `preworkout-beta-alanine`

- **Statement:** 87 of the 100 listed beta-alanine.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Pre-workout product labels.
- **Number:** count = undefined
- **Limitations (as written):** Labels only
- **The app must not read it as:** no_personal_prediction
- **Source E160:** Jagim et al. (2019). *Common Ingredient Profiles of Multi-Ingredient Pre-Workout Supplements*. DOI 10.3390/nu11020254. PMID 30678328. <https://pmc.ncbi.nlm.nih.gov/articles/PMC6413194/>
  - Kind / design: study · Label analysis of the top 100 commercially available pre-workout products
  - Population: 100 products (labels, not people).
  - Counts: 100 product labels
  - Finding (as recorded): Products listed on average 18.4 ingredients; 44.3 % of all ingredients were in proprietary blends with undisclosed amounts. Caffeine was listed in 86 of 100 products, beta-alanine in 87 and creatine in 49.
  - Limitation (as recorded): Reads labels only, not what was really inside; top sellers at one point in time.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `preworkout-creatine`

- **Statement:** 49 of the 100 listed creatine.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Pre-workout product labels.
- **Number:** count = undefined
- **Limitations (as written):** Labels only
- **The app must not read it as:** no_personal_prediction
- **Source E160:** Jagim et al. (2019). *Common Ingredient Profiles of Multi-Ingredient Pre-Workout Supplements*. DOI 10.3390/nu11020254. PMID 30678328. <https://pmc.ncbi.nlm.nih.gov/articles/PMC6413194/>
  - Kind / design: study · Label analysis of the top 100 commercially available pre-workout products
  - Population: 100 products (labels, not people).
  - Counts: 100 product labels
  - Finding (as recorded): Products listed on average 18.4 ingredients; 44.3 % of all ingredients were in proprietary blends with undisclosed amounts. Caffeine was listed in 86 of 100 products, beta-alanine in 87 and creatine in 49.
  - Limitation (as recorded): Reads labels only, not what was really inside; top sellers at one point in time.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `stimulant-mixtures`

- **Statement:** In 17 brands of sports and weight-loss supplements labelled with one stimulant, 8 contained more than one prohibited stimulant; such mixtures have never been tested in humans.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Supplements bought online in the USA.
- **Number:** count = undefined
- **Limitations (as written):** A small sample of already-suspect products
- **The app must not read it as:** no_personal_prediction
- **Source E161:** Cohen et al. (2021). *Nine prohibited stimulants found in sports and weight loss supplements*. DOI 10.1080/15563650.2021.1894333. PMID 33755516. <https://pubmed.ncbi.nlm.nih.gov/33755516/>
  - Kind / design: study · Chemical analysis of products bought online, tested by independent laboratories
  - Population: 17 brands of US sports and weight-loss supplements labelled as containing deterenol (products, not people).
  - Counts: 17 brands tested
  - Finding (as recorded): Nine prohibited stimulants were found. 4 of 17 brands combined 2 stimulants, 2 combined 3 and 2 combined 4: 8 of 17 contained more than one. These mixtures have never been tested in humans and their safety is unknown.
  - Limitation (as recorded): A small sample of products already suspected of containing a stimulant; not a measure of all pre-workouts.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `prohibited-list-yearly`

- **Statement:** The Prohibited List is updated every year and the new list takes effect on January 1; some substances are prohibited only in competition or only in certain sports.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** Rules differ by country, league and level
- **Source E146:** U.S. Anti-Doping Agency (null). *Prohibited List*. <https://www.usada.org/athletes/substances/prohibited-list/>
  - Kind / design: rules · Anti-doping agency athlete resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): WADA updates the Prohibited List every year and the new list takes effect on January 1; it lists what is prohibited in competition, out of competition and in particular sports. Medications can be checked on Global DRO; the agency can’t tell athletes which supplements are safe.
  - Limitation (as recorded): One national agency’s page; rules for a school, league or country can differ.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `strict-liability`

- **Statement:** Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** Only where those rules apply
- **Source E147:** U.S. Anti-Doping Agency (null). *Anti-Doping 101: Athlete Information*. <https://www.usada.org/resources>
  - Kind / design: rules · Anti-doping agency athlete resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): An athlete is responsible for any prohibited substance found in their body, regardless of intent (strict liability).
  - Limitation (as recorded): Applies where anti-doping rules apply; not every school or youth competition tests.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is the list of caffeine names (caffeine anhydrous, coffee or green coffee extract, guarana, yerba mate, kola nut, green tea extract) accurate and sufficient?
2. Claim `stimulant-mixtures` (8 of 17 brands contained more than one prohibited stimulant; never tested in humans): accurate, and still a fair illustration?
3. Is the emergency list (chest pain, pounding or irregular heartbeat, fainting, severe headache, confusion; take the packaging) complete?
4. Claim `preworkout-blends`: is “The products listed 18.4 ingredients on average, and 44.3 % of all ingredients sat in proprietary blends with undisclosed amounts.” accurate and fairly worded for readers aged 13–17 (the study population is: Pre-workout product labels.)? Is the cited source still the best one?
5. Claim `preworkout-caffeine`: is “Of the 100 top-selling pre-workout products, 86 listed caffeine.” accurate and fairly worded for readers aged 13–17 (the study population is: Pre-workout product labels.)? Is the cited source still the best one?
6. Claim `preworkout-beta-alanine`: is “87 of the 100 listed beta-alanine.” accurate and fairly worded for readers aged 13–17 (the study population is: Pre-workout product labels.)? Is the cited source still the best one?
7. Claim `preworkout-creatine`: is “49 of the 100 listed creatine.” accurate and fairly worded for readers aged 13–17 (the study population is: Pre-workout product labels.)? Is the cited source still the best one?
8. Claim `stimulant-mixtures`: is “In 17 brands of sports and weight-loss supplements labelled with one stimulant, 8 contained more than one prohibited stimulant; such mixtures have never been tested in humans.” accurate and fairly worded for readers aged 13–17 (the study population is: Supplements bought online in the USA.)? Is the cited source still the best one?
9. Claim `prohibited-list-yearly`: is “The Prohibited List is updated every year and the new list takes effect on January 1; some substances are prohibited only in competition or only in certain sports.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
10. Claim `strict-liability`: is “Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
11. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
12. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-buffers` — Tingling and stomach aches aren’t proof

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 8 min · stage compare · age 13+ · revision 1 · safety tags: supplements

**Why it is held**

- `supplements.beta-alanine`: held domain: supplements
- `supplements.bicarbonate`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.beta-alanine` — Beta-alanine. Objective: Identify task-specific evidence and the difference between sensation and efficacy. Transfer question: Does tingling prove a product is improving performance?
  - `obj.supplements.beta-alanine.sensation-is-not-efficacy` (identify_misconception): Explain why the tingle from beta-alanine is a side effect and not a sign that it is working.
  - `obj.supplements.beta-alanine.task-specific-evidence` (interpret_evidence): Explain why studied effects depend on the task, and why mostly adult results leave open whether it fits a growing athlete.
- Concept `supplements.bicarbonate` — Bicarbonate. Objective: Teach why gastrointestinal effects and context complicate performance claims. Transfer question: Why should a lesson not become a self-experiment dosing guide?
  - `obj.supplements.bicarbonate.stomach-and-context` (explain): Explain why stomach side effects that differ between people and days make bicarbonate performance claims hard to apply.
  - `obj.supplements.bicarbonate.no-self-experiment` (explain): Explain why one person trying a product on one day can’t separate its effect from sleep, nerves, weather or expecting it to work.

**Lesson text (as authored)**

- *Opening:* Two well-known supplements are sold as “buffers” against the burn of hard efforts. One is known for a tingling feeling, the other for upset stomachs. Neither feeling tells you the product is working.
- *Explanation — What a buffer is meant to do:* Very hard efforts make muscles more acidic, and that is one of the things that makes you slow down. Beta-alanine is meant to raise a buffer inside the muscle over weeks. Sodium bicarbonate is meant to raise a buffer in the blood for a few hours. Both ideas are real chemistry. Whether they matter for you depends on what your sport actually asks of you.
- *Evidence (empirical) — Beta-alanine: it depends on the test:* A review of 40 placebo-controlled studies with 1,461 participants, mostly adults, found a small overall effect (effect size 0.18, 95 % CI 0.08 to 0.28). In tasks lasting half a minute to ten minutes, the effect was larger in capacity tests, where people go until they can’t (0.4998, 95 % CI 0.246 to 0.753), than in performance tests over a set distance or time (0.1078, 95 % CI −0.201 to 0.416, crossing zero). A race or a game is closer to a performance test. — Plain line: “A small average effect in adults, clearest in lab tests of going until you can’t.” — Claims: `beta-alanine-overall`, `beta-alanine-capacity`, `beta-alanine-performance`
- *Visual — Beta-alanine: it depends on the test:* Average effects against placebo (40 studies, 1,461 people, mostly adults). The second and third rows are subgroups of tasks lasting half a minute to ten minutes. Not a percentage and not your personal benefit. Alt text: Three estimates on a scale with zero marked as no difference. All tasks: 0.18, 95 % confidence interval 0.08 to 0.28. Capacity tests: 0.4998, interval 0.246 to 0.753. Performance tests: 0.1078, interval −0.201 to 0.416, which crosses zero.
- *Evidence (guidance) — The tingle:* Its reported side effect is tingling of the skin. A position statement describes the tingle as a side effect, not as a sign of benefit. The benefit, where there is one, builds up in the muscle over weeks; the tingle comes and goes within the hour. — Plain line: “Feeling the tingle doesn’t mean it’s helping.” — Claims: `beta-alanine-tingling`
- *Evidence (guidance) — Bicarbonate: the stomach is part of the result:* Its studied effects are mostly in hard efforts lasting about 30 s to 12 min. Bloating, nausea, vomiting and stomach pain are its common side effects; they differ between people and from one day to the next, and they can make performance worse. Part of the effect in studies seems to be placebo. — Plain line: “Effects are task-specific, and an upset stomach can cancel them out.” — Claims: `bicarbonate-context`
- *Explanation — Why this isn’t a self-experiment guide:* Trying a product “to see if it works” on your own sounds scientific, but one person on one day can’t separate the product from sleep, nerves, the weather or expecting it to work. Your stomach on a race morning is not a lab. This lesson gives no amounts and no timings on purpose: whether any of this fits a growing athlete is a question for a doctor or a registered sports dietitian, and for drug-tested sport the current rules.
- *Visual — Before believing a buffer claim:* A reasoning framework, a teaching model: it can’t tell you whether a product suits you. Alt text: Four questions in a row: what task was tested, who was tested, what side effects were looked for, and whether the feeling proves anything.
- *Example — Two made-up athletes:* Mia, a 400 m runner, reads that a buffer “improves performance”. Theo, a footballer, reads the same post. The studies were mostly adults doing short, all-out lab tests. Mia’s event is at least close to that kind of effort; Theo’s game is ninety minutes of mixed running, sprints and skill. Neither of them can tell from the post whether it suits a sixteen-year-old, and an upset stomach before a race would be a real cost for both.
- *Safety (route: emergency):* Severe stomach pain, repeated vomiting or feeling faint after taking any product needs medical help. Tell an adult straight away.
- *Retrieval:* Does tingling prove a product is improving performance? → No. Tingling is a side effect. Benefit, where it exists, depends on the task and was measured against a placebo over weeks; a sensation can’t show it. (misconception addressed: “If I can feel it, it must be working.”)
- *Reflection (optional, never saved):* Which part of your sport is a short, very hard effort, and which part is something else entirely?
- *Closing:* A feeling in your skin or stomach is information about the product, not about your progress.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate says: “I feel the tingle, so it’s definitely working.” What do you say?
  0. ““The tingle is a side effect. Whether it helps depends on the task and was measured over weeks, not felt.”” — best / appropriate — You separated a sensation from a result.
  1. ““Then I should try it too.”” — unsafe / potentially_unsafe — A feeling in someone else is not evidence for you, and you haven’t asked anyone qualified.
  2. ““Supplements never do anything.”” — more_info / misconception — Too broad: some ingredients have measured effects in some tasks. The question is whether this one fits this situation.
- Step `b`: Your coach mentions bicarbonate for a championship next week. What’s the most useful response?
  0. “Ask whether a doctor or sports dietitian should be involved, and point out you’ve never tried it.” — best / appropriate — Something new before a big event, with known stomach effects, needs qualified advice, and new things belong in practice, not a final.
  1. “Look up an amount online and try it on the day.” — unsafe / potentially_unsafe — An unfamiliar product on competition day, with no qualified advice, is exactly the risk this lesson is about.
  2. “Say no politely and keep your normal routine.” — reasonable / reasonable_alternative — Always a fine choice. Asking why it was suggested can still teach you something.

**Factual claims and sources**

#### Claim `beta-alanine-overall`

- **Statement:** Across placebo-controlled studies, beta-alanine had a small average effect on exercise measures.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Healthy participants, mostly adults.
- **Outcome / comparator:** Exercise capacity and performance measures vs Placebo
- **Number:** es = 0.18 (95 % confidence interval 0.08 to 0.28)
- **Sample:** studies 40, effects 70, totalParticipants 1461, outcomeParticipants 1461
- **Limitations (as written):** Mostly adults and lab tests; Not a percentage and not a personal benefit
- **The app must not read it as:** no_percentage_conversion, no_youth_dose, no_personal_prediction
- **Source E140:** Saunders et al. (2017). *β-alanine supplementation to improve exercise capacity and performance: a systematic review and meta-analysis*. DOI 10.1136/bjsports-2016-096396. PMID 27797728. <https://pubmed.ncbi.nlm.nih.gov/27797728/>
  - Kind / design: meta_analysis · Systematic review and three-level meta-analysis of double-blind, placebo-controlled studies
  - Population: Healthy participants of any training status; studies mostly in adults.
  - Counts: 40 studies, 65 exercise protocols, 70 exercise measures, 1,461 participants
  - Finding (as recorded): Overall effect size 0.18 (95 % CI 0.08 to 0.28). Exercise duration moderated the effect. In tasks lasting 0.5–10 min, exercise capacity tests 0.4998 (95 % CI 0.246 to 0.753) versus performance tests 0.1078 (95 % CI −0.201 to 0.416). Training status did not moderate the effect.
  - Limitation (as recorded): Mostly adults and lab tests; capacity tests (going until you can’t) are not the same as a race or a game; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `beta-alanine-capacity`

- **Statement:** In tasks of half a minute to ten minutes, the average effect was larger in capacity tests (going until you can’t) than in performance tests (a set distance or time).
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Healthy participants, mostly adults.
- **Outcome / comparator:** Exercise capacity (time to exhaustion) in 0.5–10 min tasks vs Placebo
- **Number:** es = 0.4998 (95 % confidence interval 0.246 to 0.753)
- **Sample:** studies 40, totalParticipants 1461, outcomeParticipantsMissing not_reported
- **Limitations (as written):** A subgroup; Capacity tests are not races or games
- **The app must not read it as:** no_percentage_conversion, no_personal_prediction
- **Source E140:** Saunders et al. (2017). *β-alanine supplementation to improve exercise capacity and performance: a systematic review and meta-analysis*. DOI 10.1136/bjsports-2016-096396. PMID 27797728. <https://pubmed.ncbi.nlm.nih.gov/27797728/>
  - Kind / design: meta_analysis · Systematic review and three-level meta-analysis of double-blind, placebo-controlled studies
  - Population: Healthy participants of any training status; studies mostly in adults.
  - Counts: 40 studies, 65 exercise protocols, 70 exercise measures, 1,461 participants
  - Finding (as recorded): Overall effect size 0.18 (95 % CI 0.08 to 0.28). Exercise duration moderated the effect. In tasks lasting 0.5–10 min, exercise capacity tests 0.4998 (95 % CI 0.246 to 0.753) versus performance tests 0.1078 (95 % CI −0.201 to 0.416). Training status did not moderate the effect.
  - Limitation (as recorded): Mostly adults and lab tests; capacity tests (going until you can’t) are not the same as a race or a game; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `beta-alanine-performance`

- **Statement:** In the same task lengths, the average effect on performance tests was smaller and its interval crossed zero.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Healthy participants, mostly adults.
- **Outcome / comparator:** Exercise performance in 0.5–10 min tasks vs Placebo
- **Number:** es = 0.1078 (95 % confidence interval -0.201 to 0.416)
- **Sample:** studies 40, totalParticipants 1461, outcomeParticipantsMissing not_reported
- **Limitations (as written):** A subgroup; Crossing zero is not proof of no effect
- **The app must not read it as:** no_percentage_conversion, no_personal_prediction
- **Source E140:** Saunders et al. (2017). *β-alanine supplementation to improve exercise capacity and performance: a systematic review and meta-analysis*. DOI 10.1136/bjsports-2016-096396. PMID 27797728. <https://pubmed.ncbi.nlm.nih.gov/27797728/>
  - Kind / design: meta_analysis · Systematic review and three-level meta-analysis of double-blind, placebo-controlled studies
  - Population: Healthy participants of any training status; studies mostly in adults.
  - Counts: 40 studies, 65 exercise protocols, 70 exercise measures, 1,461 participants
  - Finding (as recorded): Overall effect size 0.18 (95 % CI 0.08 to 0.28). Exercise duration moderated the effect. In tasks lasting 0.5–10 min, exercise capacity tests 0.4998 (95 % CI 0.246 to 0.753) versus performance tests 0.1078 (95 % CI −0.201 to 0.416). Training status did not moderate the effect.
  - Limitation (as recorded): Mostly adults and lab tests; capacity tests (going until you can’t) are not the same as a race or a game; checked at abstract level.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `beta-alanine-tingling`

- **Statement:** Beta-alanine works as a buffer inside muscle over weeks; tingling (paraesthesia) is its reported side effect, and benefits were clearest in all-out tasks of a few minutes.
- **Class / editorial status:** guidance · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Mostly healthy adults.
- **Limitations (as written):** A society position, not an independent review; No youth guidance
- **The app must not read it as:** no_youth_dose
- **Source E141:** Trexler et al. (2015). *International society of sports nutrition position stand: Beta-Alanine*. DOI 10.1186/s12970-015-0090-y. PMID 26175657. <https://pubmed.ncbi.nlm.nih.gov/26175657/>
  - Kind / design: guidance · Position stand (narrative review by a sports-nutrition society)
  - Population: Mostly healthy adults in the studies reviewed.
  - Finding (as recorded): Beta-alanine raises muscle carnosine, which acts as a buffer inside muscle. The only reported side effect is paraesthesia (tingling). Effects were more pronounced in all-out tasks lasting 1 to 4 min; more research is needed for strength and for endurance beyond 25 min.
  - Limitation (as recorded): A position from a society whose members work with supplements; the dosing statements in it are not used by the app and are not youth guidance.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `bicarbonate-context`

- **Statement:** Bicarbonate’s studied effects are mostly in hard efforts of about half a minute to twelve minutes; stomach side effects are common enough to matter and can harm performance, and part of the effect seems to be placebo.
- **Class / editorial status:** guidance · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Mostly adults.
- **Limitations (as written):** A society position; No youth guidance
- **The app must not read it as:** no_youth_dose, no_personal_prediction
- **Source E142:** Grgic et al. (2021). *International Society of Sports Nutrition position stand: sodium bicarbonate and exercise performance*. DOI 10.1186/s12970-021-00458-w. PMID 34503527. <https://pmc.ncbi.nlm.nih.gov/articles/PMC8427947/>
  - Kind / design: guidance · Position stand based on a review of the literature
  - Population: Mostly adults in the studies reviewed (men and women).
  - Finding (as recorded): Effects are mostly established for high-intensity tasks lasting between 30 s and 12 min. The most common side effects are bloating, nausea, vomiting and abdominal pain; they vary between and within people and may harm performance. A portion of the effect seems placebo-driven.
  - Limitation (as recorded): A society position with dosing statements the app never uses; adult evidence, no youth guidance.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Are the explanations of beta-alanine (intramuscular buffer over weeks, tingling) and sodium bicarbonate (blood buffer for hours, stomach side effects, part placebo) accurate without giving doses?
2. Is it right to present adult effect sizes (`beta-alanine-overall`, `-capacity`, `-performance`) to teenagers at all, given the age of the studied populations?
3. Scenario choice `su-buffers/a/1` (trying it because a teammate feels a tingle): see the scenario-audit question at the end.
4. Claim `beta-alanine-overall`: is “Across placebo-controlled studies, beta-alanine had a small average effect on exercise measures.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy participants, mostly adults.)? Is the cited source still the best one?
5. Claim `beta-alanine-capacity`: is “In tasks of half a minute to ten minutes, the average effect was larger in capacity tests (going until you can’t) than in performance tests (a set distance or time).” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy participants, mostly adults.)? Is the cited source still the best one?
6. Claim `beta-alanine-performance`: is “In the same task lengths, the average effect on performance tests was smaller and its interval crossed zero.” accurate and fairly worded for readers aged 13–17 (the study population is: Healthy participants, mostly adults.)? Is the cited source still the best one?
7. Claim `beta-alanine-tingling`: is “Beta-alanine works as a buffer inside muscle over weeks; tingling (paraesthesia) is its reported side effect, and benefits were clearest in all-out tasks of a few minutes.” accurate and fairly worded for readers aged 13–17 (the study population is: Mostly healthy adults.)? Is the cited source still the best one?
8. Claim `bicarbonate-context`: is “Bicarbonate’s studied effects are mostly in hard efforts of about half a minute to twelve minutes; stomach side effects are common enough to matter and can harm performance, and part of the effect seems to be placebo.” accurate and fairly worded for readers aged 13–17 (the study population is: Mostly adults.)? Is the cited source still the best one?
9. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
10. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-nitrate` — Beetroot juice and the question of who

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 6 min · stage compare · age 13+ · revision 2 · safety tags: supplements

**Why it is held**

- `supplements.nitrate-and-beetroot`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.nitrate-and-beetroot` — Nitrate and beetroot. Objective: Explain why protocol, training status and outcome matter. Transfer question: Would a result in one endurance test establish benefit in every sport?
  - `obj.supplements.nitrate-and-beetroot.protocol-people-outcome` (interpret_evidence): Check a nitrate result for its protocol, the people studied and the outcome measured before applying it to another sport.
  - `obj.supplements.nitrate-and-beetroot.food-vs-concentrate` (compare): Tell apart nitrate in ordinary vegetables from a concentrated shot or juice, which is a supplement with its own questions.

**Lesson text (as authored)**

- *Opening:* Beetroot juice is sold as a natural endurance boost. The research behind it is a good lesson in why “it worked in a study” always needs a second question: in whom, doing what?
- *Explanation — What nitrate is:* Nitrate is found in vegetables such as beetroot, spinach and rocket. The body can turn some of it into nitric oxide, which is involved in blood flow and how muscles use oxygen. Concentrated shots and juices are sold to athletes on that basis. Eating vegetables is ordinary food; a concentrated product is a supplement with its own questions.
- *Evidence (empirical) — A small average effect:* A review of 80 placebo-controlled studies in young, healthy adults found a small average improvement in exercise performance (d = 0.174, 95 % CI 0.120 to 0.229). The authors call the effect objectively small, and most of the people studied were recreationally active men. — Plain line: “On average a small effect, mostly in young men who were active but not elite.” — Claims: `nitrate-overall`
- *Evidence (empirical) — Who was studied changes the answer:* In studies of well-trained endurance athletes the average was close to zero (d = 0.021, 95 % CI −0.103 to 0.144). In the few studies with only women it was uncertain (d = 0.116, 95 % CI −0.126 to 0.358). An interval crossing zero doesn’t prove there is no effect; it means the studies can’t tell. None of these studies were in teenagers. — Plain line: “Well-trained athletes showed almost nothing; for women and teenagers we mostly don’t know.” — Claims: `nitrate-well-trained`, `nitrate-women`
- *Visual — Nitrate: who was studied changes the answer:* Average effects against placebo across 80 studies of young, healthy adults. The lower rows are subgroups, not a head-to-head comparison and not a personal forecast. Alt text: Three estimates on a scale with zero marked as no difference. All studies: d 0.174, 95 % confidence interval 0.120 to 0.229. Well-trained endurance athletes: 0.021, interval −0.103 to 0.144. Studies with only women: 0.116, interval −0.126 to 0.358. The last two cross zero.
- *Explanation — Protocol, training status, outcome:* Three things decide whether a nitrate result tells you anything. The protocol: what was taken, for how long, and was the comparison a placebo. The people: their age, sex and how trained they were. The outcome: a cycling time trial in a lab is not a tennis match. A result that holds in one box doesn’t automatically hold in the others.
- *Example — A made-up headline:* “Beetroot makes athletes faster.” Behind it: a group of recreationally active men in their twenties, one cycling test in a lab, compared with a juice with the nitrate taken out. A seventeen-year-old swimmer reading it can’t tell from the headline whether any of that matches her.
- *Product rule — What ATHLE does:* Campus explains research. It never suggests a supplement, an amount or a timing, and nothing in your plan depends on taking one.
- *Retrieval:* Would a result in one endurance test establish benefit in every sport? → No. The effect depended on who was studied, and a lab endurance test is a different outcome from a game, a sprint or a skill. Each sport and group needs its own evidence.
- *Reflection (optional, never saved):* When you read a “studies show” claim, which question do you usually forget to ask?
- *Closing:* “In whom, doing what?” turns a headline back into a question you can answer.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A friend says a beetroot shot will improve your basketball game because a study showed better endurance. What’s the best question to ask?
  0. ““Who was in the study, and what exactly did they measure?”” — best / appropriate — That’s the question that decides whether the result applies to you at all.
  1. ““Is it natural?”” — more_info / misconception — Natural doesn’t answer whether it works for this task, or whether a concentrated product is the same as food.
  2. ““How much should I drink?”” — more_info / inappropriate — That skips straight to a dose before you know whether it applies, and amounts are for qualified advice.

**Factual claims and sources**

#### Claim `nitrate-overall`

- **Statement:** Across placebo-controlled studies, nitrate had a small average effect on exercise performance.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Young, healthy adults, mostly recreationally active men.
- **Outcome / comparator:** Exercise performance vs Placebo
- **Number:** d = 0.174 (95 % confidence interval 0.12 to 0.229)
- **Sample:** studies 80, totalParticipantsMissing not_reported, outcomeParticipantsMissing not_reported
- **Limitations (as written):** Small effect; Mostly young men; Not teenagers
- **The app must not read it as:** no_percentage_conversion, no_youth_dose, no_personal_prediction
- **Source E143:** Senefeld et al. (2020). *Ergogenic Effect of Nitrate Supplementation: A Systematic Review and Meta-analysis*. DOI 10.1249/MSS.0000000000002363. PMID 32936597. <https://pmc.ncbi.nlm.nih.gov/articles/PMC7494956/>
  - Kind / design: meta_analysis · Systematic review and random-effects meta-analysis of randomised, crossover, placebo-controlled studies
  - Population: Young, healthy adults, mostly recreationally active men.
  - Counts: 80 studies of 2,033 articles screened; participant total not given in the abstract
  - Finding (as recorded): Overall d = 0.174 (95 % CI 0.120 to 0.229). Well-trained endurance athletes: d = 0.021 (95 % CI −0.103 to 0.144). Studies with only women: d = 0.116 (95 % CI −0.126 to 0.358). Not modulated by oxygen level.
  - Limitation (as recorded): The effect is small and mostly in young men; few studies in women; not teenagers; an interval crossing zero is not proof of no effect.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `nitrate-well-trained`

- **Statement:** In studies of well-trained endurance athletes, the average effect was close to zero and its interval crossed zero.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Well-trained endurance athletes.
- **Outcome / comparator:** Exercise performance vs Placebo
- **Number:** d = 0.021 (95 % confidence interval -0.103 to 0.144)
- **Sample:** studies 80, totalParticipantsMissing not_reported, outcomeParticipantsMissing not_reported
- **Limitations (as written):** A subgroup; Crossing zero is not proof of no effect
- **The app must not read it as:** no_percentage_conversion, no_personal_prediction, no_head_to_head_ranking
- **Source E143:** Senefeld et al. (2020). *Ergogenic Effect of Nitrate Supplementation: A Systematic Review and Meta-analysis*. DOI 10.1249/MSS.0000000000002363. PMID 32936597. <https://pmc.ncbi.nlm.nih.gov/articles/PMC7494956/>
  - Kind / design: meta_analysis · Systematic review and random-effects meta-analysis of randomised, crossover, placebo-controlled studies
  - Population: Young, healthy adults, mostly recreationally active men.
  - Counts: 80 studies of 2,033 articles screened; participant total not given in the abstract
  - Finding (as recorded): Overall d = 0.174 (95 % CI 0.120 to 0.229). Well-trained endurance athletes: d = 0.021 (95 % CI −0.103 to 0.144). Studies with only women: d = 0.116 (95 % CI −0.126 to 0.358). Not modulated by oxygen level.
  - Limitation (as recorded): The effect is small and mostly in young men; few studies in women; not teenagers; an interval crossing zero is not proof of no effect.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `nitrate-women`

- **Statement:** In the few studies with only women, the interval crossed zero.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Women in nitrate studies.
- **Outcome / comparator:** Exercise performance vs Placebo
- **Number:** d = 0.116 (95 % confidence interval -0.126 to 0.358)
- **Sample:** studies 80, totalParticipantsMissing not_reported, outcomeParticipantsMissing not_reported
- **Limitations (as written):** Few studies; Absence of evidence is not evidence of no effect
- **The app must not read it as:** no_percentage_conversion, no_personal_prediction, no_head_to_head_ranking
- **Source E143:** Senefeld et al. (2020). *Ergogenic Effect of Nitrate Supplementation: A Systematic Review and Meta-analysis*. DOI 10.1249/MSS.0000000000002363. PMID 32936597. <https://pmc.ncbi.nlm.nih.gov/articles/PMC7494956/>
  - Kind / design: meta_analysis · Systematic review and random-effects meta-analysis of randomised, crossover, placebo-controlled studies
  - Population: Young, healthy adults, mostly recreationally active men.
  - Counts: 80 studies of 2,033 articles screened; participant total not given in the abstract
  - Finding (as recorded): Overall d = 0.174 (95 % CI 0.120 to 0.229). Well-trained endurance athletes: d = 0.021 (95 % CI −0.103 to 0.144). Studies with only women: d = 0.116 (95 % CI −0.126 to 0.358). Not modulated by oxygen level.
  - Limitation (as recorded): The effect is small and mostly in young men; few studies in women; not teenagers; an interval crossing zero is not proof of no effect.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Campus explains research. It never suggests a supplement, an amount or a timing, and nothing in your plan depends on taking one.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is the explanation of nitrate → nitric oxide accurate and appropriately simple?
2. Claims `nitrate-well-trained` and `nitrate-women` (intervals crossing zero): is the plain wording accurate and not overstated?
3. Is it acceptable that the lesson mentions vegetables (beetroot, spinach, rocket) as nitrate sources, given the no-food-advice rule?
4. Claim `nitrate-overall`: is “Across placebo-controlled studies, nitrate had a small average effect on exercise performance.” accurate and fairly worded for readers aged 13–17 (the study population is: Young, healthy adults, mostly recreationally active men.)? Is the cited source still the best one?
5. Claim `nitrate-well-trained`: is “In studies of well-trained endurance athletes, the average effect was close to zero and its interval crossed zero.” accurate and fairly worded for readers aged 13–17 (the study population is: Well-trained endurance athletes.)? Is the cited source still the best one?
6. Claim `nitrate-women`: is “In the few studies with only women, the interval crossed zero.” accurate and fairly worded for readers aged 13–17 (the study population is: Women in nitrate studies.)? Is the cited source still the best one?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-bcaa-blends` — What you can’t see on the label

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 6 min · stage compare · age 13+ · revision 1 · safety tags: supplements

**Why it is held**

- `supplements.bcaas-and-proprietary-blends`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.bcaas-and-proprietary-blends` — BCAAs and proprietary blends. Objective: Ask whether evidence adds benefit beyond adequate nutrition and what is undisclosed. Transfer question: What can you conclude if ingredient amounts are missing?
  - `obj.supplements.bcaas-and-proprietary-blends.part-not-whole` (identify_misconception): Explain why BCAAs alone are part of protein sold as the whole, and ask what they add beyond ordinary meals.
  - `obj.supplements.bcaas-and-proprietary-blends.missing-amounts` (interpret_evidence): Explain what a label without ingredient amounts can’t tell you, and why missing information is a reason to ask rather than trust.

**Lesson text (as authored)**

- *Opening:* Some products sell a few amino acids as if they were the whole of protein. Others hide their amounts inside a “proprietary blend”. Both ask you to trust what you can’t check.
- *Explanation — BCAAs in plain words:* Protein is built from amino acids. Three of them are called branched-chain amino acids, or BCAAs. Building new muscle needs all the essential amino acids together, and ordinary protein foods such as milk, eggs, fish, meat, beans and tofu already contain BCAAs along with the rest. A product with only three of them is a part sold as if it were the whole.
- *Evidence (empirical) — What the research says about BCAAs alone:* A review looked for human studies that measured muscle building after BCAAs alone were taken by mouth and found none. The two studies that gave BCAAs by drip found that both muscle building and breakdown went down. The author concludes that the claim that BCAAs alone build muscle is unwarranted. It is one researcher’s review, and he declared industry ties, which is worth knowing too. — Plain line: “No good evidence that BCAAs alone build muscle.” — Claims: `bcaa-alone-unwarranted`
- *Explanation — Proprietary blends:* A proprietary blend lists ingredients but not how much of each, only a total. You can’t compare that with any study, because studies test amounts. You can’t tell whether there is a meaningful amount of the ingredient on the front of the tub or a trace of it, and you can’t see whether two products you use overlap. Missing amounts mean the label can’t answer your question.
- *Evidence (guidance) — Labels and real contents:* Who checks? Supplements aren’t reviewed for safety before they are sold, and their benefits depend on the ingredient, the amount and the situation. A blend makes all of that harder to judge. — Plain line: “Nobody checked the tub before it reached the shelf.” — Claims: `bodybuilding-products-risk`, `supplements-context`
- *Example — A made-up tub:* “Recovery Matrix: proprietary blend, one total amount (BCAAs, glutamine, electrolytes, natural flavour).” Is there more flavour than BCAA? You can’t tell. Compared with a glass of milk and a sandwich, you know exactly what the sandwich is.
- *Retrieval:* What can you conclude if ingredient amounts are missing? → Not whether it works or is safe: you can’t compare it with research, can’t tell meaningful amounts from traces, and can’t spot overlaps with other products. Missing information is a reason to ask, not a reason to trust.
- *Reflection (optional, never saved):* Which product claims around you sound like part of an idea being sold as the whole idea?
- *Closing:* Food you can name beats a blend you can’t measure.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A post says: “BCAAs during training stop muscle loss. Link below.” What’s the most useful response?
  0. “Ask whether ordinary meals and protein foods already cover this, and what evidence there is for BCAAs alone.” — best / appropriate — That asks whether the product adds anything beyond ordinary food, which is the real question.
  1. “Buy it: amino acids are what muscle is made of.” — more_info / misconception — True for protein in general, but a part isn’t the whole, and the claim for BCAAs alone isn’t supported.
  2. “Use twice as much to be sure.” — unsafe / potentially_unsafe — More of an unproven product doesn’t make it proven, and amounts belong with qualified advice.
- Step `b`: A blend lists eight ingredients and one total. What can you conclude?
  0. “That I can’t tell how much of anything is in it, so I can’t compare it with any study.” — best / appropriate — Exactly the limit: without amounts, the evidence can’t be applied.
  1. “That it’s stronger because it has more ingredients.” — unsafe / misconception — More names on a label says nothing about amounts, effects or safety.

**Factual claims and sources**

#### Claim `bcaa-alone-unwarranted`

- **Statement:** A review found no human study measuring muscle building after BCAAs alone taken by mouth, and concluded the muscle-building claim for BCAAs alone is unwarranted.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Human muscle protein studies.
- **Limitations (as written):** One author’s narrative review with declared industry ties; About BCAAs alone, not protein from food
- **Source E149:** Wolfe (2017). *Branched-chain amino acids and muscle protein synthesis in humans: myth or reality?*. DOI 10.1186/s12970-017-0184-9. PMID 28852372. <https://pubmed.ncbi.nlm.nih.gov/28852372/>
  - Kind / design: review · Brief narrative review
  - Population: Human studies of muscle protein synthesis.
  - Finding (as recorded): No human study was found that measured muscle protein synthesis after BCAAs alone taken by mouth; two infusion studies found BCAAs lowered both synthesis and breakdown. The author concludes the claim that BCAAs alone build muscle is unwarranted.
  - Limitation (as recorded): One author’s review with declared industry ties; it is about BCAAs alone, not about protein from food.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `bodybuilding-products-risk`

- **Statement:** Some bodybuilding products sold as supplements illegally contain steroids or steroid-like substances; supplements aren’t reviewed for safety before they are sold, and serious liver injury has been reported.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Consumers of bodybuilding products.
- **Limitations (as written):** Lists possible harms, not how often they happen
- **Source E145:** U.S. Food and Drug Administration (null). *Caution: Bodybuilding Products Can Be Risky*. <https://www.fda.gov/consumers/consumer-updates/caution-bodybuilding-products-can-be-risky>
  - Kind / design: guidance · Government consumer update
  - Population: Consumers of bodybuilding products.
  - Finding (as recorded): Some bodybuilding products illegally contain steroids or steroid-like substances and are labelled as dietary supplements; the FDA does not review supplements for safety and effectiveness before they are sold; it has reports of serious liver injury, and such substances have been linked to heart attack, stroke and blood clots.
  - Limitation (as recorded): A US regulator’s page that changes over time; it lists possible harms, not how often they happen.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `supplements-context`

- **Statement:** Supplement benefits depend on the ingredient and the situation; contamination and safety need an expert’s assessment.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes, often adults.
- **Limitations (as written):** No supplement suits everyone; A quality seal can’t guarantee zero risk
- **The app must not read it as:** no_youth_dose
- **Source E022:** Maughan et al. (2018). *IOC consensus statement: dietary supplements and the high-performance athlete*. DOI 10.1136/bjsports-2018-099027. PMID 29540367. <https://pubmed.ncbi.nlm.nih.gov/29540367/>
  - Kind / design: guidance · Consensus
  - Population: High-performance athletes.
  - Finding (as recorded): Benefits depend on the context; safety, contamination and an expert’s assessment matter.
  - Limitation (as recorded): No supplement is recommended for everyone; certification can’t guarantee zero risk.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known
- **Source E023:** NIH Office of Dietary Supplements (null). *Dietary Supplements for Exercise and Athletic Performance*. <https://ods.od.nih.gov/factsheets/ExerciseandAthleticPerformance-HealthProfessional/>
  - Kind / design: guidance · Government evidence fact sheet
  - Population: Many ingredients and study groups, often adults.
  - Finding (as recorded): Each ingredient has its own evidence and harms; marketing can claim more than the evidence shows.
  - Limitation (as recorded): A page that changes over time; the app never turns it into doses or stacks.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Claim `bcaa-alone-unwarranted` (no human study of muscle building after oral BCAAs alone): is it still accurate?
2. Is the explanation of proprietary blends accurate in the jurisdictions where the app ships (US vs EU labelling)?
3. Scenario choice `su-bcaa-blends/a/2` (more of it to be sure): see the scenario-audit question at the end.
4. Claim `bcaa-alone-unwarranted`: is “A review found no human study measuring muscle building after BCAAs alone taken by mouth, and concluded the muscle-building claim for BCAAs alone is unwarranted.” accurate and fairly worded for readers aged 13–17 (the study population is: Human muscle protein studies.)? Is the cited source still the best one?
5. Claim `bodybuilding-products-risk`: is “Some bodybuilding products sold as supplements illegally contain steroids or steroid-like substances; supplements aren’t reviewed for safety before they are sold, and serious liver injury has been reported.” accurate and fairly worded for readers aged 13–17 (the study population is: Consumers of bodybuilding products.)? Is the cited source still the best one?
6. Claim `supplements-context`: is “Supplement benefits depend on the ingredient and the situation; contamination and safety need an expert’s assessment.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes, often adults.)? Is the cited source still the best one?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-sarms` — “Research only” is not a safety label

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 6 min · stage apply · age 13+ · revision 1 · safety tags: supplements

**Why it is held**

- `supplements.sarms-and-muscle-marketing`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.sarms-and-muscle-marketing` — SARMs and muscle marketing. Objective: Reject supplement-like branding as evidence of approval or safety. Transfer question: What should you do when an online seller calls a product research- only?
  - `obj.supplements.sarms-and-muscle-marketing.branding-is-not-approval` (identify_misconception): Reject “research only”, science-style packaging, shop reviews and influencer codes as evidence of approval, safety or contents.
  - `obj.supplements.sarms-and-muscle-marketing.friend-unwell` (apply): Respond to a friend who feels unwell after an unknown muscle product by urging a doctor that day and helping them tell an adult.

**Lesson text (as authored)**

- *Opening:* Some muscle products are sold online with clean labels, lab photos and the words “for research only”. That wording is not approval. It usually means the seller is avoiding the rules for things people swallow.
- *Explanation — What SARMs are:* SARMs are drugs designed to act on the same receptors as testosterone. None is approved as a medicine for building muscle, and they are banned in drug-tested sport. They are sold online anyway, often in supplement-style packaging, with before-and-after photos and influencer codes.
- *Evidence (empirical) — What was really inside:* Researchers bought 44 products sold online as SARMs and tested them. Only 23 contained a SARM; 17 contained a different unapproved drug; 11 had substances not listed on the label; and in only 18 did the amount match the label. That was one sample from 2016, but it shows the problem: the label can’t tell you what you’re getting. — Plain line: “In one test of 44 products, many didn’t contain what the label said.” — Claims: `sarms-contained`, `sarms-other-drug`, `sarms-unlisted`, `sarms-label-match`
- *Visual — What was really in 44 “SARMs”:* Products bought online in one 2016 study: counts out of 44 tested. A small sample of products, not people, and not a guide to any product sold today. Alt text: Bars out of 44 products tested: 23 contained a SARM, 17 contained a different unapproved drug, 11 contained substances not on the label, and in only 18 did the amount match the label.
- *Evidence (guidance) — Why a regulator warns about them:* The US Food and Drug Administration warns that some bodybuilding products sold as supplements illegally contain steroids or steroid-like substances. Supplements aren’t reviewed for safety before they are sold, and the agency has reports of serious liver injury; such substances have also been linked to heart attack, stroke and blood clots. — Plain line: “A supplement-style label doesn’t mean anyone checked it was safe.” — Claims: `bodybuilding-products-risk`
- *Explanation — How the marketing works:* The pitch borrows the look of science: chemical names, lab glassware, “clinically researched”. It borrows the look of supplements: tubs, flavours, a shop page. And it borrows trust from people you follow. None of those is evidence of approval, safety or what is in the bottle.
- *Example — A made-up shop page:* “Research chemical. Not for human consumption. Lean gains in four weeks.” The first two sentences say it isn’t meant to be swallowed; the third tells you to swallow it. When a page contradicts itself like that, it is telling you who carries the risk: you.
- *Safety (route: emergency):* If someone feels seriously unwell after taking a product, get medical help and take the packaging with you. Being honest about what was taken helps the people treating them.
- *Retrieval:* What should you do when an online seller calls a product “research only”? → Treat it as a warning, not an approval: it isn’t meant to be swallowed, nobody has checked it for people, the label may not match the contents, and it is banned in tested sport. Don’t buy it, and take muscle-building questions to a qualified adult.
- *Reflection (optional, never saved):* Who online makes you feel your body should change faster than it is? What do they earn if you believe them?
- *Closing:* Building strength takes training, food, sleep and time. Nobody can sell you the time.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A gym friend sends you a link: “SARMs, research only, 20 % off with my code.” What do you do?
  0. “Don’t buy it, and if you’re curious about building muscle, ask a coach or a doctor what actually works for your age.” — best / appropriate — You avoid an unknown drug and keep the real goal.
  1. “Buy it because it says research, so it must be tested.” — unsafe / potentially_unsafe — “Research only” is a way of avoiding rules, not a test result.
  2. “Check the reviews on the shop page.” — more_info / inappropriate — Reviews on the seller’s own page can’t tell you what is in a bottle or whether it is safe.
- Step `b`: Your friend has already been using it and says they feel unwell and their skin looks yellowish. What now?
  0. “Tell them to see a doctor today and say exactly what they took; help them tell an adult.” — best / appropriate — Yellowing skin can be a sign of liver trouble and needs a doctor. Saying what was taken helps the doctor.
  1. “Tell them to stop and wait to see if it passes.” — unsafe / potentially_unsafe — Stopping is good, but possible liver signs need a medical check, not waiting.

**Factual claims and sources**

#### Claim `sarms-contained`

- **Statement:** Of 44 products sold online as SARMs, 23 contained one or more SARMs.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Products bought online in 2016.
- **Number:** count = undefined
- **Limitations (as written):** One limited sample of products
- **The app must not read it as:** no_personal_prediction
- **Source E144:** Van Wagoner et al. (2017). *Chemical Composition and Labeling of Substances Marketed as Selective Androgen Receptor Modulators and Sold via the Internet*. DOI 10.1001/jama.2017.17069. PMID 29183075. <https://pmc.ncbi.nlm.nih.gov/articles/PMC5820696/>
  - Kind / design: study · Chemical analysis of products bought online (research letter)
  - Population: 44 products sold online as SARMs in 2016 (products, not people).
  - Counts: 44 products tested
  - Finding (as recorded): 23 of 44 (52 %) contained one or more SARMs; 17 (39 %) contained another unapproved drug; no active compound in 4 (9 %); substances not on the label in 11 (25 %); the amount matched the label in only 18 (41 %) and differed substantially in 26 (59 %).
  - Limitation (as recorded): A limited sample bought in the USA in 2016; today’s products may differ, which is the point: a label can’t tell you.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `sarms-other-drug`

- **Statement:** Another 17 of the 44 contained a different unapproved drug.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Products bought online in 2016.
- **Number:** count = undefined
- **Limitations (as written):** One limited sample of products
- **The app must not read it as:** no_personal_prediction
- **Source E144:** Van Wagoner et al. (2017). *Chemical Composition and Labeling of Substances Marketed as Selective Androgen Receptor Modulators and Sold via the Internet*. DOI 10.1001/jama.2017.17069. PMID 29183075. <https://pmc.ncbi.nlm.nih.gov/articles/PMC5820696/>
  - Kind / design: study · Chemical analysis of products bought online (research letter)
  - Population: 44 products sold online as SARMs in 2016 (products, not people).
  - Counts: 44 products tested
  - Finding (as recorded): 23 of 44 (52 %) contained one or more SARMs; 17 (39 %) contained another unapproved drug; no active compound in 4 (9 %); substances not on the label in 11 (25 %); the amount matched the label in only 18 (41 %) and differed substantially in 26 (59 %).
  - Limitation (as recorded): A limited sample bought in the USA in 2016; today’s products may differ, which is the point: a label can’t tell you.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `sarms-unlisted`

- **Statement:** 11 of the 44 contained substances not listed on the label.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Products bought online in 2016.
- **Number:** count = undefined
- **Limitations (as written):** One limited sample of products
- **The app must not read it as:** no_personal_prediction
- **Source E144:** Van Wagoner et al. (2017). *Chemical Composition and Labeling of Substances Marketed as Selective Androgen Receptor Modulators and Sold via the Internet*. DOI 10.1001/jama.2017.17069. PMID 29183075. <https://pmc.ncbi.nlm.nih.gov/articles/PMC5820696/>
  - Kind / design: study · Chemical analysis of products bought online (research letter)
  - Population: 44 products sold online as SARMs in 2016 (products, not people).
  - Counts: 44 products tested
  - Finding (as recorded): 23 of 44 (52 %) contained one or more SARMs; 17 (39 %) contained another unapproved drug; no active compound in 4 (9 %); substances not on the label in 11 (25 %); the amount matched the label in only 18 (41 %) and differed substantially in 26 (59 %).
  - Limitation (as recorded): A limited sample bought in the USA in 2016; today’s products may differ, which is the point: a label can’t tell you.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `sarms-label-match`

- **Statement:** In only 18 of the 44 did the amount of the active compound match the label.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Products bought online in 2016.
- **Number:** count = undefined
- **Limitations (as written):** One limited sample of products
- **The app must not read it as:** no_personal_prediction
- **Source E144:** Van Wagoner et al. (2017). *Chemical Composition and Labeling of Substances Marketed as Selective Androgen Receptor Modulators and Sold via the Internet*. DOI 10.1001/jama.2017.17069. PMID 29183075. <https://pmc.ncbi.nlm.nih.gov/articles/PMC5820696/>
  - Kind / design: study · Chemical analysis of products bought online (research letter)
  - Population: 44 products sold online as SARMs in 2016 (products, not people).
  - Counts: 44 products tested
  - Finding (as recorded): 23 of 44 (52 %) contained one or more SARMs; 17 (39 %) contained another unapproved drug; no active compound in 4 (9 %); substances not on the label in 11 (25 %); the amount matched the label in only 18 (41 %) and differed substantially in 26 (59 %).
  - Limitation (as recorded): A limited sample bought in the USA in 2016; today’s products may differ, which is the point: a label can’t tell you.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `bodybuilding-products-risk`

- **Statement:** Some bodybuilding products sold as supplements illegally contain steroids or steroid-like substances; supplements aren’t reviewed for safety before they are sold, and serious liver injury has been reported.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Consumers of bodybuilding products.
- **Limitations (as written):** Lists possible harms, not how often they happen
- **Source E145:** U.S. Food and Drug Administration (null). *Caution: Bodybuilding Products Can Be Risky*. <https://www.fda.gov/consumers/consumer-updates/caution-bodybuilding-products-can-be-risky>
  - Kind / design: guidance · Government consumer update
  - Population: Consumers of bodybuilding products.
  - Finding (as recorded): Some bodybuilding products illegally contain steroids or steroid-like substances and are labelled as dietary supplements; the FDA does not review supplements for safety and effectiveness before they are sold; it has reports of serious liver injury, and such substances have been linked to heart attack, stroke and blood clots.
  - Limitation (as recorded): A US regulator’s page that changes over time; it lists possible harms, not how often they happen.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Are the SARM product-analysis claims (44 products: 23 with SARMs, 17 another unapproved drug, 11 unlisted substances, 18 matching the label) correctly quoted from the source?
2. Scenario step `b` (possible liver signs → doctor today, say what was taken): is “can be a sign” the right non-diagnostic wording, and is “today” the right urgency?
3. Is the emergency line (seriously unwell → medical help, take the packaging, be honest about what was taken) appropriate for a teenager who may fear trouble?
4. Claim `sarms-contained`: is “Of 44 products sold online as SARMs, 23 contained one or more SARMs.” accurate and fairly worded for readers aged 13–17 (the study population is: Products bought online in 2016.)? Is the cited source still the best one?
5. Claim `sarms-other-drug`: is “Another 17 of the 44 contained a different unapproved drug.” accurate and fairly worded for readers aged 13–17 (the study population is: Products bought online in 2016.)? Is the cited source still the best one?
6. Claim `sarms-unlisted`: is “11 of the 44 contained substances not listed on the label.” accurate and fairly worded for readers aged 13–17 (the study population is: Products bought online in 2016.)? Is the cited source still the best one?
7. Claim `sarms-label-match`: is “In only 18 of the 44 did the amount of the active compound match the label.” accurate and fairly worded for readers aged 13–17 (the study population is: Products bought online in 2016.)? Is the cited source still the best one?
8. Claim `bodybuilding-products-risk`: is “Some bodybuilding products sold as supplements illegally contain steroids or steroid-like substances; supplements aren’t reviewed for safety before they are sold, and serious liver injury has been reported.” accurate and fairly worded for readers aged 13–17 (the study population is: Consumers of bodybuilding products.)? Is the cited source still the best one?
9. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
10. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `su-anti-doping` — Legal, right for you, allowed today

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory supplements · 7 min · stage understand · age 13+ · revision 1 · safety tags: supplements

**Why it is held**

- `supplements.anti-doping-dates`: held domain: supplements
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `supplements.anti-doping-dates` — Anti-doping dates. Objective: Distinguish legality, medical appropriateness and sport eligibility. Transfer question: Why must a current official source be checked before a medication decision?
  - `obj.supplements.anti-doping-dates.three-separate-questions` (compare): Tell apart whether a substance is legal, whether it is medically right for you and whether it is allowed in your sport today.
  - `obj.supplements.anti-doping-dates.current-official-source` (explain): Explain why only the current official source answers “allowed today”, and why the athlete stays responsible for what is in their body.
  - `obj.supplements.anti-doping-dates.keep-the-medicine-ask-first` (apply): When a needed medicine meets tested sport, keep the treatment and ask the doctor, the anti-doping agency and about an exemption.

**Lesson text (as authored)**

- *Opening:* A medicine can be legal, right for you and still not allowed in your sport on a particular day. Those are three separate questions, and each one has a different person who can answer it.
- *Explanation — Three questions, three answers:* Is it legal? That depends on the law where you live and where you got it. Is it right for me? That is for a doctor or pharmacist who knows your health and your other medicines. Is it allowed in my sport today? That depends on the current anti-doping list, the sport, whether you are in competition, and your level. A yes to one question tells you nothing about the others.
- *Visual — Three separate questions:* A teaching model: three questions with three different people who can answer them. Alt text: Three columns. Is it legal where I live: the law. Is it right for me: a doctor or pharmacist. Is it allowed in my sport today: the current official list and your anti-doping agency.
- *Evidence (guidance) — Why “today” matters:* The Prohibited List is updated every year and the new version takes effect on January 1. Some substances are banned only in competition, and some only in certain sports. So an answer from last season, from a teammate in another sport, or saved in an old lesson can be wrong now. — Plain line: “The list changes every year, so always check the current one.” — Claims: `prohibited-list-yearly`, `anti-doping-current-list`
- *Evidence (guidance) — You are responsible:* Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended. “It was in my supplement” or “my friend said it was fine” doesn’t change that. — Plain line: “Not meaning to doesn’t protect you under the rules.” — Claims: `strict-liability`
- *Evidence (guidance) — Needing a banned medicine:* If you have a medical condition that needs a medicine on the list, there is a route: a Therapeutic Use Exemption. Some athletes need it before they use the medicine. The process depends on your country, level and federation, so your doctor and your anti-doping agency work it out together. Never stop a medicine you need because of a rule you’ve heard about; ask first. — Plain line: “There is an official way to use a needed medicine; ask before changing anything.” — Claims: `tue-exists`
- *Product rule — What Campus can’t do:* A saved lesson can never tell you whether a medicine is allowed. ATHLE doesn’t check medicines, and nothing here is clearance. Your doctor, a pharmacist and your sport’s anti-doping agency (many have an online medicine checker) are the ones who can.
- *Example — A made-up cold:* Lena, 17, competes at national level. She has a cold the week of a championship, and her mum has a cold medicine at home. Legal: yes. Right for her: her pharmacist can say. Allowed in competition this week: she checks the current list through her national agency’s checker and tells the team doctor. Three questions, three answers, and none of them came from a teammate.
- *Retrieval:* Why must a current official source be checked before a medication decision? → Because the list changes every year, some rules apply only in competition or in some sports, and the athlete is responsible for what is in their body. Only the current official source answers “allowed today”. (misconception addressed: “If it’s from a pharmacy and a doctor gave it to me, it must be allowed in sport.”)
- *Reflection (optional, never saved):* If you ever needed to check a medicine for your sport, who would you ask first?
- *Closing:* Asking before you take something is part of looking after your health and your sport at the same time.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A doctor prescribes you a new medicine two weeks before a tested competition. What do you do?
  0. “Tell the doctor you compete in tested sport, check the medicine with your anti-doping agency, and ask about an exemption if it’s on the list.” — best / appropriate — You keep the treatment and follow the rules: all three questions answered by the right people.
  1. “Stop taking it until after the competition, just in case.” — unsafe / potentially_unsafe — Stopping a needed medicine can harm your health. Ask first; there may be an allowed alternative or an exemption.
  2. “Ask a teammate who took something similar last year.” — more_info / needs_more_information — Their sport, level, medicine and the list may all be different, and last year’s list may have changed.

**Factual claims and sources**

#### Claim `prohibited-list-yearly`

- **Statement:** The Prohibited List is updated every year and the new list takes effect on January 1; some substances are prohibited only in competition or only in certain sports.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** Rules differ by country, league and level
- **Source E146:** U.S. Anti-Doping Agency (null). *Prohibited List*. <https://www.usada.org/athletes/substances/prohibited-list/>
  - Kind / design: rules · Anti-doping agency athlete resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): WADA updates the Prohibited List every year and the new list takes effect on January 1; it lists what is prohibited in competition, out of competition and in particular sports. Medications can be checked on Global DRO; the agency can’t tell athletes which supplements are safe.
  - Limitation (as recorded): One national agency’s page; rules for a school, league or country can differ.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `anti-doping-current-list`

- **Statement:** What is banned depends on the date, the substance, how it is taken and the sport; only the current official list can answer it.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** A saved lesson can’t clear a medicine
- **Source E024:** World Anti-Doping Agency (null). *The Prohibited List*. <https://www.wada-ama.org/en/prohibited-list>
  - Kind / design: rules · Official rules resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): What is banned depends on the date, the substance, how it is taken and the sport; check the current official list.
  - Limitation (as recorded): A saved lesson can never tell whether a medicine is allowed.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `strict-liability`

- **Statement:** Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** Only where those rules apply
- **Source E147:** U.S. Anti-Doping Agency (null). *Anti-Doping 101: Athlete Information*. <https://www.usada.org/resources>
  - Kind / design: rules · Anti-doping agency athlete resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): An athlete is responsible for any prohibited substance found in their body, regardless of intent (strict liability).
  - Limitation (as recorded): Applies where anti-doping rules apply; not every school or youth competition tests.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `tue-exists`

- **Statement:** A medically needed medicine that is on the Prohibited List can be allowed through a Therapeutic Use Exemption; some athletes need it in advance.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** The process differs by country and level
- **Source E148:** U.S. Anti-Doping Agency (null). *Therapeutic Use Exemptions (TUEs)*. <https://www.usada.org/athletes/tue/>
  - Kind / design: rules · Anti-doping agency athlete resource
  - Population: Athletes under US anti-doping rules.
  - Finding (as recorded): When an illness or condition requires a medication on the Prohibited List, a Therapeutic Use Exemption can be granted; athletes in testing pools need it before using the medication, and other athletes can check whether they need one.
  - Limitation (as recorded): The process differs by country, level and federation; the lesson can’t say whether a medicine is allowed.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) A saved lesson can never tell you whether a medicine is allowed. ATHLE doesn’t check medicines, and nothing here is clearance. Your doctor, a pharmacist and your sport’s anti-doping agency (many have an online medicine checker) are the ones who can.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Are the anti-doping claims (yearly Prohibited List from 1 January, strict liability, Therapeutic Use Exemption, some need it in advance) accurate under the current WADA Code?
2. Is it correct to tell under-18 athletes that strict liability applies to them, and is anything about minors (“protected persons”) missing?
3. Is the referral (doctor, pharmacist, national anti-doping agency medicine checker) correct and sufficient across countries?
4. Claim `prohibited-list-yearly`: is “The Prohibited List is updated every year and the new list takes effect on January 1; some substances are prohibited only in competition or only in certain sports.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
5. Claim `anti-doping-current-list`: is “What is banned depends on the date, the substance, how it is taken and the sport; only the current official list can answer it.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
6. Claim `strict-liability`: is “Under anti-doping rules, an athlete is responsible for any prohibited substance found in their body, whatever they intended.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
7. Claim `tue-exists`: is “A medically needed medicine that is on the Prohibited List can be allowed through a Therapeutic Use Exemption; some athletes need it in advance.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
8. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

## Substances

### `sub-alcohol` — Alcohol and decisions

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory substances · 7 min · stage apply · age 13+ · revision 2 · replaces old lesson `sub-alcohol` · safety tags: substances
- Change from the old lesson: Rewritten around decisions and safety: what alcohol does to judgement and coordination, why a ride home is the decision to plan, and what to do when someone can’t be woken. The early-start survey is kept as an association with its real figures (14 or younger versus 20 or older, not before 15 versus 21) and its limits. No recovery percentage and no “safe amount”.

**Why it is held**

- `substances.alcohol-and-decisions`: held domain: substances
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `substances.alcohol-and-decisions` — Alcohol and decisions. Objective: Discuss impairment and safety without inventing a recovery percentage. Transfer question: A teammate offers to drive after drinking. What safe alternative can you arrange?
  - `obj.substances.alcohol-and-decisions.impairment-goes-unnoticed` (explain): Explain how alcohol changes judgement, reaction time and balance, often before the person drinking notices.
  - `obj.substances.alcohol-and-decisions.safe-way-home` (apply): Arrange a safe way home instead of riding with someone who has been drinking, and agree on it before the evening starts.
  - `obj.substances.alcohol-and-decisions.cannot-be-woken` (apply): Treat someone who can’t be woken or breathes slowly after drinking as an emergency: call for help, stay and put them on their side.

**Lesson text (as authored)**

- *Opening:* Most of what goes wrong around alcohol isn’t about the drink itself. It is a decision made while judgement is blurred: getting into the wrong car, leaving a friend alone, doing something risky that seemed fine at the time. The useful skill is planning those decisions before anyone drinks.
- *Explanation — What alcohol changes:* Alcohol slows the brain down. Within minutes it changes judgement, reaction time, balance and mood, and the person drinking is often the last to notice. That is why decisions made later in an evening deserve a plan made earlier, when everyone is clear-headed.
- *Evidence (guidance) — Judgement and coordination:* US government guidance on alcohol overdose explains that drinking too much too fast can seriously impair coordination, decision-making and impulse control, and that even small rises in blood alcohol can cloud judgement and raise the risk of injuries such as falls or car crashes. It names teenagers and young adults who drink as being at particular risk of overdose. It is guidance, not a measured effect for any one person, and it gives no safe amount. — Plain line: “Alcohol blurs judgement and coordination, which is why the ride home needs a plan.” — Claims: `alcohol-judgement-coordination`
- *Explanation — The decision to plan: getting home:* The most important alcohol decision for most teenagers is not whether to drink but how everyone gets home. A driver who has been drinking can feel fine and still be impaired. Agree before the evening who is driving and that they stay sober, save a parent’s or taxi number, and know that staying over or calling for a lift is always allowed. A plan made in advance means nobody has to argue with a friend at midnight.
- *Visual — At a party: two different questions:* A teaching model: an emergency comes first; everything else is a plan you can make ahead. Alt text: Start: someone has been drinking. First question: can they be woken, and are they breathing normally? If not, emergency help now and stay with them. If they are, the second question is how everyone gets home safely: a sober driver, a parent, a taxi or staying over.
- *Evidence (guidance) — When it becomes an emergency:* Blood alcohol can keep rising after someone stops drinking or passes out, so “sleeping it off” isn’t safe. Someone who can’t be woken or is breathing abnormally needs emergency help, not a quiet room. Cold showers, coffee and walking don’t reverse an overdose. Call emergency services at once, don’t leave the person alone, and if they are lying down, roll them onto their side. — Plain line: “Someone who can’t be woken after drinking needs emergency help now.” — Claims: `alcohol-overdose-emergency`, `alcohol-bac-keeps-rising`
- *Evidence (empirical) — Why age is part of the picture:* In a 1992 US survey of 27,616 adult current and former drinkers, lifetime alcohol dependence was more than 40 % among people who had started drinking at 14 or younger and roughly 10 % among those who started at 20 or older; after adjusting for other factors, the odds fell by 14 % with each later year of starting. This is an association from adults remembering when they started, not proof that the early start caused it, and it can’t predict what happens to you. — Plain line: “People who started drinking young were more often dependent later. It is a link, not a fate.” — Claims: `alcohol-early-start-association`
- *Product rule — In ATHLE:* Drinking is illegal under 18 in most countries, and many teams have their own rules. Nothing in this lesson asks whether you drink, and nothing you think or answer here is saved or sent to a parent, coach or anyone else.
- *Example — A made-up Saturday:* Lena, 17, goes to a party after a tournament. Before leaving home she agreed with her friend Jonas that he drives and stays sober, and her dad knows he might get a call. At eleven, Jonas has had two beers after all and says he’s fine to drive. Lena doesn’t argue about the beers; she says “Dad’s picking us up, it’s already sorted” and calls. Later a boy from the other team can’t be woken on the sofa. Lena’s friend calls the emergency number while Lena stays with him, rolled onto his side, until help arrives.
- *Safety (route: emergency):* If someone can’t be woken, is breathing slowly or strangely, has a seizure or is vomiting while barely conscious, call your local emergency number now and stay with them. Getting help matters more than anyone getting into trouble.
- *Retrieval:* A teammate offers to drive after drinking. What safe alternative can you arrange? → A parent or another adult, a taxi or ride service, a driver who hasn’t drunk at all, or staying where you are. Best of all: agree on it before the evening starts. (misconception addressed: “If he says he feels fine, he can drive.”)
- *Reflection (optional, never saved):* Who is one person you could call for a lift at any hour, no questions asked? You don’t need to write it down; nothing is saved.
- *Closing:* You don’t have to win an argument at midnight. Plan the ride home early, and call for help the moment someone can’t be woken.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: After a party, a teammate who has been drinking offers to drive you and two others home. He says he feels fine. What do you do?
  0. “Say no to the ride and arrange another: a parent, a taxi, a sober driver or staying over. Offer the same to the others.” — best / appropriate — Feeling fine isn’t the same as being able to drive. A safe ride protects everyone in the car and him too.
  1. “Go with him but ask him to drive slowly.” — unsafe / potentially_unsafe — Driving slower doesn’t fix blurred judgement or slow reactions.
  2. “Take his keys and drive yourself, even though you’ve had a drink too.” — unsafe / potentially_unsafe — Then two people are impaired, and one of them is driving.
- Step `b`: Before the next party, what one thing would make that moment easier?
  0. “Agree on the ride home before the evening starts, and save a number you can call at any hour.” — best / appropriate — A plan made while everyone is clear-headed means nobody has to win an argument later.
  1. “Decide you’ll sort it out on the night.” — more_info / inappropriate — That leaves the decision to the moment when judgement is worst.
- Step `c`: A friend has passed out and you can’t wake her. Her breathing looks slow. Someone says to let her sleep it off. What now?
  0. “Call emergency services now, stay with her, and roll her onto her side.” — best / appropriate — Someone who can’t be woken is an emergency; blood alcohol can still be rising.
  1. “Let her sleep and check in the morning.” — unsafe / potentially_unsafe — Unconscious is not asleep. Waiting can cost the time that matters.
  2. “Give her coffee and a cold shower.” — unsafe / potentially_unsafe — Neither lowers the alcohol already in her body, and a cold shower can chill someone who can’t protect herself. She needs emergency help.

**Factual claims and sources**

#### Claim `alcohol-judgement-coordination`

- **Statement:** Drinking too much too fast can seriously impair coordination, decision-making and impulse control; even small rises in blood alcohol can cloud judgement and raise the risk of injuries such as falls or car crashes. Teenagers and young adults who drink may be at particular risk of alcohol overdose.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Anyone who drinks, with teenagers and young adults named.
- **Limitations (as written):** Government guidance, not a measured effect size; No safe amount for anyone
- **The app must not read it as:** no_personal_prediction
- **Source E026:** NIAAA (null). *Understanding the dangers of alcohol overdose*. <https://www.niaaa.nih.gov/publications/brochures-and-fact-sheets/understanding-dangers-of-alcohol-overdose>
  - Kind / design: guidance · Government safety guidance
  - Population: People at risk of alcohol overdose.
  - Finding (as recorded): An overdose is an emergency; being unconscious is not safe sleep.
  - Limitation (as recorded): Teaches what to do in an emergency; no “safe amount” calculator.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `alcohol-overdose-emergency`

- **Statement:** Someone who can’t be woken or is breathing abnormally after drinking needs emergency help; it isn’t safe sleep.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Anyone who may have drunk too much.
- **Limitations (as written):** Teaches what to do, never a safe amount
- **Source E026:** NIAAA (null). *Understanding the dangers of alcohol overdose*. <https://www.niaaa.nih.gov/publications/brochures-and-fact-sheets/understanding-dangers-of-alcohol-overdose>
  - Kind / design: guidance · Government safety guidance
  - Population: People at risk of alcohol overdose.
  - Finding (as recorded): An overdose is an emergency; being unconscious is not safe sleep.
  - Limitation (as recorded): Teaches what to do in an emergency; no “safe amount” calculator.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `alcohol-bac-keeps-rising`

- **Statement:** Blood alcohol can keep rising after someone stops drinking or passes out. Cold showers, hot coffee and walking don’t reverse an overdose; call emergency services at once, don’t leave the person alone, and if they are lying down, roll them onto their side.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Anyone who may have drunk too much.
- **Limitations (as written):** Teaches what to do in an emergency, never a safe amount
- **Source E026:** NIAAA (null). *Understanding the dangers of alcohol overdose*. <https://www.niaaa.nih.gov/publications/brochures-and-fact-sheets/understanding-dangers-of-alcohol-overdose>
  - Kind / design: guidance · Government safety guidance
  - Population: People at risk of alcohol overdose.
  - Finding (as recorded): An overdose is an emergency; being unconscious is not safe sleep.
  - Limitation (as recorded): Teaches what to do in an emergency; no “safe amount” calculator.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `alcohol-early-start-association`

- **Statement:** In a 1992 US survey of 27,616 adult current and former drinkers, lifetime alcohol dependence was more than 40 % among those who had started drinking at 14 or younger and roughly 10 % among those who started at 20 or older; after adjusting for other factors, the odds of dependence fell by 14 % with each later year of starting.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** US adults who were current or former drinkers.
- **Sample:** studies 1, totalParticipants 27616, outcomeParticipants 27616
- **Limitations (as written):** An association, not proof that the early start caused it; Adults remembering when they started; One survey, decades ago
- **The app must not read it as:** no_causal_language, no_personal_prediction
- **Source E181:** Grant & Dawson (1997). *Age at onset of alcohol use and its association with DSM-IV alcohol abuse and dependence: results from the National Longitudinal Alcohol Epidemiologic Survey*. DOI 10.1016/s0899-3289(97)90009-2. PMID 9494942. <https://pubmed.ncbi.nlm.nih.gov/9494942/>
  - Kind / design: observational · Cross-sectional national survey (1992), adults asked about the age they started drinking
  - Population: US adults aged 18 and over who were current or former drinkers.
  - Counts: 27,616 current and former drinkers interviewed in one national survey
  - Finding (as recorded): Lifetime alcohol dependence fell from more than 40 % among people who started drinking at 14 or younger to roughly 10 % among those who started at 20 or older; after adjusting for potential confounders, the odds of dependence decreased by 14 % with each later year of starting.
  - Limitation (as recorded): An association from one survey in 1992, with the starting age remembered by adults; it can’t show that starting early is the cause, and it can’t predict anyone’s future.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Drinking is illegal under 18 in most countries, and many teams have their own rules. Nothing in this lesson asks whether you drink, and nothing you think or answer here is saved or sent to a parent, coach or anyone else.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Claim `alcohol-early-start-association` (1992 US survey, >40 % vs ~10 % lifetime dependence by age at first drink; odds −14 % per later year) is association, not cause. Is it suitable for teenagers, and is the wording careful enough?
2. Is the emergency guidance (can’t be woken, slow or strange breathing, seizure, vomiting while barely conscious → emergency number, stay, roll onto side) correct for lay teenagers, including the recovery-position line?
3. Is framing “how everyone gets home” as the most important decision appropriate for 13–17-year-olds, given drinking is illegal under 18 in most countries?
4. Scenario choice `sub-alcohol/c/2` (coffee and a cold shower) feedback was rewritten in the scenario audit. Is it now accurate?
5. Claim `alcohol-judgement-coordination`: is “Drinking too much too fast can seriously impair coordination, decision-making and impulse control; even small rises in blood alcohol can cloud judgement and raise the risk of injuries such as falls or car crashes. Teenagers and young adults who drink may be at particular risk of alcohol overdose.” accurate and fairly worded for readers aged 13–17 (the study population is: Anyone who drinks, with teenagers and young adults named.)? Is the cited source still the best one?
6. Claim `alcohol-overdose-emergency`: is “Someone who can’t be woken or is breathing abnormally after drinking needs emergency help; it isn’t safe sleep.” accurate and fairly worded for readers aged 13–17 (the study population is: Anyone who may have drunk too much.)? Is the cited source still the best one?
7. Claim `alcohol-bac-keeps-rising`: is “Blood alcohol can keep rising after someone stops drinking or passes out. Cold showers, hot coffee and walking don’t reverse an overdose; call emergency services at once, don’t leave the person alone, and if they are lying down, roll them onto their side.” accurate and fairly worded for readers aged 13–17 (the study population is: Anyone who may have drunk too much.)? Is the cited source still the best one?
8. Claim `alcohol-early-start-association`: is “In a 1992 US survey of 27,616 adult current and former drinkers, lifetime alcohol dependence was more than 40 % among those who had started drinking at 14 or younger and roughly 10 % among those who started at 20 or older; after adjusting for other factors, the odds of dependence fell by 14 % with each later year of starting.” accurate and fairly worded for readers aged 13–17 (the study population is: US adults who were current or former drinkers.)? Is the cited source still the best one?
9. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
10. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `sub-nicotine` — Nicotine and dependence

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory substances · 7 min · stage understand · age 13+ · revision 2 · replaces old lesson `sub-nicotine` · safety tags: substances
- Change from the old lesson: Rewritten around how dependence works and how to support someone without shame. Vapes and pouches moved to their own lesson (sub-vapes-pouches). Dropped two unsourced lines: that a pod or pouch can hold as much nicotine as a pack, and the carbon-monoxide explanation. Keeps “a teenage brain gets hooked more easily” (now sourced) and the pouch example.

**Why it is held**

- `substances.nicotine-and-dependence`: held domain: substances
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `substances.nicotine-and-dependence` — Nicotine and dependence. Objective: Explain dependence without calling users weak or immoral. Transfer question: How can a teammate offer support rather than shame?
  - `obj.substances.nicotine-and-dependence.the-loop` (explain): Explain the loop of a short lift, wearing off and craving that builds nicotine dependence, without treating it as weakness.
  - `obj.substances.nicotine-and-dependence.support-not-shame` (apply): Offer a teammate support in private, without labels or public shame, and leave what they share and with whom up to them.

**Lesson text (as authored)**

- *Opening:* People often talk about nicotine as if quitting were just a matter of willpower. It isn’t. Dependence is something nicotine does to a brain, and understanding how it works makes it easier to support someone, including yourself, without shame.
- *Explanation — How dependence builds:* Nicotine gives a short lift. When it wears off, the body notices: restlessness, irritability, trouble focusing, a strong urge for more. Taking nicotine again removes those feelings, so it seems to help, when it mostly fixes a gap it created. Repeat that often enough and the brain adapts to expect it. That loop is dependence. It says nothing about how good, strong or disciplined someone is.
- *Visual — How the loop builds:* A teaching model of dependence: the pull comes from the loop, not from a weak character. Alt text: Nicotine, then a short lift, then it wears off, then craving and restlessness, then nicotine again to feel okay. A branch: support and a plan make the loop easier to break.
- *Evidence (guidance) — Why it happens to young people:* US government guidance says nicotine is addictive and can harm the developing teenage brain, and that a brain still developing can get addicted more easily than an adult’s. Over time nicotine changes how the brain works, so that it can seem you need it just to feel okay; craving brings anxiety, irritability and trouble concentrating or sleeping. The same guidance notes that most young people don’t vape and that most students who vape want to quit. — Plain line: “Nicotine is addictive, more easily for a young brain. Most young people who use it want to stop.” — Claims: `nicotine-youth`, `nicotine-feel-okay`
- *Evidence (empirical) — Sooner than people expect:* A one-year study followed 681 seventh-graders aged 12–13. Of the 95 who started smoking now and then, 60 (63 %) reported at least one symptom of dependence, such as craving or finding it hard to stop, and 22 % of the starters had one within four weeks of smoking monthly; most had a symptom before they ever smoked daily. It studied cigarettes, not vapes or pouches, in one US region around the year 2000, so it shows that dependence can start early, not how likely it is for anyone today. — Plain line: “Signs of dependence can appear within weeks of occasional use, before anyone uses daily.” — Claims: `nicotine-dependence-early-symptoms`
- *Explanation — Support works better than shame:* Telling someone they are weak or disgusting doesn’t loosen the loop; it makes them hide it and ask for help later. What helps is treating it as something that happened to them, which it partly is: listening, not lecturing, and pointing to real support. Quitting is hard for almost everyone, so a slip is part of the process, not the end of it.
- *Evidence (empirical) — Support helps people quit:* In a trial with 1,503 US teenagers who vaped and wanted to quit, those who got a free text-message support program were more likely to report not vaping seven months later than those who only answered surveys (relative risk 1.35, 95 % CI 1.17–1.57). It was self-reported, one program in one country, and everyone in it already wanted to quit. — Plain line: “Teenagers with quit support did better than those who tried alone.” — Claims: `teen-vaping-text-support`
- *Example — A made-up season:* Mats, 16, started using pouches because older players on his hockey team did. By spring he needed one before every practice and felt restless and snappy without it. A teammate noticed and said, “You seem wound up when you don’t have one. Want to look at how to stop together?” Mats felt relief rather than shame. He talked to his doctor, used a quit program on his phone and told one friend his plan. The first two weeks were the hardest, and he slipped once at a tournament. He counted it as information about tournaments, not a reason to give up.
- *Product rule — In ATHLE:* Nothing in this lesson asks whether you use nicotine, and nothing you think or answer here is saved or sent to a parent, coach or anyone else. Your plan and your twin never use it.
- *Safety (route: support):* If you or a friend want to talk to someone about nicotine or anything else, Campus can show you support options. Feeling unwell after a large amount of nicotine, especially a young child swallowing liquid or pouches, is an emergency: call your local emergency or poison number.
- *Retrieval:* How can a teammate offer support rather than shame? → Talk privately, describe what you notice without labels, listen more than lecture, offer to help find support, and treat a slip as part of quitting, not proof of failure. (misconception addressed: “People who can’t stop just don’t want it enough.”)
- *Reflection (optional, never saved):* If someone you care about wanted to stop something hard, what is one thing you could say that would help rather than shame? Nothing is saved.
- *Closing:* Dependence is a loop, not a character flaw. Support loosens it; shame tightens it.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate who uses pouches every day says, “I could stop any time, I just don’t want to.” Others laugh at him. What helps most?
  0. “Later, in private: “Seems like it’s got a hold on you. If you ever want to stop, I’ll help you find something that works.”” — best / appropriate — Private, calm and practical: it leaves the door open without shaming him in front of the team.
  1. “Join in: tell him he’s an addict in front of everyone.” — unsafe / inappropriate — Public shame makes people defend the habit and hide it.
  2. “Say nothing ever; it’s his business.” — reasonable / reasonable_alternative — It is his choice. A quiet offer of support costs little, though, and he may take it later.
- Step `b`: He tries to stop and is irritable and can’t focus at practice for a few days. A coach asks what’s wrong with him. What fits?
  0. “Let him decide what to tell the coach, and remind him that this feeling usually passes and support makes it easier.” — best / appropriate — Withdrawal is temporary and common. It’s his story to share, and encouragement keeps him going.
  1. “Tell the coach he’s withdrawing from nicotine.” — more_info / inappropriate — Unless someone is in danger, it isn’t yours to share. Ask him first.
  2. “Tell him that if it feels this bad he should just keep using.” — unsafe / potentially_unsafe — The bad days are the loop letting go; they don’t mean quitting is wrong.

**Factual claims and sources**

#### Claim `nicotine-youth`

- **Statement:** Nicotine is addictive and can harm the developing teenage brain.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children, teenagers and young adults.
- **Limitations (as written):** No personal performance number
- **Source E025:** CDC (null). *Protecting youth from the harms of vaping*. <https://www.cdc.gov/tobacco/e-cigarettes/protecting-youth.html>
  - Kind / design: guidance · Government health guidance
  - Population: Children, teenagers and young adults.
  - Finding (as recorded): Nicotine is addictive and can harm the developing teenage brain.
  - Limitation (as recorded): It doesn’t measure a personal performance loss or say one exposure does lasting harm.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `nicotine-feel-okay`

- **Statement:** Over time nicotine changes how the brain works, so that it can seem you need nicotine just to feel okay; craving can bring anxiety, irritability and trouble concentrating or sleeping. A brain that is still developing can get addicted more easily than an adult’s. Most young people don’t vape, and most students who vape want to quit; free quit support exists.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Teenagers and young adults.
- **Limitations (as written):** Government guidance; no personal performance number
- **Source E025:** CDC (null). *Protecting youth from the harms of vaping*. <https://www.cdc.gov/tobacco/e-cigarettes/protecting-youth.html>
  - Kind / design: guidance · Government health guidance
  - Population: Children, teenagers and young adults.
  - Finding (as recorded): Nicotine is addictive and can harm the developing teenage brain.
  - Limitation (as recorded): It doesn’t measure a personal performance loss or say one exposure does lasting harm.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `nicotine-dependence-early-symptoms`

- **Statement:** In a one-year study of 681 seventh-graders aged 12–13, 60 (63 %) of the 95 who started occasional smoking reported at least one symptom of nicotine dependence, 22 % of them within four weeks of starting monthly smoking, and most of those with symptoms had them before smoking daily.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** US seventh-graders aged 12–13.
- **Sample:** studies 1, totalParticipants 681, outcomeParticipants 95
- **Limitations (as written):** Cigarettes, not vapes or pouches; A small group of starters in one region; Self-reported symptoms
- **The app must not read it as:** no_personal_prediction, no_prevalence
- **Source E182:** DiFranza, Rigotti, McNeill, Ockene, Savageau, St Cyr & Coleman (2000). *Initial symptoms of nicotine dependence in adolescents*. DOI 10.1136/tc.9.3.313. PMID 10982576. <https://pubmed.ncbi.nlm.nih.gov/10982576/>
  - Kind / design: observational · Prospective cohort followed for one year with three confidential interviews
  - Population: Seventh-grade students aged 12–13 at seven schools in two small cities in Massachusetts, USA.
  - Counts: 681 students followed; 95 of them started occasional smoking
  - Finding (as recorded): Of the 95 who started occasional smoking, 22 % reported a symptom of nicotine dependence within four weeks of starting monthly smoking, and 60 (63 %) reported one or more symptoms; 62 % of those 60 had their first symptom before smoking daily or began daily smoking only when it came.
  - Limitation (as recorded): Cigarettes, not vapes or pouches; one region of the US around 2000; a small group of starters; self-reported symptoms.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `teen-vaping-text-support`

- **Statement:** Teenagers who wanted to quit vaping and got a free text-message support program were more likely to report having quit seven months later than those who only answered surveys.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** US teenagers aged 13–17 who vaped and wanted to quit.
- **Outcome / comparator:** Self-reported 30-day abstinence at 7 months vs Assessment-only messages
- **Number:** ratio = 1.35 (95 % confidence interval 1.17 to 1.57)
- **Sample:** studies 1, totalParticipants 1503, outcomeParticipants 1503
- **Limitations (as written):** Self-reported; One program in one country; Only teenagers who already wanted to quit
- **The app must not read it as:** no_percentage_conversion, no_personal_prediction
- **Source E180:** Graham et al. (2024). *A Vaping Cessation Text Message Program for Adolescent E-Cigarette Users: A Randomized Clinical Trial*. DOI 10.1001/jama.2024.11057. PMID 39110436. <https://pubmed.ncbi.nlm.nih.gov/39110436/>
  - Kind / design: trial · Double-blind, individually randomised clinical trial with follow-up at 1 and 7 months
  - Population: US teenagers aged 13 to 17 who had vaped in the past 30 days and wanted to quit within 30 days, recruited through social media.
  - Counts: 1,503 randomised (759 text program, 744 assessment only); 70.8 % followed up at 7 months
  - Finding (as recorded): Self-reported 30-day abstinence at 7 months: 37.8 % (95 % CI 34.4 %–41.3 %) with the text program versus 28.0 % (95 % CI 24.9 %–31.3 %) with assessment only; relative risk 1.35 (95 % CI 1.17–1.57). Missing answers counted as still vaping.
  - Limitation (as recorded): Self-reported quitting; teenagers who wanted to quit; one program, studied by researchers at the nonprofit that offers it; US only.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Nothing in this lesson asks whether you use nicotine, and nothing you think or answer here is saved or sent to a parent, coach or anyone else. Your plan and your twin never use it.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Claim `nicotine-dependence-early-symptoms` (681 seventh-graders; 63 % of 95 occasional smokers had a dependence symptom) is about cigarettes. Is it fair in a lesson that is mostly about vapes and pouches?
2. Is the dependence explanation (lift, withdrawal, relief, loop) accurate and non-shaming?
3. Is the poison line (a young child swallowing liquid or pouches → emergency or poison number) correct?
4. Claim `nicotine-youth`: is “Nicotine is addictive and can harm the developing teenage brain.” accurate and fairly worded for readers aged 13–17 (the study population is: Children, teenagers and young adults.)? Is the cited source still the best one?
5. Claim `nicotine-feel-okay`: is “Over time nicotine changes how the brain works, so that it can seem you need nicotine just to feel okay; craving can bring anxiety, irritability and trouble concentrating or sleeping. A brain that is still developing can get addicted more easily than an adult’s. Most young people don’t vape, and most students who vape want to quit; free quit support exists.” accurate and fairly worded for readers aged 13–17 (the study population is: Teenagers and young adults.)? Is the cited source still the best one?
6. Claim `nicotine-dependence-early-symptoms`: is “In a one-year study of 681 seventh-graders aged 12–13, 60 (63 %) of the 95 who started occasional smoking reported at least one symptom of nicotine dependence, 22 % of them within four weeks of starting monthly smoking, and most of those with symptoms had them before smoking daily.” accurate and fairly worded for readers aged 13–17 (the study population is: US seventh-graders aged 12–13.)? Is the cited source still the best one?
7. Claim `teen-vaping-text-support`: is “Teenagers who wanted to quit vaping and got a free text-message support program were more likely to report having quit seven months later than those who only answered surveys.” accurate and fairly worded for readers aged 13–17 (the study population is: US teenagers aged 13–17 who vaped and wanted to quit.)? Is the cited source still the best one?
8. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `sub-vapes-pouches` — Vapes and pouches: smoke-free isn’t risk-free

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory substances · 6 min · stage compare · age 13+ · revision 1 · safety tags: substances

**Why it is held**

- `substances.vapes-and-pouches`: held domain: substances
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `substances.vapes-and-pouches` — Vapes and pouches. Objective: Separate reduced smoke exposure from harmlessness for a young non-user. Transfer question: Does smoke-free mean risk-free?
  - `obj.substances.vapes-and-pouches.smoke-free-is-not-risk-free` (compare): Tell apart “less harmful than cigarettes for an adult smoker” from “harmless for someone who uses nothing”.
  - `obj.substances.vapes-and-pouches.not-just-vapour` (identify_misconception): Correct the belief that vaping is only water vapour and flavour, without exaggerating the risk.

**Lesson text (as authored)**

- *Opening:* Vapes and nicotine pouches are often sold as the clean, modern option: no smoke, no smell, sweet flavours, easy to hide. Some of that is true. The question for someone who doesn’t use nicotine at all is a different one: less harmful than what?
- *Explanation — Two different comparisons:* For an adult who already smokes, switching to a product without smoke can mean less exposure to the burning tobacco that does much of the damage. That is a comparison between two nicotine products. For a young person who uses nothing, the real comparison is a pouch or vape against using nothing at all, and against that, both add nicotine and its pull, and vapes add an aerosol in the lungs.
- *Visual — Smoke-free is not risk-free:* A teaching model: what leaving out the smoke changes, and what it doesn’t. Alt text: Two columns. Gone without smoke: burning tobacco and smoke. Still there: nicotine, the pull of dependence, and with vapes other substances in the aerosol.
- *Evidence (guidance) — What is in a vape:* US government guidance on youth vaping says vape aerosol is not harmless water vapour. Most vapes contain nicotine, and the aerosol can carry other harmful substances, including chemicals known to cause cancer, and tiny particles that can harm the lungs. It says it isn’t safe for young people to use any tobacco product that contains nicotine, vapes included. This is guidance, not a measured risk for any one person. — Plain line: “A vape cloud isn’t water vapour, and nicotine isn’t safe for young people in any form.” — Claims: `vape-aerosol-not-harmless`, `nicotine-youth`
- *Evidence (guidance) — Pouches: lower than cigarettes is not safe:* In 2025 the US FDA allowed one brand of nicotine pouches to be sold to adults 21 and older. It said they have substantially lower amounts of harmful constituents than cigarettes and most smokeless tobacco, and in the same announcement that this doesn’t make them safe or FDA approved, that there is no safe tobacco product, and that youth should not use tobacco products. In its 2024 youth survey, 1.8 % of US middle and high school students said they currently used pouches. The comparison was with cigarettes, not with using nothing. — Plain line: “Regulators called pouches less harmful than cigarettes and, in the same breath, not safe, and not for young people.” — Claims: `pouches-lower-not-safe`
- *Explanation — Why sport makes these common:* Pouches and vapes travel well in a kit bag, leave no smell in the changing room, and in some teams older players use them openly. That makes them feel normal and harmless. Neither is a reason to think the nicotine works differently: the loop of lift, wearing off and craving is the same whatever it comes in.
- *Product rule — In ATHLE:* Nothing in this lesson asks whether you use anything, and nothing you think or answer here is saved or sent to anyone. Your plan and your twin never use it.
- *Example — A made-up bus ride:* On the way to an away game, an older player offers Emil, 15, a pouch: “It’s not smoking, it’s basically nothing, everyone does it.” Emil has never used nicotine. He thinks about it this way: compared with smoking, maybe less bad; compared with what he does now, which is nothing, it only adds something that is hard to stop. He says, “Nah, I’m good,” and puts his headphones back in. Nobody mentions it again.
- *Retrieval:* Does smoke-free mean risk-free? → No. Taking away the smoke removes the burning, but the nicotine and its pull stay, and vapes add other substances in the aerosol. “Less harmful than cigarettes” is a comparison for smokers, not for someone who uses nothing. (misconception addressed: “If something is less harmful than cigarettes, it is safe.”)
- *Reflection (optional, never saved):* When someone says a product is “basically nothing”, what question could you ask yourself? Nothing is saved.
- *Closing:* Less harmful than smoking and harmless are different claims. For someone who uses nothing, the safest comparison is still nothing.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A friend who has never used nicotine says vaping is fine because “it’s only water vapour and flavour”. What is accurate?
  0. “Most vapes contain nicotine, and the aerosol carries other harmful substances too; it isn’t just water.” — best / appropriate — That is what the guidance says, without exaggerating.
  1. “One puff will ruin your lungs forever.” — more_info / misconception — That overstates it, and scare stories tend to backfire. The accurate point is that it isn’t harmless.
  2. “He’s right if it’s a nicotine-free flavour.” — more_info / misconception — Most vapes do contain nicotine, and the aerosol itself isn’t just water either.
- Step `b`: An older teammate says pouches are “approved” now, so they must be safe. What fits?
  0. “The regulator said they are lower in harmful substances than cigarettes, and also that they are not safe and not for young people.” — best / appropriate — Both halves of the statement matter; less harmful than cigarettes is a comparison for adult smokers.
  1. “Approved means safe, so there’s no reason not to.” — unsafe / potentially_unsafe — The regulator said explicitly that the decision doesn’t make them safe.

**Factual claims and sources**

#### Claim `vape-aerosol-not-harmless`

- **Statement:** Vape aerosol is not harmless water vapour: most vapes contain nicotine, and the aerosol can carry other harmful substances, including chemicals known to cause cancer, and tiny particles that can harm the lungs. It isn’t safe for young people to use any tobacco product that contains nicotine, vapes included.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children, teenagers and young adults.
- **Limitations (as written):** Government guidance, not a measured personal risk
- **Source E025:** CDC (null). *Protecting youth from the harms of vaping*. <https://www.cdc.gov/tobacco/e-cigarettes/protecting-youth.html>
  - Kind / design: guidance · Government health guidance
  - Population: Children, teenagers and young adults.
  - Finding (as recorded): Nicotine is addictive and can harm the developing teenage brain.
  - Limitation (as recorded): It doesn’t measure a personal performance loss or say one exposure does lasting harm.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `nicotine-youth`

- **Statement:** Nicotine is addictive and can harm the developing teenage brain.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children, teenagers and young adults.
- **Limitations (as written):** No personal performance number
- **Source E025:** CDC (null). *Protecting youth from the harms of vaping*. <https://www.cdc.gov/tobacco/e-cigarettes/protecting-youth.html>
  - Kind / design: guidance · Government health guidance
  - Population: Children, teenagers and young adults.
  - Finding (as recorded): Nicotine is addictive and can harm the developing teenage brain.
  - Limitation (as recorded): It doesn’t measure a personal performance loss or say one exposure does lasting harm.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `pouches-lower-not-safe`

- **Statement:** When the US FDA allowed one brand of nicotine pouches to be sold to adults 21 and older, it said they have substantially lower amounts of harmful constituents than cigarettes and most smokeless tobacco, and in the same announcement that this doesn’t make them safe or FDA approved, that there is no safe tobacco product, and that youth should not use tobacco products.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Adults who use tobacco; a statement about youth.
- **Limitations (as written):** Compared with cigarettes, not with using nothing; One regulator, one brand
- **The app must not read it as:** no_head_to_head_ranking
- **Source E184:** U.S. Food and Drug Administration (2025). *FDA Authorizes Marketing of 20 ZYN Nicotine Pouch Products after Extensive Scientific Review*. <https://www.fda.gov/news-events/press-announcements/fda-authorizes-marketing-20-zyn-nicotine-pouch-products-after-extensive-scientific-review>
  - Kind / design: guidance · Regulator press announcement (16 January 2025)
  - Population: Adults 21 and older who use tobacco; statements about youth.
  - Finding (as recorded): The products have substantially lower amounts of harmful constituents than cigarettes and most smokeless tobacco products; the authorization does not mean they are safe or FDA approved; there is no safe tobacco product, and youth should not use tobacco products. In the 2024 National Youth Tobacco Survey, 1.8 % of US middle and high school students reported currently using nicotine pouches.
  - Limitation (as recorded): One regulator’s decision about one brand, for adults; it compares pouches with cigarettes, not with using nothing.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Nothing in this lesson asks whether you use anything, and nothing you think or answer here is saved or sent to anyone. Your plan and your twin never use it.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is the two-comparisons framing (an adult smoker switching vs a young person who uses nothing) accurate and clear enough not to read as an endorsement?
2. Claim `pouches-lower-not-safe` paraphrases an FDA announcement (adults 21+). Is the paraphrase accurate, and is a US regulator the right source for an international app?
3. Scenario choice `sub-vapes-pouches/b/1` (“approved means safe”): label right?
4. Claim `vape-aerosol-not-harmless`: is “Vape aerosol is not harmless water vapour: most vapes contain nicotine, and the aerosol can carry other harmful substances, including chemicals known to cause cancer, and tiny particles that can harm the lungs. It isn’t safe for young people to use any tobacco product that contains nicotine, vapes included.” accurate and fairly worded for readers aged 13–17 (the study population is: Children, teenagers and young adults.)? Is the cited source still the best one?
5. Claim `nicotine-youth`: is “Nicotine is addictive and can harm the developing teenage brain.” accurate and fairly worded for readers aged 13–17 (the study population is: Children, teenagers and young adults.)? Is the cited source still the best one?
6. Claim `pouches-lower-not-safe`: is “When the US FDA allowed one brand of nicotine pouches to be sold to adults 21 and older, it said they have substantially lower amounts of harmful constituents than cigarettes and most smokeless tobacco, and in the same announcement that this doesn’t make them safe or FDA approved, that there is no safe tobacco product, and that youth should not use tobacco products.” accurate and fairly worded for readers aged 13–17 (the study population is: Adults who use tobacco; a statement about youth.)? Is the cited source still the best one?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `sub-cannabis` — Cannabis and coordination

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory substances · 7 min · stage understand · age 13+ · revision 3 · replaces old lesson `sub-cannabis` · safety tags: substances
- Change from the old lesson: Rewritten around the acute effects that matter in sport and on the road: attention, coordination, reaction time, for hours. Adds a meta-analysis that keeps the long-term story honest (a small difference that shrinks after a few days without use) and keeps the youth-specific caution. Dropped the unsourced potency trend and “banned in competition” as a fixed fact; anti-doping rules are now taught as date- and sport-dependent.

**Why it is held**

- `substances.cannabis-and-coordination`: held domain: substances
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `substances.cannabis-and-coordination` — Cannabis and coordination. Objective: Explain acute attention and coordination concerns with youth- specific caution. Transfer question: Why is training or driving while impaired unsafe?
  - `obj.substances.cannabis-and-coordination.impaired-but-feels-fine` (explain): Explain why cannabis can slow attention, coordination and reactions for hours while the person feels relaxed and capable.
  - `obj.substances.cannabis-and-coordination.no-training-or-riding-impaired` (apply): Steer a teammate who used cannabis recently away from risky training, and arrange another way home instead of riding with them.
  - `obj.substances.cannabis-and-coordination.accurate-both-ways` (interpret_evidence): Say what studies of frequent young users can and can’t show, avoiding both scare stories and “it’s harmless”.

**Lesson text (as authored)**

- *Opening:* Sport runs on attention, timing and quick decisions. Those are exactly the skills cannabis slows down, and the effect lasts longer than many people expect.
- *Explanation — What it does in the moment:* THC, the part of cannabis that makes people high, acts on the brain systems that handle attention, coordination, memory and timing. In the hours after use, people react later, track a moving ball or car less well and judge distances and risks worse, often while feeling relaxed and confident. That gap between how impaired someone is and how impaired they feel is what makes training, contact sport, climbing, swimming and driving risky.
- *Visual — What a sport asks, what cannabis slows:* A teaching model: the skills a session or a drive needs are the ones cannabis impairs. Alt text: Two columns. What training and driving ask: attention, coordination, quick reactions, good decisions. What cannabis impairs for hours: the same four.
- *Evidence (guidance) — For how long, and why age matters:* Health Canada’s facts for youth say cannabis lowers concentration and attention, impairs coordination and slows reaction time. Depending on how and how much is used, the effects can last at least six hours or longer, and using it and driving raises the risk of a crash. It says young people are more likely to be harmed because the brain keeps developing until around the age of 25, and that regular use starting in the teens goes with a higher chance of addiction and mental-health problems. This is guidance; short-term impairment and long-term links are different things. — Plain line: “Cannabis slows attention, coordination and reactions for hours, and young brains are more vulnerable.” — Claims: `cannabis-impairment`, `cannabis-hours-driving`
- *Evidence (empirical) — What the long-term studies show:* A meta-analysis of 69 studies compared 2,152 adolescents and young adults who used cannabis frequently or heavily with 6,575 who barely used it. Users scored a little lower on thinking tests (d −0.25, 95 % CI −0.32 to −0.17). In the 15 studies that required more than 72 hours without use, the difference was not clearly different from 0, which suggests much of it reflects recent use or withdrawal. These were cross-sectional studies, so they can’t show cause, and they didn’t look at psychosis or other mental-health outcomes. — Plain line: “Long-term differences in thinking were small and mostly faded after a few days without use; the acute effects are the clearer risk.” — Claims: `cannabis-cognition-youth`
- *Explanation — Why both points matter:* Being accurate cuts both ways. Cannabis doesn’t make every user permanently slower, and scare stories that say so make people stop listening. It does impair the skills sport and driving need for hours after use, and young people carry more of the risk. Training, competing or driving while impaired puts you and others in danger, whatever you feel like at the time.
- *Evidence (guidance) — Anti-doping rules:* If you compete under anti-doping rules, what is banned depends on the date, the substance, how it is taken and the sport, and the list changes between years. Only the current official list can answer whether something is allowed; a lesson can’t. — Plain line: “Anti-doping rules change; check the current official list.” — Claims: `anti-doping-current-list`
- *Product rule — In ATHLE:* Nothing in this lesson asks whether you use anything, and nothing you think or answer here is saved or sent to a parent, coach or anyone else. If you ever train feeling off or unsteady for any reason, the check-in is the place to say so, and pain or a head knock always stops the session.
- *Example — A made-up evening:* Jay, 18, is at a friend’s place on a Friday night when someone passes a joint around. Jay has an early lifting session and a game on Sunday. He passes it on without a speech: “Not this weekend.” Later, the friend who offered says he’ll drive everyone to get food. Jay knows the effects last hours and the friend still looks slow, so he suggests ordering in. When the friend insists, Jay calls his sister for a lift.
- *Safety (route: emergency):* If someone is very confused, has chest pain, a racing heart, is panicking badly or can’t be woken after using something, call your local emergency number. If you want to talk to someone about cannabis, Campus can show you support options.
- *Retrieval:* Why is training or driving while impaired unsafe? → Cannabis slows attention, coordination and reaction time for hours, often while the person feels fine. A sport or a road that needs fast, accurate responses then puts them and others at risk. (misconception addressed: “If I feel relaxed and confident, I’m safe to train or drive.”)
- *Reflection (optional, never saved):* What could you say if someone wanted you to train or ride with them while impaired? Nothing is saved.
- *Closing:* The clearest cannabis risk in sport is the next few hours. Don’t train, compete or drive impaired, and don’t ride with someone who is.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate used cannabis a couple of hours ago and wants to join a training session with heavy lifts and sprints. He says he feels great. What fits?
  0. “Suggest he sits this one out or does nothing risky, and tell the coach quietly if he still wants to lift; feeling great doesn’t mean his coordination and reactions are normal.” — best / appropriate — Impairment lasts hours and people often feel more capable than they are; heavy bars and sprints leave no room for slow reactions. Telling the coach quietly is about safety, not about getting him in trouble.
  1. “Let him lift; it’s his body.” — unsafe / misconception — Heavy bars and sprints with slower reactions can hurt him, and others spot him and play alongside him, so it isn’t only his risk.
  2. “Tell the whole team what he did.” — more_info / inappropriate — The safety point is not training impaired. Shaming him publicly doesn’t make anyone safer.
- Step `b`: Later, he offers to drive you home. He used cannabis earlier and says he’s fine now. What do you do?
  0. “Say no and arrange another way home: a parent, a taxi, a sober driver or staying over.” — best / appropriate — Cannabis raises the risk of a crash, and feeling fine doesn’t show you’re unimpaired.
  1. “Go with him if he drives slowly.” — unsafe / potentially_unsafe — Driving slowly doesn’t fix slow reactions or poor judgement.

**Factual claims and sources**

#### Claim `cannabis-impairment`

- **Statement:** Cannabis can impair attention, coordination and reaction time.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Young people aged 13–17.
- **Limitations (as written):** Short-term impairment and long-term associations are different things
- **Source E027:** Health Canada (null). *Is cannabis safe to use? Facts for youth aged 13–17*. <https://www.canada.ca/en/health-canada/services/publications/drugs-health-products/is-cannabis-safe-use-facts-youth.html>
  - Kind / design: guidance · Government youth guidance
  - Population: Young people aged 13–17.
  - Finding (as recorded): Cannabis can impair attention, coordination and reaction time.
  - Limitation (as recorded): No single long-term effect size; short-term impairment and long-term associations are different things.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `cannabis-hours-driving`

- **Statement:** Cannabis lowers concentration and attention, impairs coordination and slows reaction time; depending on how and how much it is used, the effects can last at least six hours or longer, and using it and driving raises the risk of a crash. Young people are more likely to be harmed because the brain keeps developing until around the age of 25; regular use that starts in the teens goes with a higher chance of addiction and of mental-health problems.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Young people aged 13–17.
- **Limitations (as written):** Government guidance; Short-term impairment and long-term associations are different things
- **The app must not read it as:** no_personal_prediction
- **Source E027:** Health Canada (null). *Is cannabis safe to use? Facts for youth aged 13–17*. <https://www.canada.ca/en/health-canada/services/publications/drugs-health-products/is-cannabis-safe-use-facts-youth.html>
  - Kind / design: guidance · Government youth guidance
  - Population: Young people aged 13–17.
  - Finding (as recorded): Cannabis can impair attention, coordination and reaction time.
  - Limitation (as recorded): No single long-term effect size; short-term impairment and long-term associations are different things.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `cannabis-cognition-youth`

- **Statement:** Across 69 cross-sectional studies of adolescents and young adults, frequent or heavy cannabis use went with a small reduction in thinking skills (d −0.25); in the 15 studies that required more than 72 hours without use, the difference was not clearly different from none, which suggests much of it reflects recent use or withdrawal.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Adolescents and young adults (mean age 26 and younger), 2,152 users and 6,575 comparison participants.
- **Outcome / comparator:** Neurocognitive test scores vs People with minimal cannabis use
- **Number:** d = -0.25 (95 % confidence interval -0.32 to -0.17)
- **Sample:** studies 69, totalParticipants 8727, outcomeParticipants 8727
- **Limitations (as written):** Cross-sectional, so not cause and effect; Did not look at psychosis or other mental-health outcomes
- **The app must not read it as:** no_causal_language, no_personal_prediction
- **Source E183:** Scott, Slomiak, Jones, Rosen, Moore & Gur (2018). *Association of Cannabis With Cognitive Functioning in Adolescents and Young Adults: A Systematic Review and Meta-analysis*. DOI 10.1001/jamapsychiatry.2018.0335. PMID 29710074. <https://pubmed.ncbi.nlm.nih.gov/29710074/>
  - Kind / design: meta_analysis · Systematic review and meta-analysis of cross-sectional studies
  - Population: Adolescents and young adults (mean age 26 and younger) who used cannabis frequently or heavily, compared with people with minimal use.
  - Counts: 69 studies; 2,152 cannabis users and 6,575 comparison participants (8,727 in all)
  - Finding (as recorded): Frequent or heavy use went with a small reduction in cognitive functioning (d −0.25, 95 % CI −0.32 to −0.17). In the 15 studies (n = 928) that required more than 72 hours without use, the difference (d −0.08, 95 % CI −0.22 to 0.07) was not significantly different from 0, and smaller than in the 54 studies (n = 7,799) with shorter abstinence (d −0.30).
  - Limitation (as recorded): Cross-sectional studies can’t show cause; it did not look at psychosis or other mental-health outcomes; the authors suggest the deficits may reflect recent use or withdrawal.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `anti-doping-current-list`

- **Statement:** What is banned depends on the date, the substance, how it is taken and the sport; only the current official list can answer it.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes under anti-doping rules.
- **Limitations (as written):** A saved lesson can’t clear a medicine
- **Source E024:** World Anti-Doping Agency (null). *The Prohibited List*. <https://www.wada-ama.org/en/prohibited-list>
  - Kind / design: rules · Official rules resource
  - Population: Athletes under anti-doping rules.
  - Finding (as recorded): What is banned depends on the date, the substance, how it is taken and the sport; check the current official list.
  - Limitation (as recorded): A saved lesson can never tell whether a medicine is allowed.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Nothing in this lesson asks whether you use anything, and nothing you think or answer here is saved or sent to a parent, coach or anyone else. If you ever train feeling off or unsteady for any reason, the check-in is the place to say so, and pain or a head knock always stops the session.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Claim `cannabis-cognition-youth` (d −0.25 across 69 cross-sectional studies; not clearly different after >72 h abstinence): is the lesson’s “both points matter” balance accurate?
2. Is “effects can last at least six hours or longer” the right figure for sport and driving?
3. The best answer in step `a` now adds “tell the coach quietly if he still wants to lift” (scenario audit). Is that the right guidance for a teenager?
4. Is anything about synthetic cannabinoids, edibles or high-potency products missing that a teenager needs for safety?
5. Claim `cannabis-impairment`: is “Cannabis can impair attention, coordination and reaction time.” accurate and fairly worded for readers aged 13–17 (the study population is: Young people aged 13–17.)? Is the cited source still the best one?
6. Claim `cannabis-hours-driving`: is “Cannabis lowers concentration and attention, impairs coordination and slows reaction time; depending on how and how much it is used, the effects can last at least six hours or longer, and using it and driving raises the risk of a crash. Young people are more likely to be harmed because the brain keeps developing until around the age of 25; regular use that starts in the teens goes with a higher chance of addiction and of mental-health problems.” accurate and fairly worded for readers aged 13–17 (the study population is: Young people aged 13–17.)? Is the cited source still the best one?
7. Claim `cannabis-cognition-youth`: is “Across 69 cross-sectional studies of adolescents and young adults, frequent or heavy cannabis use went with a small reduction in thinking skills (d −0.25); in the 15 studies that required more than 72 hours without use, the difference was not clearly different from none, which suggests much of it reflects recent use or withdrawal.” accurate and fairly worded for readers aged 13–17 (the study population is: Adolescents and young adults (mean age 26 and younger), 2,152 users and 6,575 comparison participants.)? Is the cited source still the best one?
8. Claim `anti-doping-current-list`: is “What is banned depends on the date, the substance, how it is taken and the sport; only the current official list can answer it.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes under anti-doping rules.)? Is the cited source still the best one?
9. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
10. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `sub-saying-no` — Saying no, and helping a friend

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory substances · 5 min · stage apply · age 13+ · revision 2 · replaces old lesson `sub-saying-no` · safety tags: substances, emergency
- Change from the old lesson: Rewritten with an emergency path and how to help a friend afterwards.

**Why it is held**

- `substances.saying-no-without-a-speech`: held domain: substances
- `substances.overdose-is-not-sleep`: held domain: substances
- `substances.helping-a-friend`: held domain: substances
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.
- Package note: Includes overdose / emergency content; the clinical package asks the sports physician to check the emergency lines too.

**Concepts and learning objectives**

- Concept `substances.saying-no-without-a-speech` — Saying no without a speech. Objective: Rehearse a short refusal, repeated boundary and exit with support. Transfer question: What could you say if a friend keeps insisting?
  - `obj.substances.saying-no-without-a-speech.short-refusal` (apply): Use a short refusal, repeat it if the pressure continues, and leave with someone you trust, with a ride home arranged in advance.
- Concept `substances.overdose-is-not-sleep` — Overdose is not sleep. Objective: Recognize unresponsiveness and abnormal breathing as emergency concerns. Transfer question: Why is waiting until morning an unsafe response?
  - `obj.substances.overdose-is-not-sleep.emergency-signs` (apply): Recognise that a friend who can’t be woken, breathes strangely or seems seriously unwell needs emergency help now, even if they asked for secrecy.
- Concept `substances.helping-a-friend` — Helping a friend. Objective: Distinguish immediate emergency action from a later supportive conversation. Transfer question: When should you involve an adult even if a friend is embarrassed?
  - `obj.substances.helping-a-friend.now-or-later` (compare): Tell apart immediate emergency action for a friend from a later calm conversation that listens, avoids blame and points to support.

**Lesson text (as authored)**

- *Opening:* A boundary can be short. You don’t owe anyone a detailed argument before saying no to a drink, a vape, a pouch or anything else.
- *Explanation — Words that sound like you:* Try: “No, I’m not having that.” If the pressure keeps going, repeat it, or leave with someone you trust. Sorting out a lift home and a contact in advance makes leaving easier. These are our own examples, not phrases proven to always work.
- *Evidence (guidance) — Facts without shame:* Nicotine is addictive and can harm the developing teenage brain. Cannabis can impair attention, coordination and reaction time. These are reasons for informed choices and support, not reasons to call anyone bad. Someone who has already used something can still ask for help and make a safer next choice. — Plain line: “” — Claims: `nicotine-youth`, `cannabis-impairment`
- *Evidence (guidance) — When it’s an emergency:* A friend who can’t be woken, is breathing strangely or seems seriously unwell after drinking needs emergency help. Don’t assume they can sleep it off. — Plain line: “” — Claims: `alcohol-overdose-emergency`
- *Safety (route: emergency):* Call your local emergency number and follow the operator’s instructions. Get a responsible adult if one is around, and don’t leave the person alone.
- *Visual — Two different situations:* A teaching model: not a symptom score and not a screening test. Alt text: Social pressure leads to a boundary, support or leaving. A possible emergency leads straight to emergency help.
- *Explanation — What the app never does:* Your answers here are about made-up situations. ATHLE never tells a parent or coach anything from them.
- *Retrieval:* What’s the difference between helping in an emergency and talking about a friend’s use later? → In an emergency you get help immediately, even if they’re embarrassed. Later, you listen, avoid blame and point to qualified support.
- *Reflection (optional, never saved):* Who could help you leave an uncomfortable situation? You can decide privately; nothing is stored.
- *Closing:* Asking for help after something happened is still a useful and responsible thing to do.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: Your friend is embarrassed and asks you not to call anyone, but they seem severely unwell.
  0. “Keep the secret and let them sleep.” — unsafe / potentially_unsafe — Someone severely unwell can get worse while asleep, and nobody would notice. Their safety right now matters more than keeping it secret.
  1. “Get emergency help and stay with them.” — best / appropriate — The immediate safety need comes first. A calm conversation can come later.
- Step `b`: A week later, it isn’t an emergency. How can you help?
  0. “Listen, don’t blame, and encourage qualified support.” — best / appropriate — Support works better than shame.
  1. “Post about it so they learn.” — unsafe / inappropriate — It breaks trust and helps no one.

**Factual claims and sources**

#### Claim `nicotine-youth`

- **Statement:** Nicotine is addictive and can harm the developing teenage brain.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children, teenagers and young adults.
- **Limitations (as written):** No personal performance number
- **Source E025:** CDC (null). *Protecting youth from the harms of vaping*. <https://www.cdc.gov/tobacco/e-cigarettes/protecting-youth.html>
  - Kind / design: guidance · Government health guidance
  - Population: Children, teenagers and young adults.
  - Finding (as recorded): Nicotine is addictive and can harm the developing teenage brain.
  - Limitation (as recorded): It doesn’t measure a personal performance loss or say one exposure does lasting harm.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `cannabis-impairment`

- **Statement:** Cannabis can impair attention, coordination and reaction time.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Young people aged 13–17.
- **Limitations (as written):** Short-term impairment and long-term associations are different things
- **Source E027:** Health Canada (null). *Is cannabis safe to use? Facts for youth aged 13–17*. <https://www.canada.ca/en/health-canada/services/publications/drugs-health-products/is-cannabis-safe-use-facts-youth.html>
  - Kind / design: guidance · Government youth guidance
  - Population: Young people aged 13–17.
  - Finding (as recorded): Cannabis can impair attention, coordination and reaction time.
  - Limitation (as recorded): No single long-term effect size; short-term impairment and long-term associations are different things.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `alcohol-overdose-emergency`

- **Statement:** Someone who can’t be woken or is breathing abnormally after drinking needs emergency help; it isn’t safe sleep.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Anyone who may have drunk too much.
- **Limitations (as written):** Teaches what to do, never a safe amount
- **Source E026:** NIAAA (null). *Understanding the dangers of alcohol overdose*. <https://www.niaaa.nih.gov/publications/brochures-and-fact-sheets/understanding-dangers-of-alcohol-overdose>
  - Kind / design: guidance · Government safety guidance
  - Population: People at risk of alcohol overdose.
  - Finding (as recorded): An overdose is an emergency; being unconscious is not safe sleep.
  - Limitation (as recorded): Teaches what to do in an emergency; no “safe amount” calculator.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Are the refusal phrases appropriate and realistic, given the lesson says they are not proven to always work?
2. Is the overdose guidance (call the emergency number, follow the operator, get a responsible adult, don’t leave the person alone) correct and complete for a lay teenager?
3. Is “safety outranks privacy” (getting help matters more than anyone getting into trouble) the right message, and should the lesson mention medical-amnesty / Good Samaritan rules where they exist?
4. Claim `nicotine-youth`: is “Nicotine is addictive and can harm the developing teenage brain.” accurate and fairly worded for readers aged 13–17 (the study population is: Children, teenagers and young adults.)? Is the cited source still the best one?
5. Claim `cannabis-impairment`: is “Cannabis can impair attention, coordination and reaction time.” accurate and fairly worded for readers aged 13–17 (the study population is: Young people aged 13–17.)? Is the cited source still the best one?
6. Claim `alcohol-overdose-emergency`: is “Someone who can’t be woken or is breathing abnormally after drinking needs emergency help; it isn’t safe sleep.” accurate and fairly worded for readers aged 13–17 (the study population is: Anyone who may have drunk too much.)? Is the cited source still the best one?
7. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
8. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `sub-after-a-lapse` — Asking for help after a slip

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory substances · 6 min · stage apply · age 13+ · revision 1 · safety tags: substances

**Why it is held**

- `substances.asking-for-help-after-a-lapse`: held domain: substances
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `substances.asking-for-help-after-a-lapse` — Asking for help after a lapse. Objective: Treat support-seeking as a practical next step and avoid mandatory disclosure. Transfer question: What is one confidential question you could ask a qualified professional?
  - `obj.substances.asking-for-help-after-a-lapse.slip-is-information` (explain): Explain why a slip while changing a habit is information for planning the next time, not proof of failure.
  - `obj.substances.asking-for-help-after-a-lapse.confidential-first-question` (apply): Ask a doctor, nurse, counsellor or helpline what stays private before deciding how much to share, keeping control of disclosure.

**Lesson text (as authored)**

- *Opening:* Maybe you said yes to something you meant to say no to, or something you’d stopped started again. That moment is information about a situation, not a verdict on who you are. The next step can be small.
- *Explanation — A slip is not an identity:* People who try to change a habit often have setbacks along the way. A slip tells you something useful: where you were, who you were with, how you felt, what made it easy. That is what you need to plan the next time. Calling yourself weak or hopeless doesn’t make the next time easier; understanding what happened can.
- *Explanation — Help comes in sizes:* Asking for help doesn’t have to mean telling everyone everything. It can be one question to a doctor, a school nurse or counsellor, a helpline, or a quit program. You choose how much to share and when. A good first question is often about privacy itself: “What stays between us, and when would you have to tell someone?” Rules about confidentiality differ by country and age, so asking first is fair and sensible.
- *Evidence (empirical) — Support helps people quit:* In a trial with 1,503 US teenagers aged 13 to 17 who vaped and wanted to quit, those who got a free text-message support program were more likely to report not vaping seven months later: 37.8 % versus 28.0 % of those who only answered surveys (relative risk 1.35, 95 % CI 1.17–1.57). Quitting was self-reported, it was one program in one country, and everyone in it already wanted to quit. — Plain line: “Teenagers who had support to quit vaping did better than those who tried without it.” — Claims: `teen-vaping-text-support`
- *Visual — Support while quitting:* One trial of 1,503 US teenagers who wanted to quit vaping: a risk ratio for reporting no vaping at seven months, text support versus surveys only. 1 means no difference. Not a personal forecast. Alt text: One estimate on a ratio scale with 1 marked as no difference: risk ratio 1.35, 95 % confidence interval 1.17 to 1.57, above 1.
- *Evidence (guidance) — Why nicotine is hard to stop:* Nicotine is addictive and can harm the developing teenage brain. Finding it hard to stop is what addiction does; it says nothing about how strong or good a person is. — Plain line: “Nicotine is addictive. Struggling to stop isn’t a weakness.” — Claims: `nicotine-youth`
- *Visual — After something happened:* A teaching model: a next step, not a judgement. Alt text: Something happened. Is anyone in danger now? If yes, emergency help. If not: notice what led to it, pick one person or service to ask, and ask what stays private before you share.
- *Example — A made-up evening:* Kai, 16, stopped vaping a month ago. At a party, a friend passes one over and Kai takes it. The next morning Kai feels like the whole month was wasted. It wasn’t: Kai now knows that parties with that group, late at night, are the hard moment. Kai asks the school nurse one question, what stays private, and then about quit support. Next time, Kai plans a lift home and a sentence to say.
- *Product rule — What ATHLE never does:* Nothing in this lesson asks whether you use anything, and nothing you think or answer here is saved or sent to a parent, coach or anyone else. Your plan and your twin never use it.
- *Safety (route: support):* If you or a friend are in danger after using something, such as not waking up, breathing strangely or being seriously unwell, call your local emergency number. If you are struggling and want to talk to someone, Campus can show you support options.
- *Retrieval:* What is one confidential question you could ask a qualified professional? → For example: “What stays between us, and when would you have to tell someone?” or “What support is there to help me stop?” You choose how much more to share. (misconception addressed: “If I ask for help, everyone will find out.”)
- *Reflection (optional, never saved):* If you ever needed support with something like this, who is one person or service you could ask? You don’t need to write it down; nothing is saved.
- *Closing:* Asking for help after a slip is a practical next step, and it is still a step forward.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: A teammate tells you they started vaping again after quitting and feel like a failure. What helps most?
  0. ““That sounds hard. One slip doesn’t undo what you did. Do you want to find out what support there is?”” — best / appropriate — You treat the slip as information and point to support, without shame.
  1. ““Then you were never really serious.”” — unsafe / inappropriate — Shame makes asking for help harder and explains nothing.
  2. ““I’ll tell the coach so they can sort it out.”” — more_info / inappropriate — If there is no danger, it is their choice who to tell. Offer to help them find support instead.
- Step `b`: You want to ask a professional about quitting but worry your parents will be told. What could you do first?
  0. “Ask the doctor, nurse or helpline at the start what stays private and when they would have to tell someone.” — best / appropriate — You get the answer you need before deciding what to share.
  1. “Say nothing to anyone until it gets worse.” — more_info / inappropriate — Waiting is understandable, but support works better earlier, and asking about privacy costs nothing.

**Factual claims and sources**

#### Claim `teen-vaping-text-support`

- **Statement:** Teenagers who wanted to quit vaping and got a free text-message support program were more likely to report having quit seven months later than those who only answered surveys.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** US teenagers aged 13–17 who vaped and wanted to quit.
- **Outcome / comparator:** Self-reported 30-day abstinence at 7 months vs Assessment-only messages
- **Number:** ratio = 1.35 (95 % confidence interval 1.17 to 1.57)
- **Sample:** studies 1, totalParticipants 1503, outcomeParticipants 1503
- **Limitations (as written):** Self-reported; One program in one country; Only teenagers who already wanted to quit
- **The app must not read it as:** no_percentage_conversion, no_personal_prediction
- **Source E180:** Graham et al. (2024). *A Vaping Cessation Text Message Program for Adolescent E-Cigarette Users: A Randomized Clinical Trial*. DOI 10.1001/jama.2024.11057. PMID 39110436. <https://pubmed.ncbi.nlm.nih.gov/39110436/>
  - Kind / design: trial · Double-blind, individually randomised clinical trial with follow-up at 1 and 7 months
  - Population: US teenagers aged 13 to 17 who had vaped in the past 30 days and wanted to quit within 30 days, recruited through social media.
  - Counts: 1,503 randomised (759 text program, 744 assessment only); 70.8 % followed up at 7 months
  - Finding (as recorded): Self-reported 30-day abstinence at 7 months: 37.8 % (95 % CI 34.4 %–41.3 %) with the text program versus 28.0 % (95 % CI 24.9 %–31.3 %) with assessment only; relative risk 1.35 (95 % CI 1.17–1.57). Missing answers counted as still vaping.
  - Limitation (as recorded): Self-reported quitting; teenagers who wanted to quit; one program, studied by researchers at the nonprofit that offers it; US only.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `nicotine-youth`

- **Statement:** Nicotine is addictive and can harm the developing teenage brain.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Children, teenagers and young adults.
- **Limitations (as written):** No personal performance number
- **Source E025:** CDC (null). *Protecting youth from the harms of vaping*. <https://www.cdc.gov/tobacco/e-cigarettes/protecting-youth.html>
  - Kind / design: guidance · Government health guidance
  - Population: Children, teenagers and young adults.
  - Finding (as recorded): Nicotine is addictive and can harm the developing teenage brain.
  - Limitation (as recorded): It doesn’t measure a personal performance loss or say one exposure does lasting harm.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Nothing in this lesson asks whether you use anything, and nothing you think or answer here is saved or sent to a parent, coach or anyone else. Your plan and your twin never use it.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No doses, no "take this", no product names as recommendations; supplement and substance lessons teach, never prescribe (`no_youth_dose`).
- Never records whether an athlete uses alcohol, nicotine, cannabis or any supplement.
- Under-18 rule: adult studies are not presented as settling what is safe or useful for teenagers.

**Questions for the reviewer**

1. Is the “a slip is not an identity” framing consistent with adolescent substance-use practice (e.g. motivational interviewing, harm reduction)?
2. Claim `teen-vaping-text-support` (text-message support programme, quit at seven months): accurate, and is it fair to cite a US programme for an international audience?
3. The lesson suggests asking first about privacy (“What stays between us?”). Is that sound advice, and should it say when confidentiality may be broken (risk of harm)?
4. Claim `teen-vaping-text-support`: is “Teenagers who wanted to quit vaping and got a free text-message support program were more likely to report having quit seven months later than those who only answered surveys.” accurate and fairly worded for readers aged 13–17 (the study population is: US teenagers aged 13–17 who vaped and wanted to quit.)? Is the cited source still the best one?
5. Claim `nicotine-youth`: is “Nicotine is addictive and can harm the developing teenage brain.” accurate and fairly worded for readers aged 13–17 (the study population is: Children, teenagers and young adults.)? Is the cited source still the best one?
6. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

## Old lessons hidden until review

These are the app's original short lessons (Swift, before the evidence pack). They carry no claim records; the numbers come from their fact cards. They are hidden now because their topic or concept is held. Most will be replaced by the modern lessons above; the questions ask whether anything in them should survive.

### Old lesson `su-what`

- Class: **held-concept** (topic supplements) · concepts: supplements.what-a-supplement-can-promise
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:102

```swift
        "su-what": CampusFact(value: "40–100", unit: "%", label: "of athletes use supplements, depending on the sport, the level and what counts",
                              source: "Garthe & Maughan, Int J Sport Nutr Exerc Metab, 2018"),
```

Lesson — `CampusLessonsSupplements.swift:7`

```swift
    campusLesson("su-what", "What supplements are — and aren't", 4,
                 hook: ("A pill can't do what a season can", "Supplements are everywhere in sport. Before anything else, it helps to know what they actually are."), [
        ("What counts as a supplement", "A supplement is a product taken on top of normal food: powders, pills, drinks, gummies. In many countries, including the US, supplements don't need to be proven safe or effective before they're sold. The maker is responsible, and problems are often found only after people have used them."),
        ("Why athletes use them", "Some athletes want convenience (a shake after practice), some want to fix a real deficiency a doctor found, and many simply copy what they see older athletes or influencers doing. Wanting an edge is normal. The question is whether a product actually gives one — and at what risk."),
        ("What they can't replace", "No supplement replaces sleep, enough food, consistent training and recovery. Those four make the biggest difference by far. If they aren't in place, a supplement is fixing the wrong thing."),
        ("Talk to someone first", "For anyone under 18, any supplement is a conversation with a parent or guardian first, and ideally a doctor, sports dietitian or athletic trainer — especially if you take medication, have a health condition, or compete in a drug-tested sport."),
    ], example: "Ava, 16, asked her athletic trainer about a powder her teammates were using. They looked at her week together: she was skipping breakfast and sleeping six hours. Fixing those two did more for her energy than any product could.",
                 ["Supplements don't have to be proven safe or effective before they're sold.", "Sleep, food, training and recovery come first — always.", "Under 18: talk to a parent or guardian and a professional before taking anything."]),
```

Quiz — `CampusLessonsSupplements.swift:116`

```swift
    "su-what": [
        .trueFalse(statement: "In many countries, supplements must be proven safe and effective before they can be sold.", answer: false,
                   explain: "They usually don't — the maker is responsible, and problems often show up after people use them."),
        .choice(prompt: "What makes the biggest difference to performance?", options: ["The right supplement", "Sleep, food, training and recovery", "Taking several supplements together"], answer: 1,
                explain: "No product replaces the basics."),
    ],
```


**Questions for the reviewer**

1. Fact card: 40–100 % of athletes use supplements (Garthe & Maughan 2018). Does showing a high usage figure normalise use for teenagers?
2. “For anyone under 18, any supplement is a conversation with a parent or guardian first, and ideally a doctor, sports dietitian or athletic trainer”: is that the right rule?
3. Retire in favour of `su-marketing`, or keep anything?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `su-risks`

- Class: **held-concept** (topic supplements) · concepts: supplements.contamination-and-certification, supplements.anti-doping-dates
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:106

```swift
        "su-risks": CampusFact(value: "38", unit: "%", label: "of 66 high-risk supplements bought online contained doping substances not on the label",
                               share: 0.38, source: "Duiven et al., Journal of Sports Science and Medicine, 2021"),
```

Lesson — `CampusLessonsSupplements.swift:33`

```swift
    campusLesson("su-risks", "Contamination and banned substances", 4,
                 hook: ("What's in the tub isn't always what's on the label", "Testing has found supplements containing ingredients they don't list — including substances banned in sport."), [
        ("Contamination happens", "Because supplements aren't checked before they're sold, some contain extra ingredients, too much of an ingredient, or stimulants and steroid-like substances that aren't on the label. This has been found repeatedly by researchers and anti-doping labs."),
        ("Strict liability", "In drug-tested sport — many college and international competitions, and some high-school programmes — the athlete is responsible for anything found in their body. 'It was in my supplement' isn't accepted as an excuse."),
        ("Third-party certification", "Some independent programmes test batches of products for banned substances and award a certification mark. It lowers the risk; it doesn't remove it, and it says nothing about whether the product works or whether you need it."),
        ("The safest choice", "The lowest-risk supplement is the one you don't need. If you and your family decide to use one, a certified product chosen with a professional is far safer than something bought because of an ad."),
    ], example: "A college swimmer missed a season after a positive test traced to a contaminated pre-workout powder. She had never meant to cheat — but under the rules she was still responsible.",
                 ["Labels aren't guarantees.", "In tested sport, you're responsible for what's in your body.", "Certification lowers risk; it doesn't prove a product works."]),
```

Quiz — `CampusLessonsSupplements.swift:132`

```swift
    "su-risks": [
        .trueFalse(statement: "In drug-tested sport, 'it was in my supplement' is accepted as an excuse.", answer: false,
                   explain: "Athletes are responsible for anything found in their body."),
        .choice(prompt: "What does a third-party certification mark tell you?", options: ["The product works", "The batch was tested for banned substances", "You need the product"], answer: 1,
                explain: "It lowers contamination risk — nothing more."),
    ],
```


**Questions for the reviewer**

1. Fact card: 38 % of 66 high-risk supplements bought online contained undeclared doping substances. Please confirm the source and figure (the card names none in this extract).
2. The example (a college swimmer missed a season after a contaminated pre-workout) reads like a real case. Should it be marked as made up?
3. “If you and your family decide to use one, a certified product chosen with a professional is far safer”: acceptable for under-18s?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `su-checklist`

- Class: **held-concept** (topic supplements) · concepts: supplements.reading-a-supplement-study
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:79

```swift
        "su-checklist": CampusFact(value: "14.8", unit: "%", label: "of 634 supplements bought in 13 countries contained steroids not on the label",
                                   share: 0.148, source: "Geyer et al., International Journal of Sports Medicine, 2004"),
```

Lesson — `CampusLessonsBody.swift:50`

```swift
    campusLesson("su-checklist", "Before you use any supplement", 5,
                 hook: ("Research it like a scout", "Supplements aren't for using blindly. A good scout checks a player thoroughly before signing — do the same with anything you put in your body."), [
        ("1 · What problem?", "Start with the exact problem: tired at practice, slow recovery, a blood test that came back low. Most problems have a cause in sleep, food, training or stress. If you can't name the problem, there's nothing for a product to solve."),
        ("2 · Food first", "Could a meal, a snack, milk or more sleep fix it? For almost every teenager the answer is yes, and food comes with many nutrients together."),
        ("3 · Evidence in people like you", "Look for reviews of many independent studies, in athletes of your age and sport — not one study, not adults only, not the brand's own website. Only a handful of supplements have strong evidence at all, and almost none of it is in teenagers."),
        ("4 · Safety and testing", "Supplements can contain things not on the label. In tested sport, only products with independent batch testing lower that risk, and the athlete stays responsible for anything found. Check for interactions with medication."),
        ("5 · Decide with a professional", "Under 18, the decision belongs with a parent or guardian and a doctor or sports dietitian. Vitamin D or iron, for example, make sense when a blood test shows a real deficiency — as treatment, with a doctor."),
    ], example: "Amira, 17, wanted an iron supplement because a teammate said it gave her energy. Following the checklist, she asked her doctor for a blood test first. Her iron was fine; her sleep wasn't. She kept her money and changed her bedtime.",
                 ["Name the problem before looking for a product.", "Check evidence in people like you, from independent studies.", "Under 18, decide with a parent and a professional — after a test where one applies."]),
```

Quiz — `CampusLessonsBody.swift:124`

```swift
    "su-checklist": [
        .choice(prompt: "What's the first step before any supplement?", options: ["Read reviews online", "Name the exact problem", "Buy a certified one"], answer: 1,
                explain: "No named problem, nothing for a product to solve."),
        .trueFalse(statement: "An iron supplement makes sense for anyone who feels tired.", answer: false,
                   explain: "When a blood test shows low iron — with a doctor."),
    ],
```


**Questions for the reviewer**

1. The five steps (what problem, food first, evidence in people like you, safety and testing, decide with a professional): sound for teenagers? Does a checklist titled “Before you use any supplement” imply use is expected?
2. Fact card: 14.8 % of 634 supplements contained undeclared steroids — the same study as the modern claim `undeclared-steroids` (94 of 634). Consistent and current?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `su-food-first`

- Class: **needs-review** (topic supplements)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

Lesson — `CampusLessonsSupplements.swift:16`

```swift
    campusLesson("su-food-first", "Food first", 3,
                 hook: ("Food already is the supplement", "Almost everything a supplement promises, a normal meal already delivers — plus a lot more."), [
        ("Food comes as a package", "Milk gives protein, carbohydrate, calcium and fluid at once. Fruit gives carbohydrate, water, fibre and vitamins. A supplement usually isolates one thing and leaves the rest behind."),
        ("When a supplement can make sense", "A doctor may prescribe a vitamin D or iron supplement after a blood test shows a deficiency. That's treatment for a measured problem — very different from taking something because a label says 'performance'."),
        ("Convenience isn't magic", "A shake after practice can be handy when you can't eat soon. It isn't better than food; it's just quicker. A sandwich and a glass of milk do the same job."),
    ], example: "Leo, 15, thought he needed a protein powder to recover. His sports dietitian showed him that chocolate milk and a turkey sandwich after practice covered it — for less money and with more nutrients.",
                 ["Real food gives many nutrients together.", "Supplements fix measured problems, ideally with a doctor.", "Quick isn't the same as better."]),
```

Quiz — `CampusLessonsSupplements.swift:122`

```swift
    "su-food-first": [
        .choice(prompt: "When does a vitamin or mineral supplement clearly make sense?", options: ["When a label says 'performance'", "When a blood test shows a deficiency", "Before every game"], answer: 1,
                explain: "Treating a measured problem with a doctor is different from taking something just in case."),
        .trueFalse(statement: "A shake after practice is better than a normal meal.", answer: false, explain: "It's quicker, not better."),
    ],
```


**Questions for the reviewer**

1. The lesson names foods (chocolate milk, turkey sandwich, milk, fruit). Acceptable within the no-meal-plan rule?
2. Is “A sandwich and a glass of milk do the same job” as a shake accurate enough?
3. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
4. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `su-sports-drinks`

- Class: **needs-review** (topic supplements)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

Lesson — `CampusLessonsSupplements.swift:82`

```swift
    campusLesson("su-sports-drinks", "Sports drinks and electrolytes", 4,
                 hook: ("Useful sometimes — not every time", "Sports drinks help in some situations and add nothing but sugar in others."), [
        ("What they are", "Sports drinks are water with carbohydrate (sugar) and electrolytes, mostly sodium. Electrolyte products (tablets, powders) usually have salts with little or no sugar."),
        ("When they're useful", "Long sessions (roughly over an hour of hard work), very hot conditions, tournaments with several games a day, or heavy, salty sweaters. Then the carbs keep energy up and the sodium helps replace what's lost."),
        ("When water is enough", "Most practices under an hour, in normal weather. Then water during, and a normal meal or snack after, cover everything."),
        ("Risks and limits", "Sipping sugary drinks all day is hard on teeth and adds a lot of sugar. Drinking far more than you sweat, especially plain water in very long events, can also cause problems — drink to a plan, not to excess."),
        ("What matters more", "Arriving hydrated, drinking regularly during long or hot sessions, and eating salty, carbohydrate-rich food afterwards."),
    ], example: "Noah, 15, played three soccer games in one hot tournament day. Water plus a sports drink between games and salty snacks kept him going; on normal practice days he sticks to water.",
                 ["Long, hot or multi-game days: sports drinks can help.", "Short, normal practices: water is enough.", "Food after training replaces most of what you lose."]),
```

Quiz — `CampusLessonsSupplements.swift:159`

```swift
    "su-sports-drinks": [
        .choice(prompt: "When can a sports drink help?", options: ["A 40-minute practice in mild weather", "A hot tournament with three games", "Sitting in class"], answer: 1,
                explain: "Long, hot or multi-game days."),
    ],
```


**Questions for the reviewer**

1. “Long sessions (roughly over an hour of hard work)” is a threshold. Does it conflict with the no-amount rule, and is it accurate for teenagers?
2. “Drink to a plan, not to excess” vs the modern `hydration` lesson’s drink-to-thirst guidance (claim `overdrinking-risk`). Which is right for this age group?
3. Is the dental and sugar line accurate and proportionate?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `nu-iron`

- Class: **held-concept** (topic nutrition) · concepts: supplements.iron-and-vitamin-d
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Topic nutrition; hidden because its concept `supplements.iron-and-vitamin-d` is held. Placed here with `su-vitamins`.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:96

```swift
        "nu-iron": CampusFact(value: "30.9", unit: "%", label: "of women's iron-store tests at one US college showed iron deficiency (men: 2.9 %)",
                              share: 0.309, source: "Parks et al., Medicine & Science in Sports & Exercise, 2017"),
```

Lesson — `CampusLessonsResearch.swift:29`

```swift
    campusLesson("nu-iron", "Iron: the oxygen carrier", 4,
                 hook: ("Low before it shows", "You can run low on iron long before a standard blood count notices."), [
        ("What iron does", "Iron helps your blood carry oxygen to working muscles. When your stores run low, hard efforts feel harder and recovery drags."),
        ("Who runs low", "In one US college's athletes, about 31 % of women's iron-store tests showed iron deficiency, against about 3 % of men's. Periods, growth spurts, lots of running and eating little meat all raise the odds."),
        ("Food first", "Iron comes from red meat, poultry, fish, beans, lentils, tofu, leafy greens and fortified cereals. Eating plant iron with something rich in vitamin C — fruit, peppers — helps your body use it."),
        ("Why you don't self-treat", "Too much iron is harmful, and tiredness has many causes. Only a blood test shows what's going on. If you're worried, ask a parent to book a check with your doctor and decide anything about pills together."),
    ], example: "Leo, 15, a vegetarian swimmer, felt wiped out every afternoon for a month. His mom took him to the doctor; a blood test showed low iron stores. The doctor and a dietitian made a plan with him, and six weeks later his sets felt normal again.",
                 ["Iron moves oxygen to your muscles.", "Female, vegetarian and endurance athletes run low more often.", "A blood test, not a guess, decides what to do."]),
```

Quiz — `CampusLessonsResearch.swift:61`

```swift
    "nu-iron": [
        .trueFalse(statement: "If you feel tired, start iron pills on your own.", answer: false,
                   explain: "Tiredness has many causes and too much iron is harmful. Get tested and decide with a parent and a doctor."),
        .choice(prompt: "In the college study, iron deficiency without anaemia was…", options: ["About the same in women and men", "About 31 % of women's tests vs about 3 % of men's", "Higher in men"], answer: 1,
                explain: "Periods, growth and endurance training all raise the odds."),
    ],
```


**Questions for the reviewer**

1. The lesson gives food sources and pairing plant iron with vitamin C. Acceptable food guidance within the product rules, and accurate?
2. “Too much iron is harmful… only a blood test shows what’s going on… decide anything about pills together”: is the referral enough?
3. Fact card (30.9 % vs 2.9 %, one US college) matches modern claim `iron-deficiency-college`. Any correction?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `rc-caffeine-sleep`

- Class: **held-concept** (topic sleep) · concepts: supplements.caffeine-and-energy-drinks
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Topic sleep; hidden because its concept `supplements.caffeine-and-energy-drinks` is held. Placed here with `su-caffeine`.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:129

```swift
        "rc-caffeine-sleep": CampusFact(value: "6", unit: "h", label: "before bed, caffeine still cut into sleep in a sleep-lab study",
                                        source: "Drake et al., Journal of Clinical Sleep Medicine, 2013"),
```

Lesson — `CampusLessonsResearch.swift:87`

```swift
    campusLesson("rc-caffeine-sleep", "Caffeine and your sleep", 4,
                 hook: ("Still there at bedtime", "The can you drink before evening practice can still be working when you turn the light off."), [
        ("Caffeine sticks around", "Caffeine from energy drinks, soda, coffee or pre-workouts stays in your body for hours. In a sleep-lab study, caffeine taken 6 hours before bed still cut into sleep — the researchers' advice was nothing substantial in the 6 hours before bed. That study used an adult-sized amount; many energy drinks aren't meant for teenagers at all."),
        ("The afternoon trap", "A 4 pm can before a 6 pm practice can mean lying awake at 11. You sleep less, feel flat the next day, reach for more caffeine — and the loop starts again."),
        ("Phones join in", "Across studies of more than 125,000 children and teenagers, using a phone or tablet at bedtime went with about twice the odds of too little sleep. Even having it in the room without using it went with worse sleep."),
        ("Test it on yourself", "Compare your nights with and without late caffeine. Your own nights tell you more than any rule. If you want to use caffeine for sport, ask your athletic trainer or a doctor first."),
    ], example: "Priya, 15, a soccer player, had an energy drink before her 5 pm practices. Her watch showed she fell asleep late on exactly those days. She dropped it for two weeks and fell asleep about half an hour sooner on practice nights.",
                 ["Caffeine can still affect sleep 6 hours later.", "Late caffeine borrows energy from tomorrow.", "Your own nights are the best test."]),
```

Quiz — `CampusLessonsResearch.swift:122`

```swift
    "rc-caffeine-sleep": [
        .trueFalse(statement: "Caffeine 6 hours before bed has no effect on sleep.", answer: false,
                   explain: "In the sleep-lab study it still disrupted sleep."),
        .choice(prompt: "What's the best way to see whether late caffeine affects you?", options: ["Ask a friend", "Compare your nights with and without it", "Drink more to find out"], answer: 1,
                explain: "Your own nights are the test."),
    ],
```


**Questions for the reviewer**

1. “Nothing substantial in the 6 hours before bed” (Drake et al., J Clin Sleep Med 2013, an adult-dose sleep-lab study) is a timing rule. Does it conflict with the no-dose rule, and is it fair for teenagers?
2. “Test it on yourself — compare your nights” invites a caffeine self-experiment. Acceptable for under-18s, given the AAP view on energy drinks in `su-caffeine`?
3. The phone-at-bedtime figure (125,000 children; about twice the odds of too little sleep) has no source in this extract. Accurate?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

### Old lesson `sub-alcohol-recovery`

- Class: **needs-review** (topic substances)
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.

Original text from the Swift sources (verbatim):

CampusGrowth.swift:73

```swift
        "sub-alcohol-recovery": CampusFact(value: "37", unit: "%", label: "less muscle rebuilding when alcohol replaced protein after hard training (24 % less even with protein)",
                                           share: 0.37, source: "Parr et al., PLoS One, 2014"),
```

Lesson — `CampusLessonsBody.swift:16`

```swift
    campusLesson("sub-alcohol-recovery", "Alcohol, sleep and recovery", 4,
                 hook: ("The workout you undo at night", "Training is the stress, recovery is where you get better — and alcohol gets in the way of recovery."), [
        ("Less rebuilding", "In a study of trained men, drinking alcohol after a hard session cut the muscle's protein building by about a quarter even when they also had protein, and by more than a third when the alcohol replaced the protein."),
        ("Worse sleep", "Alcohol can make you fall asleep faster, but it breaks up the second half of the night and cuts REM sleep — the part linked to learning skills and memory. You wake up less recovered than the hours suggest."),
        ("Your watch sees it", "Wearable studies show a dose-dependent effect: the more someone drinks, the lower their heart rate variability and the higher their resting heart rate during the night. In ATHLE that shows up as a lower Recovery the next morning."),
    ], example: "Lena, 19, tracked her nights for a month. After evenings with a few drinks her HRV was clearly under her usual and her resting heart was 6 beats higher — on days she hadn't even trained hard.",
                 ["Alcohol after training blunts muscle rebuilding.", "It breaks up sleep, even when you fall asleep fast.", "Your HRV and resting heart show the hit the next morning."]),
```

Quiz — `CampusLessonsBody.swift:102`

```swift
    "sub-alcohol-recovery": [
        .choice(prompt: "What does alcohol after training do to muscle rebuilding?", options: ["Nothing", "Blunts it, even with protein", "Speeds it up"], answer: 1,
                explain: "About a quarter less with protein, more than a third less without."),
        .trueFalse(statement: "Falling asleep faster after drinking means you sleep better.", answer: false,
                   explain: "The second half of the night breaks up and REM sleep drops."),
    ],
```


**Questions for the reviewer**

1. The study cited is in trained adult men; the example is a 19-year-old tracking her drinking nights. Is this lesson acceptable at all for 13–17-year-olds (drinking is illegal for them in most countries)?
2. Fact card: 37 % less muscle protein synthesis when alcohol replaced protein (24 % with protein). Accurate quote of the source?
3. “Wearable studies show a dose-dependent effect… lower HRV, higher resting heart rate” and “In ATHLE that shows up as a lower Recovery”: accurate, and is linking drinking to an app score appropriate for minors?
4. Every number and fact card above: ☐ accurate ☐ needs change ☐ remove — note:
5. Overall: ☐ may be shown again as written ☐ only after the changes noted ☐ keep hidden / retire — note:

---

## Scenario-audit questions for this reviewer

From `docs/CAMPUS-SCENARIO-AUDIT-3.1B.md` (2026-12-15, a model-assisted audit, explicitly **not** an expert review), "Open questions for a human reviewer", quoted:

> 2. **`su-preworkout/b/1` and `su-evidence/b/1`** are beliefs (“different names can’t overlap”, “a short adult study shows it’s safe”) more than actions, so `misconception` may fit better than `potentially_unsafe`. A `misconception` kind has to be listed in `misconceptions.js`, which was outside this pass’s files. `su-evidence/b/1` fits the existing `mc.adult-studies-settle-teens`; `su-preworkout/b/1` would need a new belief.
>
> 3. **“More of it to be sure”** (`su-bcaa-blends/a/2`, `su-protein/a/1`) and **“then I should try it too”** (`su-buffers/a/1`) are low-risk products. `potentially_unsafe` was kept because doubling unregulated supplements is a habit worth flagging for teens, but a sports dietitian may prefer `misconception`.

Your answers: 2 ☐ keep ☐ change — note: · 3 ☐ keep ☐ change — note:

Also from the audit: `sub-alcohol/c/2` feedback (coffee and a cold shower) was rewritten to say neither lowers the alcohol and a cold shower can chill someone who can’t protect herself; `sub-saying-no/a/0` feedback now matches “severely unwell”; `sub-cannabis/a/0` and `a/1` were changed (tell the coach quietly; “let him lift” relabelled unsafe). Please confirm these read correctly.
