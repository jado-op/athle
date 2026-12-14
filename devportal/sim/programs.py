#!/usr/bin/env python3
"""Representative training programs (Phase 2.7, spec §27): complete consecutive weeks of simulated athletes, written so a
coach can read them without the Swift code.

    python3 devportal/sim/programs.py RESULTS_DIR OUT_DIR

Writes one Markdown file per athlete in `ATHLETES` plus `README.md`. Software behaviour only: what the engine planned, what
the synthetic athlete did, and the engine's own reasons. The simulator has no physiology — nothing here shows an
adaptation, and the synthetic athlete's behaviour is scripted, not observed."""
import glob, json, os, sys

# Spec §27's list, in its order: (prefix, who, weeks to show — "deload" adds the first lighter week).
ATHLETES = [
    ("04-", "A 13-year-old beginner training at home", [1, 2]),
    ("03-", "A 15-year-old endurance athlete", [1, 2]),
    ("32-", "A youth basketball athlete", [1, 2]),
    ("05-", "A soccer goalkeeper", [1, 2]),
    ("06-", "A volleyball athlete", [1, 2]),
    ("08-", "A congested hockey athlete", [1, 2]),
    ("07-", "A swimmer", [1, 2]),
    ("14-", "A rower", [1, 2]),
    ("15-", "An alpine skier", [1, 2]),
    ("09-", "A track sprinter", [1, 2]),
    ("02-", "A golfer", [1, 2]),
    ("17-", "A gymnast", [1, 2]),
    ("22-", "An experienced strength-sport athlete", [1, 2, "deload"]),
    ("19-", "A multi-sport athlete", [1, 2]),
    ("20-", "An athlete with incomplete wearable information", [1, 2]),
]

WORK_BLOCKS = ["power", "skill", "primaryStrength", "secondaryStrength", "accessory", "conditioning"]
BLOCK_WORDS = {"prep": "Preparation", "power": "Fast work", "skill": "Sport skill", "primaryStrength": "Main strength",
               "secondaryStrength": "Supporting strength", "accessory": "Accessory", "conditioning": "Conditioning",
               "mobility": "Mobility", "cooldown": "Cool-down"}
TYPE_WORDS = {"gymDevelopment": "Gym", "afterPractice": "After practice", "primer": "Primer", "conditioning": "Conditioning",
              "recovery": "Recovery", "mobility": "Mobility", "travel": "Travel", "rest": "Rest"}


def words(code):
    """A reason code in plain words: IN_SEASON_KEEP_INTENSITY → in season keep intensity."""
    return code.replace("_", " ").lower()


def rest(sec):
    if not sec:
        return "—"
    return f"{sec // 60}:{sec % 60:02d} min" if sec >= 60 else f"{sec} s"


def day_line(x):
    sched = []
    if x.get("game"):
        sched.append("game" + (" (key event)" if x.get("keyEvent") else ""))
    if x.get("practice"):
        sched.append(f"practice ({x['practice']})")
    events = ", ".join(x.get("events") or [])
    if x.get("painAreas"):
        events = (events + ", " if events else "") + "pain: " + "/".join(x["painAreas"])
    if x.get("sessionType") and x.get("sessionType") != "rest":
        plan = TYPE_WORDS.get(x["sessionType"], x["sessionType"])
        if x.get("gymFocus"):
            plan += f" · {x['gymFocus']}"
        if x.get("title") and x["title"] != plan:
            plan += f" — {x['title']}"
        mins = f"{x.get('minutesEngine', '?')} / {x.get('minutesRealistic', '?')} min"
        done = "done" if x.get("performed") else "not done"
    else:
        plan, mins, done = ("no extra training" if x.get("gate") == "NO_EXTRA_TRAINING" else "rest"), "—", "—"
    return f"| {x['weekday']} {x['date']} | {', '.join(sched) or '—'} | {x.get('readiness', '—')} | {events or '—'} | {plan} | {mins} | {done} |"


def session(x, out):
    items = x.get("items") or []
    if not items:
        return
    head = f"**{x['weekday']} {x['date']} — {TYPE_WORDS.get(x.get('sessionType'), x.get('sessionType'))}"
    if x.get("gymFocus"):
        head += f" ({x['gymFocus']})"
    head += "**"
    meta = []
    if x.get("intent"):
        meta.append(f"intent: {x['intent']}")
    if x.get("purpose"):
        meta.append(f"purpose: {x['purpose']}")
    if x.get("durationTarget"):
        meta.append(f"time there is: {x['durationTarget']} min")
    meta.append(f"app's estimate {x.get('minutesEngine', '?')} min, realistic {x.get('minutesRealistic', '?')} min")
    if x.get("deloadWeek"):
        meta.append("lighter week")
    out.append(head + " · " + " · ".join(meta) + "\n")
    out.append("| Block | Exercise | Dose | Sets planned / done | Rest | Why |")
    out.append("|---|---|---|---|---|---|")
    for i in items:
        out.append(f"| {BLOCK_WORDS.get(i.get('block'), i.get('block'))} | {i.get('name', i['slug'])} | {i.get('dose', '')} | "
                   f"{i.get('sets', '?')} / {i.get('performedSets', 0)} | {rest(i.get('restSec'))} | {i.get('rationale', '')} |")
    out.append("")
    if x.get("reasons"):
        out.append("Reasons: " + "; ".join(words(r) for r in x["reasons"]) + ".")
    if x.get("avoid"):
        out.append("Avoided: " + "; ".join(a.replace("_", " ") for a in x["avoid"]) + ".")
    if x.get("advisor"):
        out.append(f"Gym advisor: {x['advisor']}")
    for p in x.get("progression") or []:
        out.append(f"Progression: {p}")
    if x.get("painReturn"):
        out.append("Back after pain: " + ", ".join(f"{k} {v}" for k, v in x["painReturn"].items()))
    out.append("")


