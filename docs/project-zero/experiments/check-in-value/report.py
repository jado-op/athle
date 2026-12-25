# python3 report.py a.tsv b.tsv > results.md. Counts only: rows are made-up days, never people.
import sys
from collections import Counter, OrderedDict, defaultdict
a = open(sys.argv[1]).read().splitlines(); b = open(sys.argv[2]).read().splitlines()
rows = [l.split("\t") for l in a]
days = OrderedDict((r[0], r[1]) for r in rows)
CTX = ["usual known", "first week", "answers that swing", "one short night before", "two body signs, two flat mornings", "watch: 8 h", "watch: 6.5 h", "watch: 5.5 h", "watch: 4.5 h", "watch: 7 h after short nights"]
QUIET = {"same", "words"}
cell = defaultdict(list)
for r in rows: cell[(r[2], r[3], r[4])].append(r)
# A day has a workout when "very ill" can take one away.
has = {r[0] for r in cell[("usual known", "Illness", "Yes")] if r[5] == "gone"}
def n(rs, f): return sum(1 for r in rs if f(r))
def changed(rs): return n(rs, lambda r: r[5] not in QUIET and r[0] in has)
p = print
p("# Results: which morning answers change today's workout\n\nMade by `run.sh` from the app's own rules. All athletes and days are invented; nothing here says how often anyone feels anything.\n")
kinds = Counter(days.values()); w = Counter(days[d] for d in has)
p(f"{len(days)} days. {len(has)} have a workout with the usual answers, {len(days) - len(has)} have none (games, practice as the day's training, rest).\n")
p("| Kind of day | Days | With a workout |\n|---|---|---|")
for k, c in kinds.items(): p(f"| {k} | {c} | {w[k]} |")
order = OrderedDict()
for r in rows:
    if r[2] == "usual known" and "(usual)" not in r[4]: order[(r[3], r[4])] = 1
p(f"\n## 1. One answer at a time (usual known, no watch)\n\nOf the {len(has)} days with a workout. \"Usual known\" means the athlete has answered for weeks and hardly varied.\n")
p("| Question | Answer | Workout changes | No workout any more | Other kind | Fewer sets | Shorter | Only other exercises, reps or rest | More | Only the text changes | Days without a workout: one appears |\n|" + "---|" * 11)
special = {"No check-in", "Legs after a hard practice", "Open pain (knee)"}
def line(q, o, ctx="usual known"):
    rs = [r for r in cell[(ctx, q, o)] if r[0] in has]; c = Counter(r[5] for r in rs)
    ap = n(cell[(ctx, q, o)], lambda r: r[5] == "appears")
    return f"| {q} | {o} | **{changed(rs)}** | {c['gone']} | {c['kind']} | {c['fewer sets']} | {c['shorter']} | {c['exercises'] + c['doses']} | {c['more']} | {c['words']} | {ap} |"
for q, o in order:
    if q not in special: p(line(q, o))
