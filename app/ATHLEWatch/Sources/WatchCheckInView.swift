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
    @State private var saved = false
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
                    WatchStopPrompt(area: painArea, headEnds: painArea == .head) {
                        // A head ends it (training is paused); after any other pain "sick or told to rest" is still asked.
                        if painArea == .head { save() } else { self.painArea = nil; advance() }
                    }
                } else if askingPain {
                    WatchPainAreaPicker(onPick: { area in report(area) }, onCancel: { askingPain = false })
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
        if step >= questions.count { save() }
    }

    /// Pain leaves for the phone at once, so it counts even when the rest of the check-in is never finished.
    private func report(_ area: PainArea) {
        PhoneWatchBridge.shared.sendToPhone(day: DayKey.of(.now), pain: true, painAreas: [area], painLevel: .some)
        WKInterfaceDevice.current().play(.notification)
        askingPain = false
        painArea = area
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

    private func save() {
        guard !saved else { return }
        saved = true
        let yesterday = athlete.checkIns.max { $0.date < $1.date }
        // F063: what was not asked or not reached travels as assumed: the phone never takes it for the athlete's answer.
        var assumed: [String] = []
        if sleep == nil { assumed.append("sleepQuality") }
        if energy == nil { assumed.append("energy") }
        if soreness == nil { assumed.append("soreness") }
        if stress == nil { assumed.append("mood") }
        let entry = WatchCheckInInbox.Entry(
            day: DayKey.of(.now), sleepQuality: sleep ?? measured?.sleep ?? 3, sleepHours: measured?.hours, soreness: soreness ?? 2,
            energy: energy ?? measured?.energy ?? 3, stress: stress ?? yesterday?.stress ?? 2, illness: illness?.rawValue, assumed: assumed)
        _ = try? CheckInStore(modelContext: modelContext).submit(
            athlete: athlete, sleepQuality: entry.sleepQuality, sleepHours: entry.sleepHours, soreness: entry.soreness,
            energy: entry.energy, stress: entry.stress
        )
        // Kept on the wrist too: after "yes" the Watch starts nothing, whether or not the phone can be reached.
        if let illness { IllnessStore.set(illness) }
        PhoneWatchBridge.shared.sendToPhone(day: entry.day, checkIn: entry)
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
                                // The phone's scale (`EveningOptions.body`): 1 good, 2 tired, 3 very tired; 4 is pain, asked next.
                                options([("Fresh", 1), ("Okay", 1), ("Sore", 2), ("Beaten up", 3)]) { feel = $0 }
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
        let body = EveningOptions.bodyValue(felt: feel, hurt: pain != nil)
        MindsetStore.saveEvening(hardness: hardness, body: body, practice: nil, wentWell: [], needsWork: [], learned: nil)
        PhoneWatchBridge.shared.sendToPhone(day: day, hardness: hardness, body: body, pain: pain != nil,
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
