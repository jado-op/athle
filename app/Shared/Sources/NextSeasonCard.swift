import Foundation
import SwiftData
import SwiftUI

/// "Not sure yet" per sport, backed up with the schedule so a second phone doesn't ask again.
enum NextSeasonStore {
    static let key = "schedule.nextSeasonQuiet"

    static func quietSince(_ sport: String, _ defaults: UserDefaults = .standard) -> Date? {
        (defaults.dictionary(forKey: key)?[sport] as? Double).map(Date.init(timeIntervalSince1970:))
    }

    static func quiet(_ sport: String, from date: Date = .now, _ defaults: UserDefaults = .standard) {
        var all = defaults.dictionary(forKey: key) ?? [:]
        all[sport] = date.timeIntervalSince1970
        defaults.set(all, forKey: key)
    }

    @MainActor static func offer(_ athlete: Athlete, now: Date = .now) -> NextSeason.Offer? {
        guard let sport = athlete.activeSport else { return nil }
        // Demo data (screenshots, UI tests): only when a launch argument asks for the card, as if the season had ended.
        if DemoData.isEnabled {
            guard ProcessInfo.processInfo.arguments.contains("-nextSeason"), quietSince(sport.sportSlug) == nil, sport.seasonStart < now,
                  let end = Calendar.current.date(byAdding: .day, value: -40, to: now) else { return nil }
            return NextSeason.offer(start: end.addingTimeInterval(-120 * 86_400), end: end, games: [], quietSince: nil, today: now)
        }
        return NextSeason.offer(start: sport.seasonStart, end: sport.seasonEnd,
                                games: athlete.competitions.filter { $0.sportSlug == sport.sportSlug }.map(\.date),
                                quietSince: quietSince(sport.sportSlug), today: now)
    }
}

#if os(iOS)
/// The next season, offered on Home. Dates change only when the athlete confirms them.
struct NextSeasonCard: View {
    let offer: NextSeason.Offer
    let onAccept: (DateInterval) -> Void
    let onEdit: () -> Void
    let onOtherSport: () -> Void
    let onLater: () -> Void

    private func day(_ date: Date) -> String { date.formatted(.dateTime.day().month(.abbreviated).year()) }

    private var sentence: String {
        switch offer {
        case .stillCompeting(let date): tr("Your season dates are over, but your calendar still has a competition on \(day(date)). Is the season still on?")
        case .next(let dates?): tr("Your last season is over. Same time next season, \(day(dates.start)) to \(day(dates.end))?")
        case .next(nil): "Your last season is over. When does the next one start?"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("Next season", systemImage: "calendar")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text(sentence)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if case .next(let dates?) = offer {
                Button("Use these dates") { onAccept(dates) }
                    .buttonStyle(.primary)
                Button("Change the dates", action: onEdit)
                    .buttonStyle(.secondary)
            } else {
                Button("Set the dates", action: onEdit)
                    .buttonStyle(.primary)
            }
            FlowLayout(spacing: Space.xs) {
                if case .next = offer {
                    Button(action: onOtherSport) { Chip("Another sport comes first", isSelected: false) }
                        .buttonStyle(.pressable)
                }
                Button(action: onLater) { Chip("Not sure yet", isSelected: false) }
                    .buttonStyle(.pressable)
            }
            Text("Nothing changes until you confirm the dates.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
        .accessibilityIdentifier("next-season")
    }
}

struct NextSeasonSheet: View {
    let sport: AthleteSport
    let onSaved: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var start: Date
    @State private var end: Date

    init(sport: AthleteSport, offer: NextSeason.Offer?, onSaved: @escaping () -> Void) {
        self.sport = sport
        self.onSaved = onSaved
        switch offer {
        case .next(let dates?): (_start, _end) = (State(initialValue: dates.start), State(initialValue: dates.end))
        case .stillCompeting(let game): (_start, _end) = (State(initialValue: sport.seasonStart), State(initialValue: max(game, sport.seasonEnd)))
        default: (_start, _end) = (State(initialValue: .now), State(initialValue: .now))
        }
    }

    var body: some View {
        StepScaffold(title: "Season dates", subtitle: "A rough guess is fine. You can change the dates any time in Me.",
                     onClose: { dismiss() }, onConfirm: save) {
            SeasonEditor(start: $start, end: $end)
        }
    }

    private func save() {
        sport.seasonStart = start
        sport.seasonEnd = max(start, end)
        try? modelContext.save()
        onSaved()
        dismiss()
    }
}
#endif