ft = [r for r in cell[("usual known", "Energy", "Low")] if r[5] == "fewer sets"]
mid = lambda i: sorted(int(r[i]) for r in ft)[len(ft) // 2]
p(f"\n\"Fewer sets\" for \"Energy: low\": {mid(6)} sets and {mid(7)} minutes less on the middle day.")
some = Counter(r[9] for r in cell[("usual known", "Pain, quite a bit", "Knee")] if r[5] == "appears")
p("What appears with \"quite a bit\" of knee pain: " + ", ".join(f"{k} ({v})" for k, v in some.items()) + ".")
p("\nQuestions asked only when due. The legs are compared with \"Fresh\", the open knee pain with \"Still hurts\".\n")
p("| Question | Answer | Workout changes | No workout any more | Other kind | Fewer sets | Shorter | Only other exercises, reps or rest | More | Only the text changes | Days without a workout: one appears |\n|" + "---|" * 11)
for q, o in order:
    if q in special and q != "No check-in": p(line(q, o))
p(f"\n## 2. The same answers in other situations\n\nDays of {len(has)} on which the workout changes. Each column is compared with the usual answers in that same situation.\n")
p("| Question | Answer | " + " | ".join(CTX) + " |\n|" + "---|" * (len(CTX) + 2))
for q, o in order:
    if q in special or q == "Today's plan" or q.startswith("Pain") and o not in ("Knee", "Head"): continue
    p(f"| {q} | {o} | " + " | ".join(str(changed(cell[(c, q, o)])) for c in CTX) + " |")
p("\n## 3. No check-in at all, compared with the usual answers\n\n| Situation | Days with a difference | Fewer sets | More | Appears | Only text |\n|---|---|---|---|---|---|")
for c in CTX:
    rs = cell[(c, "No check-in", "nothing known this morning")]; k = Counter(r[5] for r in rs)
    p(f"| {c} | {n(rs, lambda r: r[5] not in QUIET)} of {len(rs)} | {k['fewer sets']} | {k['more']} | {k['appears']} | {k['words']} |")
p("\n## 4. Is it the same workout as \"Energy: low\"?\n\nUsual known, no watch, days with a workout.\n\n| Answer | Workout changes | Exactly the workout of \"Energy: low\" |\n|---|---|---|")
for q, o in order:
    if q in special or q.startswith("Pain") or q == "Today's plan": continue
    rs = [r for r in cell[("usual known", q, o)] if r[0] in has and r[5] not in QUIET]
    if rs: p(f"| {q}: {o} | {len(rs)} | {n(rs, lambda r: r[8] == '1')} |")
p("\n## 5. Two answers at once (usual known, no watch)\n\n| Pair | Combinations | Together change the workout though neither does alone | Together do more than either alone |\n|---|---|---|---|")
pairs = OrderedDict()
for r in rows:
    if r[2] == "pair" and r[0] in has:
        x = pairs.setdefault(r[3], [set(), Counter(), Counter(), 0]); x[0].add(r[4]); x[3] += 1
        if r[5] not in QUIET and r[6] == "alone:no": x[1][r[4]] += 1
        if r[5] not in QUIET and r[7] == "more:yes": x[2][r[4]] += 1
def top(c): return f"{sum(c.values())}" + (f" ({'; '.join(f'{k}: {v}' for k, v in c.most_common(3))})" if c else "")
for q, x in pairs.items(): p(f"| {q} | {len(x[0])} | {top(x[1])} | {top(x[2])} |")

p("\n## 6. Four ways of asking (usual known, no watch)\n\nCounts of answers and made-up days, never of real mornings.\n")
groups = OrderedDict([("Pain", lambda q, o: q.startswith("Pain")), ("Illness", lambda q, o: q == "Illness"), ("Energy low", lambda q, o: q == "Energy"),
                      ("Sleep, soreness, mood", lambda q, o: q in ("Sleep hours", "Sleep quality", "Soreness", "Mood")), ("Today's plan", lambda q, o: q == "Today's plan")])
lists = {g: [(q, o) for q, o in order if q not in special and f(q, o)] for g, f in groups.items()}
useful = {g: [x for x in l if any(r[5] not in QUIET for r in cell[("usual known", *x)])] for g, l in lists.items()}
hit = {g: len({r[0] for x in l for r in cell[("usual known", *x)] if r[5] not in QUIET}) for g, l in lists.items()}
p("| What could be said | Answers other than the usual | Of these, answers that ever change the workout | Days on which at least one of them does (of " + str(len(days)) + ") |\n|---|---|---|---|")
for g in groups: p(f"| {g} | {len(lists[g])} | {len(useful[g])} | {hit[g]} |")
p("\nCan it be said in this way of asking? \"No\" means these changes are missed even by an athlete who wants to say it.\n")
ways = [("Full check-in", "8", "8 to 15", []), ("Short path, \"What's different?\"", "3", "5", []), ("One tap \"Feeling normal, no pain\"", "0", "1", list(groups)),
        ("Quiet by default, with pain / ill / tired", "0 unless something is due", "0", ["Sleep, soreness, mood", "Today's plan"]), ("No check-in", "0", "0", list(groups))]
p("| Way | Questions with nothing to say | Taps | " + " | ".join(groups) + " | Answers missed |\n|" + "---|" * (4 + len(groups)))
for name, q, t, miss in ways:
    p(f"| {name} | {q} | {t} | " + " | ".join("no" if g in miss else "yes" for g in groups) + f" | {sum(len(useful[g]) for g in miss)} of {sum(map(len, useful.values()))} |")
p("\nOne tap is only offered when nothing is open, and next to it stands \"Something's different\", which leads to the short path. If an athlete has something and says nothing, every way misses it.")
rs = [r for q, o in order if q in ("Sleep hours", "Sleep quality", "Soreness", "Mood") for r in cell[("usual known", q, o)] if r[5] not in QUIET]
p(f"\nOf the {len(rs)} times (one answer on one day) that an answer on sleep, soreness or mood changes the workout, {n(rs, lambda r: r[8] == '1')} give exactly the workout that \"tired\" gives.")
p("\n## 7. Does the comparison work?\n\n| Check | Days | Found different |\n|---|---|---|")
p(f"| The whole run twice, in separate processes, line by line | {len(a)} lines | {sum(x != y for x, y in zip(a, b)) + abs(len(a) - len(b))} |")
for q in ("planned twice", "planted: one dose", "planted: one exercise", "planted: an exam day slipped in"):
    rs = cell[("check", q, "-")]; p(f"| {q[0].upper() + q[1:]} | {len(rs)} | {n(rs, lambda r: r[5] != 'same')} |")
us = [r for r in rows if "(usual)" in r[4]]; p(f"| The usual answer given as a variation | {len(us)} | {n(us, lambda r: r[5] != 'same')} |")

p("""
## 8. Where else the answers are used

Read in the app's code, not measured here. These are reasons to keep asking even on a day the workout stays the same.

| Answer | Used elsewhere for |
|---|---|
| Sleep hours | The athlete's usual sleep in the twin, two short nights out of three, Recovery %, Campus suggestions, trends |
| Sleep quality | The athlete's own usual (readiness), Recovery %, Campus, trends |
| Energy | The low-energy safety warning (5 low answers in 14 days while training a lot), flat days together with body signs, the twin's game days, Campus, trends |
| Soreness | How long the athlete's legs need after games and hard sessions (twin), Campus |
| Mood | Stress and sleep in the twin, the mind trend, what the athlete's best games share, Campus |
| Pain | The follow-up each morning, ten days of easing back in, held progressions, what was shared with a parent or coach |
| Illness | No training, and the easing-in days after the first "no" again |
| Today's plan | The day's practice for every screen, the week plan |

A morning saved with one tap, or an item left at the usual, does not count as an answer for the readiness usual, the low-energy warning or the twin's patterns.""")
