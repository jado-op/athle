#!/usr/bin/env python3
"""Compare two suite runs scenario by scenario: what the engine prescribed and which checks fired.

    python3 devportal/sim/compare.py BASELINE_RESULTS_DIR CURRENT_RESULTS_DIR

Each directory holds the per-scenario JSON files `aos-engine suite` writes. Prints a Markdown report:
per scenario the counts that moved (sessions, gym sessions, lower-body sets, push / pull sets,
power sets, extra conditioning minutes) and every check whose count changed. Nothing is
combined into a score; a moved number is a question for a reviewer, not a verdict."""
import json, os, sys

GYM = {"gymDevelopment"}
POWER = {"jump", "throw", "sprint", "olympic"}


def metrics(path):
    d = json.load(open(path))
    m = {"sessions": 0, "gym": 0, "lower sets": 0, "push sets": 0, "pull sets": 0, "power sets": 0, "extra cond. min": 0}
    for day in d["days"]:
        kind = day.get("sessionType")
        if not kind or kind == "rest":
            continue
        m["sessions"] += 1
        if kind in GYM:
            m["gym"] += 1
        m["extra cond. min"] += day.get("conditioningMinutes") or 0
        for item in day.get("items", []):
            sets = item.get("sets") or 0
            if item.get("role") in ("mobility", "recovery", "prep"):
                continue
            if item.get("lower") and item.get("pattern") in ("squat", "hinge", "unilateral-lower"):
                m["lower sets"] += sets
            if item.get("pattern") == "push":
                m["push sets"] += sets
            if item.get("pattern") == "pull":
                m["pull sets"] += sets
            if item.get("pattern") in POWER or item.get("quality", "").endswith("power"):
                m["power sets"] += sets
    rules = {}
    for f in d.get("findings", []):
        rules[f["rule"]] = rules.get(f["rule"], 0) + 1
    return d.get("title") or d.get("id"), m, rules


def main(base_dir, cur_dir):
    files = sorted(f for f in os.listdir(cur_dir) if f.endswith(".json"))
    print("| Scenario | " + " | ".join(["sessions", "gym", "lower sets", "push sets", "pull sets", "power sets", "extra cond. min"]) + " |")
    print("|---|" + "---|" * 7)
    rule_rows = []
    for f in files:
        title, cur, cur_rules = metrics(os.path.join(cur_dir, f))
        bp = os.path.join(base_dir, f)
        if not os.path.exists(bp):
            print(f"| {title} (new) | " + " | ".join(str(v) for v in cur.values()) + " |")
            continue
        _, base, base_rules = metrics(bp)
        cells = []
        for k, v in cur.items():
            b = base[k]
            cells.append(str(v) if v == b else f"**{b} → {v}**")
        print(f"| {title} | " + " | ".join(cells) + " |")
        for rule in sorted(set(cur_rules) | set(base_rules)):
            if cur_rules.get(rule, 0) != base_rules.get(rule, 0):
                rule_rows.append(f"| {title} | {rule} | {base_rules.get(rule, 0)} | {cur_rules.get(rule, 0)} |")
    if rule_rows:
        print("\n| Scenario | Check | Before | Now |\n|---|---|---|---|")
        print("\n".join(rule_rows))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
