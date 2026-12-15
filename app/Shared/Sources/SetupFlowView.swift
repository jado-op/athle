import SwiftData
import SwiftUI

/// §15 onboarding after sign-in: "pick your sport, then position → season
/// dates (with sensible defaults per sport, editable) → equipment you
/// actually have access to → do you train under a coach → downloads your
/// sport pack." Only the sport choice is required; everything else has a
/// sensible default and a Skip.
@MainActor
public struct SetupFlowView: View {
    let athlete: Athlete
    @Environment(\.modelContext) private var modelContext

    private enum Step: Int, CaseIterable {
        case sport, position, season, seasonPlan, equipment, planInputs, device, connect, finishing, tour
    }

    @State private var step: Step = .sport
    @State private var sportSlug: String?
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    @State private var seasonStart = Date.now
    @State private var seasonEnd = Date.now
    @State private var equipment: Set<String> = []
    @State private var trainsUnderCoach: Bool?
    /// "Do you track sleep or training with a device?" (owner, 2026-12-15) and which ones.
    @State private var tracksWithDevice: Bool?
    @State private var devices: Set<TrackingDevice> = []
    /// 0…1 while the first plan is built (the count on the last page).
    @State private var built = 0.0
    @State private var started = false

    public init(athlete: Athlete) {
        self.athlete = athlete
    }

    private var sport: SportInfo? { sportSlug.flatMap { allSportsBySlug[$0] } }

    /// One bar across the whole first run: age and sign-in filled the first 40%.
    private var progress: Double {
        0.4 + 0.6 * Double(step.rawValue + 1) / Double(Step.finishing.rawValue)
    }

