"""What the first weekday of the phone's region changes. Reads <work>/{monday,sunday}/<athlete>.json and prints a Markdown table."""
import json, pathlib, sys
from collections import Counter

work = pathlib.Path(sys.argv[1])
runs = {name: {p.name: json.loads(p.read_text()) for p in sorted((work / name).glob("*.json"))} for name in ("monday", "sunday")}
base = runs["monday"]
assert base.keys() == runs["sunday"].keys() and all(len(r["days"]) == len(runs["sunday"][k]["days"]) for k, r in base.items()), "not the same athletes and days"
STRENGTH = {"gymDevelopment", "afterPractice"}

def kind(day):
    return (day.get("sessionType") or day["gate"], tuple(sorted(i.get("slug", "") for i in day["items"])))

def facts(run):
    out = Counter()
    for athlete in run.values():
        days = athlete["days"]
        gym = [d["day"] for d in days if d.get("sessionType") == "gymDevelopment"]
        out["gym workouts"] += len(gym)
        out["planned gym days"] += sum(d["plannedGymDay"] for d in days)
        out["gym days directly after a gym day"] += sum(1 for a, b in zip(gym, gym[1:]) if b - a == 1)
        out["lighter weeks: days"] += sum(d["deloadWeek"] for d in days)
        weeks = Counter(d // 7 for d in gym)
        full = len(days) // 7
        out["Monday-to-Sunday weeks without a gym workout"] += sum(1 for w in range(full) if weeks[w] == 0)
    for severity, words in {"fail": "lighter week with the wrong number of sets", "warn": "other warnings from the simulation"}.items():
        out[words] = sum(f["severity"] == severity for r in run.values() for f in r["findings"])
    return out

counted = {name: facts(run) for name, run in runs.items()}
print("| | Monday (Germany, UK) | Sunday (US, Brazil, Japan) |\n|---|---|---|")
for key in dict.fromkeys([*counted["monday"], *counted["sunday"]]):
    print(f"| {key} | " + " | ".join(str(counted[n][key]) for n in runs) + " |")
rows = {"days with another kind of day": lambda a, b: kind(a)[0] != kind(b)[0], "days with another workout (kind or exercises)": lambda a, b: kind(a) != kind(b),
        "gym day moved": lambda a, b: a["plannedGymDay"] != b["plannedGymDay"]}
total = sum(len(r["days"]) for r in base.values())
for words, differs in rows.items():
    line = [f"of {total}"]
    for name in ("sunday",):
        line.append(str(sum(differs(a, b) for key, r in base.items() for a, b in zip(r["days"], runs[name][key]["days"]))))
    print(f"| {words} | " + " | ".join(line) + " |")
for name in ("sunday",):
    same = sum(all(kind(a) == kind(b) for a, b in zip(r["days"], runs[name][key]["days"])) for key, r in base.items())
    print(f"\n{name}: {same} of {len(base)} athletes get exactly the same plan as with Monday.")
