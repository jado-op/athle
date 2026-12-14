#!/usr/bin/env python3
"""Expert-review export: consecutive weeks of one simulated athlete, day by day, with the week's internal accounting.

    python3 devportal/sim/expert.py RESULTS_DIR SCENARIO_PREFIX FIRST_WEEK [WEEKS]

Prints Markdown. Software behaviour only: what the engine prescribed and why (reason codes), the synthetic athlete's
performed sets, the development statuses as planned on the week's first morning and as they turned out, and fast work by
type. Nothing here claims an adaptation; the simulator has no physiology. Weeks are numbered from 1."""
import glob, json, os, sys

MAIN = {"primaryStrength"}


def sets_of(items, pred):
    return ", ".join(f"{i['slug']} {i['sets']}" for i in items if pred(i)) or "—"


def main():
    results, prefix, first = sys.argv[1], sys.argv[2], int(sys.argv[3])
    count = int(sys.argv[4]) if len(sys.argv) > 4 else 2
    path = sorted(glob.glob(os.path.join(results, prefix + "*.json")))[0]
    d = json.load(open(path))
    a = d["athlete"]
    print(f"**{d.get('title') or d['id']}** ({a.get('age')} y, {a.get('sport')}"
          f"{' · ' + a['position'] if a.get('position') else ''}, {a.get('experience')})\n")
    for w in range(first - 1, first - 1 + count):
        days = [x for x in d["days"] if x["week"] == w]
        if not days:
            break
        print(f"Week {w + 1} ({days[0].get('phase', '?')})\n")
        print("| Day | Sport | Plan | Intent · purpose | Main lifts (sets) | Power / speed | Trunk | Reasons |")
        print("|---|---|---|---|---|---|---|---|")
        for x in days:
            sport = "game" if x.get("game") else f"practice ({x['practice']})" if x.get("practice") else "—"
            items = x.get("items", []) if x.get("performed") else []
            kind = x.get("sessionType")
            if not kind:
                plan = f"— {x.get('gate') or ''}".strip()
            elif not x.get("performed"):
                plan = f"{kind} — not done ({x.get('behaviour') or 'skipped'})"
            else:
                plan = f"{kind} {x.get('minutesRealistic') or 0} min"
            reasons = ", ".join(r for r in x.get("reasons", []) if r not in ("IN_SEASON", "OFF_SEASON", "PRE_SEASON")) or "—"
            print(f"| {x['weekday']} | {sport} | {plan} | {x.get('intent') or '—'} · {x.get('purpose') or '—'} | "
                  f"{sets_of(items, lambda i: i['block'] in MAIN)} | "
                  f"{sets_of(items, lambda i: i['block'] in ('power', 'speed'))} | "
                  f"{sum(i['sets'] for i in items if i['role'] == 'trunk') or '—'} | {reasons} |")
        wk = next((k for k in d["weeks"] if k["week"] == w), None)
        if wk:
            print()
            planned = wk.get("developmentPlanned", {})
            print("- Development (planned on Monday → happened): " + "; ".join(
                f"{q} {planned.get(q, '?')}" + (f" → {s}" if planned.get(q) != s else "")
                for q, s in sorted(wk.get("development", {}).items())))
            if wk.get("requiredWithoutExposure"):
                print("- Development required, no exposure: " + ", ".join(wk["requiredWithoutExposure"]))
            print(f"- Sets: {wk.get('performedSets', 0)} performed of {wk.get('prescribedSets', 0)} prescribed"
                  f"{', ' + str(wk['setsShortOfTarget']) + ' short of target' if wk.get('setsShortOfTarget') else ''};"
                  f" lower {wk['lowerStrengthSets']}, push {wk['upperPushSets']}, pull {wk['upperPullSets']},"
                  f" trunk {wk['trunkSets']}; heavy-leg sessions {wk['heavyLowerSessions']}")
            types = wk.get("powerTypes") or {}
            print("- Fast work by type: " + (", ".join(f"{k} {v}" for k, v in sorted(types.items(), key=lambda t: -t[1])) or "none"))
            if wk.get("removedSessions"):
                print("- Removed by week placement: " + ", ".join(wk["removedSessions"]))
        print()


if __name__ == "__main__":
    main()
