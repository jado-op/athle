#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0), python3 and built content packs. Rebuilds index.html.
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); T=$WORK/Sources/signature
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$T" copy
python3 - "$REPO/devportal/engine/Sources/aos-engine/main.swift" "$HERE/situations.swift" "$T/main.swift" <<'P'
import sys
s = open(sys.argv[1]).read().split("// MARK: - Meta")[0]
def after(line, extra):
    global s
    assert s.count(line) == 1, line; s = s.replace(line, line + extra)
after("    var day = trainingDay(s)\n", "    day.context.minutes = s.availableMinutes   // told by the athlete, as in TodayEngine\n    day.availableMinutes = nil\n")
# What each exercise adds to the session's length, from the app's one duration model.
after("SessionBuilder.build(decision, day: day, kit: mutableKit)\n", """    let ordered = (session?.items ?? []).sorted { $0.order < $1.order }
    let upTo = (0...ordered.count).map { SessionDuration.of(Array(ordered.prefix($0)), loaded: { catalogue.item($0).map(SessionDuration.isLoaded) ?? false }, conditioningMinutes: decision.conditioning.map { _ in 0 }).totalSeconds }
    itemSeconds = zip(upTo.dropFirst(), upTo).map { $0 - $1 }
""")
s = s.replace("func plan(_ s: Scenario)", "nonisolated(unsafe) var itemSeconds: [Int] = []\nfunc plan(_ s: Scenario)")
open(sys.argv[3], "w").write(s + open(sys.argv[2]).read())
P
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "signature", targets: [.executableTarget(name: "signature", path: "Sources/signature")])\n' > "$WORK/Package.swift"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build 2>&1 | grep -E "error:|Build" | tail -30 >&2; .build/debug/signature > people.json'
python3 "$HERE/build.py" "$WORK/people.json"
