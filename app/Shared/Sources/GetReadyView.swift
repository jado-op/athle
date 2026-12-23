import SwiftUI

/// F211 / K15: "Get ready" is its own page (it left the hub's overview): breathing, picturing the game, what went
/// well lately, what the athlete's best games share, and "How do you see it?" in words, nothing preset.
struct GetReadyView: View {
    let athlete: Athlete
    let family: SportFamily
    let game: Competition?
    let bestGames: KnowledgeLine?

    @Environment(\.dismiss) private var dismiss
    @State private var routine: MindsetRoutine?
    @State private var showingVisualizationPaywall = false
    @State private var chosen: ChanceChoice?

    var body: some View {
        let wins = MindsetStore.reflections.map(\.win).filter { !$0.isEmpty }.prefix(3)
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.section) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text("Nerves are normal — they mean you care. These get you calm and sharp.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        VStack(spacing: 0) {
                            Button { routine = .breathing } label: {
                                ListRow(systemImage: "wind", color: AppTheme.secondaryText, title: "2-minute breathing", detail: "Calm your nerves or lock in")
                            }
                            .buttonStyle(.pressable)
                            Rectangle().fill(AppTheme.hairline).frame(height: 1).padding(.leading, 28 + Space.m)
                            Button {
                                if ProAccess.isPro { routine = .visualization } else { showingVisualizationPaywall = true }
                            } label: {
                                ListRow(systemImage: "eye", color: AppTheme.secondaryText, title: "Visualization", detail: tr("5 minutes: play the \(family.event) in your head first"))
                            }
                            .buttonStyle(.pressable)
                        }
                        .padding(.horizontal, Layout.tile)
                        .padding(.vertical, Space.xxs)
                        .glassSurface()
                    }
                    if !wins.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text("Went well lately")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                            ForEach(Array(wins.enumerated()), id: \.offset) { _, win in
                                Text(win).font(.subheadline).foregroundStyle(AppTheme.ink)
                            }
                        }
                    }
                    if let bestGames {
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(verbatim: tr("What your best \(family.events) share"))
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AuraTone.mind.mark)
                            Text(bestGames.text).font(.subheadline).foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(bestGames.basis).font(.footnote).foregroundStyle(AppTheme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(Layout.card)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassSurface()
                        .accessibilityElement(children: .combine)
                    }
                    if let game { chanceBlock(game) }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.s)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            .background(AppBackground(.hero).ignoresSafeArea())
            .navigationTitle("Get ready")
            .navigationBarTitleDisplayModeInline()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { ToolbarGlyph(systemImage: "xmark") }
                        .buttonStyle(.pressable)
                        .accessibilityLabel("Close")
                }
            }
            .onAppear {
                if let game, let saved = CompetitionStore.outlooks()[game.id] { chosen = ChanceChoice.from(chance: saved.chance) }
            }
            .fullScreenCover(item: $routine) { routine in
                switch routine {
                case .breathing: BreathingView()
                case .visualization: VisualizationView(sportName: AthleteStats.sportName(athlete))
                }
            }
            .proFeature(isPresented: $showingVisualizationPaywall, athlete: athlete, feature: .visualization)
        }
    }

    /// Words only, none picked until the athlete picks one; their own read, never a prediction.
    private func chanceBlock(_ game: Competition) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("How do you see it?")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            VStack(spacing: 0) {
                ForEach(Array(ChanceChoice.allCases.enumerated()), id: \.element) { index, choice in
                    if index > 0 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                    Button {
                        chosen = choice
                        CompetitionStore.save(CompetitionOutlook(id: game.id, chance: choice.rawValue))
                    } label: {
                        HStack {
                            Text(verbatim: AppLanguage.t(choice.title))
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.ink)
                            Spacer(minLength: 0)
                            if chosen == choice {
                                Image(systemName: "checkmark").font(.footnote.weight(.semibold)).foregroundStyle(AppTheme.ink)
                                    .accessibilityHidden(true)
                            }
                        }
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(chosen == choice ? .isSelected : [])
                }
            }
            .padding(.horizontal, Layout.tile)
            .glassSurface()
            Text("Your own read — how you rate it, not a prediction.")
                .font(.caption)
                .foregroundStyle(AppTheme.quietText)
        }
    }
}
