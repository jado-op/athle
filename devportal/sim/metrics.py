#!/usr/bin/env python3
"""Phase 2.7 reporting metrics: one definition per metric, read from a simulation result (`aos-engine simulate`).

Every number in the 2.7 reports comes from here (`docs/validation-2.7/metric-dictionary.md` describes each one).
Unlike quantities are never added into one number. Performed activity is counted from `performedSets`, never from the
prescription. Usage: metrics.py RESULTS_DIR [--json]   (one row per scenario; `check` problems print and exit 1).
"""
import json, os, sys, glob, collections

METRICS_VERSION = "2.7.0"

# Blocks whose sets are working sets. Prep, mobility and cooldown sets are counted apart, never inside working sets.
WORKING_BLOCKS = {"power", "skill", "primaryStrength", "secondaryStrength", "accessory", "conditioning"}
PREP_BLOCKS = {"prep"}
MOBILITY_BLOCKS = {"mobility", "cooldown"}
# Session types the Phase 2.5 "Sets" column read (gym development and after-practice sessions only).
GYM_SESSIONS = {"gymDevelopment", "afterPractice"}
SPORT_STATUS = {
    "confirmed through sport": "confirmed",
    "expected through sport": "expected", "addressed through sport": "expected",
}


def performed_items(result):
    """(day, item) for every item of a performed session. Items of sessions that did not happen are never counted."""
    for day in result["days"]:
        if day.get("performed"):
            for item in day["items"]:
                yield day, item


def week_sum(result, key):
    return sum(w.get(key, 0) or 0 for w in result["weeks"])


def week_counter(result, key):
    c = collections.Counter()
    for w in result["weeks"]:
        c.update(w.get(key) or {})
    return c


def sport_activity(result, quality):
    """Weeks the quality was confirmed / expected through sport, or not known. Never turns unknown into zero."""
    c = collections.Counter()
    for w in result["weeks"]:
        status = (w.get("development") or {}).get(quality)
        c[SPORT_STATUS.get(status, "unknown" if status is None else "not from sport")] += 1
    return {k: c.get(k, 0) for k in ("confirmed", "expected", "not from sport", "unknown")}


def metrics(result):
    """Every 2.7 metric for one scenario result."""
    by_block = collections.Counter()
    prescribed = collections.Counter()
    exercises = 0
    gym_sets_25 = 0
    for day, item in performed_items(result):
        by_block[item["block"]] += item.get("performedSets", 0)
        prescribed[item["block"]] += item.get("sets", 0)
        if item.get("performedSets", 0) > 0:
            exercises += 1
        if item["block"] in WORKING_BLOCKS and day.get("sessionType") in GYM_SESSIONS:
            gym_sets_25 += item.get("sets", 0)
    known = WORKING_BLOCKS | PREP_BLOCKS | MOBILITY_BLOCKS
    fast_total = sum(week_counter(result, "powerTypes").values())
    fast_direct = week_counter(result, "fastFamilies")
    fast_prep = sum(week_counter(result, "powerTypesPreparation").values())
    warnings = collections.Counter(f["rule"] for f in result["findings"] if f["severity"] == "warn")
    fails = collections.Counter(f["rule"] for f in result["findings"] if f["severity"] == "fail")
    return {
        "scenario": result.get("id"), "title": result.get("title"),
        "weeks": len(result["weeks"]), "days": len(result["days"]),
        "sessionsPerformed": sum(1 for d in result["days"] if d.get("performed")),
        "exerciseCount": exercises,
        "workingSets": sum(by_block[b] for b in WORKING_BLOCKS),
        "workingSetsByBlock": {b: by_block[b] for b in sorted(WORKING_BLOCKS)},
        "preparationSets": sum(by_block[b] for b in PREP_BLOCKS),
        "mobilitySets": sum(by_block[b] for b in MOBILITY_BLOCKS),
        "otherBlockSets": sum(v for b, v in by_block.items() if b not in known),
        "allPerformedSets": sum(by_block.values()),
        "prescribedSets": sum(prescribed.values()),
        "phase25GymSets": gym_sets_25,
        "fastSetsTotal": fast_total,
        "fastSetsDirect": {f: fast_direct.get(f, 0) for f in ("speed", "power", "movement", "conditioning")},
        "fastSetsPreparation": fast_prep,
        "fastSetsUnclassified": week_sum(result, "fastUnclassifiedSets"),
        "unprofiledSets": week_sum(result, "unprofiledSets"),
        "jumpContacts": week_sum(result, "landings"),
        "jumpContactsPhase26": week_sum(result, "landingsV26"),
        "sprintEfforts": week_sum(result, "sprintEfforts"),
        "throwReps": week_sum(result, "throwReps"),
        "mobilityItems": week_sum(result, "mobilityItems"),
        "practicesTold": week_sum(result, "practices"),
        "gamesPlayed": week_sum(result, "games"),
        "sportSpeed": sport_activity(result, "speed"),
        "sportPower": sport_activity(result, "power"),
        "sportAerobic": sport_activity(result, "aerobic"),
        "warningsTotal": sum(warnings.values()),
        "warningsByRule": dict(sorted(warnings.items())),
        "failsTotal": sum(fails.values()),
    }


