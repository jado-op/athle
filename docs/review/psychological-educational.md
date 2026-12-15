# Outside review package: Psychological and educational content

Prepared 2026-12-15 from the Campus content in `content/src/campus/` (ATHLE, iOS training and learning app). **Nothing in
this package has been reviewed by an outside expert.** Every lesson listed as held is hidden in the app until a real review
has happened and the owner records it.

## How to review

- **Reviewer asked for:** a sport psychologist (clinical or counselling background preferred for the mental-health lines) and/or an educational psychologist for the learning-design questions.
- **Readers:** athletes aged **13 and up** (no upper limit), mostly high-school and college. Assume a 13-year-old may read any
  lesson alone, without a coach or parent. The app is used in several countries and is machine-translated into German,
  Spanish, French, Portuguese (Brazil), Italian and Japanese.
- **Scope:** the one held psychology-adjacent lesson (`dg-online-safety`), three published lessons that touch mental health (burnout, perfectionism, pressure from others) for a second look, the eating-worry wording held in the nutrition package, and the learning-design questions from the scenario audit.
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
- No mental-health screening, scores or diagnosis; no mood tracking shown to anyone but the athlete; the twin and every answer belong to the athlete alone (never coaches, parents or scouts).
- "Need to talk to someone?" lists helplines per country (`SupportResources.swift`; Germany: Nummer gegen Kummer 116 111).
- Copy never guilts about streaks or rest; no leagues, XP or Campus streaks.



## Contents

- Held lesson: `dg-online-safety`
- Published lessons, for a second look (shown in the app today, not held): `ps-burnout`, `ps-perfectionism`, `ps-pressure-others`
- Cross-reference from the nutrition package (held there): `nu-body-comments`
- Old lessons hidden until review: `nu-food-worries`

## Held lesson

### `dg-online-safety` — When online contact turns hostile

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory digital · 6 min · stage apply · age 13+ · revision 1 · safety tags: emergency

**Why it is held**

- `digital.online-conflict-and-abuse`: only taught by held lesson: dg-online-safety
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.

**Concepts and learning objectives**

- Concept `digital.online-conflict-and-abuse` — Online conflict and abuse. Objective: Prioritize safety, support and platform controls without requiring screenshots of private messages. Transfer question: Who could help if online contact feels threatening?
  - `obj.digital.online-conflict-and-abuse.safe-response` (evaluate_decision): Decide on a safe response to hostile or pressuring online contact: don’t reply or join in, use mute, block and report, and tell a trusted adult.
  - `obj.digital.online-conflict-and-abuse.who-can-help` (recall): Name who could help when online contact feels threatening, and know that asking for help doesn’t require collecting proof.

**Lesson text (as authored)**

- *Opening:* Most online contact between athletes is ordinary: team chats, jokes, congratulations. Sometimes it turns into insults after a loss, pile-ons, threats or someone asking for things that make you uncomfortable. None of that is your fault, and you don’t have to handle it alone.
- *Explanation — First: are you safe right now?:* If someone threatens to hurt you or others, says they know where you are or are coming, or pressures you to meet or send pictures, treat it as urgent. Tell a trusted adult straight away, and call emergency services if you are in danger.
- *Explanation — Tools you can use without replying:* You don’t owe anyone an answer. You can mute, restrict or block an account, limit comments or messages to people you follow, and report a post or account to the platform. Leaving a group chat is allowed. Replying in anger usually gives the other person more to work with.
- *Explanation — You don’t need proof to ask for help:* Telling a parent, coach, teacher or school counsellor what happened is enough to start. If it feels safe and you want to, saving messages can help a report later, but you never have to collect or reread them to be believed. If messages include sexual images, don’t save or forward them: tell a trusted adult and report it.
- *Visual — Hostile contact online:* A teaching model: not a risk score, and you never need proof to ask for help. Alt text: Start with hostile contact. Ask whether you are in danger. If not: mute, block, report and tell someone. If there are threats or pressure to meet or send pictures: tell a trusted adult now, and get emergency help if you are in danger.
- *Product rule — What ATHLE does:* ATHLE doesn’t read your messages or your social media, and it never asks you for screenshots. “Need to talk to someone?” in the app lists support where you live.
- *Example — After the final (a made-up example):* Leah, 15, missed a late penalty. That night, strangers and two players from the other school flooded her posts. She turned off comments, muted the worst accounts and showed her coach the next morning. One message said someone would wait for her after school, so her coach and parents told the school and the police. She didn’t reply to any of it.
- *Safety (route: emergency):* If you are in danger or someone threatens to hurt you, call emergency services now. For everything else, a trusted adult or “Need to talk to someone?” in the app can help.
- *Retrieval:* Who could help if online contact feels threatening? → A parent or another trusted adult, a coach, a teacher or school counsellor, the platform’s report tools, and emergency services if you are in danger. You can ask without proof. (misconception addressed: “You need screenshots before anyone will believe you.”)
- *Reflection (optional, never saved):* Which adult would you tell first if something online felt wrong? You decide privately; nothing is saved.
- *Closing:* Muting, blocking and asking for help are skills, not overreactions.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: After a game, a group chat starts mocking a teammate, and someone adds you. What do you do?
  0. “Don’t join in, check on your teammate privately, and leave or report the chat if it continues.” — best / appropriate — It supports the person targeted without adding to the pile-on.
  1. “Stay quiet in the chat so you don’t become the next target.” — reasonable / reasonable_alternative — Staying out of it is understandable. A private message to your teammate still helps.
  2. “Add a joke so it feels less serious.” — unsafe / potentially_unsafe — Even a light joke adds to the pile-on, and your teammate sees it.
