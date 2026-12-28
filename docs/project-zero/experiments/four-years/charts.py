#!/usr/bin/env python3
"""python3 charts.py <summary.json> <calendar.json> <out dir>. Plain SVG, no libraries. Every chart says it is simulated."""
import json, os, statistics as S, sys
INK, SOFT, GRID, BG = '#191919', '#666666', '#e6e6e6', '#ffffff'
BLUE, ORANGE, AQUA = '#257de0', '#f47230', '#00b894'
R = {o['name']: o for o in json.load(open(sys.argv[1]))}; CAL = json.load(open(sys.argv[2])); OUT = sys.argv[3]; os.makedirs(OUT, exist_ok=True)

class Svg:
    def __init__(s, w, h, title, sub):
        s.w, s.h, s.b = w, h, []
        s.text(24, 34, title, 18, INK, weight=600); s.text(24, 56, sub, 13, SOFT)
        s.text(24, h - 14, 'Simulated: invented athletes, the app’s real training engine. Not a prediction of anyone’s progress.', 11, SOFT)
    def text(s, x, y, t, size=12, c=SOFT, a='start', weight=400):
        t = str(t).replace('&', '&amp;').replace('<', '&lt;')
        s.b.append(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" fill="{c}" text-anchor="{a}" font-weight="{weight}">{t}</text>')
    def line(s, x1, y1, x2, y2, c=GRID, w=1, dash=''): s.b.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{c}" stroke-width="{w}"{f" stroke-dasharray={chr(34)}{dash}{chr(34)}" if dash else ""}/>')
    def path(s, pts, c, w=2, dash=''): s.b.append(f'<path d="M{" L".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"{f" stroke-dasharray={chr(34)}{dash}{chr(34)}" if dash else ""}/>')
    def dot(s, x, y, c, r=4, ring=2): s.b.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{c}" stroke="{BG}" stroke-width="{ring}"/>')
    def bar(s, x, y, w, h, c):   # horizontal, rounded at its end
        if w <= 0: return
        r = min(4, w / 2); s.b.append(f'<path d="M{x:.1f},{y:.1f} h{w-r:.1f} q{r},0 {r},{r} v{h-2*r:.1f} q0,{r} {-r},{r} h{-(w-r):.1f} z" fill="{c}"/>')
    def key(s, x, y, items):
        for c, t in items: s.dot(x, y - 4, c, 5, 0); s.text(x + 10, y, t, 12, INK); x += 26 + 6.6 * len(t)
    def save(s, name): open(os.path.join(OUT, name + '.svg'), 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {s.w} {s.h}" width="{s.w}" height="{s.h}" font-family="system-ui, -apple-system, Segoe UI, sans-serif"><rect width="{s.w}" height="{s.h}" fill="{BG}"/>{"".join(s.b)}</svg>')

def lift(o, prefer):
    return next((n for n in prefer if n in o['lifts']), next(iter(o['lifts'])))

def loads():
    names = [('basketball-guard--A-succeeds--1', 'Comes always, rates always'), ('basketball-guard--C-too-heavy--1', 'Started too heavy, follows the app'),
             ('basketball-guard--C2-lowers-it-alone--1', 'Started too heavy, lowers it alone'), ('basketball-guard--G-little-data--1', 'Rarely rates or writes weights down')]
    s = Svg(920, 640, 'The weight the app asks for, over four years', 'One dumbbell bench press, four behaviours. Dots: repetitions were missed.')
    s.key(24, 82, [(BLUE, 'Asked by the app'), (AQUA, 'Most this athlete could do (assumed)'), (ORANGE, 'Missed repetitions')])
    series = [(R[n], t) for n, t in names]
    L = [(o['lifts'][lift(o, ['Dumbbell Bench Press'])], t, lift(o, ['Dumbbell Bench Press'])) for o, t in series]
    top = max(max(p[1], p[2]) for v, _, _ in L for p in v) * 1.05; step = 20 if top > 60 else 10
    for k, (v, t, n) in enumerate(L):
        x0, y0, w, h = 60 + (k % 2) * 440, 128 + (k // 2) * 246, 380, 170
        X, Y = lambda d: x0 + d / 1456 * w, lambda kg: y0 + h - kg / top * h
        s.text(x0, y0 - 12, t, 13, INK, weight=600)
        for g in range(0, int(top) + 1, step): s.line(x0, Y(g), x0 + w, Y(g)); s.text(x0 - 8, Y(g) + 4, g, 11, a='end')
        for y in range(4): s.text(X(y * 364 + 182), y0 + h + 18, f'Year {y + 1}', 11, a='middle')
        s.path([(X(p[0]), Y(p[2])) for p in v if p[3] == v[0][3]] or [(X(p[0]), Y(p[2])) for p in v], AQUA)
        pts = [];
        for p in v:
            if pts: pts.append((X(p[0]), pts[-1][1]))
            pts.append((X(p[0]), Y(p[1])))
        s.path(pts, BLUE)
        for p in v:
            if p[4]: s.dot(X(p[0]), Y(p[1]), ORANGE, 4, 1)
    s.text(24, 604, 'kg; steps down are the planned lighter weeks. A gap in the line’s movement is time without this lift.', 11); s.save('1-weight-over-time')

def bars(name, title, sub, rows, unit='', keys=None, width=920, label=230):
    """rows: (label, [(value, colour)…])."""
    n = max(len(v) for _, v in rows); H = 120 + len(rows) * (n * 16 + 14) + 40
    s = Svg(width, H, title, sub); y = 104
    if keys: s.key(24, 82, keys)
    top = max(x for _, v in rows for x, _ in v) or 1; W = width - label - 90
    for t, v in rows:
        s.text(label - 10, y + n * 8 + 4, t, 12, INK, 'end')
        for k, (x, c) in enumerate(v): s.bar(label, y + k * 16, x / top * W, 14, c); s.text(label + x / top * W + 6, y + k * 16 + 11, f'{x:g}{unit}', 11, INK)
        y += n * 16 + 14
    s.line(label, 98, label, y - 8, '#c8c8c8'); s.save(name)

avg = lambda f, names: round(S.mean(f(R[n]) for n in names), 1)
PEOPLE = {'skier': 'Alpine ski racer, 15', 'football-lineman': 'Football lineman, 16', 'basketball-guard': 'Basketball guard, 15', 'swimmer': 'Swimmer, 14', 'distance-runner': 'Distance runner, 16',
 'tennis-player': 'Tennis player, 13', 'hockey-goalie': 'Ice hockey goalie, 16', 'volleyball-hitter': 'Volleyball hitter, 14', 'two-sports': 'Soccer and track, 14', 'no-equipment': 'Soccer, no equipment, 13',
 'experienced-lifter': 'Experienced lifter, 17', 'no-wearable': 'Field hockey, no watch, 15'}
MODELS = {'A-succeeds': 'A  Comes always, rates always', 'B-sometimes-misses': 'B  Sometimes misses reps', 'C-too-heavy': 'C  Started too heavy', 'C2-lowers-it-alone': 'C2 Too heavy, lowers it alone', 'D-irregular': 'D  Irregular attendance',
 'E-long-breaks': 'E  Three long breaks', 'F-heavy-team-training': 'F  Heavy team training', 'G-little-data': 'G  Little data'}
def runs(p, v): return [f'{p}--{v}--{s}' for s in (1, 2)]

def weeks():
    s = Svg(920, 560, 'Training done, week by week', 'All sets done per week, warm-up included (four-week average). Marks below: weeks with a game.')
    s.key(24, 82, [(BLUE, 'Season entered in the app each year'), (ORANGE, 'Season entered once, at the start')])
    for k, (p, t) in enumerate([('basketball-guard', 'Basketball guard'), ('volleyball-hitter', 'Volleyball hitter')]):
        x0, y0, w, h = 60, 124 + k * 205, 830, 130; V = [[r[4] for r in R[f'{p}--{v}--1']['weeks']] for v in ('kept', 'set-once')]
        sm = [[S.mean(v[max(0, i - 3):i + 1]) for i in range(len(v))] for v in V]; top = max(map(max, sm)) * 1.08
        s.text(x0, y0 - 10, t, 13, INK, weight=600); X, Y = lambda i: x0 + i / 208 * w, lambda q: y0 + h - q / top * h
        for g in range(0, int(top) + 1, 20): s.line(x0, Y(g), x0 + w, Y(g)); s.text(x0 - 8, Y(g) + 4, g, 11, a='end')
        s.path([(X(i), Y(q)) for i, q in enumerate(sm[1])], ORANGE); s.path([(X(i), Y(q)) for i, q in enumerate(sm[0])], BLUE)
        for r in R[f'{p}--kept--1']['weeks']:
            if r[2]: s.line(X(r[0]), y0 + h + 6, X(r[0]), y0 + h + 13, SOFT, 2)
        for y in range(4): s.text(X(y * 52 + 26), y0 + h + 28, f'Year {y + 1}', 11, a='middle')
    s.save('3-weekly-volume')

def breaks():
    o = R['basketball-guard--E-long-breaks--1']; v = [r[4] for r in o['weeks']]; sm = [S.mean(v[max(0, i - 1):i + 1]) for i in range(len(v))]
    s = Svg(920, 400, 'Three long breaks and three changed settings', 'Basketball guard: all sets done per week, two-week average. Grey: time away from training.')
    x0, y0, w, h = 60, 110, 830, 210; top = max(sm) * 1.08; X, Y = lambda i: x0 + i / 208 * w, lambda q: y0 + h - q / top * h
    for a, b, t in ((238, 273, '5 weeks off'), (481, 539, '8 weeks off'), (999, 1083, '12 weeks off')):
        s.b.append(f'<rect x="{X(a/7):.1f}" y="{y0}" width="{X(b/7)-X(a/7):.1f}" height="{h}" fill="#efefef"/>'); s.text(X((a + b) / 14), y0 - 6, t, 11, a='middle')
    for g in range(0, int(top) + 1, 40): s.line(x0, Y(g), x0 + w, Y(g)); s.text(x0 - 8, Y(g) + 4, g, 11, a='end')
    for d, t in ((730, 'level: experienced'), (969, '30 min a day'), (1256, 'loses the gym')):
        s.line(X(d / 7), y0, X(d / 7), y0 + h + 24, SOFT, 1.5, '6 4'); s.text(X(d / 7), y0 + h + 38, t, 11, INK, 'middle')
    s.path([(X(i), Y(q)) for i, q in enumerate(sm)], BLUE)
    for y in range(4): s.text(X(y * 52 + 26), y0 + h + 18, f'Year {y + 1}', 11, a='middle')
    s.save('8-breaks-and-changes')

loads(); breaks()
bars('2-sessions', 'Workouts done and missed in four years', 'Per year, average of four years and two runs. Missing is our assumption (typically 12 %).',
     [(t, [(avg(lambda o: S.mean(y['done'] for y in o['years']), runs(p, 'kept')), BLUE), (avg(lambda o: S.mean(y['offered'] - y['done'] for y in o['years']), runs(p, 'kept')), ORANGE)]) for p, t in PEOPLE.items()],
     keys=[(BLUE, 'Done'), (ORANGE, 'Missed')])
weeks()
bars('4-games-or-meets', 'The same calendar, entered as games or as meets', 'Strength sets per week during a 24-week season with identical dates.',
     [(f"{r['sport']}, every {'week' if r['every'] == 1 else str(r['every']) + ' weeks'}", [(r['gameAdded'], BLUE), (r['keyEvent'], ORANGE)]) for r in CAL],
     keys=[(BLUE, 'Entered as “Game”'), (ORANGE, 'Entered as “Meet” or “Tournament”')])
bars('5-longest-run-of-misses', 'How long the app repeats a weight that isn’t working', 'Longest run of workouts in a row with missed repetitions on one lift (average of two runs).',
     [(t, [(avg(lambda o: o['longestMiss'], runs(p, m)), c) for p, c in (('basketball-guard', BLUE), ('volleyball-hitter', ORANGE), ('experienced-lifter', AQUA))]) for m, t in MODELS.items()],
     keys=[(BLUE, 'Basketball, 15'), (ORANGE, 'Volleyball, new to lifting, 14'), (AQUA, 'Lifter, 17')])
bars('6-year-four', 'Year four: what updating two settings changes', 'Strength sets done per week in the fourth year. Same life, same calendar.',
     [(t, [(avg(lambda o: o['years'][3]['setsPerWeek'], runs(p, 'kept')), BLUE), (avg(lambda o: o['years'][3]['setsPerWeek'], runs(p, 'set-once')), ORANGE)]) for p, t in PEOPLE.items()],
     keys=[(BLUE, 'Season and experience kept up to date'), (ORANGE, 'Set once at the start')])
bars('7-exercises', 'Different strength exercises used in a year', 'First and fourth year, season and experience kept up to date.',
     [(t, [(avg(lambda o: o['years'][0]['exercises'], runs(p, 'kept')), BLUE), (avg(lambda o: o['years'][3]['exercises'], runs(p, 'kept')), ORANGE)]) for p, t in PEOPLE.items()],
     keys=[(BLUE, 'Year 1'), (ORANGE, 'Year 4')])
