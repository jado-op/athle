import ActivityKit
import SwiftUI
import WidgetKit

@main
struct AthleWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        MorningCardWidget()
        EmergencyWidget()
        WorkoutLiveActivity()
    }
}

/// The running workout on the Lock Screen and in the Dynamic Island.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.attributes.title)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(context.state.exercise)
                        .font(.headline)
                        .lineLimit(1)
                    Text(context.state.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                if let rest = context.state.restEndsAt, rest > .now {
                    Text(timerInterval: min(Date.now, rest)...rest, countsDown: true)
                        .font(.system(size: 32, weight: .light).monospacedDigit())
                        .frame(width: 96)
                        .multilineTextAlignment(.trailing)
                } else {
                    WidgetRing(progress: context.state.progress, lineWidth: 6)
                        .frame(width: 44, height: 44)
                }
            }
            .padding(16)
            // The tint is dark on any Lock Screen: the text follows it, not the system's light appearance.
            .environment(\.colorScheme, .dark)
            .activityBackgroundTint(Color.black.opacity(0.85))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.exercise, systemImage: "figure.strengthtraining.traditional")
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let rest = context.state.restEndsAt, rest > .now {
                        Text(timerInterval: min(Date.now, rest)...rest, countsDown: true)
                            .font(.title3.weight(.medium).monospacedDigit())
                            .frame(width: 64)
                    } else {
                        Text("\(context.state.setsDone)/\(context.state.setsTotal)")
                            .font(.title3.weight(.medium).monospacedDigit())
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "figure.strengthtraining.traditional")
            } compactTrailing: {
                if let rest = context.state.restEndsAt, rest > .now {
                    Text(timerInterval: min(Date.now, rest)...rest, countsDown: true)
                        .monospacedDigit()
                        .frame(width: 44)
                } else {
                    Text("\(context.state.setsDone)/\(context.state.setsTotal)")
                }
            } minimal: {
                Image(systemName: "figure.strengthtraining.traditional")
            }
        }
    }
}

struct TodayEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

/// Reads the snapshot the app writes into the shared App Group (§16) and
/// refreshes at the next midnight, when "today" changes.
struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now, snapshot: context.isPreview ? .placeholder : WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        // F277: a second entry at midnight, so the Home Screen never shows "—" after midnight while the Lock Screen
        // card already knows the day.
        let snapshot = WidgetSnapshot.load()
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
        let entries = [TodayEntry(date: .now, snapshot: snapshot), TodayEntry(date: midnight, snapshot: snapshot)]
        completion(Timeline(entries: entries, policy: .after(midnight.addingTimeInterval(86_400))))
    }
}

private enum WidgetInk {
    static let ink = Color.primary
    static let muted = Color.secondary
    static let orange = Color.primary
    /// V9: games are green (text-safe on the mist and on a dark home screen); was the V8 ember.
    static let game = AppTheme.green
}

/// V9: the home-screen widgets sit on the app's mist in light mode; a dark home
/// screen keeps the system's own dark background, so `Color.primary` ink stays readable.
private struct WidgetMist: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if colorScheme == .dark {
            Color.black
        } else {
            MistBackground()
        }
    }
}