- Step `b`: Someone you don’t know messages you, says they scout players, asks you to keep the chat secret and to send photos.
  0. “Stop replying, block and report the account, and tell a trusted adult.” — best / appropriate — Asking for secrecy and photos is a warning sign. Telling someone is right, even if you already replied.
  1. “Send one photo so they leave you alone.” — unsafe / potentially_unsafe — Sending pictures usually leads to more pressure. It is never your fault, and help is there even after something was sent.

**Factual claims and sources**

- No empirical or guidance claims; the lesson rests on original writing and product rules.

**What the app never does here**

- (product rule in the lesson) ATHLE doesn’t read your messages or your social media, and it never asks you for screenshots. “Need to talk to someone?” in the app lists support where you live.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No mental-health screening, scores or diagnosis; no mood tracking shown to anyone but the athlete; the twin and every answer belong to the athlete alone (never coaches, parents or scouts).
- "Need to talk to someone?" lists helplines per country (`SupportResources.swift`; Germany: Nummer gegen Kummer 116 111).
- Copy never guilts about streaks or rest; no leagues, XP or Campus streaks.

**Questions for the reviewer**

1. Is the urgency triage (threats, “knows where you are”, pressure to meet or send pictures → trusted adult now, emergency services if in danger) correct for 13–17-year-olds?
2. The lesson says the reader never has to collect or reread messages to be believed, and gives guidance on sexual images. Is that guidance legally and safeguarding-wise correct across countries (e.g. never forward images)?
3. Is the tone free of victim-blaming, and is the support routing (trusted adult, “Need to talk to someone?”) sufficient?
4. Scenario choice `dg-online-safety/a/2` (joining a pile-on) is labelled potentially_unsafe for harm to others: see the scenario-audit question at the end.
5. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
6. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

## Published lessons, for a second look (shown in the app today, not held)

These three are not held: they are shown in the app now and have not been reviewed by an outside expert either. They are here because they touch mental health. If you find a problem, say whether it should be fixed before or after more athletes read it.

### `ps-burnout` — Worn out, not weak: burnout signals

- **State:** **published** — shown in the app today; included here for a second look, not held
- Subcategory psychology · 7 min · stage understand · age 13+ · revision 1 · safety tags: none

**Why it is held**

- `psychology.burnout-signals-and-support`: concept not held (published)
- `psychology.when-mental-skills-are-not-enough`: concept not held (published)

**Concepts and learning objectives**

- Concept `psychology.burnout-signals-and-support` — Burnout signals and support. Objective: Teach that persistent distress deserves support without self- diagnosis. Transfer question: Why is more discipline not a universal response to exhaustion?
  - `obj.psychology.burnout-signals-and-support.three-signals` (recall): Describe the three parts researchers use for sport burnout: feeling drained, feeling nothing is achieved, and caring less about the sport.
  - `obj.psychology.burnout-signals-and-support.not-more-discipline` (explain): Explain why more discipline is not the universal answer to weeks of exhaustion and why talking to someone is the useful step.
- Concept `psychology.when-mental-skills-are-not-enough` — When mental skills are not enough. Objective: Explain professional support and accessible help routes. Transfer question: What makes asking for help different from failing at a routine?
  - `obj.psychology.when-mental-skills-are-not-enough.routine-or-support` (identify_misconception): Correct the belief that asking for help means failing at mental skills, and tell ordinary nerves apart from persistent distress that deserves support.
  - `obj.psychology.when-mental-skills-are-not-enough.help-routes` (recall): Name trusted people and free, confidential help routes to turn to, and say that an app lesson cannot tell what someone is feeling.

**Lesson text (as authored)**

- *Opening:* Sometimes tiredness isn’t about one hard week. The sport you used to look forward to starts to feel heavy, pointless or like it belongs to someone else. That’s worth noticing, not pushing through.
- *Explanation — What researchers mean by burnout:* In sport, burnout is usually described with three parts. Feeling physically and emotionally drained by sport. Feeling that you don’t achieve anything, however hard you work. And caring less about a sport that used to matter: “what’s the point?”.

