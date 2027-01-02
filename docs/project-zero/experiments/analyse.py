"""Reads the results of make.mjs (aos-engine suite IN OUT). python3 analyse.py OUT_DIR..."""
import collections, glob, json, os, re, sys
R = {}
for d in sys.argv[1:]:
    for f in glob.glob(d + '/*.json'): R[os.path.basename(f)[:-5]] = json.load(open(f))
WORK = {'power', 'skill', 'primaryStrength', 'secondaryStrength', 'accessory', 'conditioning'}
def sets(r, blocks=WORK):
    c = collections.Counter()
    for d in r['days']:
        if d['performed']:
            for i in d['items']:
                if i['block'] in blocks: c[i['slug']] += i['performedSets']
    return c
def overlap(a, b): return sum((a & b).values()) / max(1, min(sum(a.values()), sum(b.values())))
for ph in ('in', 'off'):
    keys = [k for k in sorted(R) if k.startswith(f'A-{ph}-')]
    if not keys: continue
    print(f'\nA · same athlete, only the sport changes, 8 weeks, {ph}-season')
    allsets = {k: sets(R[k]) for k in keys}
    print('%-14s %8s %6s %6s %6s  %s' % ('sport', 'sessions', 'min', 'sets', 'own%', 'most used working exercises (sets)'))
    general = set.intersection(*[set(allsets[k]) for k in keys])
    for k in keys:
        r, s = R[k], allsets[k]; own = sum(d['performed'] for d in r['days']); mins = sum(d.get('minutesEngine') or 0 for d in r['days'] if d['performed'])
        only = sum(v for x, v in s.items() if sum(x in allsets[j] for j in keys) == 1)
        print('%-14s %8d %6d %6d %5d%%  %s' % (k.split('-', 2)[2], own, mins, sum(s.values()), 100 * only / max(1, sum(s.values())), ', '.join(f'{a} {b}' for a, b in s.most_common(5))))
    pairs = [overlap(allsets[a], allsets[b]) for i, a in enumerate(keys) for b in keys[i + 1:]]
    print('shared working sets between two sports: median %.0f%%, lowest %.0f%%, highest %.0f%%; used by all ten: %s' % (100 * sorted(pairs)[len(pairs) // 2], 100 * min(pairs), 100 * max(pairs), ', '.join(sorted(general)) or '-'))
print('\nB · new 14-year-old beginner, no kit, no practice told: first three days')
bad = collections.Counter(); n = 0
MACHINE = re.compile(r'bike|rowing-machine|erg|treadmill|elliptical', re.I)
for k in sorted(R):
    if k.startswith('B-'):
        n += 1; days = R[k]['days'][:7]; m = [i['slug'] for d in days for i in d['items'] if MACHINE.search(i['slug'])]
        if m: bad[k.split('-')[1]] += 1
        print('%-22s %s%s' % (k[2:], ' | '.join((d.get('title') or '–') + (f" {d.get('minutesEngine')}m" if d.get('minutesEngine') else '') for d in days[:3]), '   MACHINE: ' + ', '.join(sorted(set(m))) if m else ''))
print('weeks with a machine this athlete does not have:', dict(bad), 'of', n)
if 'C-beginner' in R:
    print('\nC · the same beginner, told and not told (default)')
    for k in ('C-beginner', 'C-intermediate'):
        r = R[k]; s = sets(r); eff = collections.Counter((i.get('effort') or '')[:70] for d in r['days'] for i in d['items'] if i['block'] == 'primaryStrength')
        tech = collections.Counter(i['technique'] for d in r['days'] for i in d['items'] if i['block'] in WORK)
        print(k, 'sessions', sum(d['performed'] for d in r['days']), 'sets', sum(s.values()), 'technique levels', dict(sorted(tech.items())), '\n   effort', eff.most_common(3), '\n   ', s.most_common(8))
for k in ('E-break',):
    if k in R:
        print('\nE · three weeks away (days 28–48), then back')
        for d in R[k]['days']:
            if d['performed'] and (18 <= d['day'] <= 28 or 49 <= d['day'] <= 64):
                it = [f"{i['slug']} {i['load']:g} kg {i['sets']}x" for i in d['items'] if i.get('load') and i['block'] == 'primaryStrength']
                if it: print(' day', d['day'], d['intent'], '|', '; '.join(it), '|', next((i['effort'] for i in d['items'] if i['block'] == 'primaryStrength'), '')[:70])
if 'D-year-skier' in R:
    r = R['D-year-skier']; print('\nD · a year of an alpine racer, by four weeks')
    print('%4s %-12s %5s %5s %5s %6s %6s %6s %6s %6s %8s' % ('wk', 'phase', 'gym', 'min', 'games', 'lower', 'push', 'pull', 'power', 'sprint', 'condMin'))
    for b in range(0, len(r['weeks']), 4):
        w = r['weeks'][b:b + 4]; g = lambda key: sum(x.get(key) or 0 for x in w)
        ph = collections.Counter(d['phase'] for d in r['days'][b * 7:b * 7 + 28]).most_common(1)[0][0]
        print('%4d %-12s %5d %5d %5d %6d %6d %6d %6d %6d %8d' % (b, ph, sum(sum(x['sessions'].values()) for x in w), g('minutes'), g('games'), g('lowerStrengthSets'), g('upperPushSets'), g('upperPullSets'), g('powerSets'), g('sprintEfforts'), g('supplementalConditioningMinutes')))
    print('deload days by week:', sorted({d['week'] for d in r['days'] if d['deloadWeek']}))
    loads = collections.defaultdict(list)
    for d in r['days']:
        for i in d['items']:
            if i.get('load') and i['block'] == 'primaryStrength' and i['performedSets']: loads[i['slug']].append((d['week'], i['load']))
    for s, l in sorted(loads.items(), key=lambda x: -len(x[1]))[:6]: print('  %-28s %2d times, week %d–%d, %g → %g kg (peak %g)' % (s, len(l), l[0][0], l[-1][0], l[0][1], l[-1][1], max(x[1] for x in l)))
    print('findings:', collections.Counter((f['severity'], f['rule']) for f in r['findings']).most_common(12))
