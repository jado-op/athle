import Foundation
import SwiftUI

/// The app side of `OptionalSessions`: which free days were offered an extra session, the athlete's answers to the
/// occasional question, and what each offered day turned out to be (read from the logged sessions, the day's answer
/// and what the athlete told). Under "schedule." so it's backed up with the practice days; it holds no private words.
@MainActor
enum OptionalSessionStore {
    static let offersKey = "schedule.optionalOffers"
    static let answersKey = "schedule.optionalAnswers"

    private static func decode<T: Decodable>(_ key: String, _ defaults: UserDefaults) -> [T] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([T].self, from: data)) ?? []
    }

    private static func encode<T: Encodable>(_ value: [T], _ key: String, _ defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    static func offers(_ defaults: UserDefaults = .standard) -> [OptionalSessions.Offer] { decode(offersKey, defaults) }
    static func answers(_ defaults: UserDefaults = .standard) -> [OptionalSessions.Answer] { decode(answersKey, defaults) }

    /// Today was offered an optional session (once per day; the last 30 offers are kept).
    static func recordOffer(_ type: SessionType, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        let day = calendar.startOfDay(for: date)
        var all = offers(defaults)
        guard !all.contains(where: { calendar.isDate($0.day, inSameDayAs: day) }) else { return }
        all.append(OptionalSessions.Offer(day: day, type: type))
        encode(Array(all.sorted { $0.day < $1.day }.suffix(30)), offersKey, defaults)
    }

    /// The athlete answered the question (nil = Skip).
    static func answer(_ reason: OptionalSessions.Reason?, on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        var all = answers(defaults)
        all.append(OptionalSessions.Answer(day: calendar.startOfDay(for: date), reason: reason))
        encode(Array(all.suffix(10)), answersKey, defaults)
    }

    /// Every past offer with what happened that day.
    static func outcomes(sessions: [Session], before date: Date = .now, calendar: Calendar = .current)
        -> [(offer: OptionalSessions.Offer, outcome: OptionalSessions.Outcome)] {
        let today = calendar.startOfDay(for: date)
        return offers().filter { $0.day < today }.map { offer in
            let that = sessions.filter { calendar.isDate($0.startedAt, inSameDayAs: offer.day) }
            let facts = OptionalSessions.DayFacts(
                finished: that.contains { !$0.sets.isEmpty && $0.endedAt != nil },
                started: that.contains { !$0.sets.isEmpty && $0.endedAt == nil },
                // A watch or told workout has no sets of its own: trained outside ATHLE.
                outside: that.contains { $0.sets.isEmpty },
                toldNoTime: (AthleteContextStore.signals(on: offer.day).minutes ?? 99) < 20,
                saidRest: DayChoiceStore.answer(on: offer.day, calendar: calendar)?.choices.contains(.rest) == true
            )
            return (offer, OptionalSessions.outcome(facts))
        }
    }

    /// Optional sessions are paused on that day.
    static func paused(on date: Date, sessions: [Session], calendar: Calendar = .current) -> Bool {
        guard !offers().isEmpty || !answers().isEmpty else { return false }
        let through = OptionalSessions.pausedThrough(outcomes(sessions: sessions, before: .now, calendar: calendar),
                                                     answers: answers(), today: .now, calendar: calendar)
        return through.map { calendar.startOfDay(for: date) <= $0 } ?? false
    }

    /// Home asks why (at most once every six weeks, only once a pause started on its own).
    static func shouldAsk(sessions: [Session], calendar: Calendar = .current) -> Bool {
        OptionalSessions.shouldAsk(outcomes(sessions: sessions, calendar: calendar), answers: answers(), today: .now, calendar: calendar)
    }

    /// For the session cache: changes whenever the pause could.
    static var fingerprint: String {
        "\(offers().count)-\(answers().last.map { "\($0.day.timeIntervalSince1970)\($0.reason?.rawValue ?? "skip")" } ?? "")"
    }
}

/// Home's occasional question after a few optional sessions in a row weren't done. No guilt, no catch-up:
/// the answer only decides how long extra sessions stay paused.
struct OptionalSessionsCard: View {
    let answer: (OptionalSessions.Reason?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("Extra sessions", systemImage: "figure.run")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text("You've skipped the last few optional conditioning sessions. Is time the main issue, or would you prefer a different type of training?")
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: Space.xs) {
                ForEach(OptionalSessions.Reason.allCases, id: \.self) { reason in
                    Button { answer(reason) } label: { Chip(reason.title, isSelected: false) }
                        .buttonStyle(.pressable)
                }
            }
            Button("Skip") { answer(nil) }
                .buttonStyle(.secondary)
            Text("Your planned gym days stay as they are. Extra sessions are paused for a while either way.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }
}
