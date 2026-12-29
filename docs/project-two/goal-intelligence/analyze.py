#!/usr/bin/env python3
"""Counts what a goal changed. Plain counts only: no score, no weighting.

usage: analyze.py RUN_DIR ONE_WORKOUT_JSON RESULTS_JSON
"""
import collections, json, os, re, statistics, sys
import matrix as M

RUNS, ONE, OUT = sys.argv[1:4]
WORKING = {"power", "skill", "primaryStrength", "secondaryStrength", "accessory"}
SLUG, BLOCK, SETS, DOSE, QUALITY, PATTERN, GROUP, ROLE, LOAD, CONTACTS, LOWER, UPPER = range(12)


def load(name):
    path = os.path.join(RUNS, name.replace("|", "__").replace(":", "--").replace(">", "-to-") + ".json")
    return json.load(open(path))


def window(run, w):
    a, b = M.WINDOWS[w]
    return [d for d in run["days"] if a <= d["day"] < b]


def content(day):
    """What the athlete sees and does that day: exercises, doses, weights."""
    return [(i[SLUG], i[DOSE], i[LOAD]) for i in day["items"]]


def sets_where(days, test):
    return sum(i[SETS] for d in days if d["done"] for i in d["items"] if i[BLOCK] in WORKING and test(i))


def minutes_of(days, kinds):
    return sum(d["conditioningMinutes"] for d in days if d["done"] and d["conditioning"] in kinds)


STRENGTH = {"primaryStrength", "secondaryStrength", "accessory"}
SINGLE_LEG = {"single-leg-knee", "single-leg-hip", "single-leg-lateral", "balance"}
BODYWEIGHT_UPPER = ("push-up", "pull-up", "chin-up")
is_strength = lambda i: i[BLOCK] in STRENGTH
legs = lambda i: is_strength(i) and i[LOWER] and i[ROLE] != "trunk"
push = lambda i: is_strength(i) and i[GROUP].startswith("push")
pull = lambda i: is_strength(i) and i[GROUP].startswith("pull")
trunk = lambda i: i[ROLE] == "trunk"
jumps = lambda i: i[GROUP].startswith("jump") or i[GROUP] == "reactive-hop"
landing = lambda i: i[GROUP] in ("landing", "decel")
own_body = lambda i: any(w in i[SLUG] for w in BODYWEIGHT_UPPER)

# What each goal's sentence on screen promises (`Struggle.whatChanges`), as something that can be counted.
PROMISES = {
    "acceleration": {"short-sprint sets": lambda d: sets_where(d, lambda i: i[GROUP].startswith("sprint-accel"))},
    "maxSpeed": {"top-speed running sets": lambda d: sets_where(d, lambda i: i[GROUP] == "sprint-maxv"),
                 "springy lower-leg sets": lambda d: sets_where(d, lambda i: i[GROUP] in ("reactive-hop", "calf-ankle"))},
    "agility": {"braking, cutting, sideways-power sets": lambda d: sets_where(d, lambda i: i[GROUP] in ("cod", "reactive-agility", "decel", "jump-lateral"))},
    "strength": {"leg sets": lambda d: sets_where(d, legs), "push sets": lambda d: sets_where(d, push), "pull sets": lambda d: sets_where(d, pull)},
    "relativeStrength": {"single-leg sets": lambda d: sets_where(d, lambda i: i[GROUP] in SINGLE_LEG),
                         "push-up and pull-up sets": lambda d: sets_where(d, own_body)},
    "power": {"jump sets": lambda d: sets_where(d, jumps), "throw sets": lambda d: sets_where(d, lambda i: i[GROUP].startswith("throw") and i[SLUG] != "plyo-push-up"),
              "explosive push-up sets": lambda d: sets_where(d, lambda i: i[SLUG] == "plyo-push-up"),
              "explosive-lift sets": lambda d: sets_where(d, lambda i: i[GROUP] in ("olympic", "hinge-ballistic", "push-vertical-power"))},
    "verticalJump": {"jump sets": lambda d: sets_where(d, jumps), "landing sets": lambda d: sets_where(d, landing), "leg sets": lambda d: sets_where(d, legs)},
    "conditioning": {"repeated-effort minutes": lambda d: minutes_of(d, {"repeated-sprint", "anaerobic", "aerobic-power"}),
                     "all endurance minutes": lambda d: sum(x["conditioningMinutes"] for x in d if x["done"])},
    "aerobicFitness": {"easy aerobic minutes": lambda d: minutes_of(d, {"aerobic-base", "tempo"}),
                       "all endurance minutes": lambda d: sum(x["conditioningMinutes"] for x in d if x["done"])},
    "mobility": {"mobility exercises": lambda d: sum(1 for x in d if x["done"] for i in x["items"] if i[GROUP].startswith("mobility")),
                 "easy-movement minutes": lambda d: sum(x["minutes"] for x in d if x["done"] and x["type"] == "mobility")},
    "movementQuality": {"single-leg sets": lambda d: sets_where(d, lambda i: i[GROUP] in SINGLE_LEG), "landing sets": lambda d: sets_where(d, landing),
                        "trunk sets": lambda d: sets_where(d, trunk)},
    "sportSkill": {"sport-drill sets": lambda d: sets_where(d, lambda i: i[BLOCK] == "skill")},
    "recovery": {"easy-movement days": lambda d: sum(1 for x in d if x["done"] and x["type"] == "mobility")},
    "confidence": {}, "focus": {},
}