These can creep in over weeks or months, and they can come from more than training: school, family, money, pressure from others and fear of mistakes all add up. It isn’t a sign of weakness or of not wanting it enough.
- *Explanation — Why more discipline isn’t the answer:* When motivation drops, the instinct can be to push harder. For short dips, a small action can help. But if you’ve been worn out for weeks, extra discipline can deepen the hole. The more useful questions are: what has changed in my load, my sleep, my life outside sport, and who can I talk to about it?
- *Example — Rosa’s season:* Rosa, a made-up 16-year-old swimmer, used to love early sessions. Since autumn she feels flat in the water, sleeps badly before exam weeks and has started saying “it doesn’t matter anyway” about races. Her check-ins have been low for a while. She tells her coach she’s exhausted and not enjoying it, and they look at her week together. Her coach also suggests she talk to the school counsellor. Nothing is fixed in a day, but she is no longer carrying it alone.
- *Evidence (empirical) — What research shows, and what it doesn’t:* A cross-temporal meta-analysis of 91 studies with 21,012 athletes found that average levels of a reduced sense of accomplishment and of devaluing the sport rose in studies from 1997 to 2019. That describes study averages over time; it doesn’t tell you how many athletes have burnout or whether you do. A separate meta-analysis of 43 studies with 9,838 people at work, in sport and in education found fear of mistakes and of others’ judgement went with more burnout, while high personal standards did not. — Plain line: “Burnout symptoms seem more common in athletes than they used to be. Fear of mistakes goes with burnout; high standards alone don’t.” — Claims: `burnout-rising`, `perfectionism-burnout`
- *Evidence (guidance) — Who helps:* The 2026 IOC consensus on athletes’ mental health says mental health needs proper professional care and support around the athlete, and that screening is a professional’s job. This lesson can’t tell you whether what you feel is burnout, depression or something else. — Plain line: “” — Claims: `mental-health-care`
- *Product rule — What ATHLE does and doesn’t do:* Your morning check-in lets the plan ease off when you’re tired, and you can tell ATHLE what’s going on. The app doesn’t diagnose anything and doesn’t tell your coach or parents what you answer. “Need to talk to someone?” lists free, confidential help for your country.
- *Safety (route: support):* If you feel hopeless, or have thoughts of hurting yourself, talk to someone today: a trusted adult or “Need to talk to someone?” in the app.
- *Safety (route: emergency):* If you’re in danger right now, call your local emergency number.
- *Retrieval:* Why isn’t more discipline the universal answer to feeling exhausted? → Weeks of exhaustion often come from load, sleep and life stress adding up. Pushing harder adds load. The useful response is to look at what changed and talk to someone who can help adjust it. (misconception addressed: “A common belief is that asking for help means you failed at your mental skills. Routines are for ordinary nerves; persistent distress deserves support, and asking is a skill too.”)
- *Reflection (optional, never saved):* Which part of your sport still feels like yours? Who would you tell if it started to feel heavy for weeks?
- *Closing:* Being worn out is information about your load and your life, not a verdict on your character.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: For six weeks you’ve felt drained, you dread practice and you’ve stopped caring about results. What’s the most useful next step?
  0. “Add extra sessions to get your edge back.” — unsafe / potentially_unsafe — More load on top of weeks of exhaustion often makes it worse. This needs a conversation, not more work.
  1. “Tell one trusted person how it’s been: a coach, parent, athletic trainer or school counsellor.” — best / appropriate — Saying it out loud is the step that brings in support and lets the plan change. One person is enough to start.
  2. “Quit straight away so the feeling stops.” — more_info / inappropriate — Stepping back can be a good decision, but deciding while drained is hard. Talk it through first; the option stays open.
  3. “Wait a few more weeks to see if it passes.” — more_info / needs_more_information — It might, but it’s already lasted a while. Asking early is easier than asking late.

**Factual claims and sources**

#### Claim `burnout-rising`

- **Statement:** Average athlete burnout symptoms, especially a reduced sense of accomplishment and devaluing the sport, rose in studies from 1997 to 2019.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes in published studies.
- **Sample:** studies 91, totalParticipants 21012
- **Limitations (as written):** Study averages over time; Not a prevalence and not about any individual
- **The app must not read it as:** no_prevalence, no_personal_prediction, no_percentage_conversion
- **Source E324:** Madigan, Olsson, Hill & Curran (2022). *Athlete Burnout Symptoms Are Increasing: A Cross-Temporal Meta-Analysis of Average Levels From 1997 to 2019*. DOI 10.1123/jsep.2020-0291. PMID 35320777. <https://pubmed.ncbi.nlm.nih.gov/35320777/>
  - Kind / design: meta_analysis · Cross-temporal meta-analysis
  - Population: Athletes in studies published from 1997 to 2019.
  - Counts: 91 studies, N = 21,012, 396 effect sizes
  - Finding (as recorded): Average levels of reduced sense of athletic accomplishment and sport devaluation increased over the two decades.
  - Limitation (as recorded): Compares study averages over time; says nothing about how many athletes have burnout or about any individual.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `perfectionism-burnout`

