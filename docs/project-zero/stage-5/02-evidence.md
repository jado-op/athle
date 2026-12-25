# Stage 5 · Evidence

Content of this branch, 25 December 2026: 122 modern lessons, 91 visible, 141 scored questions. *Computed* = by script from the content. *Read* = from the code. *Simulated* = the app's review rules replayed in a script with a made-up athlete who answers everything right.

## Findings

| ID | What happens today | Why it matters | Severity | Fix, and alternative | How to check |
|---|---|---|---|---|---|
| K-1 | **The longest answer is best in 128 of 141 questions** (de 127, es 127, fr 123, pt 125, it 126, ja 127). In 91 it is at least half as long again. *Computed* | A right answer shows nothing about understanding | **high** | Rewrite the answers. Cheaper: shorten the best ones first, which removes one giveaway, not the others | [Script](../experiments/campus-questions/measure.mjs), then in the build |
| K-2 | **The same questions return.** 42 lessons have one scored question, 48 two, 1 three. Three lessons a week with daily review: 233 of 307 are repeats after 16 weeks. *Simulated* | Remembering the question isn't remembering the idea | **high** | Different jobs per idea | Same replay |
| K-3 | **The order of the answers is mixed once and then stays the same** (`stableOrder(seed: prompt)`, `CampusView.swift:1131`). *Read* | "The second one" is enough | medium | New order each time | Two reviews of one question |
| K-4 | **In the lesson the best option is listed first in 87 of 141.** That page doesn't mix them (`CRScenarioView`). *Computed, read* | Tapping the first is usually right | medium | Mix there too | Open five lessons |
| K-5 | **Overdue reviews grow without an end.** Seven lessons and three review days a week: 84 waiting after 16 weeks. *Simulated* | The day it falls due means nothing any more | medium | Ask what is most useful today, let the rest go | Same replay |
| K-6 | **After a mistake, review explains the best answer, not the one picked**, although a reason for each is written (`CampusPack.swift:1014`). *Read* | The misunderstanding itself isn't addressed | medium | Show both. The texts exist in all languages | Answer one wrongly |
| K-7 | **Today's situation can suggest 21 of 91 lessons.** *Read* | The link between training and learning is thin | medium | One or two situations per idea. Never after pain | Count again |
| K-8 | **Reading aloud** uses the phone's voice even when ATHLE runs in another language, and headings such as "What research says" stay English (`CampusToday.swift:153`). *Read* | Hard to follow for people who rely on listening | medium | Pick the voice by the app's language, translate the headings | Phone in English, app in German |
| K-9 | **156 transfer prompts have no answer to compare with.** *Computed, sampled* | They look like a reserve and aren't | low | Use as optional thoughts | – |
| K-10 | **A finished review shows a percentage, "Right first time", a time, and "Lesson complete. One more thing you know."** (`CampusView.swift:1323`). *Read* | A grade and a claim of knowledge, both against our own rules, and after K-1 without meaning | medium | "Review done. You'll see these ideas again." No number | Finish a review |

Known before and still open: a reset undone by a second phone ([#24](https://github.com/jado-op/athle/issues/24)), two phones overwriting each other ([#25](https://github.com/jado-op/athle/issues/25)), deleted "updated" marks. See [the 3.2B assessment](../../CAMPUS-3.2B-ASSESSMENT.md).

**What we concluded before and now correct.** The assessment of 21 December said 14 of 245 aims have two scored questions and that more questions are needed. That stands. It didn't notice that the existing ones can be answered without the lesson. The order therefore changes: **questions, then storing.**

## Ten claims, drawn at random

| Claim in Campus | Source | Result |
|---|---|---|
| Repeated sprints, 10 m: 1.01 (0.52 to 1.50), 8 studies, 193 athletes, no clear change in aerobic performance | PubMed, [DOI](https://doi.org/10.7717/peerj.21074) | matches |
| 11 basketball players slept 110.9 minutes longer | PubMed, [DOI](https://doi.org/10.5665/SLEEP.1132) | matches. The study also reports faster sprints and better shooting. We leave that out and say why |
| Self-talk 0.48, 32 studies, 62 effects | PubMed, [DOI](https://doi.org/10.1177/1745691611413136) | matches |
| Nordic exercise 0.49 (0.32 to 0.74), trials only 0.52, 8,459 athletes | PubMed, [DOI](https://doi.org/10.1136/bjsports-2018-100045) | matches |
| Notifications disturb about as much as using the phone | PubMed, [DOI](https://doi.org/10.1037/xhp0000100) | matches |
| Choosing one's own practice: 0.44, corrected 0.107 (0.047 to 0.18) | [Journal page](https://doi.org/10.15626/MP.2021.2803) | matches, including the authors' "not currently distinguishable from zero" |
| Routines 0.31, 0.64 and 0.70 | [DOI](https://doi.org/10.1080/1750984X.2021.1944271), read through an index because the publisher refused | matches |
| Influencers must disclose | [US authority](https://www.ftc.gov/business-guidance/resources/disclosures-101-social-media-influencers) | matches |
| Self-explanation 0.55 | [DOI](https://doi.org/10.1007/s10648-018-9434-x) | **not reachable** |
| Athletes' sleep needs differ | [DOI](https://doi.org/10.1136/bjsports-2020-102025) | **not checked** (consensus text, not in the summary) |

Ten of 129 claims used in visible lessons. A sample finds frequent errors, not rare ones. We compared with summaries, not full papers, and this is **not an outside expert review**.

## How we measured

- **Questions:** the script picks the best answer and those that score as wrong, as the app does.
- **Reading level:** Flesch-Kincaid on all text of a lesson, syllables estimated. Median 5.8, highest 7.3. English only.
- **Review replay:** steps of 1, 3, 7, 14, 30, 60 days, three lessons a session, at most two questions each. 16 weeks:

| Lessons a week | Review days a week | Questions | Repeats | Lessons waiting at the end |
|---|---|---|---|---|
| 3 | 7 | 307 | 233 | 1 |
| 3 | 2 | 132 | 79 | 38 |
| 7 | 3 | 207 | 105 | 84 |

## Not checked

Whether any athlete learns or remembers something. How athletes really answer. Translations by native speakers. The 25 older lessons still visible and the long reads and sport guides. VoiceOver on a real phone.
