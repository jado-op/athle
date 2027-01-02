#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>: the same made-up athletes, weeks starting Monday and Sunday. Changes no app code: the
# week start is swapped only in a copy of the simulator. Needs Docker (swift:6.0), python3 and built content packs.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); mkdir -p "$WORK"
cp -r "$REPO/devportal/engine/." "$WORK/"; rm -rf "$WORK/monday" "$WORK/sunday"
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$WORK/Sources/aos-engine" copy
python3 - "$WORK/Sources/aos-engine/Simulation.swift" <<'P'
import sys
p = sys.argv[1]; s = open(p).read()
def swap(old, new, n):
    global s
    assert s.count(old) == n, (old, s.count(old)); s = s.replace(old, new)
swap("d - (weekday(d) - 1)", "d - (weekday(d) - 1 + sunday) % 7", 2)
swap("    c.firstWeekday = 2\n", "    c.firstWeekday = 2 - sunday\n", 1)
swap("private let simCalendar: Calendar = {", 'private let sunday = ProcessInfo.processInfo.environment["WEEK_START"] == "sunday" ? 1 : 0\nprivate let simCalendar: Calendar = {', 1)
open(p, "w").write(s)
P
docker run --rm -v "$WORK":/w -v "$REPO":/repo:ro -e AOS_CONTENT_DIST=/repo/content/dist -e SWIFT_DETERMINISTIC_HASHING=1 -w /w swift:6.0 sh -c '
  swift build -c release 2>&1 | grep -E "error:|Compiling|Build" | tail -5 >&2
  mkdir -p /tmp/half0 /tmp/half1; n=0; for f in /repo/devportal/sim/scenarios/*.json; do cp "$f" /tmp/half$((n % 2)); n=$((n + 1)); done
  for day in monday sunday; do for half in 0 1; do WEEK_START=$day .build/release/aos-engine suite /tmp/half$half /w/$day > /dev/null & done; done; wait'
python3 "$HERE/compare.py" "$WORK"
