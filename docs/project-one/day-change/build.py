# python3 build.py combos.tsv : puts the engine's plans into the page.
import sys, json, pathlib
here = pathlib.Path(__file__).parent; plans = {}
for line in open(sys.argv[1]):
    if not line.startswith('P\t'): continue
    _, key, title, minutes, items = line.rstrip('\n').split('\t')
    plans[key] = [title, int(minutes), [i.split('~') for i in items.split('|') if i]]
page = here / 'page.html'
if page.exists(): (here / 'index.html').write_text(page.read_text().replace('/*PLANS*/', json.dumps(plans, separators=(',', ':'), ensure_ascii=False)))
print(len(plans), 'plans')