def week_summary(w, out):
    sessions = w.get("sessions", 0)
    if isinstance(sessions, dict):
        sessions = ", ".join(f"{n} {TYPE_WORDS.get(k, k).lower()}" for k, n in sorted(sessions.items())) or "0"
    out.append(f"Week totals (performed): sessions {sessions}; {w.get('minutes', 0)} min, "
               f"main-lift sets {w.get('primarySets', 0)}, lower-body strength sets {w.get('lowerStrengthSets', 0)}, "
               f"push / pull sets {w.get('upperPushSets', 0)} / {w.get('upperPullSets', 0)}, fast-work sets {w.get('powerSets', 0)}, "
               f"supplemental conditioning {w.get('supplementalConditioningMinutes', 0)} min, practices {w.get('practices', 0)}, "
               f"games {w.get('games', 0)}.")
    dev = w.get("developmentPlanned") or w.get("development") or {}
    if dev:
        out.append("Development priorities as planned on the week's first morning: "
                   + "; ".join(f"{k}: {v}" for k, v in sorted(dev.items())) + ".")
    if w.get("developmentChanged"):
        out.append("Changed during the week: " + "; ".join(w["developmentChanged"]) + ".")
    out.append("")


def export(path, who, wanted):
    d = json.load(open(path))
    a = d["athlete"]
    weeks_total = max(x["week"] for x in d["days"]) + 1
    shown = []
    for w in wanted:
        if w == "deload":
            lighter = sorted({x["week"] for x in d["days"] if x.get("deloadWeek")})
            if lighter and lighter[0] not in shown:
                shown.append(lighter[0])
        elif w - 1 < weeks_total and w - 1 not in shown:
            shown.append(w - 1)
    out = [f"# {who}", "",
           f"Scenario `{d['id']}` — {d.get('title') or ''}", "",
           f"- Athlete: {a.get('age')} years, {a.get('sport')}" + (f" ({a['position']})" if a.get("position") else "")
           + f", {a.get('experience')}, equipment {a.get('equipment')}.",
           f"- Goals: {', '.join(a.get('goals') or []) or 'none set'}.",
           f"- Simulated: {weeks_total} weeks from {d['days'][0]['date']}. Shown: week "
           + ", ".join(str(w + 1) for w in shown) + ".",
           f"- Findings over the whole block: {sum(1 for f in d['findings'] if f['severity'] == 'fail')} fail, "
           f"{sum(1 for f in d['findings'] if f['severity'] == 'warn')} warn "
           f"({', '.join(sorted({f['rule'] for f in d['findings']})) or 'none'}).", "",
           "Columns: the schedule is the synthetic athlete's sport calendar; readiness is the check-in's word; the plan's "
           "minutes are the app's estimate / the simulator's realistic estimate (warm-up ramps, transitions).", ""]
    weeks = {w["week"]: w for w in d.get("weeks", [])}
    for wk in shown:
        days = [x for x in d["days"] if x["week"] == wk]
        out.append(f"## Week {wk + 1} ({days[0].get('phase', '?').replace('_', ' ').lower()}"
                   + (", lighter week" if any(x.get("deloadWeek") for x in days) else "") + ")")
        out.append("")
        out.append("| Day | Schedule | Readiness | Events | Plan | Minutes | Done |")
        out.append("|---|---|---|---|---|---|---|")
        out.extend(day_line(x) for x in days)
        out.append("")
        if wk in weeks:
            week_summary(weeks[wk], out)
        for x in days:
            session(x, out)
    out += ["## Limitations", "",
            "- Synthetic athlete: practices, check-ins, pain and skipped sets are scripted in the scenario, not observed.",
            "- No physiology: the simulator never models adaptation; sets and minutes are software output, not training effect.",
            "- Doses show what the app would prescribe; resistance is the app's suggestion (or 'bodyweight') before the athlete's own entry.",
            "- Fast-work and sport-exposure words follow `docs/validation-2.7/metric-dictionary.md`.",
            "- Coaching judgment is for the reviewer: this file shows what the engine did, not whether it was right.", ""]
    return "\n".join(out)


def main():
    results, out_dir = sys.argv[1], sys.argv[2]
    os.makedirs(out_dir, exist_ok=True)
    index = ["# Representative training programs (Phase 2.7)", "",
             "Complete consecutive weeks of 15 simulated athletes (spec §27), written by `devportal/sim/programs.py` from "
             "the scenario suite's results. Software behaviour only — see each file's limitations.", "",
             "| Athlete | Scenario | File |", "|---|---|---|"]
    for prefix, who, weeks in ATHLETES:
        found = sorted(glob.glob(os.path.join(results, prefix + "*.json")))
        if not found:
            print(f"missing scenario {prefix}", file=sys.stderr)
            sys.exit(1)
        name = os.path.basename(found[0])[:-5]
        open(os.path.join(out_dir, name + ".md"), "w").write(export(found[0], who, weeks))
        index.append(f"| {who} | `{name}` | [{name}.md]({name}.md) |")
    open(os.path.join(out_dir, "README.md"), "w").write("\n".join(index) + "\n")


if __name__ == "__main__":
    main()