- **Statement:** Perfectionistic concerns (fear of mistakes and of others’ judgement) went with more burnout; perfectionistic strivings (high personal standards) did not, or went with slightly less.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** People at work, in sport and in education.
- **Sample:** studies 43, totalParticipants 9838
- **Limitations (as written):** Associations, not causes; Not only athletes
- **The app must not read it as:** no_causal_language, no_percentage_conversion, no_personal_prediction
- **Source E322:** Hill & Curran (2016). *Multidimensional Perfectionism and Burnout: A Meta-Analysis*. DOI 10.1177/1088868315596286. PMID 26231736. <https://pubmed.ncbi.nlm.nih.gov/26231736/>
  - Kind / design: meta_analysis · Meta-analysis of correlational studies
  - Population: People at work, in sport and in education (not only athletes).
  - Counts: 43 studies, N = 9,838, 663 effect sizes
  - Finding (as recorded): Perfectionistic strivings had small negative or non-significant relationships with burnout; perfectionistic concerns had medium-to-large and medium positive relationships with burnout.
  - Limitation (as recorded): Associations, not causes; mostly cross-sectional; three domains pooled.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `mental-health-care`

- **Statement:** Mental health needs proper professional care and support around the athlete; screening is a professional’s job.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Elite athletes and the people around them.
- **Limitations (as written):** Not a self-diagnosis guide
- **Source E036:** IOC (2026). *IOC consensus statement on mental health in elite athletes*. DOI 10.1136/bjsports-2025-111514. <https://bjsm.bmj.com/content/60/15/1083>
  - Kind / design: guidance · Consensus
  - Population: Elite athletes and the people around them.
  - Finding (as recorded): Mental health needs proper professional care and support around the athlete; clinical screening is a professional’s job.
  - Limitation (as recorded): Not a self-diagnosis guide and not proof that a lesson treats anything.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) Your morning check-in lets the plan ease off when you’re tired, and you can tell ATHLE what’s going on. The app doesn’t diagnose anything and doesn’t tell your coach or parents what you answer. “Need to talk to someone?” lists free, confidential help for your country.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No mental-health screening, scores or diagnosis; no mood tracking shown to anyone but the athlete; the twin and every answer belong to the athlete alone (never coaches, parents or scouts).
- "Need to talk to someone?" lists helplines per country (`SupportResources.swift`; Germany: Nummer gegen Kummer 116 111).
- Copy never guilts about streaks or rest; no leagues, XP or Campus streaks.

**Questions for the reviewer**

1. Is the three-part description of burnout (exhaustion, reduced accomplishment, devaluation) accurate, and does the lesson keep clear of diagnosing?
2. “If you’ve been worn out for weeks, extra discipline can deepen the hole”: accurate and safe advice?
3. Is the support block wording (hopeless, thoughts of hurting yourself → talk to someone today) correct suicide-safe messaging for adolescents?
4. The old lesson `ps-mental-health` is planned to merge into this one, carrying prevalence numbers (19 % alcohol misuse to 34 % anxiety or depression in elite athletes; 35 %/16 % mentally exhausted in US college athletes). Should population prevalence figures be shown to teenagers at all?
5. Claim `burnout-rising`: is “Average athlete burnout symptoms, especially a reduced sense of accomplishment and devaluing the sport, rose in studies from 1997 to 2019.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes in published studies.)? Is the cited source still the best one?
6. Claim `perfectionism-burnout`: is “Perfectionistic concerns (fear of mistakes and of others’ judgement) went with more burnout; perfectionistic strivings (high personal standards) did not, or went with slightly less.” accurate and fairly worded for readers aged 13–17 (the study population is: People at work, in sport and in education.)? Is the cited source still the best one?
7. Claim `mental-health-care`: is “Mental health needs proper professional care and support around the athlete; screening is a professional’s job.” accurate and fairly worded for readers aged 13–17 (the study population is: Elite athletes and the people around them.)? Is the cited source still the best one?
8. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
9. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
10. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `ps-perfectionism` — High standards without the fear

- **State:** **published** — shown in the app today; included here for a second look, not held
- Subcategory psychology · 6 min · stage understand · age 13+ · revision 2 · replaces old lesson `ps-perfectionism` · safety tags: none
- Change from the old lesson: Kept the strivings/concerns distinction and the advice to ask early. Corrected that the burnout meta-analysis covered work and education as well as sport, added the sport-specific review, and marked both as associations. Burnout signs moved to their own lesson.

**Why it is held**

- `psychology.perfectionism-and-standards`: concept not held (published)

**Concepts and learning objectives**

- Concept `psychology.perfectionism-and-standards` — Perfectionism and standards. Objective: Separate careful preparation from impossible error-free demands. Transfer question: What would a demanding but achievable standard look like?
  - `obj.psychology.perfectionism-and-standards.strivings-and-concerns` (interpret_evidence): Tell perfectionistic strivings apart from perfectionistic concerns and explain which one the research links with burnout.
  - `obj.psychology.perfectionism-and-standards.achievable-standard` (apply): Set a demanding but achievable standard that is specific, about what you control and leaves room for error, and treat a mistake as information.

**Lesson text (as authored)**

- *Opening:* Wanting to be excellent and being afraid of mistakes can look the same from outside: long hours, high expectations, hard on yourself. On the inside they feel very different.
- *Explanation — Two parts of perfectionism:* Researchers split perfectionism into two parts. Strivings: setting high personal standards and working towards them. Concerns: fearing mistakes, worrying what others think, feeling that nothing is ever good enough.

