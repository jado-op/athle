#!/usr/bin/env python3
"""Consolidated warnings register (Phase 2.7, spec §26): every checker finding across the scenario suite, by rule.

    python3 devportal/sim/warning_register.py RESULTS_DIR

Prints a Markdown table: rule, severity, dimension, findings, scenarios affected, the scenarios with most, and one example
message. Counting only — what each warning means (defect, weakness, wrong metric, missing information, legitimate
restriction…) is judged by hand in `docs/validation-2.7/warnings-register.md`."""
import collections, glob, json, os, sys


def main():
    results = sys.argv[1]
    by_rule = collections.defaultdict(lambda: {"n": 0, "sev": set(), "dim": set(), "where": collections.Counter(), "example": ""})
    files = sorted(glob.glob(os.path.join(results, "*.json")))
    for path in files:
        d = json.load(open(path))
        if "findings" not in d:
            continue
        name = os.path.basename(path)[:-5]
        for f in d["findings"]:
            r = by_rule[f["rule"]]
            r["n"] += 1
            r["sev"].add(f["severity"])
            r["dim"].add(f.get("dimension", "?"))
            r["where"][name] += 1
            if not r["example"]:
                r["example"] = f"{name} day {f.get('day', '?')}: {f.get('message', '')}"
    print(f"{len(files)} result files.\n")
    print("| Rule | Severity | Dimension | Findings | Scenarios | Most in | Example |")
    print("|---|---|---|---|---|---|---|")
    for rule, r in sorted(by_rule.items(), key=lambda kv: (-kv[1]["n"], kv[0])):
        top = ", ".join(f"{k} ({v})" for k, v in r["where"].most_common(3))
        ex = r["example"].replace("|", "/")
        print(f"| {rule} | {'/'.join(sorted(r['sev']))} | {'/'.join(sorted(r['dim']))} | {r['n']} | {len(r['where'])} | {top} | {ex} |")


if __name__ == "__main__":
    main()
