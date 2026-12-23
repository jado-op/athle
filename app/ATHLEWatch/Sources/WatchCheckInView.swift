import SwiftData
import SwiftUI
import WatchKit

/// §16: the morning check-in on the wrist, V9 (2026-12-11): one question at a time, ordered words in one column
/// (never numbers, never preselected), pain always asked on its own with the area (head first) and the stop
/// prompt. With a watch that measured the night, sleep and energy come from Apple Health and it's soreness and
/// pain. Saved through the same CheckInStore the phone uses; where it hurts goes to the phone.
struct WatchCheckInView: View {
    let athlete: Athlete
    let onDone: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var step = 0
    @State private var sleep: Int?
    @State private var soreness: Int?
    @State private var energy: Int?
    @State private var stress: Int?
    @State private var illness: IllnessAnswer?
    /// Sleep (hours, quality) and energy from Health; nil until loaded or when missing.
    @State private var measured: (hours: Double, sleep: Int, energy: Int)?
    @State private var loaded = false
    @State private var askingPain = false
    @State private var painArea: PainArea?

    private enum Question { case sleep, soreness, energy, stress, pain, illness }

    private var questions: [Question] {
        // F063: safety first (pain, then "sick or told to rest"), then the rest; the last answer saves.
        measured == nil ? [.pain, .illness, .sleep, .soreness, .energy, .stress] : [.pain, .illness, .soreness]
    }

    var body: some View {
        NavigationStack {
            Group {
                if let painArea {
                    WatchStopPrompt(area: painArea, headEnds: painArea == .head) { onDone() }
                } else if askingPain {
                    WatchPainAreaPicker(onPick: { area in save(pain: area) }, onCancel: { askingPain = false })
                } else if !loaded {
                    ProgressView()
                } else {
                    question(questions[min(step, questions.count - 1)])
                }
            }
            .containerBackground(for: .navigation) { WatchTone.body.page }
        }
        .task { await load() }
    }

    @ViewBuilder
    private func question(_ question: Question) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                progress
                if let measured, step == questions.firstIndex(of: .soreness) {
                    Text(tr("\(WatchFormat.hours(measured.hours)) of sleep from your watch"))
                        .font(.system(size: 12))
                        .foregroundStyle(WatchInk.secondary)
                }
                switch question {
                case .sleep:
                    ask("How did you sleep?", ["Great", "Good", "Okay", "Poorly", "Very badly"], values: [5, 4, 3, 2, 1]) { sleep = $0 }
                case .soreness:
                    ask("How sore are you?", ["Not at all", "A little", "Some", "Quite", "Very"], values: [1, 2, 3, 4, 5]) { soreness = $0 }
                case .energy:
                    ask("Your energy?", ["Buzzing", "Good", "Okay", "Low", "Drained"], values: [5, 4, 3, 2, 1]) { energy = $0 }
                case .stress:
                    ask("Stress, school, life?", ["Calm", "A bit", "Some", "A lot", "Too much"], values: [1, 2, 3, 4, 5]) { stress = $0 }
                case .pain:
                    Text("Any pain?").font(.system(size: 17, weight: .semibold))
                    option("No pain") { advance() }
                    option("Yes, something hurts") { askingPain = true }
                case .illness:
                    ask("Are you sick, or told to rest?", ["No", "Not sure", "Yes"], values: [0, 1, 2]) { illness = [IllnessAnswer.no, .unsure, .yes][$0] }
                }
            }
        }
    }

    private var progress: some View {
        HStack(spacing: 3) {
            ForEach(0..<questions.count, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? AppTheme.spark : Color.white.opacity(0.2))
                    .frame(height: 3)
            }
        }
        .accessibilityHidden(true)
    }

    private func ask(_ title: String, _ words: [String], values: [Int], set: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 17, weight: .semibold))
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                option(word) {
                    set(values[index])
                    WKInterfaceDevice.current().play(.click)
                    advance()
                }
            }
        }
    }

    private func advance() {
        step += 1
        if step >= questions.count { save(pain: nil) }
    }

    private func option(_ text: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                .padding(.horizontal, 10)
        }
        .buttonStyle(.plain)
        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func save(pain: PainArea?) {
        let yesterday = athlete.checkIns.max { $0.date < $1.date }
        let entry: WatchCheckInInbox.Entry
        if let measured {
            entry = .init(day: DayKey.of(.now), sleepQuality: measured.sleep, sleepHours: measured.hours, soreness: soreness ?? 2,
                          energy: measured.energy, stress: yesterday?.stress ?? 2,
                          illness: illness?.rawValue,
                          // F063: not asked here, so the phone treats them as the usual, not as the athlete's answer.
                          assumed: ["sleepQuality", "energy", "mood"])
        } else {
            entry = .init(day: DayKey.of(.now), sleepQuality: sleep ?? 3, sleepHours: nil, soreness: soreness ?? 2,
                          energy: energy ?? 3, stress: stress ?? 2, illness: illness?.rawValue,
                          assumed: soreness == nil ? ["soreness"] : [])
        }
        _ = try? CheckInStore(modelContext: modelContext).submit(
            athlete: athlete, sleepQuality: entry.sleepQuality, sleepHours: entry.sleepHours, soreness: entry.soreness,
            energy: entry.energy, stress: entry.stress
        )
        // The phone plans the day: the answers travel with the pain flag (one transfer), filed there as today's check-in.
        PhoneWatchBridge.shared.sendToPhone(day: entry.day, pain: pain != nil, painAreas: pain.map { [$0] } ?? [],
                                            painLevel: pain == nil ? nil : PainLevel.some, checkIn: entry)
        if let pain {
            WKInterfaceDevice.current().play(.notification)
            askingPain = false
            painArea = pain
            return
        }
        WKInterfaceDevice.current().play(.success)
        onDone()
    }

    private func load() async {
        guard !loaded else { return }
        let health = HealthKitManager.shared
        if let hours = await health.sleepHours() {
            let energy = WearablePrefill.energy(restingHeartRate: await health.restingHeartRate(), hrv: await health.heartRateVariability())
            if let energy { measured = (hours, WearablePrefill.sleepQuality(hours: hours), energy) }
        }
        loaded = true
    }
}

