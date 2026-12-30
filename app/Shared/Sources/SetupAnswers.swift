import SwiftData
import SwiftUI

// The questions both setups ask in the same way (`SetupFlowView`, `LivingSetupView`): the sport with its positions, the place
// with its things, and where those answers are written.

/// The sport's tiles; once one is picked they fold away and its positions show.
struct SportAnswer: View {
    @Binding var sport: String?
    @Binding var position: String?
    @Binding var format: String?
    @Binding var folded: Bool

    var body: some View {
        if folded, let info = sport.flatMap({ allSportsBySlug[$0] }) {
            Button { folded = false } label: {
                HStack(spacing: Space.s) {
                    Image(systemName: SportIcon.name(for: info.slug))
                        .font(.system(size: 22))
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityHidden(true)
                    Text(info.name)
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: Space.xs)
                    Text("Change").font(.body).foregroundStyle(AppTheme.secondaryText)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Layout.tile)
                .padding(.vertical, Space.s)
                .frame(minHeight: 60)
                .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityIdentifier("sport.change")
            if info.hasRoleChoice {
                PositionChips(sport: info, position: $position, format: $format)
            }
        } else {
            SportChooser(selection: Binding(get: { sport }, set: { pick($0) }))
        }
    }

    private func pick(_ slug: String?) {
        // The same sport again keeps the position and the format (B047).
        if !SetupSports.keepsRole(configured: sport, picked: slug) {
            position = nil
            format = nil
        }
        sport = slug
        folded = slug != nil
    }
}

/// Gym, home or nothing, and the few things people have at home.
struct PlaceAnswer: View {
    @Binding var place: SetupPlace?
    @Binding var equipment: Set<String>
    @Binding var usesFullList: Bool
    let sportSlug: String?
    @State private var showsFullList = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            VStack(alignment: .leading, spacing: Space.s) {
                row(.gym, "In a gym", "Weights and machines")
                row(.home, "At home", "With what I have there")
                row(.none, "No equipment", "Just my body")
            }
            .sensoryFeedback(Haptics.pick, trigger: place)
            if let place {
                if place != .gym, !usesFullList {
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel("Got any of these?")
                        WrapLayout(spacing: Space.xs) {
                            ForEach(SetupPlace.extras, id: \.self) { tag in
                                let on = equipment.contains(tag)
                                Button {
                                    if on { equipment.remove(tag) } else { equipment.insert(tag) }
                                } label: { Chip(displayName(forSlug: tag), isSelected: on) }
                                    .buttonStyle(.pressable)
                            }
                        }
                    }
                }
                if place != .none {
                    QuietLink("Pick from the full list") {
                        usesFullList = true
                        showsFullList = true
                    }
                }
            }
        }
        .sheet(isPresented: $showsFullList) {
            StepScaffold(title: "What can you train with?", subtitle: "Your plan only ever uses what you pick here.", buttonTitle: "Done",
                         onClose: { showsFullList = false }, onContinue: { showsFullList = false }) {
                EquipmentChooser(selection: $equipment, sportSlug: sportSlug)
            }
        }
    }

    private func row(_ option: SetupPlace, _ title: String, _ detail: String) -> some View {
        Button {
            guard place != option else { return }
            place = option
            // Another place, another set of things; the full list starts from it.
            equipment = option.kit
            usesFullList = false
        } label: {
            OptionRow(title: title, subtitle: detail, isSelected: place == option)
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("place.\(option.rawValue)")
    }
}

/// Writes the setup's answers into the app's own places. Going back and coming here again changes them, it never adds a second
/// sport.
@MainActor
enum SetupSave {
    static func basics(_ athlete: Athlete, sport: SportInfo, position: String?, format: String?, experience: ExperienceAnswer?,
                       equipment: Set<String>, context: ModelContext) {
        // First, so the root view stays on the setup while the sport appears (`SetupGate.shows`).
        SetupGate.open(on: DayKey.of(.now))
        athlete.equipmentAvailable = equipment.sorted()
        UserDefaults.standard.set(true, forKey: "setup.equipmentAnswered")
        experience?.save()
        // Nobody was asked for the season: the sport's usual months stand in, and the plan knows that they are only that.
        let usual = SeasonDefaults.dates(for: sport)
        if let existing = athlete.activeSport {
            if existing.sportSlug != sport.slug {
                existing.sportSlug = sport.slug
                existing.seasonStart = usual.start
                existing.seasonEnd = max(usual.start, usual.end)
                SeasonAnswer.markUnknown()
            }
            existing.positionSlug = position
            existing.formatSlug = format
        } else {
            context.insert(AthleteSport(sportSlug: sport.slug, positionSlug: position, formatSlug: format, seasonStart: usual.start,
                                        seasonEnd: max(usual.start, usual.end), isPrimary: true, athlete: athlete))
            SeasonAnswer.markUnknown()
        }
    }

    static func kind(_ language: SportLanguage) -> CompetitionKind {
        switch language.event {
        case "tournament": .tournament
        case "meet": .meet
        default: .game
        }
    }
}
