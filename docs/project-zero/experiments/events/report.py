#!/usr/bin/env python3
"""python3 report.py <run dir> [failures]: puts the tables together and says which checks failed (exit 1 if one did)."""
import json, os, sys
run, only = sys.argv[1], len(sys.argv) > 2
out = os.path.join(run, 'out')
R = {f[:-5]: json.load(open(os.path.join(out, f))) for f in sorted(os.listdir(out))}
IN = {f[:-5]: open(os.path.join(run, 'in', f)).read() for f in os.listdir(os.path.join(run, 'in')) if f.endswith('.json')}
days = lambda n: R[n]['days']
checks = [l.rstrip('\n').split('\t') for l in open(os.path.join(run, 'checks.tsv'))]
def check(name, ok, detail=''): checks.append(['ok' if ok else 'FAIL', name, detail])

def core(d): return {k: v for k, v in d.items() if k not in ('events', 'keyEvent')}
# Everything but two labels: the names of the entries, and "key event", which the lab writes only on the first day of an entry with several days.
def differ(a, b, every=True):
    f = core if every else say
    return [x['day'] for x, y in zip(days(a), days(b)) if f(x) != f(y)]
def main(d): return sum(i['sets'] or 0 for i in d['items'] if i['role'] in ('primary', 'secondary'))
def say(d):
    p = 'practice' if d.get('practice') else ''
    if d['game']: return 'competition'
    kind = d.get('sessionType')
    if not kind or kind == 'rest': return p or 'nothing'
    t = f"{d.get('gymFocus') if kind == 'gymDevelopment' and d.get('gymFocus') else kind}, {d['minutesEngine']} min" + (f", {main(d)} main sets" if main(d) else '')
    return f"{p} + {t}" if p else t
sets = lambda n: sum(main(d) for d in days(n))
every = lambda n: sum(i['sets'] for d in days(n) for i in d['items'])
def nums(l): return ', '.join(map(str, l)) or 'none'
def table(names, picks):
    n0 = next(iter(names))
    print('| Day | ' + ' | '.join(names.values()) + ' |\n|---' * 1 + '|' + '---|' * len(names))
    for i in picks: print(f"| {days(n0)[i]['weekday']} {days(n0)[i]['date'][8:]}.{days(n0)[i]['date'][5:7]}. | " + ' | '.join(say(days(n)[i]) for n in names) + ' |')