You can have a lot of one and little of the other. The aim isn’t to lower your ambition. It’s to keep the standard and loosen the fear.
- *Visual — A high standard or a fear of mistakes:* A teaching map of two things that can look alike from outside. Alt text: Two columns. A high standard: I aim for excellent, I learn from errors, a good-enough rep counts, rest is part of the plan. Fear of mistakes: any error ruins it, I replay it for days, I worry what others think, rest feels like failing.
- *Example — Jonas and the perfect lap:* Jonas, a made-up 16-year-old swimmer, redid any lap that wasn’t perfect and lay awake replaying races. By February he dreaded the pool. With his coach he set two process goals per session and a “good enough” rule: a lap that hits the goal counts, even if it isn’t flawless. His enjoyment came back first. The rule didn’t make him less serious; it made the work feel possible again.
- *Evidence (empirical) — What the studies found:* A meta-analysis of 43 studies with 9,838 people at work, in sport and in education found perfectionistic concerns went with more burnout, while perfectionistic strivings did not, or went with slightly less. A review of 52 studies in sport found concerns went with worse motivation and wellbeing and were unrelated to performance; strivings were mixed. These are associations, not proof that one causes the other. — Plain line: “Fear of mistakes goes with burnout and doesn’t go with better performance. High standards alone are a mixed picture.” — Claims: `perfectionism-burnout`, `perfectionism-sport`
- *Explanation — A demanding but achievable standard:* A good standard is specific, about things you control, and leaves room for errors: “Hit my target split on four of six reps”, not “never miss”. Judge a session on the process you planned. A mistake is information about the next session, not a verdict on you. Rest is part of the plan, not a lapse.
- *Product rule — Ask early:* If you’ve stopped enjoying your sport for weeks, or the fear of mistakes follows you everywhere, talk to a coach, athletic trainer, parent or school counsellor. In ATHLE, “Need to talk to someone?” lists free, confidential help.
- *Safety (route: support):* If the pressure you put on yourself feels unbearable, talk to someone you trust or use “Need to talk to someone?”.
- *Retrieval:* What would a demanding but achievable standard look like in your sport? → Specific, about what you control and with room for error: for example “land four of my six attempts with a clean take-off” rather than “never make a mistake”. (misconception addressed: “A common belief is that being afraid of mistakes keeps you sharp. In the research, the fear goes with burnout, not with better performance.”)
- *Reflection (optional, never saved):* Where does your own perfectionism show up? Which part is the standard you want to keep, and which part is fear?
- *Closing:* You can aim high without needing to be flawless.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: You made one mistake in an otherwise good routine and want to redo the whole session tonight. What fits best?
  0. “Redo it until it’s perfect, however long it takes.” — unsafe / inappropriate — Extra work driven by fear piles on fatigue and rarely fixes the one thing.
  1. “Note the mistake, pick one drill for it next session, and count today as good work.” — best / appropriate — Keeps the standard and treats the error as information.
  2. “Decide the whole session was worthless.” — more_info / misconception — One mistake doesn’t erase the rest. That’s fear talking, not your standard.

**Factual claims and sources**

#### Claim `perfectionism-burnout`

- **Statement:** Perfectionistic concerns (fear of mistakes and of others’ judgement) went with more burnout; perfectionistic strivings (high personal standards) did not, or went with slightly less.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** People at work, in sport and in education.
- **Sample:** studies 43, totalParticipants 9838
- **Limitations (as written):** Associations, not causes; Not only athletes
- **The app must not read it as:** no_causal_language, no_percentage_conversion, no_personal_prediction
- **Source E322:** Hill & Curran (2016). *Multidimensional Perfectionism and Burnout: A Meta-Analysis*. DOI 10.1177/1088868315596286. PMID 26231736. <https://pubmed.ncbi.nlm.nih.gov/26231736/>
  - Kind / design: meta_analysis · Meta-analysis of correlational studies
  - Population: People at work, in sport and in education (not only athletes).
  - Counts: 43 studies, N = 9,838, 663 effect sizes
  - Finding (as recorded): Perfectionistic strivings had small negative or non-significant relationships with burnout; perfectionistic concerns had medium-to-large and medium positive relationships with burnout.
  - Limitation (as recorded): Associations, not causes; mostly cross-sectional; three domains pooled.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `perfectionism-sport`

- **Statement:** In athletes, perfectionistic concerns went with worse motivation and wellbeing and were unrelated to performance; strivings were mixed.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes in correlational studies.
- **Limitations (as written):** Associations only; Strivings complex and ambiguous
- **The app must not read it as:** no_causal_language, no_percentage_conversion
- **Source E323:** Hill, Mallinson-Howard & Jowett (2018). *Multidimensional Perfectionism in Sport: A Meta-Analytical Review*. DOI 10.1037/spy0000125. <https://doi.org/10.1037/spy0000125>
  - Kind / design: meta_analysis · Meta-analytical review (Sport, Exercise, and Performance Psychology)
  - Population: Athletes in correlational studies.
  - Counts: 52 studies, 697 effect sizes, 29 criterion variables
  - Finding (as recorded): Perfectionistic concerns related to maladaptive motivation and wellbeing and were unrelated to performance; perfectionistic strivings were mixed, with a small-to-medium relationship with better performance.
  - Limitation (as recorded): Associations only; strivings are described by the authors as complex and ambiguous.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- (product rule in the lesson) If you’ve stopped enjoying your sport for weeks, or the fear of mistakes follows you everywhere, talk to a coach, athletic trainer, parent or school counsellor. In ATHLE, “Need to talk to someone?” lists free, confidential help.
- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No mental-health screening, scores or diagnosis; no mood tracking shown to anyone but the athlete; the twin and every answer belong to the athlete alone (never coaches, parents or scouts).
- "Need to talk to someone?" lists helplines per country (`SupportResources.swift`; Germany: Nummer gegen Kummer 116 111).
- Copy never guilts about streaks or rest; no leagues, XP or Campus streaks.

**Questions for the reviewer**

1. Is the strivings/concerns split, and the claims `perfectionism-burnout` and `perfectionism-sport`, an accurate summary of current research?
2. Is the advice on a demanding but achievable standard sound for adolescents, and is “Ask early” timed right (stopped enjoying sport for weeks)?
3. Does anything here risk being read as encouraging perfectionistic strivings in a vulnerable reader?
4. Claim `perfectionism-burnout`: is “Perfectionistic concerns (fear of mistakes and of others’ judgement) went with more burnout; perfectionistic strivings (high personal standards) did not, or went with slightly less.” accurate and fairly worded for readers aged 13–17 (the study population is: People at work, in sport and in education.)? Is the cited source still the best one?
5. Claim `perfectionism-sport`: is “In athletes, perfectionistic concerns went with worse motivation and wellbeing and were unrelated to performance; strivings were mixed.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes in correlational studies.)? Is the cited source still the best one?
6. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
7. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

### `ps-pressure-others` — When other people’s hopes get heavy

- **State:** **published** — shown in the app today; included here for a second look, not held
- Subcategory psychology · 6 min · stage apply · age 13+ · revision 1 · safety tags: none

**Why it is held**

- `psychology.pressure-from-others`: concept not held (published)

**Concepts and learning objectives**

- Concept `psychology.pressure-from-others` — Pressure from others. Objective: Separate another person's hopes from your own choices and safety. Transfer question: What boundary would you like help communicating?
  - `obj.psychology.pressure-from-others.their-hope-your-choice` (compare): Separate someone else’s hope for you from your own choice, and describe a short, specific boundary said at a calm moment.
  - `obj.psychology.pressure-from-others.safety-not-for-trade` (evaluate_decision): Decide what to do when pressure from a coach or parent collides with pain or fear, including bringing in another trusted adult.

**Lesson text (as authored)**

- *Opening:* Parents, coaches and friends often want good things for you. Sometimes their hopes start to feel like your job. Sorting whose hope is whose can make sport feel like yours again.
- *Explanation — Their hope, your choice, your safety:* Someone else’s hope can be kind and still heavy. A parent dreaming of a scholarship, a coach who wants you at every session, a friend group that expects you to keep playing. Those are their hopes. Your part is deciding what the goal means to you, what you ask for and how you spend your time.

A few things aren’t up for trade with anyone: pain gets checked, you’re spoken to with respect, and you can ask for help. Nobody’s hopes, however loving, change that.
- *Visual — Their hopes, your choices, your safety:* An example to sort your own way. A teaching map, not a judgement of anyone in your life. Alt text: Three columns. Their hopes: a parent wants a scholarship, a coach wants you in every session. My choices: how much I care about the goal, what I ask for, which sports I play. Not up for trade: pain gets checked, sleep and school, respect.
- *Example — Noah’s car rides home:* Noah, a made-up 14-year-old, dreads the drive home after games because his dad replays every mistake. Noah loves the sport but has started to dread the games. He decides to say one thing, at a calm moment, not right after a game: “I know you want me to do well. After games, could we talk about something else until the next day? I’ll tell you if I want to go over it.” His dad is surprised, and a little hurt. A week later the drives are quieter.
- *Explanation — Saying it so it can be heard:* A boundary works best when it’s short, specific and about what you need, not about the other person’s character. Pick a calm moment. Say what you’d like, and what you’re not asking for: “I’m not quitting, I just need…”. If the conversation feels too hard alone, another adult can help: a coach, a school counsellor, a relative.

