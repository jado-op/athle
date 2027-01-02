"""Reads sweep.tsv: how often a session runs past the minutes said, per time and kind of session."""
import sys, collections as c
R = [l.rstrip("\n").split("\t") for l in open(sys.argv[1])]
print("days", len(R) // 9, "sessions", len(R))
print("told  sessions  over  %over  over>1min  worst  median")
for t in sorted({int(r[7]) for r in R}):
    s = [int(r[10]) / 60 for r in R if int(r[7]) == t and r[8] != "rest" and int(r[12])]
    o = [x for x in s if x > t]
    print(f"{t:4} {len(s):8} {len(o):6} {100*len(o)/max(1,len(s)):5.0f}% {sum(x>t+1 for x in s):8} {max(s,default=0):8.1f} {sorted(s)[len(s)//2] if s else 0:7.1f}")
print("\nover by kind (told ≤ 30)")
k = c.defaultdict(lambda: [0, 0, 0])
for r in R:
    t = int(r[7]); m = int(r[10]) / 60
    if t <= 30 and int(r[12]): e = k[(t, r[8])]; e[0] += 1; e[1] += m > t; e[2] = max(e[2], m)
for (t, n), e in sorted(k.items()): print(f"{t:4} {n:18} {e[1]:5}/{e[0]:<5} worst {e[2]:.1f}")