pairs = [(n, n + '--new') for n in R if n.startswith(('season-', 'lab-')) and n + '--new' in R]
b1, b2, bn = 'season-b1-tournament-one-entry', 'season-b2-tournament-each-day', 'b-tournament-once--new'
def body():
    print(open(os.path.join(run, 'checks.md')).read())
    print('\n## 3 · A tournament entered once\n\n24 to 26 January, soccer player, 15.\n')
    table({b1: 'Today, entered once', b2: 'Today, one entry a day', bn: 'Prototype, entered once'}, range(14, 26))
    print(f'\nDays that differ from "one entry a day", every detail compared: today {len(differ(b1, b2))} (days {nums(differ(b1, b2))}), prototype {len(differ(bn, b2))}.')
    print('\n**A tournament of seven days**, 20 to 26 January. Told to ATHLE, today only the first day is kept.\n')
    table({'b-week-today': 'Today', 'b-week--new': 'Prototype'}, range(13, 23))
    print('\n**The ski racer.** Camp entered as 18 to 26 January, both race weekends entered once, the first Sunday race moved to Wednesday. Compared with stage 6\'s journey a2, where someone typed nine hard practices and every race day by hand.\n')
    table({'a-camp-today': 'Today: camp from a calendar', 'a-camp--new': 'Prototype: camp', 'season-a2-camp-as-practice': 'By hand: nine hard practices'}, range(11, 24))
    print()
    print('| Version | Days that differ from "by hand" | Sets of main lifts, whole journey |\n|---|---|---|')
    for n, t in (('a-camp-none', 'Camp not stored'), ('a-camp-today', 'Today, camp from a calendar'), ('a-camp--new', 'Prototype, camp'), ('a-camp-hard--new', 'Prototype, camp marked hard'), ('season-a2-camp-as-practice', 'By hand')):
        print(f"| {t} | {nums(differ(n, 'season-a2-camp-as-practice', False))} | {sets(n)} |")
    print('\n## 4 · Journeys without new fields\n\n| Journey | Days | Sets today | Sets prototype | Days with any difference |\n|---|---|---|---|---|')
    for a, b in pairs: print(f'| {a} | {len(days(a))} | {every(a)} | {every(b)} | {len(differ(a, b))} |')
    label = [(a, d['day']) for a, b in pairs for d, e in zip(days(a), days(b)) if d.get('keyEvent') != e.get('keyEvent')]
    print(f"\nCompared: every field of the day except two labels, the entry's name and \"key event\". The second one does differ, on {len(label)} days in {len({a for a, _ in label})} journeys: the lab writes it only on the first day of an entry with several days, the prototype on each. No session, set or reason follows from it there.")
    print(f"\n{open(os.path.join(run, 'in', 'untouched.txt')).read()} journeys of the simulation lab have no entry in the competition list. The prototype doesn't touch them, so they weren't played.")
    print('\n## Importance, maybe, cancelled\n\n| Version | Taper days | Main sets | Days that differ from |\n|---|---|---|---|')
    row = lambda n, t, ref, name: print(f"| {t} | {sum('TAPER' in d['reasons'] for d in days(n))} | {sets(n)} | {name}: {nums(differ(n, ref))} |")
    for i in ('normal', 'matters', 'main'): row(f'c-importance-{i}--new', f'Swimmer, importance "{i}"', 'season-c2-only-big-ones', 'c2 as today')
    row('season-c1-all-meets', 'Swimmer, all entered as "meet" (c1), today', 'season-c2-only-big-ones', 'c2')
    row('season-c1-all-meets--new', 'The same, prototype', 'season-c1-all-meets', 'c1 as today')
    row('c-maybe--new', 'Championship stays a maybe', 'season-c3-not-qualified', 'c3, no championship')
    row('c-confirmed--new', 'Championship confirmed the day after the qualifier', 'season-c2-only-big-ones', 'c2, known from the start')
    print('\n**"We might play on Tuesday 21 January."** Soccer player.\n')
    for n, t, ref, name in (('p-maybe--new', 'Maybe, never answered', 'p-none', 'no game'), ('p-assumed--new', 'Our guess, never answered', 'p-none', 'no game'), ('p-week--new', 'Confirmed a week before', 'p-certain', 'known from the start'),
                            ('p-day--new', 'Confirmed on the day', 'p-certain', 'known from the start'), ('p-restored--new', 'Cancelled a week before, back a day later', 'p-certain', 'never cancelled'),
                            ('p-restored-late--new', 'Cancelled two days before, back one day before', 'p-certain', 'never cancelled')):
        print(f'- {t}: days that differ from "{name}": {nums(differ(n, ref))}')
    print()
    table({'p-none': 'No game', 'p-certain': 'Today: "tentative" counts as certain', 'p-maybe--new': 'Prototype: maybe', 'p-day--new': 'Prototype: confirmed on the day'}, range(12, 20))
    print('\n**Two sports.** Soccer active, every game under its own sport, compared with today (d1): days that differ: ' + nums(differ('d-own-sports--new', 'season-d1-soccer-stays-active')) + '.')

check('b1 and b2 differ today (the fault is there)', len(differ(b1, b2)) > 0)
check('A tournament entered once gives the same days as one entry a day', not differ(bn, b2))
check('Race weekends entered once and one Sunday moved: same as by hand, camp marked hard', not differ('a-camp-hard--new', 'season-a2-camp-as-practice'))
for a, b in pairs: check(f'Unchanged without new fields: {a}', not differ(a, b), nums(differ(a, b)))
for i in ('normal', 'matters', 'main'): check(f'Importance "{i}" changes nothing', not differ(f'c-importance-{i}--new', 'season-c2-only-big-ones'))
check('A championship that stays a maybe changes nothing', not differ('c-maybe--new', 'season-c3-not-qualified'))
check('A maybe changes nothing', not differ('p-maybe--new', 'p-none'))
check('A guess changes nothing', not differ('p-assumed--new', 'p-none'))
check('Confirmed a week before: the same as known from the start', not differ('p-week--new', 'p-certain'))
check('Cancelled and back in time: the same as never cancelled', not differ('p-restored--new', 'p-certain'))
check('Two sports: storing the sport changes no training', not differ('d-own-sports--new', 'season-d1-soccer-stays-active'))

bad = [c for c in checks if c[0] != 'ok']
if only:
    print(f'{len(bad)} of {len(checks)} checks fail'); [print('-', c[1], c[2] and f'({c[2]})') for c in bad]
else:
    print('# Results\n\nMade by `run.sh`. Invented people, calendars and days. "Today" is the app\'s own code; what was replaced to run it here is in the [README](README.md).\n')
    body()
    loss = [c for c in checks if c[2] == 'known loss']
    print(f'\n## Checks\n\n{len(checks) - len(bad)} of {len(checks)} checks hold. {len(loss)} of them check that a known weakness is still there (bold in table 2), so nobody mistakes it for a success.\n')
    for s, n, d in bad: print(f'- **fails**: {n} {d}')
sys.exit(1 if bad else 0)
