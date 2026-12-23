import SwiftUI
import WidgetKit

@main
struct AthleComplicationBundle: WidgetBundle {
    var body: some Widget {
        TodayComplication()
        PushUpComplication()
    }
}

struct ComplicationEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

/// §16: "today's session, or the check-in prompt if it is not done, or a
/// countdown to the next game." Reads the snapshot the Watch app writes into
/// the shared App Group container, and refreshes at midnight.
struct ComplicationProvider: TimelineProvider {
    func placeholder(in context: Context) -> ComplicationEntry {
        ComplicationEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (ComplicationEntry) -> Void) {
        completion(ComplicationEntry(date: .now, snapshot: context.isPreview ? .placeholder : WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ComplicationEntry>) -> Void) {
        // F277: a second entry at midnight: the new day's plan is already in the snapshot (`tomorrow…`).
        let snapshot = WidgetSnapshot.load()
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
        let entries = [ComplicationEntry(date: .now, snapshot: snapshot), ComplicationEntry(date: midnight, snapshot: snapshot)]
        completion(Timeline(entries: entries, policy: .after(midnight.addingTimeInterval(86_400))))
    }
}

/// The few words a watch face has room for. What the day is comes from the one `DayCard` (F277); only the check-in
/// prompt and the countdown on a free day are the complication's own (§16).
struct ComplicationState {
    enum Kind { case checkIn, countdown, day }

    let kind: Kind
    let icon: String
    let short: String
    let headline: String
    let detail: String?

    init(_ snapshot: WidgetSnapshot?, at date: Date) {
        let card = DayCard.make(snapshot, at: date)
        let calendar = Calendar.current
        let checkedIn = snapshot.map { calendar.isDate($0.day, inSameDayAs: date) && $0.checkedIn } ?? false
        let isOff = snapshot?.todayIsOff == true && snapshot.map { calendar.isDate($0.day, inSameDayAs: date) } == true
        if card.kind == .none || (!checkedIn && !isOff && card.kind != .game && card.kind != .done) {
            // The question first, the plan already under it.
            kind = .checkIn
            icon = "sun.max.fill"
            short = AppLanguage.t("Check in")
            headline = "How are you?"
            detail = card.kind == .none ? nil : card.title
            return
        }
        if card.kind == .rest, !isOff, let next = snapshot?.nextGameDate {
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: next)).day ?? 0
            if days > 0 {
                let event = snapshot?.eventWord ?? "Game"
                kind = .countdown
                icon = "sportscourt.fill"
                short = "\(days)d"
                headline = days == 1 ? tr("\(event) tomorrow") : tr("\(event) in \(days) days")
                detail = card.title
                return
            }
        }
        kind = .day
        headline = card.title
        detail = card.line
        switch card.kind {
        case .workout:
            icon = "figure.run"
            short = snapshot?.sessionMinutes.map { tr("\($0) min") } ?? AppLanguage.t("Workout")
        case .practice:
            icon = "figure.run"
            short = AppLanguage.t("Practice")
        case .game:
            icon = "sportscourt.fill"
            short = AppLanguage.t(snapshot?.eventWord ?? "Game")
        case .done:
            icon = "checkmark.circle.fill"
            short = AppLanguage.t("Done")
        case .rest, .none:
            icon = "moon.zzz.fill"
            short = AppLanguage.t("Rest")
        }
    }
}

struct ComplicationView: View {
    let entry: ComplicationEntry
    @Environment(\.widgetFamily) private var family

    private var state: ComplicationState { ComplicationState(entry.snapshot, at: entry.date) }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label(state.headline, systemImage: state.icon)
                    .font(.headline)
                    .widgetAccentable()
                    .lineLimit(1)
                if let detail = state.detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .accessoryCorner:
            Image(systemName: state.icon)
                .font(.title3)
                .widgetAccentable()
                .widgetLabel(state.short)
        case .accessoryInline:
            Label(state.headline, systemImage: state.icon)
        default:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: state.icon)
                        .font(.body)
                        .widgetAccentable()
                    Text(state.short)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.6)
                }
            }
        }
    }
}

struct TodayComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CheckInComplication", provider: ComplicationProvider()) { entry in
            ComplicationView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("ATHLE")
        .description("Your check-in, today's workout, or the countdown to your next game.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

/// Today's push-ups on the face (the same counter as the phone's; no goal, so no ring to fill).
struct PushUpComplicationView: View {
    let entry: ComplicationEntry
    @Environment(\.widgetFamily) private var family

    private var count: Int { entry.snapshot.map { Calendar.current.isDate($0.day, inSameDayAs: entry.date) ? $0.pushUpsToday ?? 0 : 0 } ?? 0 }

    var body: some View {
        switch family {
        case .accessoryInline:
            Label(tr("\(count) push-ups"), systemImage: "figure.strengthtraining.functional")
        case .accessoryCorner:
            Image(systemName: "figure.strengthtraining.functional")
                .font(.title3)
                .widgetAccentable()
                .widgetLabel(tr("\(count) push-ups"))
        default:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Text("\(count)")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.5)
                        .widgetAccentable()
                    Text("push-ups")
                        .font(.system(size: 8, weight: .medium))
                }
            }
        }
    }
}

struct PushUpComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PushUpComplication", provider: ComplicationProvider()) { entry in
            PushUpComplicationView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Push-ups")
        .description("Today's push-ups. Open ATHLE and tap +10.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryInline])
    }
}
