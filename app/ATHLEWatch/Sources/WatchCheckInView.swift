import SwiftData
import SwiftUI
import WatchConnectivity
import WatchKit

/// §16: the morning check-in on the wrist: the phone's questions in the phone's words (#40, decision 6), one at a time,
/// nothing preselected. Does anything hurt, sick or told to rest, then sleep and how it feels. A measured night isn't asked
/// for its hours. Saved through the same CheckInStore the phone uses; where it hurts goes to the phone.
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
    /// The band tapped (0: not sure), and the hours Health measured.
    @State private var toldHours: Double?
    @State private var measured: Double?
    @State private var loaded = false
    @State private var askingPain = false
    @State private var painArea: PainArea?

    private enum Question { case hours, sleep, soreness, energy, stress, pain, illness }

    private var questions: [Question] {
        // F063: safety first (pain, then "sick or told to rest"), then the rest; the last answer saves.
        // How well and how much energy are never worked out from a sensor: the athlete says them, as on the phone.
        [.pain, .illness] + (measured == nil ? [.hours] : []) + [.sleep, .energy, .soreness, .stress]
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
                if let measured, question == .sleep {
                    Text(verbatim: tr("\(WatchFormat.hours(measured)), from Apple Health"))
                        .font(.system(size: 12))
                        .foregroundStyle(WatchInk.secondary)
                }
                switch question {
                case .hours: ask("How long did you sleep?", CheckInWords.sleepHours) { toldHours = $0.value }
                case .sleep: ask("How did you sleep?", CheckInWords.sleepQuality) { sleep = $0.scale }
                case .energy: ask("Energy", CheckInWords.energy) { energy = $0.scale }
                case .soreness: ask("Sore muscles", CheckInWords.soreness) { soreness = $0.scale }
                case .stress: ask("Stress", CheckInWords.stress) { stress = $0.scale }
                case .pain:
                    Text("Does anything hurt?").font(.system(size: 17, weight: .semibold))
                    Text("Not normal sore muscles.").font(.system(size: 12)).foregroundStyle(WatchInk.secondary)
                    option("No") { advance() }
                    option("Yes") { askingPain = true }
                case .illness:
                    Text("Are you sick, or told to rest?").font(.system(size: 17, weight: .semibold))
                    Text("By a doctor, athletic trainer or coach.").font(.system(size: 12)).foregroundStyle(WatchInk.secondary)
                    ForEach([IllnessAnswer.no, .unsure, .yes], id: \.self) { answer in
                        option(answer.title) {
                            illness = answer
                            advance()
                        }
                    }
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

    private func ask(_ title: String, _ options: [CheckInOption], set: @escaping (CheckInOption) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 17, weight: .semibold))
            ForEach(options, id: \.self) { word in
                option(word.title) {
                    set(word)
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
        PhoneWatchBridge.shared.sendToPhone(day: DayKey.of(.now), pain: true, painAreas: [area], painLevel: Self.level(area))
        WKInterfaceDevice.current().play(.notification)
        askingPain = false
        painArea = area
    }

    /// The wrist doesn't ask how much. The chest is told at the strictest level, as on the phone: nothing starts today.
    static func level(_ area: PainArea) -> PainLevel { area == .chest ? .lot : .some }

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
            day: DayKey.of(.now), sleepQuality: sleep ?? 3, sleepHours: measured ?? toldHours.flatMap { $0 > 0 ? $0 : nil },
            soreness: soreness ?? 2,
            energy: energy ?? 3, stress: stress ?? yesterday?.stress ?? 2, illness: illness?.rawValue, assumed: assumed)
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
        measured = await HealthKitManager.shared.sleepHours()
        loaded = true
    }
}

/// "Anything wrong today?" on the wrist (#40, decision 6): the two safety questions before a workout on a day without a
/// check-in, the same as on the phone. Nothing is preselected and nothing skips them; closing starts nothing.
struct WatchStartQuestionsView: View {
    /// Nothing wrong: the workout opens.
    let onGo: () -> Void
    /// Something was: nothing opens now. The phone makes the workout again and sends it back.
    let onStop: () -> Void

    @State private var hurts: Bool?
    @State private var askingPain = false
    @State private var painArea: PainArea?
    @State private var sick: IllnessAnswer?

    static func isDue(checkedIn: Bool) -> Bool { StartQuestions.isDue(checkedInToday: checkedIn, resuming: false, held: false) }