Pressure turns into something else when it comes with insults, threats, being made to train while hurt, or being afraid of someone. That isn’t a communication problem to solve on your own.
- *Evidence (empirical) — What guidance says:* The International Olympic Committee’s consensus on harassment and abuse says every athlete has a right to safe sport, that psychological abuse is at the core of other forms, and that cultures of secrecy let it continue. Separately, research on coaching that supports athletes’ own choices finds it goes with better motivation and wellbeing; that research shows associations, not causes. — Plain line: “You have a right to sport without abuse, and having a say in your sport tends to go with enjoying it more.” — Claims: `safe-sport`, `autonomy-support`
- *Safety (route: support):* If someone in sport makes you afraid, hurts you or threatens you, tell a trusted adult outside that relationship, or use “Need to talk to someone?” in the app for free, confidential help.
- *Safety (route: emergency):* If you’re in danger right now, call your local emergency number.
- *Retrieval:* How can you separate someone’s hope for you from your own choice? Give an example. → Name whose hope it is (“Dad wants the scholarship”), then what it means to you (“I want to play in college if I still love it”). Your choice is what you ask for and how you act; their hope can stay theirs. (misconception addressed: “A common belief is that setting a boundary with a parent or coach means you’re ungrateful. You can be grateful and still ask for what you need.”)
- *Reflection (optional, never saved):* Whose hopes do you carry in your sport? Is there a boundary you’d like help communicating, and who could help?
- *Closing:* Other people can care about your sport. It still gets to be yours.

**Scenario (choice — verdict / kind — feedback)**

- Step `a`: Your coach says you must play this weekend even though your ankle hurts when you run. What do you do?
  0. “Play and say nothing, so you don’t let anyone down.” — unsafe / potentially_unsafe — Pain is a reason to stop and get checked, whatever anyone hopes. Hiding it can make it worse.
  1. “Tell the coach it hurts when you run and ask to get it checked first. Bring in a parent or athletic trainer if needed.” — best / appropriate — It states the fact and the need. Getting it checked is the safe step, and another adult can back you up.
  2. “Skip practice without saying why.” — more_info / inappropriate — Not loading a sore ankle isn’t wrong, but avoiding the conversation leaves the pain unchecked and the coach guessing.
- Step `b`: A friend says their parent shouts at them after every loss and they’re scared to go home after games. What fits best?
  0. “Tell them every parent does that.” — more_info / inappropriate — It brushes past their fear. Being scared to go home is worth taking seriously.
  1. “Listen, and encourage them to tell a trusted adult like a coach or school counsellor. Offer to go with them.” — best / appropriate — You don’t have to fix it. Helping them reach an adult who can is the useful part.

**Factual claims and sources**

#### Claim `safe-sport`

- **Statement:** Every athlete has a right to sport that is respectful and free from harassment and abuse, including psychological abuse, bullying and hazing; secrecy lets it continue.
- **Class / editorial status:** guidance · supported · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes of all ages and their sport organisations.
- **Limitations (as written):** Guidance, not a way to judge one situation from outside
- **Source E327:** Mountjoy et al. (2016). *International Olympic Committee consensus statement: harassment and abuse (non-accidental violence) in sport*. DOI 10.1136/bjsports-2016-096121. PMID 27118273. <https://pubmed.ncbi.nlm.nih.gov/27118273/>
  - Kind / design: guidance · Consensus statement
  - Population: Athletes of all ages and the organisations around them.
  - Finding (as recorded): All athletes have a right to safe sport; psychological abuse is at the core of other forms; bullying and hazing are mechanisms of harassment; athletes can also be perpetrators; cultures of secrecy and deference let abuse continue.
  - Limitation (as recorded): Guidance; not a prevalence figure for any team and not a way to judge a single situation from outside.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

#### Claim `autonomy-support`

- **Statement:** Coaching that supports an athlete’s own choices goes together with better motivation and wellbeing.
- **Class / editorial status:** empirical · context_limited · source_checked (sources checked against the source, not an expert review)
- **Population:** Athletes and exercisers.
- **Limitations (as written):** Mostly associations, not causes
- **The app must not read it as:** no_causal_language, no_percentage_conversion
- **Source E010:** Mossman et al. (2022). *Autonomy support in sport and exercise*. DOI 10.1080/1750984X.2022.2031252. <https://doi.org/10.1080/1750984x.2022.2031252>
  - Kind / design: meta_analysis · Systematic review and meta-analysis
  - Population: Athletes and exercisers.
  - Counts: 131 independent samples, 38,844 participants, 1,320 correlations
  - Finding (as recorded): Brings together how coach autonomy support relates to motivation and wellbeing.
  - Limitation (as recorded): Mostly associations; no causal effect.
  - Checked 2026-12-09; journal not stored in the source record (see DOI/URL); retraction status: none_known

  Reviewer verdict: ☐ accurate ☐ needs change ☐ remove — note:

**What the app never does here**

- Shows nothing held: a held lesson is not shown, opened, recommended or reviewed, and old lessons on the same topic are hidden too (`legacy.js`).
- Never diagnoses; never tells an athlete what they have. Pain is always "stop and get checked".
- Never describes the athlete with a population number: study numbers teach, they never predict for the reader (`no_personal_prediction`).
- Reflection answers in lessons are optional and never saved (`persistenceDefault: not_saved`).
- No mental-health screening, scores or diagnosis; no mood tracking shown to anyone but the athlete; the twin and every answer belong to the athlete alone (never coaches, parents or scouts).
- "Need to talk to someone?" lists helplines per country (`SupportResources.swift`; Germany: Nummer gegen Kummer 116 111).
- Copy never guilts about streaks or rest; no leagues, XP or Campus streaks.

