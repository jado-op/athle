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
        case sport, position, sportFit, goal, motivation, season, seasonPlan, equipment, experience, planInputs, twinLearns, device, connect, campus, appearance, reminder, privacy, finishing, tour
    }

    @State private var step: Step = .sport
    @State private var goal: String?
    @State private var motivation: String?
    @AppStorage(AppAppearance.storageKey) private var darkMode = false
    @State private var sportSlug: String?
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    @State private var seasonStart = Date.now
    @State private var seasonEnd = Date.now
    @State private var equipment: Set<String> = []
    @State private var trainsUnderCoach: Bool?
    @State private var experience: ExperienceAnswer?
    /// "Do you track sleep or training with a device?" (owner, 2026-12-15) and which ones.
    @State private var tracksWithDevice: Bool?
    @State private var devices: Set<TrackingDevice> = []
    /// 0…1 while the first plan is built (the count on the last page).
    @State private var built = 0.0
    @State private var started = false
    /// The morning reminder's time, minutes after midnight (the app's default, 7:15).
    @State private var reminderMinutes = ReminderScheduler.settings.checkInHour * 60 + ReminderScheduler.settings.checkInMinute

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
                    buttonEnabled: sportSlug != nil, onBack: backToAccount, tone: .game, onContinue: chooseSport
                ) {
                    SportChooser(selection: $sportSlug)
                }
            case .position:
                QuestionStep(
                    progress: progress, question: sport?.positions.isEmpty == false ? "What position do you play?" : "How do you play?",
                    hint: sport?.positions.isEmpty == false ? "Each position needs different things — a goalkeeper trains differently from a midfielder." : "Your plan uses the drills for the way you play.",
                    onBack: { go(.sport) }, tone: .game, onContinue: { go(.sportFit) }
                ) {
                    if let sport {
                        PositionChooser(sport: sport, selection: $positionSlug, format: $formatSlug)
                    }
                }
            case .sportFit:
                QuestionStep(
                    progress: progress, question: sport.map { tr("Built for \($0.name)") } ?? tr("Built for your sport"),
                    onBack: { go(sport?.hasRoleChoice == true ? .position : .sport) }, tone: .game, onContinue: { go(.goal) }
                ) {
                    if let sport {
                        SportFitGraphic(sportSlug: sport.slug, sportName: sport.name,
                                        positionName: sport.positions.first { $0.slug == positionSlug }?.name)
                    }
                }
            case .goal:
                QuestionStep(
                    progress: progress, question: "What do you want to work on?",
                    hint: "Pick a focus for your setup preview. This won’t change your training plan.",
                    buttonEnabled: goal != nil, onBack: { go(.sportFit) }, tone: .training,
                    secondaryTitle: "Skip", onSecondary: { goal = nil; motivation = nil; go(.season) },
                    onContinue: { go(.motivation) }
                ) {
                    SetupAnswers(options: ["Build strength", "Improve endurance", "Sharpen my skills", "Train consistently"],
                                 selection: $goal)
                        .onChange(of: goal) { _, _ in motivation = nil }
                }
            case .motivation:
                QuestionStep(
                    progress: progress, question: "Why does that matter to you?", hint: goal,
                    buttonEnabled: motivation != nil, onBack: { go(.goal) }, tone: .mind,
                    secondaryTitle: "Skip", onSecondary: { motivation = nil; go(.season) },
                    onContinue: { go(.season) }
                ) {
                    SetupAnswers(options: ["Feel more confident", "Prepare for competition", "Support my team", "Enjoy my sport more"],
                                 selection: $motivation)
                }
            case .season:
                QuestionStep(
                    progress: progress, question: "When's your season?", hint: sport.map { tr("We filled in the usual dates for \($0.name). Adjust them to your team's.") }
                         ?? tr("We filled in the usual dates for your sport. Adjust them to your team's."),
                    onBack: { go(goal == nil ? .goal : .motivation) }, tone: .game, onContinue: { go(.seasonPlan) }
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
                    onBack: { go(.seasonPlan) }, tone: .training, onContinue: { go(.experience) }
                ) {
                    EquipmentChooser(selection: $equipment)
                }
            case .experience:
                // Decides sets, reps, jumps and which lifts are offered from the first workout, so it is asked before
                // it, never assumed. "Not sure" is an answer: the plan then starts the careful way.
                QuestionStep(
                    progress: progress, question: "How long have you been lifting?", hint: "Your first workouts follow this. Change it anytime in Me.",
                    buttonEnabled: experience != nil, onBack: { go(.equipment) }, tone: .training, onContinue: { go(.planInputs) }
                ) {
                    ExperienceChooser(selection: $experience)
                }
            case .planInputs:
                QuestionStep(
                    progress: progress, question: "Every day is decided fresh",
                    hint: "Each morning ATHLE reads these and picks today's workout. When one changes, the plan follows.",
                    onBack: { go(.experience) }, tone: .body, onContinue: { go(.twinLearns) }
                ) {
                    PlanInputsGraphic()
                        .padding(.vertical, Space.m)
                }
            case .twinLearns:
                QuestionStep(
                    progress: progress, question: "Your twin learns you",
                    hint: "The more you check in, the more it knows. It only ever compares you with yourself.",
                    onBack: { go(.planInputs) }, tone: .mind, onContinue: { go(.device) }
                ) {
                    TwinTimelineGraphic()
                }
            case .device:
                QuestionStep(
                    progress: progress, question: "Do you track sleep or training with a device?",
                    hint: "A watch, band or ring. It lets ATHLE read your sleep, heart and workouts instead of asking.",
                    buttonTitle: "Continue",
                    buttonEnabled: tracksWithDevice == false || (tracksWithDevice == true && !devices.isEmpty),
                    onBack: { go(.twinLearns) }, tone: .body, onContinue: chooseDevices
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
                    onBack: { go(.device) }, tone: .body, onContinue: { go(.campus) }
                ) {
                    TrackingDeviceConnect(devices: devices)
                }
            case .campus:
                QuestionStep(
                    progress: progress, question: "Learn why it works",
                    hint: "Short lessons in four areas. The first ones are picked from what your twin reads. Three a day are free.",
                    onBack: { go(tracksWithDevice == true && !devices.isEmpty ? .connect : .device) }, tone: .mind,
                    onContinue: { go(.appearance) }
                ) {
                    CampusAreasGraphic()
                }
            case .appearance:
                QuestionStep(
                    progress: progress, question: "Choose your look",
                    hint: "Switch anytime in Me → Settings.",
                    onBack: { go(.campus) }, tone: .calm, onContinue: { go(.reminder) }
                ) {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        VStack(alignment: .leading, spacing: Space.s) {
                            Text(sport?.name ?? "ATHLE").font(.headline)
                            if let goal { Text(goal).font(.title2.weight(.medium)) }
                            if let motivation {
                                Label { Text(motivation) } icon: { Image(systemName: "heart") }
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                        VStack(spacing: Space.s) {
                            ForEach([false, true], id: \.self) { dark in
                                Button { darkMode = dark } label: {
                                    OptionRow(title: dark ? "Dark mode" : "Light mode", systemImage: dark ? "moon" : "sun.max",
                                              isSelected: darkMode == dark)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            case .reminder:
                QuestionStep(
                    progress: progress, question: "One reminder in the morning?",
                    hint: "Tap it and the check-in opens. Change the time any time in Me → Reminders.",
                    buttonTitle: "Remind me", onBack: { go(.appearance) }, tone: .body,
                    secondaryTitle: "Not now", onSecondary: { answerReminder(false) },
                    onContinue: { answerReminder(true) }
                ) {
                    VStack(spacing: Space.l) {
                        ReminderPreview(time: Bedtime.label(reminderMinutes))
                        #if os(iOS)
                        DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(.compact)
                            .foregroundStyle(AppTheme.ink)
                            .cardStyle(padding: Layout.tile)
                        #endif
                    }
                }
            case .privacy:
                QuestionStep(
                    progress: progress, question: "Your data stays yours",
                    buttonTitle: "Build my plan", onBack: { go(.reminder) }, tone: .calm, onContinue: finish
                ) {
                    PrivacyGraphic()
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
                    // The number changes in place, never rolls: a roll per step left every digit mid-motion
                    // and unreadable (owner, 2026-12-15). Only the bar moves.
                    Text(verbatim: "\(Int((built * 100).rounded()))")
                        .font(.system(size: 76, weight: .thin))
                        .monospacedDigit()
                        .contentTransition(.identity)
                        .animation(nil, value: built)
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
                buildRow(sport.map { tr("Your \($0.name) profile") } ?? tr("Your sport profile"), done: built >= 0.25)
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
        if tracksWithDevice == true, !devices.isEmpty { go(.connect) } else { go(.campus) }
    }

    /// The morning reminder (owner, 2026-12-15): asked once here, so Home doesn't ask again.
    private func answerReminder(_ wanted: Bool) {
        UserDefaults.standard.set(true, forKey: ReminderOfferCard.answeredKey)
        go(.privacy)
        guard wanted else { return }
        let minutes = reminderMinutes
        Task {
            guard await ReminderScheduler.requestAuthorization() else { return }
            var settings = ReminderScheduler.settings
            settings.checkInEnabled = true
            settings.checkInHour = minutes / 60
            settings.checkInMinute = minutes % 60
            ReminderScheduler.settings = settings
            NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        }
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                reminderMinutes = (parts.hour ?? 7) * 60 + (parts.minute ?? 15)
            }
        )
    }

    /// Back from the first setup page: the account choice was wrong (or "without an account" was a
    /// mis-tap). Nothing is set up yet, so the phone forgets this athlete and onboarding opens on the
    /// account page again. A signed-in account stays on the server; signing in again brings it back.
    private func backToAccount() {
        OnboardingView.resumeAtSignIn = athlete.birthDate
        let context = modelContext
        Task { await LocalWipe.wipe(context: context, keepParentConsent: true) }
    }

    private func chooseSport() {
        guard let sport else { return }
        let defaults = SeasonDefaults.dates(for: sport)
        seasonStart = defaults.start
        seasonEnd = defaults.end
        positionSlug = nil
        formatSlug = nil
        go(sport.hasRoleChoice ? .position : .sportFit)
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
                // Quick at first, slower towards the end, a short breath as each step is ticked —
                // about four seconds in all, slow enough to read every number.
                let share = Double(tick) / 100
                let pause = 18 + 42 * share * share + (tick % 25 == 0 ? 260 : 0)
                withAnimation(.linear(duration: pause / 1000)) { built = share }
                try? await Task.sleep(for: .milliseconds(Int(pause)))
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
        experience?.save()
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

/// Keep the English keys stable while Text resolves them in the current app language.
struct SetupAnswers: View {
    let options: [String]
    @Binding var selection: String?

    var body: some View {
        VStack(spacing: Space.s) {
            ForEach(options, id: \.self) { option in
                Button { selection = option } label: {
                    OptionRow(title: option, isSelected: selection == option)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
