# python3 build.py people.json : puts the engine's plans into the page.
import sys, json, pathlib
here = pathlib.Path(__file__).parent; people = json.load(open(sys.argv[1]))
for who in people:
    for key, plan in who["plans"].items():
        total = sum(int(i[2]) for i in plan["items"]) / 60
        if abs(total - plan["minutes"]) > 1: print("times don't add up:", who["name"], key, plan["title"], plan["minutes"], round(total, 1))
page = here / "page.html"
if page.exists(): (here / "index.html").write_text(page.read_text().replace("/*PEOPLE*/", json.dumps(people, separators=(",", ":"), ensure_ascii=False)))
print(sum(len(w["plans"]) for w in people), "plans")
