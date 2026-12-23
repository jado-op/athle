import SwiftUI

/// "Something hurts" (#40, canon 3.1): one page for every door — Home, the body page, Workout, Safety & help, search and
/// Tell ATHLE. Head and chest first, then the places, how much, Save, and what it changed. The live workout keeps its
/// own prompt, because there is an exercise to stop. Present it as a sheet: `.painPage(isPresented:)`.
struct PainPage: View {
    /// "Today's workout leaves out what hurts." is only said when one is left (`DayFacts.workout != nil`).
    var workoutLeft: @MainActor () -> Bool = { PainPage.workoutLeftToday() }
    /// Places named somewhere else already ("my knee hurts" in Tell ATHLE).
    var suggested: Set<PainArea> = []
    /// Closed after something was saved.
    var onSaved: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var draft: PainDraft?
    @State private var page: Page = .places
    @State private var askSave = false

    private enum Page { case places, head, chest, saved, headGuide, help }

    /// The plan already leaves out what hurts; asked after saving, so it is about the new plan.
    @MainActor static func workoutLeftToday() -> Bool {
        TodayEngine.trainingHold() == nil && (PlanStore.shared.record?.day(on: .now)?.items.contains { $0.kind == .workout && $0.state == .planned } ?? false)
    }

    var body: some View {
        VStack(spacing: 0) {
            switch page {
            case .places: places
            case .head: head
            case .chest: chest
            case .saved: saved
            case .headGuide: HeadInjurySheet()
            case .help: guide { SafetyTopicView(topic: .whenToStop) }
            }
        }
        .appScreen()
        .onAppear { if draft == nil { draft = PainDraft(today: PainStore.report(), suggested: suggested) } }
        // Neither the stop page nor something picked is lost to a swipe.
        .interactiveDismissDisabled(page == .head || page == .chest || (page == .places && draft?.hasUnsaved == true))
        .confirmationDialog("Save this first?", isPresented: $askSave, titleVisibility: .visible) {
            if draft?.canSave == true { Button("Save") { save(); dismiss() } }
            Button("Don't save", role: .destructive) { dismiss() }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: Where and how much

    private var places: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { if draft?.hasUnsaved == true { askSave = true } else { dismiss() } }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("Where does it hurt?", subtitle: "Not normal sore muscles.")
                    VStack(spacing: Space.s) {
                        urgent("Head: a knock, or feeling dizzy", icon: "brain.head.profile", id: "pain.head") { page = .head }
                        urgent("Chest pain, or trouble breathing", icon: "lungs", id: "pain.chest") {
                            PainIntake.saveChest(also: draft)
                            onSaved()
                            page = .chest
                        }
                    }
                    WrapLayout(spacing: Space.xs) {
                        ForEach(PainDraft.places) { area in
                            let picked = draft?.isPicked(area) ?? false
                            Button { draft?.tap(area) } label: { Chip(area.title, isSelected: picked) }
                                .buttonStyle(.pressable)
                                .accessibilityAddTraits(picked ? .isSelected : [])
                        }
                    }
                    if let saved = draft?.saved, !saved.isEmpty {
                        Text(verbatim: tr("Already saved: \(PainNames.list(saved))"))
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel("How much?")
                        FitRow(spacing: Space.xs) {
                            ForEach(PainLevel.allCases) { level in
                                ChoicePill(title: level.title, isSelected: draft?.level == level) { draft?.level = level }
                            }
                        }
                    }
                    if let line = TeamSharing.painLine {
                        Text(verbatim: line)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            QuestionFlowButton(title: draft?.canSave == true ? "Save" : "Pick a place and how much", enabled: draft?.canSave == true) {
                save()
                page = .saved
            }
        }
    }

    private func urgent(_ title: String, icon: String, id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ListRow(systemImage: icon, color: AppTheme.danger, title: title, detail: nil)
                .padding(.horizontal, Layout.tile)
                .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier(id)
    }

    private func save() {
        guard let draft, draft.canSave else { return }
        PainIntake.save(draft)
        onSaved()
    }

    // MARK: What it changed

    private var saved: some View {
        PageWithButton(button: "OK", action: { dismiss() }) {
            ScreenTitle("Saved.")
            VStack(alignment: .leading, spacing: Space.s) {
                if workoutLeft() { sentence("Today's workout leaves out what hurts.") }
                sentence("Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away.")
            }
        } link: {
            QuietLink("When to get help") { page = .help }
        }
    }

    // MARK: Head

    private var head: some View {
        PageWithButton(button: "Pause my training", action: {
            PainIntake.pauseForHead(also: draft)
            onSaved()
            page = .headGuide
        }) {
            ScreenTitle("Stop training now")
            sentence("A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now.")
        } link: {
            // Saves nothing.
            QuietLink("Tapped by mistake") { page = .places }
        }
    }

    // MARK: Chest

    private var chest: some View {
        PageWithButton(button: "OK", action: { dismiss() }) {
            ScreenTitle("Stop training now")
            sentence("Chest pain needs checking. Tell an adult now.")
            EmergencyCallButton()
            VStack(alignment: .leading, spacing: Space.s) {
                ForEach(SafetyTopic.whenToStop.points, id: \.self) { sentence($0) }
            }
            .padding(Layout.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        } link: {
            EmptyView()
        }
    }

    private func guide<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            content()
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Place names after a colon, in the page's order and the athlete's language.
enum PainNames {
    static func list(_ areas: [PainArea]) -> String { areas.map { AppLanguage.t($0.title) }.joined(separator: ", ") }
}

/// A page with its content, one black button at the foot and at most one quiet link under it.
struct PageWithButton<Content: View, Below: View>: View {
    let button: String
    var enabled = true
    /// A close bar stands above it.
    var underBar = false
    let action: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let link: () -> Below

    init(button: String, enabled: Bool = true, underBar: Bool = false, action: @escaping () -> Void, @ViewBuilder content: @escaping () -> Content,
         @ViewBuilder link: @escaping () -> Below) {
        self.button = button
        self.enabled = enabled
        self.underBar = underBar
        self.action = action
        self.content = content
        self.link = link
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl, content: content)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Layout.page)
                    .padding(.top, underBar ? Layout.titleTop : Layout.titleTop + Layout.barButton)
                    .padding(.bottom, Space.xl)
            }
            QuestionFlowButton(title: button, enabled: enabled, action: action)
            link().padding(.horizontal, Layout.page)
        }
    }
}