def exercise_sets(days):
    c = collections.Counter()
    for d in days:
        if d["done"]:
            for i in d["items"]:
                if i[BLOCK] in WORKING:
                    c[i[SLUG]] += i[SETS]
    return c


def compare(a, b, w):
    """b against a, inside one window."""
    x, y = window(a, w), window(b, w)
    training = [(p, q) for p, q in zip(x, y) if p["items"] or q["items"]]
    ex, ey = exercise_sets(x), exercise_sets(y)
    return {
        "workouts": len(training), "workoutsChanged": sum(content(p) != content(q) for p, q in training),
        "exercisesChanged": sum({i[SLUG] for i in p["items"]} != {i[SLUG] for i in q["items"]} for p, q in training),
        "kindOfDayChanged": sum((p["type"], p["focus"]) != (q["type"], q["focus"]) for p, q in training),
        "sets": sum(ex.values()), "setsAfter": sum(ey.values()), "setsShared": sum((ex & ey).values()),
        "differentExercises": len(ex), "exercisesInBoth": len(ex.keys() & ey.keys()),
        "minutes": sum(p["minutes"] for p in x if p["done"]), "minutesAfter": sum(q["minutes"] for q in y if q["done"]),
        "sessions": sum(p["done"] for p in x), "sessionsAfter": sum(q["done"] for q in y),
        "endurance": sum(p["conditioningMinutes"] for p in x if p["done"]), "enduranceAfter": sum(q["conditioningMinutes"] for q in y if q["done"]),
    }


def total(rows):
    out = {k: sum(r[k] for r in rows) for k in rows[0]}
    out["athletes"] = len(rows)
    out["athletesWithAnyChange"] = sum(r["workoutsChanged"] > 0 or r["sessions"] != r["sessionsAfter"] for r in rows)
    share = sorted(100 * r["workoutsChanged"] / r["workouts"] for r in rows if r["workouts"])
    out["changedPer100Workouts"] = {"lowest": round(share[0]), "middle": round(statistics.median(share)), "highest": round(share[-1])}
    return out


PATTERNS = ["legs", "push", "pull", "trunk", "jumps and landings", "sprints and cuts", "throws", "drills"]


def emphasis(days):
    return {
        "legs": sets_where(days, legs), "push": sets_where(days, push), "pull": sets_where(days, pull), "trunk": sets_where(days, trunk),
        "jumps and landings": sets_where(days, lambda i: jumps(i) or landing(i)),
        "sprints and cuts": sets_where(days, lambda i: i[GROUP].startswith("sprint") or i[GROUP] in ("cod", "reactive-agility")),
        "throws": sets_where(days, lambda i: i[GROUP].startswith("throw")), "drills": sets_where(days, lambda i: i[BLOCK] == "skill"),
        "endurance minutes": sum(x["conditioningMinutes"] for x in days if x["done"]),
    }


def weight_steps(days):
    """Times a lift's prescribed weight went up, over all lifts."""
    last, ups = {}, 0
    for d in days:
        for i in d["items"]:
            if i[LOAD]:
                ups += i[SLUG] in last and i[LOAD] > last[i[SLUG]]
                last[i[SLUG]] = i[LOAD]
    return ups


bases = [(s, l, e) for s in M.SPORTS for l in M.LEVELS for e in M.EQUIPMENT]
name = lambda s, l, e, g="none", seed="1": f"{s}|{l}|{e}|{g}|{seed}"
runs = {n: load(n) for n in M.matrix()}
results = {"engine": "1a1c628", "days": M.DAYS, "athletesPerGoal": len(bases), "goals": {}, "scale": {}, "promises": {}, "emphasis": {}, "positions": {}}

