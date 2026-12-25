# How good are the pilot questions?

*Checked by the same people who wrote them. That is a self-test, not an independent review.*

## The result in short

**Round 1: the automatic checks passed, and the blind test failed.** Two fresh readers (AI models) saw only the answers, without the questions, and still found the best one in 23 and 27 of 30. Chance is 10. So we rewrote all 30 scored questions.

**Round 2: rewritten, with the blind test still open.** The automatic checks pass again, but round 1 showed how little that means.

## Round 1

| | Pilot, 30 questions | App today, 30 questions |
|---|---|---|
| Answers only, reader 1 | 23 | 30 |
| Answers only, reader 2 | 27 | 30 |
| Question and answers, no lesson | 27 | not reported here |

**Why it failed.** Length, position and giveaway words were fine. But usually only one answer sounded sensible. The other two were silly, sulky or too sure of themselves. Nobody needs the question for that.

**What it says about automatic checks.** They count letters and words. They can't notice that an answer is the only reasonable one. A pass means that known faults are missing, not that a question is good.

A strict fresh reviewer (also an AI model) read the same round and found **15 of 30 questions sound as they stood**. We agreed with all of the objections and rejected none. The main ones:

- The careful, polite answer was always right. Learners would have learned to pick the careful sentence.
- Wrong answers that nobody would choose (rest, attention, feedback from the coach).
- Facts that weren't certain enough: losing strength after four weeks, and thinking about loose shoulders while running.
- "Nothing is due" is true for coins, but a player chooses where to throw.
- Two feedback texts used something the question never said.
- Heavy legs on the stairs and "if something hurts" touched topics that we leave out.

Before that, our own checks had already found that the first draft overcorrected (the best answer was the longest in only 3 of 30).

## Round 2: what's different

Each idea now has **one set of three answers for its three scored questions, and each answer is the best one exactly once**. Every answer makes sense in some situation. Only the question decides which one fits. The careful answer is wrong as often as any other.

| Trick, without understanding anything | Pilot (chance 10 of 30) | App today (chance 62 of 141) |
|---|---|---|
| Best possible score from the answers alone, always tapping the same one in a set | 10 | not computable, each set is used once |
| Tap the longest answer | 10 | 128 |
| Tap the shortest answer | 10 | 10 |
| Tap the answer that repeats the question's words | 8.2 | 70 |
| Tap the answer that repeats them least | 11.2 | 56 |

Most of the tens follow from the design. They aren't a discovery. The two rows about the question's words are a real check, because they could have failed.

**What the new form costs:**

- Someone who sees all three questions of an idea in one sitting can work out the last one by elimination. They are meant for different days.
- The questions are longer: up to 41 words, and 8 of 30 have more than 35. The first round had none that long.
- Similar questions share a few phrases ("Why should you be careful?").
- Now everything depends on the situation being clear. That's where a second right answer could hide.

**Other checks:** the best answer's place is 33, 33 and 35 % over 200 showings of each question. The reading level is about second grade by formula, at most 19 words in a sentence. The formula counts syllables and doesn't notice a hard idea in short words.

## Round 2: blind test results

Run on 25 December with four fresh readers (two kinds of AI model). None saw the key or the earlier round.

| | Pilot (chance 10 of 30) | App today |
|---|---|---|
| Answers only, reader 1 | **10** | 29 of 30 |
| Answers only, reader 2 | **10** | 30 of 30 |
| Question and answers, no lesson, reader 3 | **29** | 30 of 30 |
| Question and answers, no lesson, reader 4 | **29** | 30 of 30 |

**The answers no longer give it away, and the situations are clear enough to decide.** In round 1 the first two rows were 23 and 27.

**Question missed, and why.** Both readers missed the same one, on the limits of rest: "three months off … his coach has planned an easy start … train again". They chose "take it easy, because of what came before". They had a point: an easy start after three months *is* taking it easy. **The question was wrong, not the readers.** We rewrote it (four free days, contest in six weeks). One more fresh reader then chose the marked answer. One reader is a first look, not a test.

Reader 4 also marked nine more pilot questions where a second answer could be argued, among them "nervous, half the dance learned" and "12 of 14 throws". We kept them, because the marked answer was still chosen. They're the first ones the teacher should look at.

**How to read it.** The answers-only score should be near 10, almost by design. The more important number is the one *with* the question. If readers who know the idea miss a question there, it's probably unclear.

## How far to trust the checks

- **False alarms.** We measured this on round 1. When a random answer is declared the best one, the length test alone complains in 4 % of cases, all tricks together in 10 %. A single alarm means "look again", not "wrong".
- **Missed problems.** Also on round 1, we made the best answer the longest on purpose. In 12 of the 30 questions, the checks noticed it 99 % of the time; in 8, 54 %; in 5, never.
- **Shared answers.** The new check only works when a set is used several times. It says nothing about today's questions.
- **What no check sees:** an answer that is the only sensible one, a second answer that is also right, a wrong answer nobody would choose, a patronising tone, a cultural assumption, a wrong fact.

**Why not simply "at most 40 % longest"?** Such a limit ignores how many questions there are and would have passed our first draft and round 1. We compare with chance and look in both directions.

## What 30 questions can and can't show

If a trick really worked in 60 % of questions, 30 questions would reveal it 90 % of the time. At 50 % it is 57 %, and at 40 % only 18 %. So the pilot can rule out a problem as large as today's, but not a small one. With 120 questions, a 50 % trick would be noticed 97 % of the time.

## How the blind test works

Fresh readers answer 60 questions, 30 from the pilot and 30 from the app. First they see **only the answers**. Then they see question and answers without the lesson. A high score there is allowed: people may know an idea already. AI models aren't teenagers, and they know most of these ideas.

```bash
node content/pilot/campus/blind.mjs <folder> <key folder>
```

Readers only get the first folder. The same command with an answer file at the end (`{"1":"B", …}`) counts the result.

## German sample

We translated three activities by machine. No native speaker has checked them.

- The checks for length and shared answers work in German. In round 1 the length check found an answer that had become much shorter than the others.
- The checks for giveaway words, reading level and held topics only know English. They would report "all fine" for any German text.
- One shared set of answers helps: it is translated once and stays equal in all three questions.

So each language needs its own word lists, its own length check and a person who reads it.

## Trying them with real athletes

**Who:** five to eight athletes from 13 up, from different sports, some of whom don't like reading. For anyone under 18, a parent agrees first. Everyone can stop at any time.

**Steps, about 25 minutes, one person at a time:**

1. **What they know already.** Five questions on ideas A and B, no lesson. After each: "How did you choose?" Note one of four: *knew it, worked it out, guessed, something about the answer gave it away*.
2. **Surface clues.** Four other questions with the answers only. "Which would you pick, and why?"
3. **After reading.** They read the lesson on idea A only, then answer new questions on A and B. B shows what changes without a lesson.
4. **Their words.** One Explain question, aloud. "What was unclear? What sounded silly?"

Half of them get A and B the other way round.

**What we write down:** tally marks per question and remarks about the wording. No names, ages, recordings or health details, and nothing that belongs to one person.

**Decided beforehand:** a question is rewritten if two athletes misread it, if one gives a good reason for another answer, or if two choose correctly because of a surface clue.

**What this can show:** a problem that 30 % of athletes have turns up at least once with 83 % (five people) to 94 % (eight people). One that 10 % have: 41 to 57 %.

**What it can't show:** whether Campus teaches anything. Even eight of eight correct would fit a true share anywhere from 63 to 100 %.