    var body: some View {
        NavigationStack {
            Group {
                if let painArea {
                    WatchStopPrompt(area: painArea, headEnds: painArea == .head || painArea == .chest) {
                        self.painArea = nil
                        hurts = true
                        // The head or the chest: no more questions, nothing starts today.
                        if painArea == .head || painArea == .chest { finish(onStop) }
                    }
                } else if askingPain {
                    WatchPainAreaPicker(onPick: { report($0) }, onCancel: { askingPain = false })
                } else if sick == .yes {
                    ending("Rest up", "No training until you feel better. Told to rest? Wait until you're cleared.")
                } else if sick == .unsure {
                    ending("Light today", "Tell a coach, athletic trainer or parent how you feel.")
                } else if sick == .no, hurts == true {
                    ending("Saved.", "We changed it. It leaves out what hurts.")
                } else {
                    questions
                }
            }
            .containerBackground(for: .navigation) { WatchTone.training.page }
        }
    }

    private var questions: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if hurts == nil {
                    Text("Does anything hurt?").font(.system(size: 17, weight: .semibold))
                    Text("Not normal sore muscles.").font(.system(size: 12)).foregroundStyle(WatchInk.secondary)
                    row("No") { hurts = false }
                    row("Yes") { askingPain = true }
                } else {
                    Text("Are you sick, or told to rest?").font(.system(size: 17, weight: .semibold))
                    Text("By a doctor, athletic trainer or coach.").font(.system(size: 12)).foregroundStyle(WatchInk.secondary)
                    ForEach([IllnessAnswer.no, .unsure, .yes], id: \.self) { answer in
                        row(answer.title) { answered(answer) }
                    }
                }
            }
        }
    }

    private func answered(_ answer: IllnessAnswer) {
        // Kept on the wrist at once: after a yes nothing starts here, whether or not the phone can be reached.
        IllnessStore.set(answer)
        StartQuestions.markAnswered()
        if WCSession.isSupported(), WCSession.default.activationState == .activated {
            WCSession.default.transferUserInfo(["day": DayKey.of(.now), "startIllness": answer.rawValue])
        }
        sick = answer
        if answer == .no, hurts == false { onGo() }
    }

    private func report(_ area: PainArea) {
        PhoneWatchBridge.shared.sendToPhone(day: DayKey.of(.now), pain: true, painAreas: [area], painLevel: WatchCheckInView.level(area))
        WKInterfaceDevice.current().play(.notification)
        askingPain = false
        painArea = area
    }

    private func finish(_ done: () -> Void) {
        StartQuestions.markAnswered()
        done()
    }

    private func ending(_ title: String, _ line: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.system(size: 20, weight: .semibold))
                Text(line).font(.system(size: 14)).foregroundStyle(WatchInk.secondary)
                row("OK") { onStop() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ text: String, action: @escaping () -> Void) -> some View {
        Button {
            WKInterfaceDevice.current().play(.click)
            action()
        } label: {
            Text(text)
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                .padding(.horizontal, 10)
        }
        .buttonStyle(.plain)
        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// The evening on the wrist: how hard, and how the body feels in the phone's four answers (B072). "Something hurts" asks
/// where; everything goes to the phone.
struct WatchReflectionView: View {
    let onDone: () -> Void
    @State private var effort: EffortWord?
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
                            if effort == nil {
                                Text("How hard was today?").font(.system(size: 17, weight: .semibold))
                                options(EffortWord.allCases.map { ($0.title, $0.rawValue) }) { effort = EffortWord(rawValue: $0) }
                            } else {
                                Text("How does your body feel?").font(.system(size: 17, weight: .semibold))
                                // 1 good, 2 tired, 3 very tired, 4 something hurts: the phone's scale.
                                options(EveningOptions.body.enumerated().map { ($0.element, $0.offset + 1) }) { value in
                                    if value == EveningOptions.body.count {
                                        askingPain = true
                                    } else {
                                        feel = value
                                        finish(pain: nil)
                                    }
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
        let hardness = effort.map { EveningOptions.hardness(fromRPE: $0.rawValue) }
        let body = EveningOptions.bodyValue(felt: feel, hurt: pain != nil)
        MindsetStore.saveEvening(hardness: hardness, body: body, practice: nil, wentWell: [], needsWork: [], learned: nil)
        PhoneWatchBridge.shared.sendToPhone(day: day, hardness: hardness, body: body, pain: pain != nil,
                                            painAreas: pain.map { [$0] } ?? [], painLevel: pain.map(WatchCheckInView.level))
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