# 1. The goal's effect on the plan.
for goal in M.GOALS:
    results["goals"][goal] = {w: total([compare(runs[name(*b)], runs[name(*b, goal)], w) for b in bases]) for w in M.WINDOWS}
    days = [(runs[name(*b)], runs[name(*b, goal)]) for b in bases]
    said = [[d for d in y["days"] if "DEVELOPMENT_GOAL" in d["reasons"] and d["items"]] for _, y in days]
    same = [sum(content(x["days"][d["day"]]) == content(d) for d in s) for (x, _), s in zip(days, said)]
    results["goals"][goal]["saidTrained"] = {
        "workouts": sum(sum(1 for d in y["days"] if d["items"]) for _, y in days), "withGoalReason": sum(map(len, said)),
        "withGoalReasonButSameWorkout": sum(same), "athletesNeverInSeason40": sum(not s for s in said)}
    results["goals"][goal]["weightStepsUp"] = [sum(weight_steps(x["days"]) for x, _ in days), sum(weight_steps(y["days"]) for _, y in days)]
    results["goals"][goal]["newFindings"] = sum(max(0, len(y["findings"]) - len(x["findings"])) for x, y in days)

# 2. The scale: the same count when something else changes.
scale = {
    "random exercise rotation only": [(name(*b), name(*b, seed=s)) for b in bases for s in ("2", "3")],
    "beginner -> intermediate": [(name(s, "beginner", e), name(s, "intermediate", e)) for s in M.SPORTS for e in M.EQUIPMENT],
    "intermediate -> experienced": [(name(s, "intermediate", e), name(s, "experienced", e)) for s in M.SPORTS for e in M.EQUIPMENT],
    "full gym -> no equipment": [(name(s, l, "fullGym"), name(s, l, "bodyweight")) for s in M.SPORTS for l in M.LEVELS],
}
for label, pairs in scale.items():
    results["scale"][label] = {w: total([compare(runs[a], runs[b], w) for a, b in pairs]) for w in M.WINDOWS}
other = {k: (f"{v[0]}|none|1", load(k)) for k, v in M.controls().items()}
results["scale"]["another sport, same week"] = {w: total([compare(runs[a], b, w) for a, b in other.values()]) for w in M.WINDOWS}
pos = {k: load(k) for k in M.positions()}
pairs = [(runs[name(k.split(":")[1], k.split(":")[3], "fullGym")], r) for k, r in pos.items()]
results["scale"]["naming a position"] = {w: total([compare(a, b, w) for a, b in pairs]) for w in M.WINDOWS}
combo = {k: load(k) for k in M.combos()}
results["scale"]["three goals at once"] = {w: total([compare(runs[name(s, "experienced", "fullGym")], combo[f"combo:{s}:three"], w) for s in M.SPORTS]) for w in M.WINDOWS}
results["scale"]["power+faster, the other one first"] = {
    w: total([compare(combo[f"combo:{s}:powerFirst"], combo[f"combo:{s}:accelerationFirst"], w) for s in M.SPORTS]) for w in M.WINDOWS}

# 3. Does the goal bring more of what its sentence promises?
for goal, counts in PROMISES.items():
    results["promises"][goal] = {}
    for label, count in counts.items():
        cell = {}
        for w in ("week1", "weeks4", "weeks12", "inSeason12", "season40"):
            before = [count(window(runs[name(*b)], w)) for b in bases]
            after = [count(window(runs[name(*b, goal)], w)) for b in bases]
            cell[w] = {"without": sum(before), "with": sum(after), "more": sum(y > x for x, y in zip(before, after)),
                       "same": sum(y == x for x, y in zip(before, after)), "less": sum(y < x for x, y in zip(before, after))}
        by_sport = {}
        for s in M.SPORTS:
            sub = [b for b in bases if b[0] == s]
            by_sport[s] = [sum(count(runs[name(*b)]["days"]) for b in sub), sum(count(runs[name(*b, goal)]["days"]) for b in sub)]
        cell["bySport"] = by_sport
        cell["byLevelAndEquipment"] = {f"{l} {e}": [sum(count(runs[name(s, l, e)]["days"]) for s in M.SPORTS), sum(count(runs[name(s, l, e, goal)]["days"]) for s in M.SPORTS)]
                                       for l in M.LEVELS for e in M.EQUIPMENT}
        results["promises"][goal][label] = cell

