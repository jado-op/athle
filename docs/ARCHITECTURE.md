# ATHLE architecture and ownership

[Product authority](../CLAUDE.md) · [validation commands](TESTING.md) · [assignment scope](ENGINEERING-WORKFLOW.md).
Paths below are relative to app/Shared/Sources for Swift unless qualified. Follow existing owners of state.
Never create a second prescribing engine, generated source of truth or learner database.

| Component and source | Responsibility, interfaces and constraints | Stage and evidence to check |
|---|---|---|
| iPhone, app/project.yml, MeView.swift, ProGate.swift | XcodeGen targets and entitlements. Local SwiftData, defaults and Keychain. Preserve consent, free safety and denied permissions. | Built. Check iOS tests, UI and device matrix. |
| Watch, app/ATHLEWatch/Sources/WorkoutManager.swift and WatchSessionView.swift | HealthKit live session and workout ID, phone import, avoid duplicate records. Degrade on permission denial. | Maintenance. Watch build and paired-device tests. |
| WorkoutEngine.swift, SessionBuilder.swift | Context, schedule, check-in and Twin → SessionDecision → ordered blocks → explanation. Owns prescriptions and safety filters. | 2.7 validation freeze. [Engine evidence](ENGINE-VALIDATION-2.7.md), harness and simulation. |
| TwinAgent.swift, TwinKnowledgeStore.swift, TwinAnalysis.swift | Private personal evidence and TrainingDay input. May ease training, never escalate it. Keep causal uncertainty and traceability. | Built. Test sparse and conflicting signals and deletion. |
| CampusCatalog.swift, CampusPack.swift, CampusGraph.swift, CampusExtras.swift | Eligibility, lessons, graph and optional review. Content comes from content/src/campus. Never steer training from reading. | 3.1B. [Project 3](CAMPUS-PROJECT-3.md), Campus and cache tests. |
| MindsetViews.swift, Mindset.swift, ReflectionInsight.swift | Evening experience and explicitly saved reflections in sealed mindset. Campus reflection prompts remain unsaved. | Built. Check day boundary, restore and reset. |
| TellParser.swift, TellModelReader.swift | On-device proposals plus rule checks. User confirmation before changing state. Preserve safety and question intent. | Built. Test parser, language, unsupported-device and health input paths. |
| content/src/catalogue.js, sports.js, poses.js, rig3d.js | Authored drills, sport coverage and poses. Rig rendering mirrors Swift. | [Figure work](FIGURE-HANDOVER.md). Check clipping, stills, coverage and variants. |
| content/scripts/build.mjs, content/src/campus/index.js | Authoring → validated generated Swift and packs. Update release metadata from final sources. | Built. Verify manifests, translations and reproducible hashes. |
| backend/src/routes/campus.js, CampusPackUpdater.swift | Signed Campus manifest, pinned key, version/feature checks and payload hash before cache. Other packs have different checks. | Live evidence in [releases](RELEASES.md). Check offline and corrupt-cache behavior. |
| backend/src/app.js, backend/prisma/schema.prisma, backend/src/lib/requireAuth.js | Express, Prisma, Postgres, authenticated account and consent boundaries. Separate admin roles in routes/admin.js. | Built. Backend tests and server-only migration checks. |
| CloudSync.swift, CloudSeal.swift, LocalWipe.swift, backend/src/routes/state.js | Sealed settings groups and per-document sync. Weekly summary counts separate. Keep raw health and private learning evidence out of public records. | [Open reset and sync risks](CAMPUS-AUDIT-EF1.md). Test offline, multi-device, plaintext refusal and account deletion. |
| devportal/server.mjs, public/app.js under devportal, devportal/engine, tools/engine-sources.sh | Internal knowledge view and lab. Reuse the production Foundation sources. Mirror new TrainingDay inputs in the lab. | Inspector data generated. Check live UI separately. Synthetic suites cannot prove effectiveness. |
| .github/workflows, tools/asc.mjs, backend/ | GitHub owns engineering state, check and packs validate, testflight assigns upload numbers. Authorized server session owns deployment. | [Release evidence](RELEASES.md), [deployment](BACKEND-DEPLOY.md). |

Historical [BUILD-PLAN](BUILD-PLAN.md) and [V6](VERSION-6.md) remain design context. Check later decisions first.
