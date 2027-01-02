import Foundation
import SwiftUI

/// What each finished workout asked of its lifts, when the question was last asked, and the weight an athlete picked for
/// next time. On this phone only (`lift.` is in no backup group). The reason they gave is never stored.
enum LiftQuestionStore {
    struct Target: Codable, Equatable {
        var session: String
        var slug: String
        var reps: Int
        var keeping: Bool
        var lighter: Bool
    }

    static let targetsKey = "lift.targets"
    static let askedKey = "lift.asked"
    static let ownKey = "lift.ownWeight"

    private static func read<T: Decodable>(_ key: String, _ empty: T, _ defaults: UserDefaults) -> T {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) } ?? empty
    }

    private static func write<T: Encodable>(_ value: T, _ key: String, _ defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    static func targets(_ defaults: UserDefaults = .standard) -> [Target] { read(targetsKey, [], defaults) }
    static func asked(_ defaults: UserDefaults = .standard) -> [String: Date] { read(askedKey, [:], defaults) }

    /// The weight the athlete picked for a lift's next workout.
    static func ownWeight(_ slug: String, _ defaults: UserDefaults = .standard) -> Double? {
        read(ownKey, [String: Double](), defaults)[slug]
    }

    static func setOwnWeight(_ kg: Double?, for slug: String, _ defaults: UserDefaults = .standard) {
        var all = read(ownKey, [String: Double](), defaults)
        all[slug] = kg
        write(all, ownKey, defaults)
    }

    static func markAsked(_ slug: String, on date: Date = .now, _ defaults: UserDefaults = .standard) {
        var all = asked(defaults)
        all[slug] = date
        write(all, askedKey, defaults)
    }

    /// At the end of a workout: the reps it asked for. Only the plan's own lifts: an exercise the athlete added had no target.
    static func finished(session: String, items: [GeneratedPlannedItem], decision: SessionDecision?, loggedSlugs: Set<String>,
                         _ defaults: UserDefaults = .standard) {
        let lighter = decision.map { [TrainingIntent.reduced, .returning].contains($0.intent ?? .develop) || $0.reasons.contains(.deloadWeek) } ?? false
        var all = targets(defaults).filter { $0.session != session }
        for item in items where item.dose.kind == "reps" && item.origin != .athleteAdded && loggedSlugs.contains(item.itemSlug) {
            guard let reps = item.dose.reps, !all.contains(where: { $0.session == session && $0.slug == item.itemSlug }) else { continue }
            all.append(Target(session: session, slug: item.itemSlug, reps: reps, keeping: decision?.intent == .maintain, lighter: lighter))
        }
        write(Array(all.suffix(600)), targetsKey, defaults)
        // The picked weight was for this workout.
        for slug in loggedSlugs where ownWeight(slug, defaults) != nil { setOwnWeight(nil, for: slug, defaults) }
    }

    /// The last six weeks of each lift (or of one).
    @MainActor
    static func lifts(_ sessions: [Session], only: String? = nil, now: Date = .now, calendar: Calendar = .current,
                      _ defaults: UserDefaults = .standard) -> [String: [LiftEntry]] {
        let from = calendar.date(byAdding: .day, value: -42, to: calendar.startOfDay(for: now)) ?? now
        let known = Dictionary(targets(defaults).map { ("\($0.session)|\($0.slug)", $0) }, uniquingKeysWith: { _, new in new })
        var result: [String: [LiftEntry]] = [:]
        for session in sessions where session.startedAt >= from && session.startedAt <= now && session.endedAt != nil {
            for (slug, sets) in Dictionary(grouping: session.sets, by: \.itemSlug) where only == nil || only == slug {
                let target = known["\(session.clientId)|\(slug)"]
                result[slug, default: []].append(LiftEntry(
                    start: session.startedAt,
                    sets: sets.sorted { $0.setIndex < $1.setIndex }.map { LoggedSet(reps: $0.reps, weightKg: $0.weightKg, seconds: $0.seconds) },
                    target: target?.reps, rated: EffortProvenance.ownAnswer(session.sessionRPE, sessionStart: session.startedAt) != nil,
                    keeping: target?.keeping ?? false, lighter: target?.lighter ?? false))
            }
        }
        return result
    }

    @MainActor
    static func due(_ athlete: Athlete, catalogue: Catalogue, now: Date = .now) -> LiftQuestion.Ask? {
        // Demo data (screenshots, UI tests): only when a launch argument asks for the card.
        if DemoData.isEnabled {
            guard ProcessInfo.processInfo.arguments.contains("-liftQuestion"), asked().isEmpty,
                  let set = athlete.sessions.flatMap(\.sets).filter({ ($0.weightKg ?? 0) > 0 }).min(by: { $0.itemSlug < $1.itemSlug }) else { return nil }
            return LiftQuestion.Ask(slug: set.itemSlug, kg: set.weightKg ?? 0, lastDay: now)
        }
        let held = PainStore.report() != nil || DayStatusStore.status() != .active || TodayEngine.trainingHold() != nil
        guard !held else { return nil }
        // A lift that loads a sore or returning area has its own rules (`PainReturn`).
        guard !targets().isEmpty else { return nil }
        let asked = asked()
        let open = lifts(athlete.sessions, now: now).filter {
            LiftQuestion.due([$0.key: $0.value], asked: asked, held: held, today: now) != nil
                && !TodayEngine.painProgression(catalogue.item($0.key)).holdsLoad
        }
        return LiftQuestion.due(open, asked: asked, held: held, today: now)
    }
}