/// A question inside a page.
struct QuestionLabel: View {
    let text: String
    var detail: String? = nil

    init(_ text: String, detail: String? = nil) {
        self.text = text
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(text)
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// One answer in a row of a few: nothing is lit until it is tapped.
struct ChoicePill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, Space.m)
                .frame(maxWidth: .infinity, minHeight: 52)
                .selectableSurface(isSelected, shape: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "How is it now?": one row for each place that still hurts (Home's pain line → Update).
struct PainUpdateSheet: View {
    var onChanged: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @State private var places: [PainArea] = []
    @State private var gone: [PainArea: Bool] = [:]

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    PainNowRows(places: places, gone: $gone)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            QuestionFlowButton(title: "Save", enabled: !gone.isEmpty) {
                PainIntake.gone(Set(gone.filter(\.value).keys))
                onChanged()
                dismiss()
            }
        }
        .appScreen()
        .onAppear { if places.isEmpty { places = DayFactsBuilder.pain().places.filter { $0 != .head } } }
    }
}

/// The rows themselves, also the first block of the start questions while pain from before is open.
struct PainNowRows: View {
    let places: [PainArea]
    @Binding var gone: [PainArea: Bool]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            QuestionLabel("How is it now?")
            ForEach(places) { area in
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(area.title).font(.body).foregroundStyle(AppTheme.ink)
                    FitRow(spacing: Space.xs) {
                        ChoicePill(title: "Still hurts", isSelected: gone[area] == false) { gone[area] = false }
                        ChoicePill(title: "Gone", isSelected: gone[area] == true) { gone[area] = true }
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(area.title)
            }
            Text("Gone means no pain at all, not just better.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension View {
    /// The one way to open "Something hurts" from any page.
    func painPage(isPresented: Binding<Bool>, suggested: Set<PainArea> = [], onSaved: @escaping () -> Void = {}) -> some View {
        sheet(isPresented: isPresented) { PainPage(suggested: suggested, onSaved: onSaved) }
    }
}