    public var body: some View {
        Group {
            switch step {
            case .sport:
                QuestionStep(
                    progress: progress, question: "What's your sport?", hint: "Your plan is built around it. Add more sports later in Me.",
                    buttonEnabled: sportSlug != nil, tone: .game, onContinue: chooseSport
                ) {
                    SportChooser(selection: $sportSlug)
                }
            case .position:
                QuestionStep(
                    progress: progress, question: sport?.positions.isEmpty == false ? "What position do you play?" : "How do you play?",
                    hint: sport?.positions.isEmpty == false ? "Each position needs different things — a goalkeeper trains differently from a midfielder." : "Your plan uses the drills for the way you play.",
                    onBack: { go(.sport) }, tone: .game, onContinue: { go(.season) }
                ) {
                    if let sport {
                        PositionChooser(sport: sport, selection: $positionSlug, format: $formatSlug)
                    }
                }
            case .season:
                QuestionStep(
                    progress: progress, question: "When's your season?", hint: tr("We filled in the usual dates for \(sport?.name ?? "your sport"). Adjust them to your team's."),
                    onBack: { go(sport?.hasRoleChoice == true ? .position : .sport) }, tone: .game, onContinue: { go(.seasonPlan) }
                ) {
                    SeasonEditor(start: $seasonStart, end: $seasonEnd)
                }
            case .seasonPlan:
                // Picture page (owner, 2026-12-15, after Cal AI): the athlete's own season, how the plan follows it.
                QuestionStep(
                    progress: progress, question: "Your plan follows your season",
                    onBack: { go(.season) }, tone: .game, onContinue: { go(.equipment) }
                ) {
                    VStack(alignment: .leading, spacing: Space.m) {
                        SeasonPlanChart(start: seasonStart, end: seasonEnd)
                            .cardStyle()
                        Text("More strength work before the season, short sessions that keep it during the season, lighter weeks after it.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            case .equipment:
                QuestionStep(
                    progress: progress, question: "What can you train with?", hint: "Only pick what you actually have access to. Nothing is fine too.",
                    onBack: { go(.seasonPlan) }, tone: .training, onContinue: { go(.planInputs) }
                ) {
                    EquipmentChooser(selection: $equipment)
                }
            case .planInputs:
                QuestionStep(
                    progress: progress, question: "Every day is decided fresh",
                    hint: "Each morning ATHLE reads these and picks today's workout. When one changes, the plan follows.",
                    onBack: { go(.equipment) }, tone: .body, onContinue: { go(.device) }
                ) {
                    PlanInputsGraphic()
                        .padding(.vertical, Space.m)
                }
            case .device:
                QuestionStep(
                    progress: progress, question: "Do you track sleep or training with a device?",
                    hint: "A watch, band or ring. It lets ATHLE read your sleep, heart and workouts instead of asking.",
                    buttonTitle: tracksWithDevice == true ? "Continue" : "Finish setup",
                    buttonEnabled: tracksWithDevice == false || (tracksWithDevice == true && !devices.isEmpty),
                    onBack: { go(.planInputs) }, tone: .body, onContinue: chooseDevices
                ) {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        HealthFlowGraphic()
                            .padding(.vertical, Space.s)
                        TrackingDeviceQuestion(tracks: $tracksWithDevice, devices: $devices)
                    }
                }
            case .connect:
                QuestionStep(
                    progress: progress, question: devices.count > 1 ? "Connect your devices" : "Connect your device",
                    hint: "Once now, and new data comes in by itself.",
                    buttonTitle: "Finish setup", onBack: { go(.device) }, tone: .body, onContinue: finish
                ) {
                    TrackingDeviceConnect(devices: devices)
                }
            case .finishing:
                finishingView
            case .tour:
                // How ATHLE works, before the first look at the app (owner, 2026-12-15). Skip starts it too.
                AppTourView(onFinish: startApp, finishTitle: "Open my plan")
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
    }

    /// The last page (owner, 2026-12-15, after Cal AI's "creating your plan"): a count to 100 % and what is being
    /// put together, each ticked as it is done. The count follows the real work: it holds at 90 % until the sport's
    /// library is in (at most a few seconds) and the plan is saved at 100 %.
    private var finishingView: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            Spacer()
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: "\(Int((built * 100).rounded()))")
                        .font(.system(size: 76, weight: .thin))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(AppTheme.ink)
                    Text(verbatim: "%")
                        .font(.title2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Text("Building your plan")
                    .scaledFont(size: 30, weight: .semibold, relativeTo: .largeTitle)
                    .foregroundStyle(AppTheme.ink)
                StepProgressBar(progress: built)
                    .padding(.top, Space.xs)
            }
            .accessibilityElement(children: .combine)
            VStack(alignment: .leading, spacing: Space.m) {
                buildRow(tr("Your \(sport?.name ?? "sport") profile"), done: built >= 0.25)
                buildRow("Season phases and game days", done: built >= 0.5)
                buildRow("This week's workouts", done: built >= 0.75)
                buildRow("Your exercise library", done: built >= 1)
            }
            Spacer()
            Spacer()
        }
        .padding(.horizontal, Layout.page)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appScreen(.hero)
    }

    private func buildRow(_ title: String, done: Bool) -> some View {
        HStack(spacing: Space.m) {
            CheckPuck(on: done)
            Text(title)
                .font(.body)
                .foregroundStyle(done ? AppTheme.ink : AppTheme.secondaryText)
            Spacer(minLength: 0)
        }
        .animation(.easeOut(duration: 0.2), value: done)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(done ? .isSelected : [])
    }

    private func go(_ next: Step) {
        step = next
    }

    private func chooseDevices() {
        TrackingDevice.saved = tracksWithDevice == true ? devices : []
        if tracksWithDevice == true, !devices.isEmpty { go(.connect) } else { finish() }
    }

    private func chooseSport() {
        guard let sport else { return }
        let defaults = SeasonDefaults.dates(for: sport)
        seasonStart = defaults.start
        seasonEnd = defaults.end
        positionSlug = nil
        formatSlug = nil
        go(sport.hasRoleChoice ? .position : .season)
    }

    private func finish() {
        guard let sport else { return }
        built = 0
        go(.finishing)
        Task {
            // The library downloads in the background; a slow signal never
            // holds the first plan for more than a few seconds (the sport's
            // profile is compiled in).
            let context = modelContext
            Task { await SportPackInstaller.install(slug: sport.slug, context: context) }
            for tick in 1...100 {
                if tick == 91 {
                    for _ in 0..<10 {
                        if (try? DownloadedPackRecorder(context: context).isDownloaded(slug: sport.slug, atLeastVersion: 0)) == true { break }
                        try? await Task.sleep(for: .milliseconds(500))
                    }
                }
                withAnimation(.easeOut(duration: 0.03)) { built = Double(tick) / 100 }
                try? await Task.sleep(for: .milliseconds(28))
            }
            try? await Task.sleep(for: .milliseconds(450))
            go(.tour)
        }
    }

    /// Saves the setup; the root view then opens the app on Home.
    private func startApp() {
        guard let sport, !started else { return }
        started = true
        athlete.equipmentAvailable = Array(equipment).sorted()
        athlete.trainsUnderCoach = trainsUnderCoach ?? false
        modelContext.insert(AthleteSport(
            sportSlug: sport.slug, positionSlug: positionSlug, formatSlug: formatSlug,
            seasonStart: seasonStart, seasonEnd: seasonEnd, isPrimary: true, athlete: athlete
        ))
        try? modelContext.save()
    }
}

/// Downloads one sport's pack if it can. §3 offline-first: the sport's
/// profile is compiled in, so a failed download never blocks anything.
@MainActor
enum SportPackInstaller {
    static func install(slug: String, context: ModelContext) async {
        let client = APIClient(baseURL: AppConfig.backendBaseURL)
        let downloader = PackDownloader(client: client, packsDirectory: AppConfig.packsDirectory())
        guard let manifest = try? await downloader.fetchManifest() else { return }
        for pack in manifest.packs where pack.slug == slug || pack.slug == "core" {
            if (try? await downloader.download(slug: pack.slug, manifest: manifest)) != nil {
                try? DownloadedPackRecorder(context: context).record(slug: pack.slug, version: pack.version)
            }
        }
    }
}
