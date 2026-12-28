#!/usr/bin/env python3
"""Rewrites TellSpelling.parserWords: every word in TellParser.swift's string literals, so Tell ATHLE's
typo correction never "corrects" a word the parser reads, and TellSpelling.guardWordList the same from TellGuard.swift
(only left alone, never a target of a correction). Run after adding words to either file."""
import pathlib, re
root = pathlib.Path(__file__).resolve().parent.parent / "app/Shared/Sources"
# Comments aren't words the parser reads; in patterns "\\b", "\\w" and the like aren't letters.
src = re.sub(r"^\s*///?.*$", "", (root / "TellParser.swift").read_text(), flags=re.M)
src = re.sub(r"\\#?\(\w+(\.\w+)?\)", " ", src)
src = re.sub(r"\\[bBdDsSwW]", " ", src)
words = sorted({w for lit in re.findall(r'"((?:[^"\\]|\\.)*)"', src) for w in re.findall(r"[a-zäöüß]+", lit.lower()) if len(w) >= 3})
def wrapped(words):
    lines, cur = [], ""
    for w in words:
        if len(cur) + len(w) + 1 > 120:
            lines.append(cur.strip()); cur = ""
        cur += w + " "
    lines.append(cur.strip())
    return " \\\n    ".join(lines)
# TellGuard writes its words inside patterns: escapes and group marks go, "cancell?ed" and "minutes?" give both spellings.
guard = "\n".join(l for l in (root / "TellGuard.swift").read_text().splitlines() if not l.strip().startswith("//"))
found = set()
for lit in re.findall(r'"((?:[^"\\]|\\.)*)"', guard):
    plain = re.sub(r"\\p\{\w\}|\\.|\(\?[:!=]", " ", lit.lower())
    for text in (plain.replace("?", ""), re.sub(r"[a-zäöüß]\?", "", plain)):
        found |= {w for w in re.findall(r"[a-zäöüß]+", text) if len(w) >= 4}
found -= set(words)
path = root / "TellSpelling.swift"
text = path.read_text()
new = re.sub(r'(static let parserWords = """\n    ).*?(\n    """)', lambda m: m.group(1) + wrapped(words) + m.group(2), text, flags=re.S)
new = re.sub(r'(static let guardWordList = """\n    ).*?(\n    """)', lambda m: m.group(1) + wrapped(sorted(found)) + m.group(2), new, flags=re.S)
path.write_text(new)
print(f"{len(words)} words, {len(found)} left alone")
