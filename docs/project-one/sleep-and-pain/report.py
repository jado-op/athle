import sys, collections, statistics as st
R=[l.rstrip('\n').split('\t') for l in open(sys.argv[1]) if l[:3] in('N24','N25')]
A=[r for r in R if r[0]=='N24']; B=[r for r in R if r[0]=='N25']
days=len({r[1] for r in A})
print(f"<!-- written by report.py --> \n# Results\n\n{days} made-up days, planned with the app's own rules.\n\n## N24: the same measured night, with and without a check-in\n")
print("Days on which the plan without a check-in differs from the plan with a usual one.\n\n| Measured | Today's rule | Both limits also read without answers | Only last night read without answers |\n|---|---|---|---|")
for n in dict.fromkeys(r[3] for r in A):
    q=[r for r in A if r[3]==n]; d=lambda i:sum(r[i]!='same' and r[i]!='words' for r in q)
    print(f"| {n} | {d(4)} | {d(5)} | {d(6)} |")
print("\nWhat an athlete who doesn't check in gets on top (days that differ today):\n\n| Measured | Kind of day | Days | More sets, middle day | More minutes, middle day |\n|---|---|---|---|---|")
for n in dict.fromkeys(r[3] for r in A):
    g=collections.defaultdict(list)
    for r in A:
        if r[3]==n and r[4] not in('same','words'): g[r[2]].append((int(r[7]),int(r[8])))
    for k,v in g.items(): print(f"| {n} | {k} | {len(v)} | {st.median(x[0] for x in v):g} | {st.median(x[1] for x in v):g} |")
print("\n## N25: what an answer adds to a day that had no workout\n\n| Answer | Kind of day | Days without a workout before | Get one now | Kind of session | Minutes, middle day |\n|---|---|---|---|---|---|")
for n in dict.fromkeys(r[3] for r in B):
    for k in dict.fromkeys(r[2] for r in B):
        q=[r for r in B if r[3]==n and r[2]==k and r[8]=='none']
        if not q: continue
        a=[r for r in q if r[4]=='appears']
        kinds=', '.join(f"{x} {c}" for x,c in collections.Counter(r[5] for r in a).most_common()) or '–'
        print(f"| {n} | {k} | {len(q)} | {len(a)} | {kinds} | {st.median(int(r[6]) for r in a) if a else '–'} |")
print("\nMost common exercises in those added sessions (\"quite a bit, knee\"):\n")
c=collections.Counter(s for r in B if r[3]=='quite a bit, knee' and r[4]=='appears' for s in r[9].split(','))
print(', '.join(f"{s} ({n})" for s,n in c.most_common(12)))
