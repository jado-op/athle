#!/usr/bin/env python3
"""Rewrites TellSpelling.parserWords: every word in TellParser.swift's and TellGuard.swift's string literals, so Tell ATHLE's
typo correction never "corrects" a word the parser reads. Run after adding words to the parser."""
import pathlib, re
root = pathlib.Path(__file__).resolve().parent.parent / "app/Shared/Sources"
# Comments aren't words the parser reads; in patterns "\\b", "\\w" and the like aren't letters.
src = "\n".join(re.sub(r"^\s*///?.*$", "", (root / f).read_text(), flags=re.M) for f in ("TellParser.swift", "TellGuard.swift"))
src = re.sub(r"\\#?\(\w+(\.\w+)?\)", " ", src)
src = re.sub(r"\\[bBdDsSwW]", " ", src)
words = sorted({w for lit in re.findall(r'"((?:[^"\\]|\\.)*)"', src) for w in re.findall(r"[a-zäöüß]+", lit.lower()) if len(w) >= 3})
lines, cur = [], ""
for w in words:
    if len(cur) + len(w) + 1 > 120:
        lines.append(cur.strip()); cur = ""
    cur += w + " "
lines.append(cur.strip())
body = " \\\n    ".join(lines)
path = root / "TellSpelling.swift"
text = path.read_text()
new = re.sub(r'(static let parserWords = """\n    ).*?(\n    """)', lambda m: m.group(1) + body + m.group(2), text, flags=re.S)
path.write_text(new)
print(f"{len(words)} words")