/// The evening reflection on the wrist: how hard, how the body feels, and whether something hurt — sent to the phone.
struct WatchReflectionView: View {
    let onDone: () -> Void
    @State private var hardness: Int?
    @State private var feel: Int?
    @State private var askingPain = false
    @State private var painArea: PainArea?

    var body: some View {
        NavigationStack {
            Group {
                if let painArea {
                    WatchStopPrompt(area: painArea, headEnds: painArea == .head) { finish(pain: painArea) }
                } else if askingPain {
                    WatchPainAreaPicker(onPick: { painArea = $0 }, onCancel: { askingPain = false })
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 5) {
                            if hardness == nil {
                                Text("How hard was today?").font(.system(size: 17, weight: .semibold))
                                options([("Easy", 1), ("Okay", 2), ("Hard", 3), ("Very hard", 4)]) { hardness = $0 }
                            } else if feel == nil {
                                Text("How does your body feel?").font(.system(size: 17, weight: .semibold))
                                options([("Fresh", 1), ("Okay", 2), ("Sore", 3), ("Beaten up", 4)]) { feel = $0 }
                            } else {
                                Text("Did anything hurt?").font(.system(size: 17, weight: .semibold))
                                options([("No", 0), ("Yes", 1)]) { answer in
                                    if answer == 1 { askingPain = true } else { finish(pain: nil) }
                                }
                            }
                        }
                    }
                }
            }
            .containerBackground(for: .navigation) { WatchTone.mind.page }
        }
    }

    private func finish(pain: PainArea?) {
        let day = DayKey.of(.now)
        MindsetStore.saveEvening(hardness: hardness, body: feel, practice: nil, wentWell: [], needsWork: [], learned: nil)
        PhoneWatchBridge.shared.sendToPhone(day: day, hardness: hardness, body: feel, pain: pain != nil,
                                            painAreas: pain.map { [$0] } ?? [], painLevel: pain == nil ? nil : .some)
        WKInterfaceDevice.current().play(.success)
        onDone()
    }

    private func options(_ values: [(String, Int)], action: @escaping (Int) -> Void) -> some View {
        ForEach(Array(values.enumerated()), id: \.offset) { _, value in
            Button {
                WKInterfaceDevice.current().play(.click)
                action(value.1)
            } label: {
                Text(value.0)
                    .font(.system(size: 15, weight: .medium))
                    .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                    .padding(.horizontal, 10)
            }
            .buttonStyle(.plain)
            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