def check(result, m=None):
    """Reconciliation problems for one result (an empty list = every total adds up)."""
    m = m or metrics(result)
    problems = []
    if m["allPerformedSets"] != week_sum(result, "performedSets"):
        problems.append(f"sets by block {m['allPerformedSets']} != weekly performed sets {week_sum(result, 'performedSets')}")
    if m["workingSets"] + m["preparationSets"] + m["mobilitySets"] + m["otherBlockSets"] != m["allPerformedSets"]:
        problems.append("working + preparation + mobility + other != all performed sets")
    if m["otherBlockSets"]:
        problems.append(f"{m['otherBlockSets']} sets in an unknown block")
    if sum(m["fastSetsDirect"].values()) + m["fastSetsPreparation"] != m["fastSetsTotal"]:
        problems.append(f"fast sets: direct {sum(m['fastSetsDirect'].values())} + preparation {m['fastSetsPreparation']} "
                        f"!= total {m['fastSetsTotal']}")
    if m["allPerformedSets"] > m["prescribedSets"]:
        problems.append("more sets performed than prescribed")
    if m["days"] != 7 * m["weeks"]:
        problems.append(f"{m['days']} days is not {m['weeks']} whole weeks")
    return problems


def load(directory):
    out = []
    for f in sorted(glob.glob(os.path.join(directory, "*.json"))):
        if os.path.basename(f) == "summary.json":
            continue
        out.append((os.path.basename(f)[:-5], json.load(open(f))))
    return out


def main(argv):
    rows, bad = [], 0
    for name, result in load(argv[1]):
        m = metrics(result)
        m["file"] = name
        m["problems"] = check(result, m)
        bad += bool(m["problems"])
        rows.append(m)
    if "--json" in argv:
        json.dump(rows, sys.stdout, indent=1, sort_keys=True)
        print()
    else:
        print("| Scenario | weeks | working sets | prep sets | mobility sets | fast total = speed + power + movement + conditioning"
              " + prep | unclassified fast | jump contacts | sprint efforts | throws | warnings (ESTIMATE-LOW) |")
        print("|---|---|---|---|---|---|---|---|---|---|---|")
        for m in rows:
            d = m["fastSetsDirect"]
            print(f"| {m['file']} | {m['weeks']} | {m['workingSets']} | {m['preparationSets']} | {m['mobilitySets']} | "
                  f"{m['fastSetsTotal']} = {d['speed']} + {d['power']} + {d['movement']} + {d['conditioning']} + "
                  f"{m['fastSetsPreparation']} | {m['fastSetsUnclassified']} | {m['jumpContacts']} | {m['sprintEfforts']} | "
                  f"{m['throwReps']} | {m['warningsTotal']} ({m['warningsByRule'].get('SIM-FEAS-ESTIMATE-LOW', 0)}) |")
        for m in rows:
            for p in m["problems"]:
                print(f"- {m['file']}: {p}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
