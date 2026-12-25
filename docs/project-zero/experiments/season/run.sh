#!/bin/sh
# sh run.sh <repo or worktree> <empty work dir>. Needs Docker (swift:6.0) and python3; content packs built (content/dist).
set -eu
REPO=$1; WORK=$2; HERE=$(cd "$(dirname "$0")" && pwd); S=$REPO/app/Shared/Sources
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$WORK/Sources/sim" copy
cp "$REPO"/devportal/engine/Sources/aos-engine/*.swift "$WORK/Sources/sim/"
AOS_REPO=$REPO sh "$REPO/tools/engine-sources.sh" "$WORK/Sources/facts" copy
cp "$HERE/facts.swift" "$WORK/Sources/facts/main.swift"
# App files that mix Foundation code with app code: only the parts named here, unchanged.
awk '/Downloads and reads the calendar/{skip=1} skip&&/^}/{skip=0} !skip{print}' "$S/CalendarImport.swift" > "$WORK/Sources/facts/CalendarImport.swift"
{ echo "import Foundation"; awk '/^public enum DayKey/,/^}/' "$S/ProgressModels.swift"; awk '/^public enum IllnessReturn/,/^}/' "$S/SeasonPrograms.swift"; } > "$WORK/Sources/facts/DayKey.swift"
cp "$S/DayStatus.swift" "$WORK/Sources/facts/"
printf '// swift-tools-version:5.9\nimport PackageDescription\nlet package = Package(name: "season", targets: [.executableTarget(name: "sim", path: "Sources/sim"), .executableTarget(name: "facts", path: "Sources/facts")])\n' > "$WORK/Package.swift"
python3 "$HERE/journeys.py" "$WORK/journeys"; mkdir -p "$WORK/out"
docker run --rm -v "$WORK":/w -v "$REPO/content/dist":/packs:ro -e AOS_CONTENT_DIST=/packs -w /w swift:6.0 sh -c '
  swift build -c release 2>&1 | grep -E "error|Complete" >&2
  for f in journeys/*.json; do .build/release/sim simulate < "$f" > "out/$(basename "$f")"; done
  .build/release/facts > facts.md'
{ printf '# What the app reads: Tell, calendar files, time zones\n\nMade by `run.sh` from the app code. All sentences and events are invented.\n\n'; cat "$WORK/facts.md"; } > "$WORK/facts-page.md"
python3 "$HERE/report.py" "$WORK/out" > "$WORK/journeys.md"