#if os(iOS)
/// One question on Home, under the plan. Every answer closes it; only "Too heavy" opens a second step, and the athlete picks
/// the weight there. ATHLE suggests none: no study says how far to go down after missed reps.
struct LiftQuestionCard: View {
    let ask: LiftQuestion.Ask
    let name: String
    let onAnswer: (LiftQuestion.Answer?) -> Void
    /// The athlete's own weight for next time, in kg.
    let onWeight: (Double) -> Void
    @State private var picking = false
    @State private var kg: Double

    init(ask: LiftQuestion.Ask, name: String, onAnswer: @escaping (LiftQuestion.Answer?) -> Void, onWeight: @escaping (Double) -> Void) {
        self.ask = ask
        self.name = name
        self.onAnswer = onAnswer
        self.onWeight = onWeight
        _kg = State(initialValue: ask.kg)
    }

    private var unit: WeightUnit { .current }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label(name, systemImage: "dumbbell")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            if picking {
                Text("What weight do you want next time?")
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                BigStepper(label: "Weight", value: unit.format(kg: kg),
                           onMinus: { kg = LiftQuestion.ownWeight(kg - unit.stepKg, missedAt: ask.kg) },
                           onPlus: { kg = LiftQuestion.ownWeight(kg + unit.stepKg, missedAt: ask.kg) })
                Text("You decide how much. Not sure? Ask your coach. You can still change it during the workout.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Use this weight") { onWeight(kg) }
                    .buttonStyle(.primary)
            } else {
                Text(tr("The last two workouts at \(unit.format(kg: ask.kg)) were short of a few reps. What was it?"))
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                FlowLayout(spacing: Space.xs) {
                    ForEach(LiftQuestion.Answer.allCases, id: \.self) { answer in
                        Button {
                            if answer == .tooHeavy { withAnimation { picking = true } } else { onAnswer(answer) }
                        } label: { Chip(answer.title, isSelected: false) }
                            .buttonStyle(.pressable)
                    }
                }
                Button("Skip") { onAnswer(nil) }
                    .buttonStyle(.secondary)
                Text("Your answer isn't saved or shared. Missing a few reps is a normal part of training.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
        .accessibilityIdentifier("lift-question")
    }
}

/// "Something hurt": the same pain picker as the check-in and the workout check, saved the same way.
struct PainPickSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var areas: Set<PainArea> = []
    @State private var level: PainLevel = .some

    var body: some View {
        QuestionPage(progress: 1, question: "Where does it hurt?", hint: "Tap every spot. This goes into today's pain check.",
                     buttonTitle: "Save", buttonEnabled: !areas.isEmpty, onClose: { dismiss() }, onBack: nil,
                     onButton: {
                         HealthWorkoutInbox.reportPain(Array(areas), level: level)
                         NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
                         dismiss()
                     }, tone: .training) {
            ChoiceGrid(PainArea.allCases, title: { (area: PainArea) -> String in area.title },
                       isSelected: { (area: PainArea) -> Bool in areas.contains(area) }) { (area: PainArea) in
                if areas.contains(area) { areas.remove(area) } else { areas.insert(area) }
            }
            QuestionSubtitle("How much?")
            ChoiceGrid(PainLevel.allCases, title: { $0.title }, isSelected: { $0 == level }) { level = $0 }
            Label("Stop that movement and get it checked. Tomorrow's plan stays lighter.", systemImage: "cross.case.fill")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.danger)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
#endif
