#!/usr/bin/env python3
"""python3 report.py <dir with simulator answers>: every journey day by day, as Markdown."""
import json, os, sys

def cell(d):
    if d['gate'] == 'gameDay': return 'competition', ''
    if not d.get('sessionType'): return 'nothing added (' + d['gate'] + ')', ''
    if d['sessionType'] == 'rest': return 'nothing added', ''
    main = sum(i['sets'] or 0 for i in d['items'] if i['role'] in ('primary', 'secondary'))
    focus = f" {d['gymFocus']}" if d.get('gymFocus') and d['sessionType'] == 'gymDevelopment' else ''
    return f"{d['sessionType']}{focus}, {d['minutesEngine']} min", main

if __name__ == '__main__':
    files = sorted(os.listdir(sys.argv[1]))
    print("# Season journeys, day by day\n\nMade by `run.sh`. Invented athletes, the app's own engine. \"Sets\" = first and second main lifts.\n\n| Journey | Days | Competition days | Days with TAPER | Sets of main lifts | Days with such sets |\n|---|---|---|---|---|---|")
    for f in files:
        days = json.load(open(os.path.join(sys.argv[1], f)))['days']
        sets = [cell(d)[1] or 0 for d in days]
        print(f"| {f[:-5]} | {len(days)} | {sum(d['game'] for d in days)} | {sum('TAPER' in d['reasons'] for d in days)} | {sum(sets)} | {sum(s > 0 for s in sets)} |")
    print("\nDays on which two versions of the same calendar decide differently (what, minutes or sets):\n")
    for a, b in (('a2-camp-as-practice', 'a4-no-weather'), ('a2-camp-as-practice', 'a3-races-as-meets'), ('b1-tournament-one-entry', 'b2-tournament-each-day'), ('c2-only-big-ones', 'c3-not-qualified')):
        x, y = (json.load(open(os.path.join(sys.argv[1], n + '.json')))['days'] for n in (a, b))
        print(f"- {a} / {b}: day {', '.join(str(d['day']) for d, e in zip(x, y) if cell(d) != cell(e))}")
    for f in files:
        r = json.load(open(os.path.join(sys.argv[1], f)))
        print(f"\n## {f[:-5]}: {r['title']}\n\n| Day | Date | Phase | On the calendar | ATHLE | Sets of main lifts | Reasons |\n|---|---|---|---|---|---|---|")
        for d in r['days']:
            what, sets = cell(d)
            on = [x for x in ('practice ' + d['practice'] if d.get('practice') else '', *d['events']) if x]
            print(f"| {d['day']} | {d['weekday']} {d['date'][5:]} | {d['phase']} | {', '.join(on)} | {what}{' · planned gym day' if d['plannedGymDay'] else ''} | {sets} | {', '.join(d['reasons'])} |")
