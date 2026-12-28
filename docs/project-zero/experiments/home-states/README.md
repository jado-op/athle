# What the redesign's Home card says

Runs `NowCard` from Jacob's branch `claude/ux-fixes` (commit `4971bba`) on 31 made-up days and prints its words. Used in [Home](../../stage-7/01-home.md).

1. Take that branch, build its content (`cd content && npm ci && npm run build`).
2. `sh tools/engine-sources.sh <dir>/Sources/Engine copy`, add a `Package.swift` with a library `Engine` and a test target, and put `HomeStatesTests.swift` in the test folder.
3. `swift test`. The lines start with `ROW`; `SILENT` lists the engine reasons without a sentence.

It needs no phone. It shows words, not looks.
