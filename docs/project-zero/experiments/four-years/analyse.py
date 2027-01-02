#!/usr/bin/env python3
"""Project Zero stage 3B: what four invented years look like. python3 analyse.py <results dir> [summary.json]
Counts what the engine asked for and what the invented athlete did. Nothing here says whether a real athlete gets stronger."""
import collections as C, glob, json, os, statistics as S, sys

Y = 364
def loaded(l): return l.get('asked') is not None
def missed(l): return any(r < l['target'] for r in l['reps'])

def one(path):
    d = json.load(open(path)); D = d['days']; o = {'name': d['title']}
    years = []
    for y in range(4):
        X = D[y * Y:(y + 1) * Y]
        gym = [x for x in X if x.get('sessionType') == 'gymDevelopment']
        planned = [x for x in X if x.get('items')]
        years.append({
            'offered': len(planned), 'done': sum(x['performed'] for x in planned), 'gym': len(gym),
            'setsPerWeek': round(sum(i['performedSets'] for x in X for i in x['items'] if i['block'] in ('primaryStrength', 'secondaryStrength', 'accessory')) / 52, 1),
            'stalledDays': sum('stalled' in (x.get('advisor') or '') for x in gym),
            'phases': dict(C.Counter(x['phase'] for x in X)), 'events': sum(x['game'] for x in X),
            'exercises': len({i['slug'] for x in X for i in x['items'] if i['block'] in ('primaryStrength', 'secondaryStrength', 'accessory')}),
            'lighterWeeks': len({x['week'] for x in X if x['deloadWeek']}),
            'taperDays': sum('TAPER' in x['reasons'] for x in X if x.get('items'))})
    o['years'] = years
    L = C.defaultdict(list)
    for x in D:
        for l in x.get('lifts') or []: L[l['name']].append(dict(l, day=x['day'], deload=x['deloadWeek']))
    w = [l for v in L.values() for l in v if loaded(l)]
    o['loadedLifts'], o['missedLifts'] = len(w), sum(map(missed, w))
    # The longest run of the same lift with missed repetitions, and what the app did about it.
    worst = (0, None); up = down = 0; seq = C.Counter(); after = C.Counter(); back = []; over = 0; easy = []
    for n, v in L.items():
        v = [l for l in v if loaded(l)]; run = 0; prev = None; top = 0
        for l in v:
            run = run + 1 if missed(l) else 0
            if run > worst[0]: worst = (run, n)
            if prev:
                if l['asked'] > prev['asked'] + .01: up += 1
                if l['asked'] < prev['asked'] - .01: down += 1; after['lighter week' if l['deload'] else 'other'] += 1
                if abs(l['asked'] - prev['asked']) < .01 and not l['deload'] and not prev['deload']:
                    k = 'more reps' if l['target'] > prev['target'] else 'fewer reps' if l['target'] < prev['target'] else 'same reps'
                    seq[k] += 1; seq[k + ' missed'] += missed(l)
                gap = l['day'] - prev['day']
                if gap >= 28: back.append((gap, prev['used'], l['asked'], missed(l)))
            if l['asked'] > l['limit'] * 1.0: over += 1
            easy.append(l['asked'] / l['limit'])
            prev = l
    o.update(longestMiss=worst[0], longestMissLift=worst[1], stepsUp=up, stepsDown=down, downWhy=dict(after), repSwitch=dict(seq),
             backAfter28=len(back), backSameOrMore=sum(a >= u for _, u, a, _ in back), backMissed=sum(m for *_, m in back),
             askedAboveLimit=over, effortShare=round(S.median(easy), 2) if easy else None)
    main = sorted(((n, [l for l in v if loaded(l)]) for n, v in L.items()), key=lambda t: -len(t[1]))[:4]
    o['lifts'] = {n: [[l['day'], l['asked'], round(l['limit'], 1), l['target'], int(missed(l))] for l in v] for n, v in main if v}
    b = C.defaultdict(set)
    for x in D:
        for i in x['items']:
            if i['block'] in ('primaryStrength', 'secondaryStrength', 'accessory'): b[x['day'] // Y].add(i['slug'])
    o['sameExercisesYear1to4'] = [len(b[0] & b[3]), len(b[3])]
    o['heaviest'] = max(((l['asked'], n) for n, v in L.items() for l in v if loaded(l)), default=None)
    o['findings'] = dict(C.Counter(f['severity'] + ' ' + f['rule'] for f in d['findings'] if f['severity'] != 'info'))
    o['weeks'] = [[k['week'], k['practices'], k['games'], sum(k['sessions'].values()), k['performedSets']] for k in d['weeks']]
    o['gaps'] = max((b_ - a_ for a_, b_ in zip([x['day'] for x in D if x['performed']], [x['day'] for x in D if x['performed']][1:])), default=0)
    return o

if __name__ == '__main__':
    R = [one(p) for p in sorted(glob.glob(os.path.join(sys.argv[1], '**', '*.json'), recursive=True))]
    if len(sys.argv) > 2: json.dump(R, open(sys.argv[2], 'w'), separators=(',', ':'))
    print('run | sessions done/offered y1..y4 | strength sets a week y1..y4 | gym days called stalled | loaded lifts with missed reps | longest run of misses | steps up/down | heaviest asked | failed checks')
    for o in R:
        y = o['years']
        print(' | '.join([o['name'], ' '.join(f"{k['done']}/{k['offered']}" for k in y), ' '.join(str(k['setsPerWeek']) for k in y),
            f"{sum(k['stalledDays'] for k in y)}/{sum(k['gym'] for k in y)}", f"{o['missedLifts']}/{o['loadedLifts']}", f"{o['longestMiss']} {o['longestMissLift'] or ''}".strip(),
            f"{o['stepsUp']}/{o['stepsDown']}", f"{o['heaviest'][0]:g} kg {o['heaviest'][1]}" if o['heaviest'] else '-',
            ', '.join(f'{k[5:]} {n}' for k, n in o['findings'].items() if k.startswith('fail')) or 'none']))
