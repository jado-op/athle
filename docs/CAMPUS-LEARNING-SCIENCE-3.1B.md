# Campus learning science — evidence pass 3.1B

Written 2026-12-15. Extends `docs/CAMPUS-LEARNING-SCIENCE.md` (references L1–L6, principles P1–P8) and
`docs/CAMPUS-KNOWLEDGE-ARCHITECTURE.md`; it doesn't repeat them. Its job is to give Phase 3.2 (personal learning records,
adaptive review, mastery estimation, recommendations) an evidence base, and to say where that base runs out.

**How this was checked.** Every source below was looked up by its DOI. Its abstract was read from PubMed, Crossref/OpenAlex,
the publisher, or an open author copy. Numbers are copied only as the source's own abstract or text gives them. Each block
says what it was checked against. Sources that couldn't be checked were left out (listed at the end). No number here describes
ATHLE or its athletes. None of these studies looked at athletes learning sport-science ideas on a phone between practices.

**What Campus does today** (for the "implication" lines): a lesson is about 5–10 min (explanation, evidence, a branching
scenario with feedback on each choice, a think-then-reveal retrieval question the athlete marks themselves, an optional
reflection that isn't saved). Spaced review (`CampusReview` in `app/Shared/Sources/CampusExtras.swift`) is a Leitner box. A
lesson comes back after 1, 3, 7, 14, 30 and 60 days. Each review asks two of its scored scenario questions, three lessons per
session. A right answer moves the lesson to the next box; a wrong one brings it back to tomorrow.

Block fields: **Source · Population · Setting · Intervention · Outcomes · Effect sizes (as reported) · Limits ·
Applicability (adolescent athletes, phone) · Implication for ATHLE · Checked**.

---

## 1. Retrieval practice (the testing effect)

### R1 — Yang, Luo, Vadillo, Yu & Shanks (2021)
- **Source:** Yang, C., Luo, L., Vadillo, M. A., Yu, R., & Shanks, D. R. (2021). Testing (quizzing) boosts classroom learning: A systematic and meta-analytic review. *Psychological Bulletin*, 147(4), 399–435. doi:10.1037/bul0000309 · PMID 33683913
- **Population:** 48,478 students from 222 independent studies.
- **Setting:** classrooms (applied, not lab).
- **Intervention:** quizzing versus restudy and other strategies.
- **Outcomes:** academic achievement.
- **Effect sizes:** overall g = 0.499 ("medium"). The effect varied with the control strategy, consistency of test format,
  material matching, **corrective feedback**, number of test repetitions, where and when the test was given, treatment
  duration and design.
- **Limits:** large heterogeneity. The abstract says the effect is moderated but gives no per-moderator values. Classroom
  quizzing usually has a teacher, grades and a schedule; Campus has none of these.
- **Applicability:** good for school-age learners. Weaker for voluntary, ungraded phone use.
- **Implication:** keep retrieval in every lesson and in review (P1 confirmed). Test-format consistency and material matching
  moderate the effect, so a review gain shows up mainly on questions like the ones practised (see R6, A2). Don't read a review
  gain as broad understanding.
- **Checked:** verified against abstract.

### R2 — Agarwal, Nunes & Blunt (2021) — extends L2
- **Source:** Agarwal, P. K., Nunes, L. D., & Blunt, J. R. (2021). Retrieval practice consistently benefits student learning: a systematic review of applied research in schools and classrooms. *Educational Psychology Review*, 33, 1409–1453. doi:10.1007/s10648-021-09595-9
- **Population / setting:** 50 classroom experiments, 49 effect sizes, total n = 5,374. Narrow definition of "classroom research"; nearly 2,000 abstracts screened.
- **Intervention:** retrieval practice versus non-retrieval conditions.
- **Outcomes:** learning on final tests.
- **Effect sizes:** 57% of effect sizes showed medium or large benefits. Benefits held across education levels, content
  areas, designs, final-test delays, retrieval and final-test formats, and timing of retrieval and feedback.
- **Limits:** only 6% of experiments were in non-WEIRD countries. It counts effect sizes by size class; it doesn't pool them.
- **Applicability:** supports school-age use. Says nothing about voluntary app use (as L2 already notes).
- **Implication:** same as R1. Retrieval doesn't need a specific timing of feedback to help, which leaves ATHLE free to choose
  timing for other reasons (see §4).
- **Checked:** verified against abstract.

### R3 — McDaniel, Agarwal, Huelser, McDermott & Roediger (2011)
- **Source:** McDaniel, M. A., Agarwal, P. K., Huelser, B. J., McDermott, K. B., & Roediger, H. L. (2011). Test-enhanced learning in a middle school science classroom: The effects of quiz frequency and placement. *Journal of Educational Psychology*, 103(2), 399–414. doi:10.1037/a0021782
- **Population:** 8th-grade science classes.
- **Setting:** real classroom, low-stakes quizzes.
- **Intervention:** multiple-choice quizzes **with feedback**, on some target content but not others. Experiment 1 spaced three
  quizzes across a unit. Experiments 2a/2b quizzed before the lecture, right after it, or as review before the unit exam.
- **Outcomes:** unit exams, cumulative semester and end-of-year exams.
- **Effect sizes:** gains of 13% to 25% in performance on unit exams. Review quizzing gave the largest gains, and these were
  only slightly larger when the items had been quizzed before. Benefits persisted to semester and end-of-year exams.
- **Limits:** one school. Exams were made from the course content, so they are near transfer.
- **Applicability:** the closest age match in this pass (13–14). Still a teacher-led course.
- **Implication:** a review just before the knowledge is needed is the strongest placement here. For ATHLE that suggests
  surfacing a review at a relevant moment (the 3.3 `applies_in` contexts) rather than only on a fixed day count. That is a
  hypothesis to test, not a finding about apps.
- **Checked:** verified against abstract.

### R4 — Rowland (2014)
- **Source:** Rowland, C. A. (2014). The effect of testing versus restudy on retention: A meta-analytic review of the testing effect. *Psychological Bulletin*, 140(6), 1432–1463. doi:10.1037/a0037559 · PMID 25150680
- **Population / setting:** meta-analysis of mostly laboratory testing-vs-restudy studies.
- **Intervention:** testing versus restudy.
- **Outcomes:** retention.
- **Effect sizes:** the abstract gives no pooled number. It reports that **initial recall tests gave larger testing benefits
  than recognition tests**, which it reads as support for effortful processing.
- **Limits:** mostly lab, mostly adults, mostly word lists and texts.
- **Applicability:** the recall-vs-recognition result fits ATHLE's two formats. The think-then-reveal question asks for
  recall; scenario choices are recognition.
- **Implication:** keep the "think first, then reveal" step and don't turn it into multiple choice for convenience. Treat a
  correct scenario choice as weaker evidence of memory than a correct recall.
- **Checked:** verified against abstract.

### R5 — Adesope, Trevisan & Sundararajan (2017)
- **Source:** Adesope, O. O., Trevisan, D. A., & Sundararajan, N. (2017). Rethinking the use of tests: A meta-analysis of practice testing. *Review of Educational Research*, 87(3), 659–701. doi:10.3102/0034654316689306
- **Population / setting:** meta-analysis across lab and applied studies.
- **Intervention:** practice tests versus restudy, filler activities and other non-testing conditions.
- **Outcomes:** learning and retention.
- **Effect sizes:** the abstract (as indexed) gives no pooled number. It reports that practice tests beat restudying and all
  other comparison conditions, moderated by test features, participant and study characteristics, outcome constructs and
  method.
- **Limits:** no number taken here. The full text wasn't read.
- **Applicability / implication:** confirms the direction of R1–R4; adds nothing specific for ATHLE.
- **Checked:** verified against abstract.

### Self-scored versus feedback retrieval
ATHLE's think-then-reveal question is **self-scored**: the athlete thinks of an answer, sees the model answer, and marks
themselves. The evidence on whether that self-mark can be trusted is in §7 (M2: middle-school students credited 73% of their
own wrong answers). The evidence on feedback is in §4 (F3: feedback after multiple choice raised correct recall and cut lure
intrusions). Together: retrieval helps (R1–R5), but **a self-mark isn't a measurement**.

---

## 2. Spacing — and expanding vs uniform intervals

### S1 — Cepeda, Pashler, Vul, Wixted & Rohrer (2006)
- **Source:** Cepeda, N. J., Pashler, H., Vul, E., Wixted, J. T., & Rohrer, D. (2006). Distributed practice in verbal recall tasks: A review and quantitative synthesis. *Psychological Bulletin*, 132(3), 354–380. doi:10.1037/0033-2909.132.3.354 · PMID 16719566
- **Population / setting:** 839 assessments of distributed practice in 317 experiments from 184 articles; verbal recall.
- **Intervention:** spaced versus massed study; shorter versus longer lags; expanding inter-study intervals.
- **Outcomes:** final-test retention.
- **Effect sizes:** the abstract gives no pooled number. Interval and retention interval act together: the gap that gives the
  best retention grows as the retention interval grows.
- **Limits:** verbal recall (words, facts), not reasoning about scenarios.
- **Applicability:** the principle carries over. The exact intervals don't.
- **Implication:** the right gap depends on how long the knowledge should last. For ideas meant to last a season, gaps of
  weeks fit better than days.
- **Checked:** verified against abstract.

### S2 — Cepeda, Vul, Rohrer, Wixted & Pashler (2008)
- **Source:** Cepeda, N. J., Vul, E., Rohrer, D., Wixted, J. T., & Pashler, H. (2008). Spacing effects in learning: A temporal ridgeline of optimal retention. *Psychological Science*, 19(11), 1095–1102. doi:10.1111/j.1467-9280.2008.02209.x · PMID 19076480
- **Population:** more than 1,350 people (online).
- **Setting:** facts taught, then reviewed after a gap of up to 3.5 months, then a final test up to 1 year later.
- **Intervention:** varied the gap between study and review.
- **Outcomes:** final test performance.
- **Effect sizes:** at each test delay, a longer gap first raised and then slowly lowered performance. The best gap grew with
  test delay. As a share of the test delay, it fell from about 20–40% (1-week delay) to about 5–10% (1-year delay).
- **Limits:** trivia-like facts, one review, adult volunteers.
- **Applicability:** gives orders of magnitude, not a schedule for teenagers learning concepts.
- **Implication:** a 60-day ceiling (today's last box) is about right for knowledge meant to last months to a year, by this
  ratio. Don't present these percentages as rules in the app. They come from facts, not concepts.
- **Checked:** verified against abstract.

### S3 — Karpicke & Roediger (2007)
- **Source:** Karpicke, J. D., & Roediger, H. L. (2007). Expanding retrieval practice promotes short-term retention, but equally spaced retrieval enhances long-term retention. *Journal of Experimental Psychology: Learning, Memory, and Cognition*, 33(4), 704–719. doi:10.1037/0278-7393.33.4.704 · PMID 17576148
- **Population / setting:** lab, vocabulary word pairs.
- **Intervention:** expanding versus equally spaced retrieval, with and without feedback; first test immediate or delayed.
- **Outcomes:** retention at 10 min and 2 days.
- **Effect sizes:** the abstract gives no numbers. Expanding helped at 10 min; equal spacing was better 2 days later.
  **Delaying the first test** improved long-term retention whatever the later spacing. Expanding the gaps had little effect
  on long-term retention in 3 experiments.
- **Limits:** short time scales (minutes to days), word pairs.
- **Applicability:** a mechanism, not a schedule.
- **Implication:** what matters is that the first review is effortful (a delay), not that gaps grow.
- **Checked:** verified against abstract.

### S4 — Latimier, Peyre & Ramus (2021)
- **Source:** Latimier, A., Peyre, H., & Ramus, F. (2021). A meta-analytic review of the benefit of spacing out retrieval practice episodes on retention. *Educational Psychology Review*, 33(3), 959–987. doi:10.1007/s10648-020-09572-8
- **Population / setting:** 29 studies.
- **Intervention:** spaced versus massed retrieval practice (subset 1, 39 effect sizes); expanding versus uniform schedules
  (subset 2, 54 effect sizes).
- **Outcomes:** final retention.
- **Effect sizes:** spaced beat massed retrieval, g = 0.74. Expanding versus uniform: **no significant difference,
  g = 0.034**. Moderator: the more often an item is tested, the better expanding does compared with uniform.
- **Limits:** mostly lab materials. The moderator finding is correlational across studies.
- **Applicability:** directly about ATHLE's design choice.
- **Implication:** the evidence doesn't support "expanding is better" as a reason for the Leitner box. Spacing itself is
  well supported. Phase 3.2 shouldn't build a complex expanding-interval model on the belief that expansion is the active
  ingredient. Simple, roughly even gaps with a delayed first review are defensible. Expansion is defensible mainly to reduce
  how many reviews an athlete gets (less burden), not to boost learning.
- **Checked:** verified against abstract (via an abstract mirror, ifp.nyu.edu; the publisher page needs a login).

**Wrong-answer reset.** None of the sources above tested "a miss sends the item back to tomorrow". It is a common Leitner
convention, not an evidence-based rule. 3.2 should treat it as a design choice to evaluate (Q3 below).

---

## 3. Interleaving

### I1 — Brunmair & Richter (2019)
- **Source:** Brunmair, M., & Richter, T. (2019). Similarity matters: A meta-analysis of interleaved learning and its moderators. *Psychological Bulletin*, 145(11), 1029–1052. doi:10.1037/bul0000209 · PMID 31556629
- **Population / setting:** 59 studies, 238 effect sizes, 158 samples.
- **Intervention:** interleaved versus blocked presentation.
- **Outcomes:** inductive learning (classifying new examples).
- **Effect sizes:** overall g = 0.42. Paintings g = 0.67; mathematical tasks g = 0.34; **expository texts and tastes
  ambiguous, not significant overall**; words favoured blocking, g = −0.39. The effect was stronger when categories were
  similar to each other, items within a category were less similar, and material was more complex.
- **Limits:** most studies are lab category learning.
- **Applicability:** Campus lessons are expository texts plus scenarios. For texts the result is unclear. For scenario
  questions where the athlete must pick which principle applies, the "similar categories" moderator applies.
- **Implication:** mix review questions from *related, easily confused* concepts (the graph's `contrasts` edges are made
  for this). Don't interleave unrelated topics for its own sake. Don't interleave the expository part of lessons.
- **Checked:** verified against abstract.

### I2 — Rohrer, Dedrick & Stershic (2015)
- **Source:** Rohrer, D., Dedrick, R. F., & Stershic, S. (2015). Interleaved practice improves mathematics learning. *Journal of Educational Psychology*, 107(3), 900–908. doi:10.1037/edu0000001
- **Population:** 126 seventh-grade students.
- **Setting:** classroom, 3 months.
- **Intervention:** the same practice problems, interleaved or blocked; review session; unannounced test 1 or 30 days later.
- **Outcomes:** test scores.
- **Effect sizes:** interleaved beat blocked, Cohen's d = 0.42 (immediate) and 0.79 (30 days).
- **Limits:** maths problems where *choosing the strategy* is the skill.
- **Applicability:** fits scenario questions where the athlete must choose which idea applies (e.g. "is this soreness or
  pain?"). Doesn't fit memorising definitions.
- **Implication:** in review, mixing questions whose answers rest on different but confusable concepts is supported for
  12–13-year-olds in a classroom. A mixed review session is a reasonable 3.2 default.
- **Checked:** verified against abstract.

### I3 — Kornell & Bjork (2008)
- **Source:** Kornell, N., & Bjork, R. A. (2008). Learning concepts and categories: Is spacing the "enemy of induction"? *Psychological Science*, 19(6), 585–592. doi:10.1111/j.1467-9280.2008.02127.x · PMID 18578849
- **Population / setting:** lab, adults studying paintings by different artists.
- **Intervention:** paintings massed by artist versus interleaved.
- **Outcomes:** identifying the artist of new paintings; ratings of which method worked.
- **Effect sizes:** the abstract gives no numbers. Interleaving helped induction, yet participants rated massing as more
  effective, **even after their own results had shown the opposite**.
- **Limits:** lab, art categories.
- **Applicability:** the metacognitive point matters more than the materials (see §7).
- **Implication:** an athlete's sense that a review "felt easy, so it worked" is a poor guide. Don't let ease ratings
  steer the schedule.
- **Checked:** verified against abstract.

---

## 4. Feedback — elaborated vs correct-answer, and timing

### F1 — Van der Kleij, Feskens & Eggen (2015)
- **Source:** Van der Kleij, F. M., Feskens, R. C. W., & Eggen, T. J. H. M. (2015). Effects of feedback in a computer-based learning environment on students' learning outcomes: A meta-analysis. *Review of Educational Research*, 85(4), 475–511. doi:10.3102/0034654314564881
- **Population / setting:** 40 studies, 70 effect sizes; item-based feedback in **computer-based** environments.
- **Intervention:** elaborated feedback (EF, e.g. an explanation), knowledge of result (KR, right/wrong), knowledge of
  correct response (KCR).
- **Outcomes:** learning outcomes.
- **Effect sizes:** effect sizes ranged from −0.78 to 2.29. EF 0.49; KR 0.05; KCR 0.32. EF was especially better for
  higher-order outcomes. Delayed feedback timing and primary and high school were each linked to smaller effect sizes.
  Immediate feedback looked better for lower-order learning and delayed for higher-order, but the interaction wasn't
  significant.
- **Limits:** small number of studies per cell. School-level findings are confounded with subject and design.
- **Applicability:** the most direct match for an app's per-item feedback. Note that high-school samples showed *smaller*
  effects.
- **Implication:** keep the explanation on every scenario choice (P3/P4 confirmed). "Right/wrong" alone is close to useless
  (0.05). Don't cut feedback to a tick to save screen space. Review should show why, not just the correct choice.
- **Checked:** verified against abstract.

### F2 — Wisniewski, Zierer & Hattie (2020)
- **Source:** Wisniewski, B., Zierer, K., & Hattie, J. (2020). The power of feedback revisited: A meta-analysis of educational feedback research. *Frontiers in Psychology*, 10, 3087. doi:10.3389/fpsyg.2019.03087 · PMID 32038429
- **Population / setting:** 435 studies, k = 994, N > 61,000.
- **Intervention:** feedback of many kinds.
- **Outcomes:** student learning: cognitive, motor, motivational, behavioural.
- **Effect sizes:** d = 0.48 overall, with significant heterogeneity. Impact depended strongly on the information the
  feedback carried. Effects were higher for cognitive and motor-skill outcomes than for motivational and behavioural ones.
- **Limits:** very broad. "Feedback" covers teacher talk to automated items.
- **Applicability:** general support only.
- **Implication:** the information in feedback is what counts. Praise-like messages ("Great job!") carry no information and
  aren't the active ingredient. That fits ATHLE's calm-coach copy rule.
- **Checked:** verified against abstract.

### F3 — Butler & Roediger (2008)
- **Source:** Butler, A. C., & Roediger, H. L. (2008). Feedback enhances the positive effects and reduces the negative effects of multiple-choice testing. *Memory & Cognition*, 36(3), 604–616. doi:10.3758/MC.36.3.604 · PMID 18491500
- **Population / setting:** lab; passages followed by a multiple-choice test.
- **Intervention:** immediate feedback, delayed feedback, or none.
- **Outcomes:** delayed cued recall: correct answers and lure intrusions.
- **Effect sizes:** the abstract gives no numbers. Both immediate and delayed feedback raised correct responses and reduced
  intrusions of lures from the multiple-choice test, compared with no feedback.
- **Limits:** adults, lab.
- **Applicability:** ATHLE's scenario choices are multiple choice with lures (misconception options).
- **Implication:** a scenario question must never be shown without feedback, in lessons *or* in review. A review that only
  says "3 of 6 right" without showing each answer and why risks teaching the lures (see A3).
- **Checked:** verified against abstract.

### F4 — Mullet, Butler, Verdin, von Borries & Marsh (2014)
- **Source:** Mullet, H. G., Butler, A. C., Verdin, B., von Borries, R., & Marsh, E. J. (2014). Delaying feedback promotes transfer of knowledge despite student preferences to receive feedback immediately. *Journal of Applied Research in Memory and Cognition*, 3(3), 222–229. doi:10.1016/j.jarmac.2014.05.001
- **Population / setting:** upper-level college engineering course; weekly homework.
- **Intervention:** feedback right after the deadline versus 1 week later.
- **Outcomes:** course exams with *new* problems on the same concepts; students' views.
- **Effect sizes:** the abstract gives no numbers. Delayed feedback gave better transfer, yet students said immediate
  feedback helped them most.
- **Limits:** college engineers, complex problems, weekly cycle.
- **Applicability:** low for single scenario items read on a phone. Delaying an explanation by a week in a voluntary app
  means most athletes never see it.
- **Implication:** keep feedback immediate inside a lesson (an athlete who closes the app never returns for delayed
  feedback). The *spaced review* already works as a delayed second look at the same idea. Don't build delayed feedback as a
  separate mechanism.
- **Checked:** verified against abstract.

---

## 5. Refutation texts, misconception correction, and the backfire claim

### C1 — Schroeder & Kucera (2022)
- **Source:** Schroeder, N. L., & Kucera, A. C. (2022). Refutation text facilitates learning: A meta-analysis of between-subjects experiments. *Educational Psychology Review*, 34(2), 957–987. doi:10.1007/s10648-021-09656-z · PMID 35095236 · PMCID PMC8784251
- **Population:** 44 independent comparisons, n = 3,869.
- **Setting:** mostly science and maths concepts; short passages, one-time interventions.
- **Intervention:** refutation text (states a misconception, refutes it, explains the correct idea) versus other conditions.
- **Outcomes:** learning.
- **Effect sizes:** g = 0.41, p < .001 ("positive, moderate"). Age wasn't a significant moderator (Q_b(5) = 6.60, p = 0.25):
  primary g = 0.57 (k = 2), middle g = 0.71 (k = 4), secondary g = 0.49 (k = 4), post-secondary g = 0.33 (k = 30). Timing of
  the test wasn't a significant moderator, but only k = 2 tested beyond one month.
- **Limits (authors'):** mostly science and maths, not public health. Prior knowledge and misconceptions rarely reported.
  Short passages (longest 1,542 words). 15 studies excluded for missing effect-size data and 15 for missing group sizes.
- **Applicability:** good. Campus lessons are short texts about everyday science, at the right length. Few K-12 studies.
- **Implication:** the misconception register (Phase 3.1) has a direct use: a lesson that names a common belief, says it's
  wrong, and explains why is supported. Long-term durability is barely tested, so pair refutation with spaced review.
- **Checked:** verified against full text (PMC).

### C2 — Ecker, Lewandowsky, Cook, Schmid, Fazio, Brashier, Kendeou, Vraga & Amazeen (2022)
- **Source:** Ecker, U. K. H., et al. (2022). The psychological drivers of misinformation belief and its resistance to correction. *Nature Reviews Psychology*, 1(1), 13–29. doi:10.1038/s44159-021-00006-y
- **Population / setting:** narrative review.
- **Intervention:** pre-bunking and debunking.
- **Outcomes:** misinformation belief and continued influence.
- **Effect sizes:** none (narrative review).
- **Key statements (author manuscript, Box 2 and the debunking section):** concerns about backfire are "largely overstated".
  The overkill backfire effect "does not have empirical support". Familiarity "contributes to the CIE but does not typically
  produce backfire effects". The worldview backfire threat "seems limited and should not generally discourage debunking".
  Detailed refutations work better than plain retractions. Give an alternative explanation. Repeat the myth once, with a
  warning first, and end on the accurate information. Even good debunking may not last, so it may need repeating.
- **Limits:** a review; much of the evidence is about political and health claims with adults.
- **Applicability:** sport myths ("no pain, no gain", "carbs make you slow") are low-identity claims for most athletes, so
  the low backfire risk applies even more.
- **Implication:** writing pattern for misconception content: lead with the fact (or a warned, single statement of the myth),
  explain why it's wrong, give the alternative explanation, close on the fact. Don't avoid naming myths for fear of backfire.
  Bring the concept back in review, because corrections fade.
- **Checked:** verified against full text (open author manuscript, University of Bristol repository).

### C3 — Swire-Thompson, DeGutis & Lazer (2020)
- **Source:** Swire-Thompson, B., DeGutis, J., & Lazer, D. (2020). Searching for the backfire effect: Measurement and design considerations. *Journal of Applied Research in Memory and Cognition*, 9(3), 286–299. doi:10.1016/j.jarmac.2020.06.006 · PMID 32905023
- **Population / setting:** review of worldview and familiarity backfire research.
- **Effect sizes:** none.
- **Finding:** "backfire effects are not a robust empirical phenomenon". Unreliable measures and weak designs explain some
  earlier reports.
- **Limits:** review; mostly adult, political and health topics.
- **Implication:** same as C2. The backfire claim's current status is "not robust", not "proven absent".
- **Checked:** verified against abstract.

### C4 — Wood & Porter (2019)
- **Source:** Wood, T., & Porter, E. (2019). The elusive backfire effect: Mass attitudes' steadfast factual adherence. *Political Behavior*, 41(1), 135–163. doi:10.1007/s11109-018-9443-y
- **Population / setting:** five experiments, more than 10,100 adults, 52 issues (US, politically polarised).
- **Intervention:** factual corrections.
- **Outcomes:** factual beliefs.
- **Effect sizes:** the abstract gives no number. No correction triggered backfire.
- **Limits:** US adults, political claims, immediate measures.
- **Applicability:** indirect, but it's the strongest test of the claim.
- **Implication:** see C2.
- **Checked:** verified against abstract (article first page).

---

## 6. Worked examples, scenario-based learning, and transfer

### W1 — Barbieri, Miller-Cotto, Clerjuste & Chawla (2023)
- **Source:** Barbieri, C. A., Miller-Cotto, D., Clerjuste, S. N., & Chawla, K. (2023). A meta-analysis of the worked examples effect on mathematics performance. *Educational Psychology Review*, 35, 11. doi:10.1007/s10648-023-09745-1
- **Population / setting:** 43 articles, 55 studies, 181 effect sizes (8,033 abstracts screened); mathematics.
- **Intervention:** worked examples versus other instruction.
- **Outcomes:** maths performance.
- **Effect sizes:** g = 0.48, p = 0.01. **Adding self-explanation prompts gave a negative effect** compared with worked
  examples without them. Correct examples alone beat incorrect-only or mixed. The effect was medium for both practice and
  first skill learning.
- **Limits:** maths only. The self-explanation finding conflicts with L3 (Bisra et al. 2018) and needs care.
- **Applicability:** Campus's "example" block is a worked example of a sport decision. The maths result transfers by
  analogy only.
- **Implication:** a clear, correct worked example before the scenario is supported. Don't assume that adding a "why do you
  think?" prompt to every example helps (it qualifies P3's next step in 3.4). Test it rather than add it everywhere.
- **Checked:** verified against abstract (via an abstract mirror, ifp.nyu.edu; publisher page needs a login).

### W2 — Kalyuga, Ayres, Chandler & Sweller (2003)
- **Source:** Kalyuga, S., Ayres, P., Chandler, P., & Sweller, J. (2003). The expertise reversal effect. *Educational Psychologist*, 38(1), 23–31. doi:10.1207/S15326985EP3801_4
- **Population / setting:** review of experiments.
- **Finding:** techniques that work well for beginners "can lose their effectiveness and even have negative consequences"
  for more experienced learners.
- **Effect sizes:** none in the abstract.
- **Limits:** mostly technical domains.
- **Applicability:** ATHLE's audience ranges from a 13-year-old beginner to a college athlete.
- **Implication:** layered depth (a shorter version vs more research, the athlete's own choice, as in the learning-science
  doc §3) is the evidence-friendly way to handle expertise. Don't label anyone; let them choose.
- **Checked:** verified against abstract.

### W3 — Chernikova, Heitzmann, Stadler, Holzberger, Seidel & Fischer (2020)
- **Source:** Chernikova, O., Heitzmann, N., Stadler, M., Holzberger, D., Seidel, T., & Fischer, F. (2020). Simulation-based learning in higher education: A meta-analysis. *Review of Educational Research*, 90(4), 499–541. doi:10.3102/0034654320933544
- **Population / setting:** 145 studies; higher education (medical, teacher education, management).
- **Intervention:** simulations with different scaffolds.
- **Outcomes:** complex skills.
- **Effect sizes:** g = 0.85 (SE = 0.08; CI [0.69, 1.02]). High prior knowledge benefited more from reflection phases; low
  prior knowledge benefited more from examples.
- **Limits:** adults; simulations are much richer than a 3-step branching scenario.
- **Applicability:** a short scenario is a very light simulation. The g doesn't transfer, but the scaffold finding does.
- **Implication:** examples for beginners, reflection for the experienced. That supports keeping both blocks and letting
  the athlete skip the reflection. Don't claim simulation-sized effects for scenarios.
- **Checked:** verified against abstract.

### W4 — Barnett & Ceci (2002)
- **Source:** Barnett, S. M., & Ceci, S. J. (2002). When and where do we apply what we learn? A taxonomy for far transfer. *Psychological Bulletin*, 128(4), 612–637. doi:10.1037/0033-2909.128.4.612 · PMID 12081085
- **Finding:** transfer varies along 9 dimensions. A single effect size for far transfer is "misguided". Evidence for transfer
  under some conditions is substantial, but critical conditions for many key questions are untested.
- **Applicability:** from a phone question to a decision at practice is far transfer on several dimensions at once
  (context, time, physical setting, social setting).
- **Implication:** never claim that Campus improves sport decisions. Each concept's transfer question is near transfer
  inside the app at best.
- **Checked:** verified against abstract.

### W5 — Pan & Rickard (2018)
- **Source:** Pan, S. C., & Rickard, T. C. (2018). Transfer of test-enhanced learning: Meta-analytic review and synthesis. *Psychological Bulletin*, 144(7), 710–756. doi:10.1037/bul0000151 · PMID 29733621
- **Population / setting:** 192 transfer effect sizes, 122 experiments, 67 articles, N = 10,382.
- **Intervention:** testing versus non-testing re-exposure.
- **Outcomes:** performance on *different* questions or contexts.
- **Effect sizes:** d = 0.40, 95% CI [0.31, 0.50]. Transfer was largest across test formats and to application and
  inference questions. It was weakest to rearranged stimulus-response items, to untested material seen during study, and to
  problems with worked examples. Response congruency, elaborated retrieval practice and initial test performance strongly
  predicted transfer. **With publication-bias corrections, the intercept dropped, often to no positive transfer when none of
  these moderators was present.**
- **Limits:** mostly lab.
- **Applicability:** high. It tells 3.2 which kinds of review question can show more than memory of the item.
- **Implication:** review should sometimes ask a *new* question on the same objective (application or inference), not
  only re-show the lesson's own items. Elaborated retrieval (explain why) helps transfer. Transfer isn't automatic.
- **Checked:** verified against abstract.

### W6 — Wooldridge, Bugg, McDaniel & Liu (2014)
- **Source:** Wooldridge, C. L., Bugg, J. M., McDaniel, M. A., & Liu, Y. (2014). The testing effect with authentic educational materials: A cautionary note. *Journal of Applied Research in Memory and Cognition*, 3(3), 214–221. doi:10.1016/j.jarmac.2014.07.001
- **Population / setting:** college biology textbook material (plus an instructor survey).
- **Intervention:** two quizzes, then a final test with identical or *related but different* items.
- **Outcomes:** final test.
- **Effect sizes:** the abstract gives no numbers. The usual testing effect appeared for repeated items. There was **no
  significant effect for topically related items**, even when quizzes could guide restudy.
- **Limits:** college, two experiments.
- **Applicability:** this is today's Campus review: the same scenario items return.
- **Implication:** a correct review answer to a repeated item shows the item is remembered, not that the concept is.
  Mastery estimation (3.2) must not count repeats of the same item as growing evidence of understanding.
- **Checked:** verified against abstract.

---

## 7. Self-assessment and metacognitive accuracy — the risk of self-scored items

### M1 — Rhodes & Tauber (2011)
- **Source:** Rhodes, M. G., & Tauber, S. K. (2011). The influence of delaying judgments of learning on metacognitive accuracy: A meta-analytic review. *Psychological Bulletin*, 137(1), 131–148. doi:10.1037/a0021705 · PMID 21219059
- **Population / setting:** 4,554 participants (112 effect sizes) for accuracy; 3,807 (98 effect sizes) for memory.
- **Intervention:** judgments of learning (JOLs) made right after study versus after a delay.
- **Outcomes:** relative accuracy (gamma) and memory.
- **Effect sizes:** delayed JOLs were much more accurate, g = 0.93. Small memory benefit, g = 0.08.
- **Limits:** lab, mostly word pairs.
- **Applicability:** a "how well do you know this?" question right after a lesson is the inaccurate kind.
- **Implication:** if 3.2 ever asks the athlete how sure they are, ask at review time (delayed), not at the end of the lesson.
  Even then, use it to pick what to show, never as a mastery number.
- **Checked:** verified against abstract.

### M2 — Lipko, Dunlosky, Hartwig, Rawson, Swan & Cook (2009)
- **Source:** Lipko, A. R., Dunlosky, J., Hartwig, M. K., Rawson, K. A., Swan, K., & Cook, D. (2009). Using standards to improve middle school students' accuracy at evaluating the quality of their recall. *Journal of Experimental Psychology: Applied*, 15(4), 307–318. doi:10.1037/a0017599 · PMID 20025417
- **Population:** middle school students.
- **Setting:** key-term definitions from class materials.
- **Intervention:** students recalled each definition and scored their own recall. Experiment 1: alone, or with the correct
  definition shown. Experiment 2: checking each **idea unit** of the definition first.
- **Outcomes:** overconfidence on commission errors (wrong answers marked as right).
- **Effect sizes:** with no standard, students gave full or partial credit to **73%** of their commission errors. With the
  full definition shown, **44%**. Idea-unit standards reduced overconfidence further.
- **Limits:** definitions, not scenarios. One study population.
- **Applicability:** this *is* ATHLE's think-then-reveal question, in the right age group. Even with the model answer shown
  (as Campus does), 44% of wrong answers got credit.
- **Implication:** (1) a self-mark must not count as a correct answer in any mastery estimate. Self-marks may steer *which
  question comes back* (a cautious use), never what the athlete is told they know. (2) Improve the reveal: show the model
  answer as 2–3 key points ("Did your answer include…?") instead of a paragraph to compare against. That's the idea-unit
  standard. (3) If in doubt, a self-marked "got it" should bring the item back sooner, not later.
- **Checked:** verified against abstract.

### M3 — Karaca, Geraci, Kurpad, Lithander & Balsis (2023)
- **Source:** Karaca, M., Geraci, L., Kurpad, N., Lithander, M. P. G., & Balsis, S. (2023). Low-performing students confidently overpredict their grade performance throughout the semester. *Journal of Intelligence*, 11(10), 188. doi:10.3390/jintelligence11100188 · PMID 37888420
- **Population / setting:** college students; two studies; four in-class exams.
- **Intervention:** grade predictions and confidence before each exam.
- **Outcomes:** calibration over time.
- **Effect sizes:** the abstract gives no numbers. Miscalibration and confidence stayed stable across tests. Low performers
  kept believing they'd do well despite earlier evidence.
- **Limits:** college, grades.
- **Applicability:** suggests self-judgment doesn't fix itself with repetition.
- **Implication:** don't expect athletes' self-marks to become accurate over time without a standard (M2). Don't show a
  "your confidence vs your results" comparison either. That would turn Campus into a grading tool.
- **Checked:** verified against abstract.

Also see I3 (Kornell & Bjork: people rated the worse method as better) and F4 (students preferred the less effective feedback
timing). **Learners' preferences and feelings of fluency are poor guides to what works.** That matters for any "rate this
lesson" signal 3.2 might want to use for adaptation.

---

## 8. Prerequisite structures, knowledge-space theory, mastery learning

### P1 — Kulik, Kulik & Bangert-Drowns (1990)
- **Source:** Kulik, C.-L. C., Kulik, J. A., & Bangert-Drowns, R. L. (1990). Effectiveness of mastery learning programs: A meta-analysis. *Review of Educational Research*, 60(2), 265–299. doi:10.3102/00346543060002265
- **Population / setting:** 108 controlled evaluations; colleges, high schools, upper elementary.
- **Intervention:** mastery learning programmes: test, correct, retest before moving on.
- **Outcomes:** exam performance, attitudes, time, completion.
- **Effect sizes:** the abstract (as indexed) gives no pooled number. Positive effects on exams, stronger for weaker
  students. Positive attitudes. But mastery programmes **may increase time on task**, and **self-paced mastery programmes
  often reduce completion rates** in college classes.
- **Limits:** old studies, teacher-run.
- **Applicability:** the completion finding is the warning for a voluntary app.
- **Implication:** gating the next lesson behind a mastery check costs completion. ATHLE's "nothing locked" rule
  (knowledge architecture §2a) is consistent with this. Keep it.
- **Checked:** verified against abstract.

### P2 — Slavin (1987)
- **Source:** Slavin, R. E. (1987). Mastery learning reconsidered. *Review of Educational Research*, 57(2), 175–213. doi:10.3102/00346543057002175
- **Population / setting:** best-evidence synthesis; group-based mastery learning in elementary and secondary schools,
  ≥ 4 weeks.
- **Finding:** "essentially no evidence" of effect on **standardised** measures. Effects on **experimenter-made** measures
  were generally positive but moderate, with little evidence they lasted.
- **Limits:** older literature; group-based mastery.
- **Applicability:** the standardised vs experimenter-made gap matters for how ATHLE might ever judge itself (see K2, A1).
- **Implication:** an effect measured only with the app's own questions is a weak claim. Mastery as a sequencing gate has
  disappointing evidence outside self-made tests.
- **Checked:** verified against abstract.

### P3 — Fang, Ren, Hu & Graesser (2019)
- **Source:** Fang, Y., Ren, Z., Hu, X., & Graesser, A. C. (2019). A meta-analysis of the effectiveness of ALEKS on learning. *Educational Psychology*, 39(10), 1278–1292. doi:10.1080/01443410.2018.1495829
- **Population / setting:** 15 studies (2005–2015), 24 independent samples; secondary and post-secondary.
- **Intervention:** ALEKS (Assessment and Learning in Knowledge Spaces), the best-known system built on knowledge-space
  theory: it estimates which items a learner is ready for from prerequisite structure.
- **Outcomes:** learning.
- **Effect sizes:** the abstract gives no number. ALEKS "was as good, but not better than" traditional classroom teaching.
  Effects were larger for shorter use than longer use.
- **Limits:** few studies; mathematics.
- **Applicability:** the most direct test of prerequisite-driven sequencing in practice.
- **Implication:** **there is no evidence here that prerequisite-driven sequencing beats a good default order.** The graph's
  `builds_on` edges are useful for "Read next" and for explaining *why* something comes next, not as a proven learning
  engine. Don't build knowledge-state estimation on the graph for 3.2.
- **Checked:** verified against abstract.

**Gap.** This pass found no experiment that isolates *prerequisite-ordered* versus *free-order* reading of short, mostly
independent texts. Knowledge-space theory is a formal model; its evidence for learning gains comes through systems like
ALEKS (P3), which bundle many features. The original theory paper (Doignon & Falmagne 1985) wasn't included because its
abstract couldn't be retrieved.

---

## 9. Adaptive difficulty and intelligent tutoring — and what it does NOT show

### K1 — VanLehn (2011)
- **Source:** VanLehn, K. (2011). The relative effectiveness of human tutoring, intelligent tutoring systems, and other tutoring systems. *Educational Psychologist*, 46(4), 197–221. doi:10.1080/00461520.2011.611369
- **Population / setting:** review of experiments comparing human tutoring, computer tutoring, and no tutoring.
- **Intervention:** answer-based, step-based and substep-based tutoring systems; human tutors.
- **Effect sizes:** against no tutoring: human tutoring d = 0.79; intelligent tutoring systems 0.76. This contradicts the
  widely believed 0.3 / 1.0 / 2.0.
- **What it does NOT show:** the effective systems are **step-based**. They give feedback and hints on each step of a
  multi-step problem (mostly STEM). Answer-based systems (one question, one answer, the kind ATHLE has) are a different
  category. Nothing here supports "adaptive difficulty" as such. The benefit comes from step-level interaction.
- **Applicability:** low. Campus has no multi-step problems.
- **Implication:** don't cite ITS effect sizes for Campus's adaptive review. A Leitner box with a smarter schedule isn't an
  intelligent tutor.
- **Checked:** verified against abstract.

### K2 — Kulik & Fletcher (2016)
- **Source:** Kulik, J. A., & Fletcher, J. D. (2016). Effectiveness of intelligent tutoring systems: A meta-analytic review. *Review of Educational Research*, 86(1), 42–78. doi:10.3102/0034654315581420
- **Population / setting:** 50 controlled evaluations.
- **Effect sizes:** median 0.66 SD (50th → 75th percentile). The size depended greatly on whether **locally developed or
  standardised tests** were used, which points to test–instruction alignment. Evaluations with non-conventional controls or
  flawed implementations showed small effects.
- **What it does NOT show:** that gains hold on independent measures to the same degree. That adaptivity, rather than more
  practice and feedback, is the cause.
- **Implication:** if ATHLE ever measures itself, do it on items not used in teaching (K2, P2). Never present in-app
  improvement as general learning.
- **Checked:** verified against abstract.

### K3 — Steenbergen-Hu & Cooper (2013)
- **Source:** Steenbergen-Hu, S., & Cooper, H. (2013). A meta-analysis of the effectiveness of intelligent tutoring systems on K–12 students' mathematical learning. *Journal of Educational Psychology*, 105(4), 970–987. doi:10.1037/a0032447
- **Population / setting:** 26 reports, 34 samples, K–12 maths (1997–2010).
- **Effect sizes:** no negative and perhaps a small positive effect: average g from 0.01 to 0.09. Effects were larger for
  interventions under a school year than for a year or longer. They were larger for the general population than for low
  achievers.
- **What it does NOT show:** benefits for adolescents comparable to the higher figures in K1/K2.
- **Applicability:** the K-12 age match. Sobering.
- **Implication:** for teenagers, expect small effects at best from adaptive systems. The finding that low achievers gain
  less is an equity warning: adaptivity can widen gaps. Don't build adaptation that gives less to athletes who answer
  wrongly more often.
- **Checked:** verified against abstract.

### K4 — Ma, Adesope, Nesbit & Liu (2014)
- **Source:** Ma, W., Adesope, O. O., Nesbit, J. C., & Liu, Q. (2014). Intelligent tutoring systems and learning outcomes: A meta-analysis. *Journal of Educational Psychology*, 106(4), 901–918. doi:10.1037/a0037123
- **Population / setting:** 107 effect sizes, 14,321 participants.
- **Effect sizes:** vs teacher-led large-group instruction g = .42; vs non-ITS computer instruction g = .57; vs textbooks or
  workbooks g = .35. No significant difference vs individual human tutoring (g = –.11) or small groups (g = .05). Positive
  whether or not the ITS gave feedback or **modelled student misconceptions**.
- **What it does NOT show:** that modelling misconceptions is what makes the difference (positive either way).
- **Implication:** the misconception register is useful for *writing feedback and choosing what to re-ask*. There's no
  evidence that a learner model of the athlete's misconceptions adds value by itself. Keep any such model simple and on the
  phone.
- **Checked:** verified against abstract.

---

## 10. Mobile microlearning — evidence quality

### Mo1 — Sung, Chang & Liu (2016)
- **Source:** Sung, Y.-T., Chang, K.-E., & Liu, T.-C. (2016). The effects of integrating mobile devices with teaching and learning on students' learning performance: A meta-analysis and research synthesis. *Computers & Education*, 94, 252–275. doi:10.1016/j.compedu.2015.11.008
- **Population / setting:** 110 experimental and quasi-experimental articles, 1993–2013.
- **Intervention:** laptops, PDAs and phones integrated into teaching.
- **Effect sizes:** mean 0.523.
- **Limits:** "mobile" here is mostly devices *inside teaching* and includes laptops. Quasi-experiments; novelty effects.
- **Applicability:** low. ATHLE is self-directed phone use without a teacher.
- **Implication:** don't cite this as evidence that a phone app teaches. It shows devices can support teaching.
- **Checked:** verified against abstract.

### Mo2 — De Gagne, Park, Hall, Woodward, Yamane & Kim (2019)
- **Source:** De Gagne, J. C., Park, H. K., Hall, K., Woodward, A., Yamane, S., & Kim, S. S. (2019). Microlearning in health professions education: Scoping review. *JMIR Medical Education*, 5(2), e13997. doi:10.2196/13997 · PMID 31339105
- **Population / setting:** 17 articles (2011–2018), health professions students.
- **Findings:** every study used under 15 min. On the Kirkpatrick levels: 94% (16/17) measured reactions, 82% (14/17)
  knowledge or skill, 29% (5/17) behaviour, **none** the highest level. Microlearning is "difficult to define". Downsides
  include technology inequalities and privacy concerns.
- **Limits:** scoping review, no pooled effect.
- **Implication:** most microlearning evidence stops at "liked it" and "knew it right after". Behaviour change is rarely
  measured. ATHLE should make no behaviour claims.
- **Checked:** verified against abstract.

### Mo3 — Monib, Qazi & Apong (2025)
- **Source:** Monib, W. K., Qazi, A., & Apong, R. A. (2025). Microlearning beyond boundaries: A systematic review and a novel framework for improving learning outcomes. *Heliyon*, 11(2), e41413. doi:10.1016/j.heliyon.2024.e41413 · PMID 39882484
- **Population / setting:** 40 studies (PRISMA).
- **Findings:** definitions and didactics "remain largely underexplored". Reports a positive impact on learning outcomes,
  listed by Bloom category. No pooled effect size in the abstract.
- **Limits:** no effect size or quality grading reported in the abstract.
- **Implication:** the field agrees on "short, one objective, interactive". It doesn't have quantified evidence that
  *shortness itself* helps. Campus's 5–10 min length is a usability choice, not an evidence-based dose.
- **Checked:** verified against abstract.

**Summary for §10:** microlearning evidence is broad but low-grade: inconsistent definitions, mostly self-report and
immediate outcomes, few controlled comparisons with delayed tests. The strong evidence ATHLE relies on is for the *techniques
inside* its lessons (retrieval, spacing, feedback, refutation), not for the format.

---

## 11. Motivation without gamification pressure

### G1 — Ryan & Deci (2000)
- **Source:** Ryan, R. M., & Deci, E. L. (2000). Self-determination theory and the facilitation of intrinsic motivation, social development, and well-being. *American Psychologist*, 55(1), 68–78. doi:10.1037/0003-066X.55.1.68 · PMID 11392867
- **Finding:** three basic needs (competence, autonomy, relatedness). When they are met, self-motivation and well-being
  improve; when thwarted, they decline. The paper names education and sport among its domains.
- **Effect sizes:** none (theory paper).
- **Implication:** the frame behind P6. Builds on L5/L6.
- **Checked:** verified against abstract.

### G2 — Deci, Koestner & Ryan (1999)
- **Source:** Deci, E. L., Koestner, R., & Ryan, R. M. (1999). A meta-analytic review of experiments examining the effects of extrinsic rewards on intrinsic motivation. *Psychological Bulletin*, 125(6), 627–668. doi:10.1037/0033-2909.125.6.627
- **Population / setting:** 128 experiments.
- **Effect sizes:** engagement-contingent, completion-contingent and performance-contingent rewards undermined free-choice
  intrinsic motivation (d = −0.40, −0.36, −0.28). Engagement- and completion-contingent rewards also undermined self-reported
  interest (d = −0.15, −0.17). **Positive feedback raised** free-choice behaviour (d = 0.33) and interest (d = 0.31).
  Tangible rewards tended to harm children more than college students.
- **Limits:** lab tasks, short sessions. Digital badges weren't studied (1999).
- **Applicability:** a "complete 5 lessons → badge" or a streak is a completion- or engagement-contingent reward.
- **Implication:** the rule of no badges, streaks or XP has meta-analytic support for the reward types they correspond to.
  Informational positive feedback ("you explained the key point") is supported; contingent rewards aren't.
- **Checked:** verified against abstract.

### G3 — Hanus & Fox (2015)
- **Source:** Hanus, M. D., & Fox, J. (2015). Assessing the effects of gamification in the classroom: A longitudinal study on intrinsic motivation, social comparison, satisfaction, effort, and academic performance. *Computers & Education*, 80, 152–161. doi:10.1016/j.compedu.2014.08.019
- **Population / setting:** 71 college students; 16-week course; surveyed four times.
- **Intervention:** the same course with a leaderboard and badges, or without.
- **Outcomes:** motivation, social comparison, effort, satisfaction, empowerment, exam scores.
- **Effect sizes:** none taken. Students in the gamified course showed less motivation, satisfaction and empowerment over
  time. Course type affected final exam scores through intrinsic motivation (lower in the gamified course).
- **Limits:** one course, small sample, not randomised by student.
- **Applicability:** college age; badges and a leaderboard.
- **Implication:** concrete evidence that leaderboards and badges can backfire over a semester.
- **Checked:** verified against abstract as indexed in a library catalogue record. The publisher page blocked automated
  access, so this block is the weakest-checked one here. Treat its detail with care.

### G4 — Mekler, Brühlmann, Tuch & Opwis (2017)
- **Source:** Mekler, E. D., Brühlmann, F., Tuch, A. N., & Opwis, K. (2017). Towards understanding the effects of individual gamification elements on intrinsic motivation and performance. *Computers in Human Behavior*, 71, 525–534. doi:10.1016/j.chb.2015.08.048
- **Population / setting:** online 2 × 4 experiment; image-tagging task.
- **Intervention:** points, levels and leaderboard versus control.
- **Outcomes:** intrinsic motivation, competence, performance (tag quantity and quality).
- **Effect sizes:** none taken. Game elements didn't significantly affect competence or intrinsic motivation. Points, and
  especially levels and leaderboards, raised the *quantity* of tags. They worked as "extrinsic incentives, effective only for
  promoting performance quantity".
- **Limits:** adults, a simple task.
- **Implication:** game elements push *amount* (more taps), not motivation or quality. For Campus, more lessons read is not
  the goal; understanding is. That's a reason to leave them out.
- **Checked:** verified against full text (abstract page of the published article).

### G5 — Sailer & Homner (2020)
- **Source:** Sailer, M., & Homner, L. (2020). The gamification of learning: A meta-analysis. *Educational Psychology Review*, 32(1), 77–112. doi:10.1007/s10648-019-09498-w
- **Population / setting:** cognitive outcomes k = 19, N = 1,686; motivational k = 16, N = 2,246; behavioural k = 9,
  N = 951.
- **Effect sizes:** cognitive g = .49 [0.30, 0.69]; motivational g = .36 [0.18, 0.54]; behavioural g = .25 [0.04, 0.46].
  The cognitive effect held in high-rigour studies; **motivational and behavioural effects were less stable**. Game fiction
  and competition combined with collaboration were effective moderators for behavioural outcomes.
- **Limits:** few studies; "gamification" is very heterogeneous. Social-comparison harm to the lowest-ranked isn't separable
  in the abstract.
- **Applicability:** the balanced counterweight. Gamification *can* show average gains, especially cognitive.
- **Implication:** ATHLE's no-gamification stance is a product value (no guilt, no comparison, adolescents) backed by harm
  evidence (G2, G3), not a claim that gamification never helps. Be honest about this. The positive cognitive effects likely
  come through more practice and feedback, which ATHLE gets from retrieval and review without rewards.
- **Checked:** verified against abstract.

**Adolescents specifically.** The rewards meta-analysis (G2) found tangible rewards more harmful for children than college
students. This pass found no well-controlled study of streaks for teenagers. Absence of evidence: the "no streaks" rule
rests on SDT (G1, L5, L6) and G2, not on a streak-specific trial.

---

## 12. Assessment validity of single multiple-choice items

### A1 — Haladyna, Downing & Rodriguez (2002)
- **Source:** Haladyna, T. M., Downing, S. M., & Rodriguez, M. C. (2002). A review of multiple-choice item-writing guidelines for classroom assessment. *Applied Measurement in Education*, 15(3), 309–333. doi:10.1207/S15324818AME1503_5
- **Finding:** a taxonomy of 31 item-writing guidelines, from 27 textbooks and 27 studies or reviews.
- **Effect sizes:** none.
- **Implication:** Campus scenario items should be checked against these guidelines in 3.4 (plausible distractors, one
  clearly best answer, no cues in the wording). A content validator rule for some of them is feasible.
- **Checked:** verified against abstract.

### A2 — Little, Bjork, Bjork & Angello (2012)
- **Source:** Little, J. L., Bjork, E. L., Bjork, R. A., & Angello, G. (2012). Multiple-choice tests exonerated, at least of some charges: Fostering test-induced learning and avoiding test-induced forgetting. *Psychological Science*, 23(11), 1337–1344. doi:10.1177/0956797612443370 · PMID 23034566
- **Finding:** with **plausible** alternatives, multiple-choice tests can trigger productive retrieval (why the right answer
  is right and the wrong ones wrong). They also helped recall of information about the incorrect alternatives, which
  cued-recall tests didn't.
- **Effect sizes:** none in the abstract.
- **Implication:** misconception choices should be plausible and each carry its own explanation (Campus already does
  this). Weak, obviously wrong distractors throw away the benefit.
- **Checked:** verified against abstract.

### A3 — Roediger & Marsh (2005)
- **Source:** Roediger, H. L., & Marsh, E. J. (2005). The positive and negative consequences of multiple-choice testing. *Journal of Experimental Psychology: Learning, Memory, and Cognition*, 31(5), 1155–1159. doi:10.1037/0278-7393.31.5.1155 · PMID 16248758
- **Finding:** a large positive testing effect. But reading more lures reduced it and raised lure answers on the final test.
  Multiple choice "may inadvertently lead to the creation of false knowledge".
- **Effect sizes:** none in the abstract.
- **Implication:** with F3: always give feedback. Keep the number of lures small (Campus scenarios have a few choices). Never
  re-ask a misconception choice in review without its correction.
- **Checked:** verified against abstract.

**Why one scored recognition item ≠ understanding** (from the sources above, no extra citation): a single multiple-choice
item can be answered by recognition (R4), by elimination or by guessing (with 3 choices, a third of blind guesses are right).
A repeated item is remembered as an item (W6). Gains on locally written items are larger than on independent ones (K2, P2).
Transfer to new questions isn't automatic (W5). Self-marks over-credit wrong answers (M2). So for 3.2: **one item, answered
once, is a weak signal; the same item answered right again is a weaker one; understanding needs different items on the same
objective, answered right after a delay.**

---

## What changes for Phase 3.2 (summary)

| # | Finding | Basis | Do | Don't |
|---|---|---|---|---|
| 1 | Self-marks over-credit wrong answers (73% without, 44% with a model answer) | M2, M3, M1 | Show the model answer as 2–3 key points to tick; use self-marks only to bring items back | Count a self-marked "got it" toward any mastery estimate |
| 2 | Expanding intervals aren't better than uniform; the delay of the first review and spacing itself matter | S3, S4, S1, S2 | Keep spacing; consider gentler, roughly even gaps; justify expansion by less burden | Build a complex expanding-interval model on "expansion is the active ingredient" |
| 3 | Repeating the same item shows item memory, not concept knowledge | W6, W5, K2 | Review by objective with different items (application/inference) | Treat repeated correct answers as rising mastery |
| 4 | Elaborated feedback ≫ right/wrong | F1, F2, F3, A3 | Explanation on every choice, in review too | Show a score without each answer and why |
| 5 | Refutation works; backfire isn't robust | C1–C4 | Name myths: fact → warned myth once → why wrong → alternative → fact | Avoid myths for fear of backfire; assume one correction lasts |
| 6 | Interleave confusable concepts | I1, I2, I3 | Mix `contrasts` neighbours in one review | Interleave unrelated topics or expository text |
| 7 | Prerequisite sequencing and ITS adaptivity have weak evidence for this format | P1–P3, K1–K4 | Use the graph for order and explanation | Gate, estimate knowledge states, or cite ITS effects |
| 8 | Contingent rewards harm intrinsic motivation; game elements push quantity | G2–G5 | Informational feedback | Badges, streaks, leaderboards, completion rewards |
| 9 | Microlearning format evidence is low-grade | Mo1–Mo3 | Rely on the techniques inside | Claim the format, or any behaviour change |

---

## Phase 3.2 research questions

Every question works under the same **privacy constraint**: all learning state stays on the athlete's phone, in the sealed
`campus.` group and their own encrypted backup. Nothing goes to coaches, parents, other users or ATHLE's server. No score,
percentage, level or mastery label is shown. No streaks, no "due" pressure, no guilt. Any measurement below is an on-phone
count the athlete never sees as a grade. Pooling anything across athletes needs a separate owner decision and consent; until
then, questions that need pooled data stay open.

1. **What counts as evidence that an objective is known?** Which combination of item type (recall vs recognition), item
   novelty (same vs different item), delay and number of correct answers should a 3.2 "known" estimate need?
   *Settled by:* a written rule grounded in W5/W6/R4/M2. Validated with simulated learners in the harness. Then, if ever
   approved, an on-phone check that "known" objectives are answered right on a *new* item after ≥ 7 days more often than
   "not yet" ones.
   *Privacy:* the estimate never leaves the phone and is never shown as a number or label. It only changes which question
   comes back.

2. **Do self-marks carry any signal, and how should they be used?** Does a self-marked "got it" on the think-then-reveal
   question predict a correct scenario answer on the same objective later?
   *Settled by:* comparing, on the phone, later scenario correctness after self-marked right vs wrong. Testing whether an
   idea-unit reveal (M2) changes that.
   *Privacy:* on-phone comparison only, never a "your self-assessment accuracy" display.

3. **Uniform vs expanding vs reset-on-miss.** Should a miss send an item back to tomorrow, to the previous box, or keep its
   gap? Should boxes stay at 1/3/7/14/30/60?
   *Settled by:* S3/S4 favour no strong expansion claim. A harness simulation of review burden (reviews per athlete-week) per
   schedule. If ever approved, an on-phone A/B where second-ask accuracy on a new item after a fixed delay is the outcome,
   not app usage.
   *Privacy:* the schedule runs on the phone; no due counts or overdue badges are shown.

4. **Review by objective: how many distinct items per objective are needed?** Each objective needs ≥ 2–3 different checking
   items for W5/W6. Which objectives fall short?
   *Settled by:* a content inventory (validator rule: objective → items ≥ N), not athlete data.
   *Privacy:* content-only; no athlete data involved.

5. **Which misconception choice signals a real belief rather than a guess?** When should a misconception pick bring back the
   correcting lesson or its refutation, versus just the item?
   *Settled by:* rules using repetition (the same misconception picked on two different items) rather than one pick (A3, C1).
   Checked against the register's mapping of choices to beliefs.
   *Privacy:* the misconceptions an athlete has picked are sealed and never named back to them as a judgement ("you believe
   X"). Only the corrective content is shown.

6. **What should interleaved review mix?** Is a review drawn from `contrasts` and `same_mechanism` neighbours better than one
   drawn by due date alone?
   *Settled by:* I1's "similar between categories" moderator gives the hypothesis. The graph inventory shows whether enough
   `contrasts` pairs exist (12 today). Outcome as in Q1.
   *Privacy:* on the phone.

7. **When is a review useful in context?** Does offering a review near a relevant moment (the `applies_in` contexts, R3's
   "review before it's needed") lead to better second-ask accuracy than a fixed-day review, without pressure?
   *Settled by:* on-phone counts of offered vs taken reviews and second-ask accuracy by trigger type. Plus a rule check that
   no body or health word reaches the lock screen.
   *Privacy:* a context trigger reads the athlete's own data on the phone. A dismissed offer isn't counted against them and
   doesn't return the same day.

8. **How much review is too much?** What weekly number of review questions keeps reviews voluntary and unpressured (P1's
   completion warning, SDT)?
   *Settled by:* simulated burden per schedule. A hard cap per day and week (product rule). On-phone counts of reviews
   started vs abandoned, never shown.
   *Privacy:* no streaks or "you missed reviews". Unreviewed items simply wait.

9. **Should the recommender use learning state at all, and how?** Should "Read next" prefer an unread base, a weak objective,
   or the athlete's context?
   *Settled by:* P3 and K1–K4 show no proven benefit for knowledge-state sequencing. The default should stay simple and
   explainable (the reason string). Any learning-state input must pass a harness test that it never hides a lesson or locks
   one.
   *Privacy:* recommendations are computed on the phone; nothing about why reaches anyone else.

10. **Do lesson revisions invalidate earlier answers?** When a lesson is revised (`replaces`, revision ≥ 2) or a claim
    changes, which items re-enter review, and is the earlier record kept?
    *Settled by:* a content rule (changed objective or changed correct answer → re-ask; wording-only → keep), checked in the
    validator.
    *Privacy:* records stay sealed; Reset Campus progress deletes them all.

11. **How would we know 3.2 helped, honestly?** What is the minimum check that separates "athletes remember the items" from
    "athletes understand the ideas", given K2/P2's local-test inflation?
    *Settled by:* a held-out set of *new* items per objective, used only as delayed probes, never in lessons or review. Only
    on-phone counts. Any aggregate needs a separate owner decision and consent, and even then claims stay inside Campus, never
    "better sport decisions" (W4).
    *Privacy:* probes are optional, ungraded and never shown as a score. Without consent, the result stays on the phone.

12. **Does the current review store meet the privacy constraint?** Today's schedule is under the `campus.review` key. Phase
    3.2 must confirm that every learning record (schedule, answers, misconception picks, self-marks) is in the sealed `campus.`
    group and included in Reset Campus progress before adding more state.
    *Settled by:* a code audit and a test that each new key is sealed and reset.
    *Privacy:* this question is the constraint itself.

---

## Sources left out

- Dunlosky, J., & Rawson, K. A. (2012). Overconfidence produces underachievement. *Learning and Instruction*, 22(4),
  271–280. doi:10.1016/j.learninstruc.2011.08.003. DOI and metadata confirmed; the abstract couldn't be retrieved. Left out.
- Rawson, K. A., & Dunlosky, J. (2007). Improving students' self-evaluation of learning for key concepts in textbook
  materials. *European Journal of Cognitive Psychology*, 19, 559–579. DOI not confirmed, abstract not retrieved. Left out
  (Lipko et al. 2009 covers the same question in middle-school students).
- Doignon, J.-P., & Falmagne, J.-C. (1985). Spaces for the assessment of knowledge. *International Journal of Man-Machine
  Studies*. doi:10.1016/S0020-7373(85)80031-6. Abstract not retrievable. Left out; knowledge-space theory is covered through
  the ALEKS meta-analysis.
- Danielson et al. (2024), a refutation-text meta-analysis named in search results. Not checked. Left out.