private struct WidgetRing: View {
    let progress: Double
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(WidgetInk.ink, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct TodayWidgetView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    /// F277: the same card as the Lock Screen, Siri and the Watch (`DayCard`); after midnight the entry's date decides.
    private var card: DayCard { DayCard.make(entry.snapshot, at: entry.date) }

    private var weekMarks: [String] {
        guard let snapshot = entry.snapshot,
              // The midnight entry still shows the week, until a new one starts.
              Calendar.mondayFirst.isDate(snapshot.day, equalTo: entry.date, toGranularity: .weekOfYear), let marks = snapshot.weekMarks, marks.count == 7 else { return [] }
        return marks
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium: medium
            default: small
            }
        }
        .widgetURL(URL(string: card.link))
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Today")
                .font(.caption2.weight(.medium))
                .foregroundStyle(WidgetInk.muted)
            Spacer(minLength: 0)
            Text(card.title)
                .font(.system(size: 26, weight: .light))
                .minimumScaleFactor(0.6)
                .lineLimit(2)
            if let line = card.line {
                Text(line)
                    .font(.caption)
                    .foregroundStyle(card.kind == .game ? WidgetInk.game : WidgetInk.muted)
                    .lineLimit(2)
            }
        }
    }

    private var medium: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.snapshot?.sportName ?? "ATHLE")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(WidgetInk.muted)
                Text(card.title)
                    .font(.system(size: 28, weight: .light))
                    .minimumScaleFactor(0.6)
                    .lineLimit(2)
                if let line = card.line {
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(card.kind == .game ? WidgetInk.game : WidgetInk.muted)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
                // Seven days, Monday first: a filled dot is done, a ring is coming up. No ring with 0/0.
                if !weekMarks.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(0..<7, id: \.self) { index in
                            VStack(spacing: 3) {
                                Text(Self.initial(index))
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundStyle(WidgetInk.muted)
                                mark(weekMarks[index])
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func mark(_ kind: String) -> some View {
        switch kind {
        case "done": Circle().fill(WidgetInk.ink).frame(width: 9, height: 9)
        case "planned": Circle().stroke(WidgetInk.ink, lineWidth: 1.2).frame(width: 9, height: 9)
        case "game": Circle().stroke(WidgetInk.game, lineWidth: 1.6).frame(width: 9, height: 9)
        default: Circle().fill(Color.secondary.opacity(0.25)).frame(width: 4, height: 4).frame(width: 9, height: 9)
        }
    }

    /// First letter of Monday … Sunday in the athlete's language.
    private static func initial(_ index: Int) -> String {
        let calendar = AppLanguage.calendar
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        // Calendar symbols start on Sunday: Monday = 1 … Sunday = 0.
        return symbols[(index + 1) % 7]
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetMist() }
        }
        .configurationDisplayName("Today")
        .description("What's on today, and why.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

/// The emergency card on the Lock Screen (opt-in: it shows only if the
/// athlete adds it). Readable without unlocking, for someone helping.
struct EmergencyEntry: TimelineEntry {
    let date: Date
    let card: EmergencyCard
}

struct EmergencyProvider: TimelineProvider {
    func placeholder(in context: Context) -> EmergencyEntry {
        var card = EmergencyCard()
        card.allergies = "Peanuts"
        card.contacts = [EmergencyCard.Contact(name: "Alex", relation: "Mom", phone: "555 0100")]
        return EmergencyEntry(date: .now, card: card)
    }

    func getSnapshot(in context: Context, completion: @escaping (EmergencyEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : EmergencyEntry(date: .now, card: EmergencyCard.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EmergencyEntry>) -> Void) {
        completion(Timeline(entries: [EmergencyEntry(date: .now, card: EmergencyCard.load())], policy: .never))
    }
}

struct EmergencyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EmergencyWidget", provider: EmergencyProvider()) { entry in
            EmergencyWidgetView(card: entry.card)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Emergency")
        .description("Allergies and who to call, for someone helping you. Fill it in at Me → Emergency card.")
        .supportedFamilies([.accessoryRectangular, .systemSmall])
    }
}

struct EmergencyWidgetView: View {
    let card: EmergencyCard

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Emergency", systemImage: "staroflife.fill")
                .font(.caption2.weight(.semibold))
            if card.isEmpty {
                Text("Fill in Me → Emergency card").font(.caption)
            } else {
                if !card.allergies.isEmpty {
                    Text(tr("Allergies: \(card.allergies)")).font(.caption).lineLimit(1)
                }
                if let contact = card.contacts.first {
                    Text("\(contact.relation.isEmpty ? contact.name : contact.relation) \(contact.phone)").font(.caption.weight(.semibold)).lineLimit(1)
                }
                if card.allergies.isEmpty, !card.medicalNotes.isEmpty {
                    Text(card.medicalNotes).font(.caption).lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - The morning card (owner, 2026-11-27)

/// The day on the Lock Screen before the app is opened: what to do and why,
/// decided already. At midnight it turns to tomorrow's card, which the app
/// worked out the evening before.
struct MorningCard: Equatable {
    var headline: String
    var because: String?
    var link: URL

    static let open = MorningCard(headline: "Open ATHLE", because: "Your training for today is one tap away.", link: URL(string: "athle://today")!)

    /// F277: built from the one `DayCard`, so the Lock Screen card, the Home Screen widget, Siri and the Watch agree.
    static func make(_ snapshot: WidgetSnapshot?, at date: Date, calendar: Calendar = .current) -> MorningCard {
        let card = DayCard.make(snapshot, at: date, calendar: calendar)
        return MorningCard(headline: card.title, because: card.line, link: URL(string: card.link) ?? URL(string: DayCard.todayLink)!)
    }
}

/// Today's card now, tomorrow's card from midnight (the app replaces both
/// whenever it writes a new snapshot).
struct MorningCardProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now, snapshot: context.isPreview ? .placeholder : WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let calendar = Calendar.current
        let midnight = calendar.startOfDay(for: .now.addingTimeInterval(86_400))
        let entries = [TodayEntry(date: .now, snapshot: snapshot), TodayEntry(date: midnight, snapshot: snapshot)]
        completion(Timeline(entries: entries, policy: .after(midnight.addingTimeInterval(86_400))))
    }
}

struct MorningCardView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    private var card: MorningCard { MorningCard.make(entry.snapshot, at: entry.date) }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(card.headline)
                .widgetURL(card.link)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(card.headline)
                    .font(.headline)
                    .widgetAccentable()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let because = card.because {
                    Text(because)
                        .font(.caption)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(card.link)
        default:
            VStack(alignment: .leading, spacing: 6) {
                Text("Today")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(card.headline)
                    .font(.headline)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                if let because = card.because {
                    Text(because)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(card.link)
        }
    }
}

struct MorningCardWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MorningCard", provider: MorningCardProvider()) { entry in
            MorningCardView(entry: entry)
                .containerBackground(for: .widget) { WidgetMist() }
        }
        .configurationDisplayName("Today")
        .description("What's on today, and why — on your Lock Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall])
    }
}
