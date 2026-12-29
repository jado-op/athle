#!/usr/bin/env python3
"""Runs the invented athletes through the real engine and keeps a small day-by-day extract.

usage: run.py ENGINE_BINARY CONTENT_DIST OUT_DIR
Build the engine first (see README.md, "Run it again"). Existing results are kept, so a stopped run continues.
"""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import matrix as M

ENGINE, DIST, OUT = sys.argv[1:4]
JOBS = int(os.environ.get("JOBS", "2"))
ENV = dict(os.environ, AOS_CONTENT_DIST=DIST)


def simulate(request):
    done = subprocess.run([ENGINE, "simulate"], input=json.dumps(request).encode(), stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=ENV)
    if done.returncode:
        raise RuntimeError(done.stderr.decode()[-400:])
    return json.loads(done.stdout)


def small(result):
    days = []
    for d in result["days"]:
        days.append({
            "day": d["day"], "phase": d["phase"], "type": d.get("sessionType"), "done": d["performed"], "minutes": d.get("minutesEngine") or 0,
            "focus": d.get("gymFocus"), "reasons": d["reasons"], "conditioning": d.get("conditioning"), "conditioningMinutes": d["conditioningMinutes"],
            "items": [[i["slug"], i["block"], i["performedSets"], i["dose"], i["quality"], i["pattern"], i["group"], i["role"], i.get("load"),
                       i["contactsPerSet"], i["lower"], i["upper"]] for i in d["items"]],
        })
    keep = ("sprintEfforts", "landings", "throwReps", "aerobicMinutes", "repeatedEffortMinutes", "mobilityItems", "powerTypesDirect", "lowerStrengthSets",
            "upperPushSets", "upperPullSets", "trunkSets", "powerSets")
    return {"days": days, "weeks": [{k: w.get(k) for k in keep} for w in result["weeks"]],
            "findings": [[f["severity"], f["rule"]] for f in result["findings"] if f["severity"] != "info"]}


def job(entry):
    name, request = entry
    path = os.path.join(OUT, name.replace("|", "__").replace(":", "--").replace(">", "-to-") + ".json")
    if os.path.exists(path):
        return
    text = json.dumps(small(simulate(request)))
    with open(path + ".part", "w") as f:
        f.write(text)
    os.replace(path + ".part", path)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    jobs = dict(M.matrix())
    jobs.update({k: v[1] for k, v in M.controls().items()})
    jobs.update(M.positions())
    jobs.update(M.combos())
    # One shorter run, to show that a window of the long run equals a run that ends there.
    jobs["prefix:soccer:84"] = dict(M.request("soccer", "experienced", "fullGym", ["strength"], days=280), days=84)
    # Is the engine repeatable? The same request twice.
    jobs["repeat:soccer"] = M.request("soccer", "experienced", "fullGym", ["strength"])
    with ThreadPoolExecutor(JOBS) as pool:
        for n, _ in enumerate(pool.map(job, jobs.items()), 1):
            if n % 50 == 0:
                print(n, "of", len(jobs), flush=True)
    print("done", len(jobs))
