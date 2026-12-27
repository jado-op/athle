# English still showing in another language's screens. Reads the "-text.txt" files that ReviewPicturesUITests writes
# (every text on a screen, in the order shown) and lists the ones with a word group that l10n/<lang>.json translates.
# A finding is a hint, not a verdict: names, sport words and what the athlete typed stay as they are.
#   python3 -I tools/english-left.py <repo root> <lang> '<folder>/n_de-*-text.txt'
import json,re,sys,glob,os
root,lang,pat=sys.argv[1:4]
tr=json.load(open(root+f'/l10n/{lang}.json'))
c=root+f'/l10n/{lang}.content.json'
if os.path.exists(c): tr={**json.load(open(c)),**tr}
own=set()
for v in tr.values(): own|=set(re.findall(r"[a-z']+",str(v).lower()))
keys={k.strip(' .').lower():v for k,v in tr.items() if v and isinstance(v,str) and '%' not in k and v.strip()!=k.strip() and len(k.strip())>2}
seen={}
for f in sorted(glob.glob(pat)):
    for l in open(f):
        m=re.match(r'\[\w\] (.*) @-?\d+,',l)
        if not m: continue
        t=m[1]; hit=None
        words=re.findall(r"[A-Za-z']+",t)
        for n in range(min(len(words),12),0,-1):
            for i in range(len(words)-n+1):
                p=' '.join(words[i:i+n]).lower()
                if p in keys and not all(w.lower() in own for w in words[i:i+n]): hit=p;break
            if hit: break
        if hit and t not in seen: seen[t]=(hit,os.path.basename(f))
for t,(h,f) in seen.items(): print(f'{h!r:40} {t[:150]!r} {f}')
