# Capabilities and reproducible checks

Check git, gh, node -v, npm -v, swift --version, xcodebuild -version, xcodegen and docker info
locally. Never publish tokens, environment dumps or paths. Probe actual capabilities each session.
Dominik's Codex snapshot: Node 22.24, Swift 6.3.3 CLI, gh and Git available. No full Xcode, XcodeGen,
Docker or attached-device evidence. Jacob's designated Mac runs native checks. Server deployment is separate.

Node 22 supports the Codex bootstrap and content. Backend requires >=20 <21. check.yml and
packs use Node 20. simulation.yml uses 22. Select a managed Node 20 for CI parity. The wrapper uses an
active Node 20 or installed Homebrew node@20 and otherwise stops. Do not change engine requirements silently.
Run commands from the root in an authorized isolated checkout. Builds and dependency installation write files.

| Scope | Command or evidence |
|---|---|
| Coordination | `node --test tools/coordination.test.mjs`, `node tools/agent-start.mjs --json`, `git diff --check` |
| Campus | `(cd content && node --test test/campus*.test.js)` |
| Catalogue, codegen, packs | `tools/with-ci-node.sh sh -ec 'cd content && npm ci && npm test && npm run build && npm run verify'` |
| Backend | `tools/with-ci-node.sh sh -ec 'cd backend && npm ci && npx prisma generate && npm test'` in a disposable test environment |
| Localization | `node tools/l10n.mjs status`. Authorized edits only: extract, translate sources, build, rerun status and inspect diff. |
| Engine | After content build, `sh tools/engine-harness.sh` with Docker swift:6.0. Verify actual test totals. |
| Simulation | Follow [.github/workflows/simulation.yml](../.github/workflows/simulation.yml) in order for Docker mounting, copying Foundation sources, release build and seed comparison. In that container run `.build/release/aos-engine suite /repo/devportal/sim/selftest /w/selftest` then `.build/release/aos-engine suite /repo/devportal/sim/scenarios /w/results`. Inspect exits, injected faults and severity. Run `(cd devportal/sim && python3 -B test_metrics.py)` for metrics. |
| Native | Authorized Mac: `sh tools/local-check.sh` for content, XcodeGen, iPhone unit tests and unsigned Watch. For UI use the exact simulator selection and xcodebuild invocation in [check.yml](../.github/workflows/check.yml) job ui-tests. Other sessions inspect actual CI jobs. |
| CI and releases | `gh run list -w check.yml -L 3`, `gh run view RUN_ID --json headSha,jobs`, repeat for packs and testflight. Verify all relevant steps, artifact inputs and [release ledger](RELEASES.md). No dispatch from status. |

Verify device-only behavior on actual hardware, including paired Watch, Health permissions, accessibility, offline
restore and two-device deletion. Record unavailable checks as pending. Simulation and AI review are separate from
professional review. The branch workflow proposal does not authorize PRs, uploads or new CI triggers.
