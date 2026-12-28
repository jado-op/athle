import SwiftUI

/// "Hit your head?" (#40, F247): what to do now first — stop, tell an adult, see a doctor, the pause and every emergency
/// sign with the number — then the way back, step by step, closed until training is paused. Explains, never clears anyone.
struct ConcussionGuideContent: View {
    /// Nothing is chosen until the athlete taps a step or the athletic trainer recorded one.
    @State private var step = ConcussionGuide.chosenStep
    @State private var status = DayStatusStore.status()
    @State private var stepsOpen = DayStatusStore.status() == .concussion
    /// The step the athletic trainer recorded, when there is one.
    @State private var recorded: APIClient.RtpEntry?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                SafetyTitle(status == .concussion ? "Training is paused" : "Hit your head?",
                            subtitle: status == .concussion ? "Until a doctor clears you." : "When in doubt, sit it out.")
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(Array(ConcussionGuide.now.enumerated()), id: \.offset) { index, line in
                        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                            Text(verbatim: "\(index + 1)").foregroundStyle(AppTheme.secondaryText).monospacedDigit()
                            Text(line).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.title3)
                        .accessibilityElement(children: .combine)
                    }
                }
                TrainingPauseControl(status: $status)
                emergencySigns
                if let recorded {
                    Label(tr("Your athletic trainer recorded step \(recorded.step)\(recorded.note.map { ": \($0)" } ?? "")"), systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle(padding: Layout.tile)
                }
                comingBack
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xl)
            .containerRelativeFrame(.horizontal)
        }
        .appScreen()
        .onChange(of: status) { _, now in
            if now == .concussion { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { stepsOpen = true } }
            PainIntake.changed()
        }
        .task {
            guard let token = try? KeychainTokenStore().read(),
                  let entries = try? await APIClient(baseURL: AppConfig.backendBaseURL).myRtp(sessionToken: token),
                  let latest = entries.first else { return }
            recorded = latest
            step = latest.step
            ConcussionGuide.currentStep = latest.step
        }
    }

    /// Every sign stands on this first page, in full, with the number right under it.
    private var emergencySigns: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("Get emergency help now if…", systemImage: "cross.case.fill")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.danger)
                .accessibilityAddTraits(.isHeader)
            ForEach(ConcussionGuide.emergency, id: \.self) { sign in
                Label(sign, systemImage: "exclamationmark.triangle.fill")
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            EmergencyCallButton().padding(.top, Space.xs)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.card)
        // V9: a glass card that keeps its red edge (a warning keeps its red).
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(AppTheme.danger, lineWidth: 1.5))
    }

    private var comingBack: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { stepsOpen.toggle() } } label: {
                HStack(spacing: Space.s) {
                    Text("Coming back, step by step")
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(stepsOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(stepsOpen ? "Open" : "Closed"))
            if stepsOpen {
                Text("Tap the step your doctor or athletic trainer says you're on.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ConcussionGuide.steps, id: \.number) { stepRow($0) }
                list("The rules", ConcussionGuide.rules, icon: "checkmark.shield", color: AppTheme.secondaryText)
                Text(ConcussionGuide.source)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func stepRow(_ item: ConcussionGuide.Step) -> some View {
        let chosen = step == item.number
        return Button {
            step = item.number
            ConcussionGuide.currentStep = item.number
        } label: {
            HStack(alignment: .top, spacing: Space.s) {
                Text("\(item.number)")
                    .font(.headline)
                    .foregroundStyle(chosen ? AppTheme.onAccent : AppTheme.ink)
                    .frame(width: 36, height: 36)
                    .background(chosen ? AppTheme.accent : AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(chosen ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(item.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                    Text(item.what)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                    Text(tr("Goal: \(item.goal)"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .cardStyle(padding: Layout.tile)
            .overlay {
                if chosen {
                    // V9: the chosen plate's ink edge.
                    RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                        .strokeBorder(AppTheme.ink.opacity(0.85), lineWidth: 1.5)
                }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private func list(_ title: String, _ lines: [String], icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title)
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            ForEach(lines, id: \.self) { line in
                Label(line, systemImage: icon)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .labelStyle(TintedIconLabelStyle(color: color))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

/// V8, kept calm: the title big and plain, the line under it its own quiet text (no colour, no card).
private struct SafetyTitle: View {
    let title: String
    let subtitle: String

    init(_ title: String, subtitle: String) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        // One page title everywhere (`ScreenTitle`): the safety pages look like every other page.
        ScreenTitle(title, subtitle: subtitle)
    }
}

/// A label whose icon is coloured and the text isn't.
private struct TintedIconLabelStyle: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: Space.s) {
            configuration.icon.foregroundStyle(color)
            configuration.title
        }
    }
}

/// "You've felt drained a lot while training hard" — kind, clear, and with
/// what to do about it.
struct LowEnergyCard: View {
    let warning: LowEnergyWarning
    var onHide: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("Low energy while training hard", systemImage: "battery.25")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            Text(tr("You've felt drained on \(warning.lowDays) of your last \(warning.checkIns) check-ins, while training on \(warning.trainingDays) of the last 14 days. That can mean your body isn't getting enough food or sleep for the training. Worth talking about with a parent, coach or doctor."))
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(LowEnergyCheck.advice, id: \.self) { line in
                HStack(alignment: .top, spacing: Space.s) {
                    Image(systemName: "checkmark").foregroundStyle(AppTheme.secondaryText).accessibilityHidden(true)
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let onHide {
                Button("Hide for a week", action: onHide)
                    .buttonStyle(.quiet)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.card)
        // V9: a calm glass notice — kind, not alarming.
        .glassSurface()
    }
}

extension LowEnergyCheck {
    /// The warning for this athlete now: check-ins, plus days with a logged
    /// workout or team practice.
    @MainActor
    static func current(for athlete: Athlete, now: Date = .now, calendar: Calendar = .current) -> LowEnergyWarning? {
        let today = calendar.startOfDay(for: now)
        var trained = Set(athlete.sessions.map { calendar.startOfDay(for: $0.startedAt) })
        for offset in 0..<windowDays {
            if let day = calendar.date(byAdding: .day, value: -offset, to: today), PracticeSchedule.hasPractice(on: day, calendar: calendar) {
                trained.insert(day)
            }
        }
        // Only energy the athlete gave: not a one-tap day, not left as the usual.
        return evaluate(energies: athlete.checkIns.filter {
            !OneTapCheckIns.isWholeDay($0.date, calendar: calendar) && !OneTapCheckIns.items(on: $0.date, calendar: calendar).contains("energy")
        }.map { (date: $0.date, energy: $0.energy) },
                        trainingDays: trained, now: now, calendar: calendar)
    }
}

/// Pausing all training after a head knock, and resuming once a doctor has
/// cleared the athlete.
struct TrainingPauseControl: View {
    @Binding var status: DayStatus

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(status == .concussion ? "Training is paused." : "Hit your head? Pause all training until a doctor clears you.")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if status == .concussion {
                Button("A doctor has cleared me") {
                    DayStatusStore.clearHeadInjury()
                    HealthShare.send(kind: "cleared")
                    // Still sick from before the pause: that goes on.
                    status = DayStatusStore.status()
                }
                .buttonStyle(.secondary)
            } else {
                Button("Pause training") {
                    DayStatusStore.set(.concussion, days: nil)
                    HealthShare.send(kind: "paused")
                    status = .concussion
                }
                .buttonStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

/// "Hit your head?" — always the same short advice.
struct HeadKnockNote: View {
    var body: some View {
        Label("Hit your head? Stop training today and tell an adult. A possible concussion needs a doctor's check.", systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.ink)
            .labelStyle(TintedIconLabelStyle(color: AppTheme.danger))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Layout.tile)
            .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(AppTheme.danger, lineWidth: 1.5))
    }
}

/// After pain is reported: what the plan does and when to get help. No diagnosis.
struct PainNote: View {
    let report: PainReport
    var paused = false
    let onSafety: () -> Void

    /// Translate first, then change the case (B254).
    private var areaNames: String {
        report.areas.map { AppLanguage.t($0.title).inSentence }.joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label(tr("Pain: \(PainNames.list(report.areas))"), systemImage: "bandage.fill")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
                .labelStyle(TintedIconLabelStyle(color: AppTheme.danger))
            Text("Skip anything that hurts. If it's sharp, swollen or getting worse, stop and tell a coach, athletic trainer or parent.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if report.involvesHead {
                HeadKnockNote()
                if paused {
                    Text("Training is paused.")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                }
            }
            Button("When to get help", action: onSafety)
                .buttonStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

/// Safety & help (Me, search, every "When to get help"; #40, F245): first what is true now (paused, what hurts), then
/// what to do — something hurts, a hit head, the emergency number, somebody to talk to, the emergency card — then the
/// reading, by title, and the one disclaimer.
struct SafetyCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var status = DayStatusStore.status()
    @State private var facts = DayFacts(minute: 0)
    @State private var page: Page?

    private enum Page: String, Identifiable {
        case hurts, update, talk, card
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    SafetyTitle("Safety & help", subtitle: "When something doesn't feel right.")
                    if status == .concussion { TrainingPauseControl(status: $status) }
                    if facts.painLine != nil { PainLine(facts: facts, onUpdate: { page = .update }, onHead: {}) }
                    VStack(spacing: Space.s) {
                        action("Something hurts", icon: "bandage") { page = .hurts }
                            .accessibilityIdentifier("safety.hurts")
                        NavigationLink { ConcussionGuideContent() } label: { actionLabel("I hit my head", icon: "brain.head.profile") }
                            .buttonStyle(.pressable)
                    }
                    EmergencyCallButton()
                    RowGroup {
                        PlainRow(title: "Need to talk?", value: "Free help in your country") { page = .talk }
                        line
                        PlainRow(title: "Emergency card") { page = .card }
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        SectionHeader("Good to know")
                        RowGroup {
                            ForEach(SafetyTopic.reading) { topic in
                                NavigationLink { SafetyTopicView(topic: topic) } label: {
                                    HStack(spacing: Space.s) {
                                        Text(topic.title)
                                            .font(.body)
                                            .foregroundStyle(AppTheme.ink)
                                            .multilineTextAlignment(.leading)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Image(systemName: "chevron.right")
                                            .font(.footnote.weight(.medium))
                                            .foregroundStyle(AppTheme.mutedText)
                                            .accessibilityHidden(true)
                                    }
                                    .frame(minHeight: 48)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.pressable)
                                if topic != SafetyTopic.reading.last { line }
                            }
                        }
                    }
                    Text(SafetyTopic.disclaimer)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
            }
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .onAppear(perform: read)
            .onChange(of: status) { _, _ in PainIntake.changed() }
        }
        .sheet(item: $page, onDismiss: read) { page in
            switch page {
            case .hurts: PainPage()
            case .update: PainUpdateSheet()
            case .talk: SupportSheet()
            case .card: EmergencyCardView()
            }
        }
    }

    private func read() {
        status = DayStatusStore.status()
        var now = DayFacts(minute: 0)
        now.pain = DayFactsBuilder.pain()
        facts = now
    }

    private var line: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    private func action(_ title: String, icon: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) { actionLabel(title, icon: icon) }.buttonStyle(.pressable)
    }

    private func actionLabel(_ title: String, icon: String) -> some View {
        ListRow(systemImage: icon, color: AppTheme.danger, title: title)
            .padding(.horizontal, Layout.tile)
            .glassSurface(cornerRadius: Radius.tile)
    }
}

struct SafetyTopicView: View {
    let topic: SafetyTopic
    @State private var showingSupport = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                SafetyTitle(topic.title, subtitle: topic.summary)
                // Someone who needs the number sees it before anything to read.
                if topic == .whenToStop || topic == .heat { EmergencyCallButton() }
                if topic == .talkToAdult {
                    Button { showingSupport = true } label: { Text("Need to talk?").frame(maxWidth: .infinity) }
                        .buttonStyle(.primary)
                }
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(topic.points, id: \.self) { point in
                        HStack(alignment: .top, spacing: Space.s) {
                            // A bullet optically centred on the first line of body text.
                            Circle()
                                .fill(topic == .whenToStop ? AppTheme.danger : AppTheme.ink)
                                .frame(width: 6, height: 6)
                                .padding(.top, Space.xs)
                            Text(point)
                                .font(.body)
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xl)
        }
        .appScreen()
        .sheet(isPresented: $showingSupport) { SupportSheet() }
    }
}
