# python3 build.py home.json : puts the engine's days and first workouts into the two pages.
import sys, json, pathlib
here = pathlib.Path(__file__).parent; data = json.load(open(sys.argv[1]))
css = (here / "phone.css").read_text()
# The app today: the pages of the recorded first start (soccer, position picked, a watch picked), one tap per page plus the choices.
today = {"pages": 28, "taps": "about 35"}
for name, value in [("home", data["home"]), ("first", {"starts": data["starts"], "sports": data["sports"]})]:
    page = (here / f"{name}.src.html").read_text()
    (here / f"{name}.html").write_text(page.replace("/*CSS*/", css).replace("/*TODAY*/", json.dumps(today)).replace("/*DATA*/", json.dumps(value, separators=(",", ":"), ensure_ascii=False)))
print(len(data["home"]), "days,", len(data["starts"]), "first pages")