# 4. Training emphasis over the season, per goal (all athletes added up) and by season part.
for goal in ["none"] + M.GOALS:
    c = collections.Counter()
    for b in bases:
        c.update(emphasis(runs[name(*b, goal)]["days"]))
    results["emphasis"][goal] = dict(c)
    results.setdefault("gymDaysByFocus", {})[goal] = dict(collections.Counter(
        d["focus"] for b in bases for d in runs[name(*b, goal)]["days"] if d["done"] and d["type"] == "gymDevelopment"))
    results.setdefault("sessionsByKind", {})[goal] = dict(collections.Counter(d["type"] for b in bases for d in runs[name(*b, goal)]["days"] if d["done"]))
    fast = collections.Counter()
    for b in bases:
        for d in runs[name(*b, goal)]["days"]:
            for i in d["items"]:
                if d["done"] and i[BLOCK] == "power":
                    fast["plyo push-up (no equipment)" if i[SLUG] == "plyo-push-up" else i[GROUP]] += i[SETS]
    results.setdefault("fastWork", {})[goal] = dict(fast)
results["emphasisByPhase"] = {}
for goal in ["none", "strength", "power", "acceleration", "conditioning"]:
    phases = {}
    for phase in ("OFF_SEASON", "PRE_SEASON", "IN_SEASON", "POST_SEASON"):
        c = collections.Counter()
        for b in bases:
            c.update(emphasis([d for d in runs[name(*b, goal)]["days"] if d["phase"] == phase]))
        phases[phase] = dict(c)
    results["emphasisByPhase"][goal] = phases

# 5. Positions and disciplines: emphasis over the season, experienced and beginner added up.
for s, names in M.POSITIONS.items():
    rows = {"not said": sum((collections.Counter(emphasis(runs[name(s, l, "fullGym")]["days"])) for l in M.LEVELS), collections.Counter())}
    for p in names:
        rows[p] = sum((collections.Counter(emphasis(pos[f"position:{s}:{p}:{l}"]["days"])) for l in M.LEVELS), collections.Counter())
    results["positions"][s] = {k: dict(v) for k, v in rows.items()}
    results["positions"][s]["_against not said"] = {
        p: total([compare(runs[name(s, l, "fullGym")], pos[f"position:{s}:{p}:{l}"], "season40") for l in M.LEVELS]) for p in names}
    results["positions"][s]["_against each other"] = {
        f"{p} vs {q}": total([compare(pos[f"position:{s}:{p}:{l}"], pos[f"position:{s}:{q}:{l}"], "season40") for l in M.LEVELS])
        for n, p in enumerate(names) for q in names[n + 1:]}

# 6. Checks on the method.
strength = runs[name("soccer", "experienced", "fullGym", "strength")]
pick = lambda r, n: [content(d) for d in r["days"][:n]]
nothing = [g for g in M.GOALS if all(pick(runs[name(*b)], 280) == pick(runs[name(*b, g)], 280) for b in bases)]
twins = [(g, h) for n, g in enumerate(M.GOALS) for h in M.GOALS[n + 1:] if g not in nothing and h not in nothing
         and all(pick(runs[name(*b, g)], 280) == pick(runs[name(*b, h)], 280) for b in bases)]
results["checks"] = {"sameRequestTwiceIsIdentical": pick(load("repeat:soccer"), 280) == pick(strength, 280),
                     "windowEqualsShorterRun": pick(load("prefix:soccer:84"), 84) == pick(strength, 84),
                     "goalsWithNoEffectAtAll": nothing, "goalsThatAreIdentical": twins,
                     "labFailures": {rule: {"without a goal": sum(x[0] == "fail" and x[1] == rule for b in bases for x in runs[name(*b)]["findings"]),
                                               **{g: sum(x[0] == "fail" and x[1] == rule for b in bases for x in runs[name(*b, g)]["findings"]) for g in M.GOALS}}
                                        for rule in sorted({x[1] for r in runs.values() for x in r["findings"] if x[0] == "fail"})}}
if os.path.exists(ONE):
    results["oneWorkout"] = json.load(open(ONE))
text = json.dumps(results, indent=1)
# One line per innermost object: small enough to read in a diff.
text = re.sub(r"[\[{][^\[\]{}]*[\]}]", lambda m: re.sub(r"\s*\n\s*", " ", m.group(0)), text)
open(OUT, "w").write(text + "\n")
print(json.dumps(results["checks"], indent=1))