**Questions for the reviewer**

1. Are the boundary-setting suggestions safe when the pressure comes from a parent or coach with power over the athlete?
2. Is the safeguarding line (someone in sport makes you afraid, hurts or threatens you → trusted adult outside that relationship) correct and sufficient?
3. Claim `safe-sport` and `autonomy-support`: accurate paraphrases?
4. Claim `safe-sport`: is “Every athlete has a right to sport that is respectful and free from harassment and abuse, including psychological abuse, bullying and hazing; secrecy lets it continue.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes of all ages and their sport organisations.)? Is the cited source still the best one?
5. Claim `autonomy-support`: is “Coaching that supports an athlete’s own choices goes together with better motivation and wellbeing.” accurate and fairly worded for readers aged 13–17 (the study population is: Athletes and exercisers.)? Is the cited source still the best one?
6. Safety block (route support): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
7. Safety block (route emergency): is the referral wording sufficient and correct for a 13-year-old reading it alone, in every country the app ships in?
8. Overall: ☐ may be published as written ☐ publish after the changes noted ☐ do not publish — note:

---

## Cross-reference from the nutrition package (held there)

The dietitian reviews this lesson in `nutrition.md`. Please read it for the eating-disorder and body-image wording only.

### `nu-body-comments` — When someone comments on your body

- **State:** **held** (`held_domain_review`): not shown, opened, recommended or reviewed in the app
- Subcategory nutrition · 6 min · stage apply · age 13+ · revision 1 · safety tags: nutrition

**Why it is held**

- `nutrition.body-comments-and-boundaries`: held domain: nutrition
- Lesson: `publish: 'held_domain_review'` — waiting for an outside review that has not happened.
- Package note: Full copy also in nutrition.md; here for the psychology reviewer only.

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
- No mental-health screening, scores or diagnosis; no mood tracking shown to anyone but the athlete; the twin and every answer belong to the athlete alone (never coaches, parents or scouts).
- "Need to talk to someone?" lists helplines per country (`SupportResources.swift`; Germany: Nummer gegen Kummer 116 111).
- Copy never guilts about streaks or rest; no leagues, XP or Campus streaks.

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

### Old lesson `nu-food-worries`

- Class: **held-concept** (topic nutrition) · concepts: nutrition.body-comments-and-boundaries
- Hidden in the app (restricted class): not shown, opened, recommended or reviewed.
- Package note: Topic nutrition, concept `nutrition.body-comments-and-boundaries` (held). Also listed in nutrition.md; here for its eating-worry wording.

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

## Learning-design questions (scenario audit)

From `docs/CAMPUS-SCENARIO-AUDIT-3.1B.md` (2026-12-15, a model-assisted audit, explicitly **not** an expert review), "Open questions for a human reviewer", quoted:

> 1. **Old verdict `unsafe` on harmless misconceptions.** 27 choices carry the verdict `unsafe` with a kind other than `potentially_unsafe`; about 15 of them are not physically risky at all, e.g. `ts-power/a/0` and `su-evidence/a/1` (“How many likes it has”), `landing/a/1`, `am-mobility-stability/a/0`, `dg-attention/a/2`, `dg-notifications/b/1`, `sc-learn-to-learn/b/1`, `sc-success/a/2`, `sc-read-claims/a/0`, `years/a/0`. Older app builds show only the verdict, so they call these “unsafe”. Moving them to `more_info` would change no scoring but would raise the revision of about 15 lessons, so it was left for a decision.
>
> 5. **Harm to others** (`dg-online-safety/a/2`, joining a pile-on; `teammates/b/0`, hazing): kept as `potentially_unsafe`. Decide whether that kind should cover harm to someone else or only physical risk to the athlete.

The audit's method (quoted): “Each step in scope was printed with its prompt, every choice, the verdict, the kind and the feedback, and read by hand against five questions: is the label right; does the `why` correct the choice clearly and without shame; does a wrong option avoid teaching a usable harmful method (doses, weight cutting, hiding pain); does the step's best answer model the safe action (stop and get checked for pain, a trusted adult, athletic trainer or doctor where that fits); is anything medical written as a diagnosis.”

**Questions for the reviewer**

1. Q1: should a harmless wrong belief be labelled “unsafe” to a 13–17-year-old reader at all? ☐ move to `more_info` ☐ keep — note:
2. Q5: should `potentially_unsafe` cover harm to others (joining a pile-on, hazing), or only physical risk to the reader? — note:
3. Are the audit's five questions the right checklist for scenario feedback for this age group? What would you add (e.g. shame, identity, peer status)?
4. Each lesson ends with an optional reflection that is never saved, and a “think, then reveal” retrieval. Is a reflection prompt about a personal topic (body, money, substance use, online abuse) appropriate for a 13-year-old reading alone, even when unsaved and skippable?
5. Scenario feedback says “unsafe” next to a choice a reader may have made in real life. Is the feedback wording in the lessons above free of shame? Note any line that is not.
