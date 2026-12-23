import SwiftUI

/// "What do you want to train?" (#40, canon 3.2): what and how long, on one screen. ATHLE's pick is chosen; the athlete's own
/// choice wins, except where pain keeps something out. Opening, trying and closing the page changes nothing (B093).
struct GymSetupView: View {
    let athlete: Athlete
    let catalogue: Catalogue
    let onStart: (GeneratedSession) -> Void
    var onPreview: ((GeneratedSession) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var focus: GymFocus = .auto
    @State private var length: GymLength = .standard
    /// The athlete tapped a time: only then it is remembered for later days.
    @State private var lengthTapped = false
    @State private var advice: GymAdvice?
    @State private var session: GeneratedSession?
    @State private var loaded = false
    @State private var choosingEquipment = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScreenTitle("What do you want to train?")
                    pick
                    focusGrid
                    lengths
                    nothing
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.l)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) { foot }
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .onAppear(perform: load)
            .onChange(of: focus) { _, _ in rebuild() }
            .onChange(of: length) { _, _ in rebuild() }
            .sheet(isPresented: $choosingEquipment) {
                EquipmentEditorSheet(athlete: athlete) {
                    NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
                    readAdvice()
                    rebuild()
                }
            }
        }
    }

    // MARK: What

    /// ATHLE's pick with its one short reason, already chosen.
    @ViewBuilder
    private var pick: some View {
        if let advice, !advice.noMeaningfulFocus {
            Button { focus = .auto } label: {
                AuraCard(.training, focus: UnitPoint(x: 0.15, y: 0.3), radius: 200) {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        HStack {
                            Text(GymFocus.auto.title)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                            Spacer(minLength: Space.xs)
                            CheckPuck(on: focus == .auto)
                        }
                        Text(advice.focus.title)
                            .scaledFont(size: 26, weight: .regular, relativeTo: .title)
                            .tracking(-0.5)
                            .foregroundStyle(AppTheme.ink)
                        Text(advice.reason)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                        .strokeBorder(AppTheme.ink.opacity(focus == .auto ? 0.85 : 0), lineWidth: 1.5)
                }
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(focus == .auto ? .isSelected : [])
            .accessibilityIdentifier("gym.pick")
        } else if let advice {
            // Nothing left to train: the reason, and the athlete can still choose.
            Text(advice.reason)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var focusGrid: some View {
        let column = GridItem(.flexible(), spacing: Space.s)
        return LazyVGrid(columns: typeSize.isAccessibilitySize ? [column] : [column, column], spacing: Space.s) {
            ForEach(GymFocus.choices) { option in
                Button { focus = option } label: { tile(option) }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(focus == option ? .isSelected : [])
            }
        }
    }

    /// The part, and beside it what it means — or the few words why today isn't its best day.
    private func tile(_ option: GymFocus) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(option.title)
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
            Text(advice?.notToday[option] ?? Self.parts(option))
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .topLeading)
        .padding(.horizontal, Layout.tile)
        .padding(.vertical, Space.s)
        .selectableSurface(focus == option, shape: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    static func parts(_ option: GymFocus) -> String {
        switch option {
        case .upper: "Arms, chest, back"
        case .lower: "Thighs, hips, calves"
        case .core: "Belly, sides, back"
        case .full: "A bit of everything"
        case .auto: ""
        }
    }

    // MARK: How long

    private var lengths: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel("How long?")
            FitRow(spacing: Space.xs) {
                ForEach(GymLength.allCases) { option in
                    ChoicePill(title: tr("\(option.minutes) min"), isSelected: length == option) {
                        lengthTapped = true
                        length = option
                    }
                }
            }
        }
    }

    // MARK: Nothing fits

    @ViewBuilder
    private var nothing: some View {
        if session == nil, loaded {
            if let hold = TodayEngine.trainingHold() {
                TrainingHoldMessage(check: StartCheck(items: [], hold: hold))
            } else if catalogue.itemsBySlug.isEmpty {
                Text("Your exercises load as soon as you're online.")
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
            } else {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("Nothing fits your equipment").font(.headline).foregroundStyle(AppTheme.ink)
                    Button("Add equipment") { choosingEquipment = true }.buttonStyle(.secondary)
                }
            }
        }
    }

    private var foot: some View {
        VStack(spacing: Space.xxs) {
            if onPreview != nil {
                QuietLink("See exercises") { leave(onPreview) }
                    .disabled(session == nil)
                    .opacity(session == nil ? 0.45 : 1)
            }
            Button { leave(onStart) } label: { Text("Start").frame(maxWidth: .infinity) }
                .buttonStyle(.primary)
                .disabled(session == nil)
                .accessibilityIdentifier("gym.start")
        }
        .pageMargins()
        .padding(.bottom, Layout.actionBottom)
        .background(AppTheme.background.ignoresSafeArea(edges: .bottom))
    }

    /// Only here the choice becomes today's: Start or See exercises.
    private func leave(_ next: ((GeneratedSession) -> Void)?) {
        guard let session else { return }
        GymChoiceStore.save(.init(focus: focus, length: length), lengthTapped: lengthTapped)
        next?(session)
        dismiss()
    }

    // MARK: Building

    private func load() {
        guard !loaded else { return }
        readAdvice()
        let saved = GymChoiceStore.choice(on: .now)
        focus = saved?.focus ?? .auto
        length = saved?.length ?? Self.startLength(last: GymChoiceStore.lastLength, advised: advice?.length)
        loaded = true
        rebuild()
    }

    /// The athlete's usual time, unless ATHLE advises less today: then the shorter one is chosen, and one tap changes it.
    static func startLength(last: GymLength?, advised: GymLength?) -> GymLength {
        guard let last else { return advised ?? .standard }
        guard let advised, advised.minutes < last.minutes else { return last }
        return advised
    }

    private func readAdvice() {
        guard let day = TodayEngine.trainingDay(athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true) else { return }
        advice = GymHistoryBuilder.request(athlete, day: day, catalogue: catalogue).1
    }

    private func rebuild() {
        guard loaded else { return }
        session = TodayEngine.gymPreview(.init(focus: focus, length: length), athlete: athlete, catalogue: catalogue)
    }

    /// The best set of each lift's most recent workout: "60 kg × 8" (or "× 12" without a weight). `withWeight`: only lifts that
    /// had one, for the preview's "last time".
    static func lastTime(for slugs: Set<String>, sessions: [Session], withWeight: Bool = false) -> [String: String] {
        guard !slugs.isEmpty else { return [:] }
        let unit = WeightUnit.current
        var found: [String: String] = [:]
        for session in sessions.sorted(by: { $0.startedAt > $1.startedAt }) {
            for slug in slugs where found[slug] == nil {
                let sets = session.sets.filter { $0.itemSlug == slug && (!withWeight || ($0.weightKg ?? 0) > 0) }
                guard !sets.isEmpty else { continue }
                let best = sets.max { (($0.weightKg ?? 0), ($0.reps ?? 0)) < (($1.weightKg ?? 0), ($1.reps ?? 0)) }
                if let best {
                    if let kg = best.weightKg, kg > 0 {
                        found[slug] = "\(unit.format(kg: kg)) × \(best.reps ?? 0)"
                    } else if let reps = best.reps {
                        found[slug] = "× \(reps)"
                    } else if let seconds = best.seconds {
                        found[slug] = "\(seconds) s"
                    }
                }
            }
            if found.count == slugs.count { break }
        }
        return found
    }
}
