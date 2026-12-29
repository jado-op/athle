#!/usr/bin/env python3
"""One workout, goal by goal, with the sentences the athlete reads ("Why this one?").

usage: one_workout.py ENGINE_BINARY CONTENT_DIST OUT_FILE
"""
import collections, json, os, subprocess, sys
import matrix as M

ENGINE, DIST, OUT = sys.argv[1:4]
ENV = dict(os.environ, AOS_CONTENT_DIST=DIST)
# The kinds of day an athlete meets. `recent` is empty: the first such day of a week.
SITUATIONS = {
    "off-season gym day": {"phase": "OFF_SEASON", "plannedGymDay": True, "lowerDaysAgo": 5, "upperDaysAgo": 4, "coreDaysAgo": 4},
    "gym day, legs rested least": {"phase": "OFF_SEASON", "plannedGymDay": True, "lowerDaysAgo": 1, "upperDaysAgo": 4, "coreDaysAgo": 4},
    "in-season gym day": {"phase": "IN_SEASON", "plannedGymDay": True, "daysToNextGame": 4, "lowerDaysAgo": 5, "upperDaysAgo": 4, "coreDaysAgo": 4},
    "after practice, in season": {"phase": "IN_SEASON", "practice": "normal", "daysToNextGame": 4, "requested": "afterPractice"},
    "easy movement day": {"phase": "IN_SEASON", "requested": "mobility"},
}


def plan(request):
    done = subprocess.run([ENGINE, "plan"], input=json.dumps(request).encode(), stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=ENV)
    if done.returncode:
        raise RuntimeError(done.stderr.decode()[-400:])
    return json.loads(done.stdout)


def body(p):
    return [(i["slug"], i["dose"]) for i in p["items"]]


rows, table, sentences = [], {}, {}
for situation, facts in SITUATIONS.items():
    for goal in M.GOALS:
        table[(situation, goal)] = collections.Counter()
    for sport in M.SPORTS:
        for level, age in M.LEVELS.items():
            for eq in M.EQUIPMENT:
                base = dict(facts, sport=sport, age=age, experience=level, equipment=eq)
                none = plan(base)
                for goal in M.GOALS:
                    p = plan(dict(base, goals=[goal]))
                    a, b = {s for s, _ in body(none)}, {s for s, _ in body(p)}
                    t = table[(situation, goal)]
                    t["athletes"] += 1
                    t["same workout"] += body(p) == body(none)
                    t["exercises in both"] += len(a & b)
                    t["exercises without the goal"] += len(a)
                    said = {x["question"]: x["answer"] for x in p["explanation"]}
                    t["says: trained today"] += "Your goal" in said
                    t["says: another day"] += "What about your goal?" in said
                    t["says nothing about it"] += "Your goal" not in said and "What about your goal?" not in said
                    t["says trained, workout unchanged"] += "Your goal" in said and body(p) == body(none)
                    for q in ("Your goal", "What about your goal?"):
                        if q in said:
                            sentences.setdefault(goal, collections.Counter())[said[q]] += 1
out = {"situations": {s: {g: dict(table[(s, g)]) for g in M.GOALS} for s in SITUATIONS}, "sentences": {g: dict(c) for g, c in sentences.items()}}
json.dump(out, open(OUT, "w"), indent=1)
print("wrote", OUT)
