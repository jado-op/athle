import SwiftUI

/// "How hard was the workout?" (#40, CH16, canon end 1): five words, nothing chosen, Skip is fine. "Pick a number instead"
/// keeps 1 to 10 and is remembered on this phone.
struct LiveEffortPage: View {
    @Binding var rpe: Int?
    /// What a watch saw, as a word; it never picks and never replaces an answer.
    var estimate: Int?
    /// After a run, a ride or intervals the small lines speak about breath.
    var breath = false
    /// Back to the workout, for a mistaken Finish.
    var onBack: (() -> Void)? = nil
    let onSave: () -> Void
    let onSkip: () -> Void
    @AppStorage("ui.effortByNumber") private var byNumber = false

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: onBack == nil ? .none : .back, leadingLabel: BackWord.button, onLeading: { onBack?() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    QuestionTitle("How hard was the workout?")
                    if byNumber {
                        EffortScale(rating: $rpe)
                    } else {
                        VStack(spacing: Space.s) {
                            ForEach(EffortWord.allCases) { word in row(word) }
                        }
                    }
                    if let estimate {
                        Label {
                            Text(verbatim: tr("Your watch says: \(AppLanguage.t(EffortWord.of(estimate).title)). How it felt decides."))
                                .fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "applewatch")
                        }
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                    }
                    QuietLink(byNumber ? "Pick a word instead" : "Pick a number instead") {
                        // A number no word stands for isn't carried over as one.
                        if byNumber, let value = rpe, EffortWord(rawValue: value) == nil { rpe = nil }
                        byNumber.toggle()
                    }
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            VStack(spacing: 0) {
                Button("Save", action: onSave)
                    .buttonStyle(.primary)
                    .disabled(rpe == nil)
                    .opacity(rpe == nil ? 0.45 : 1)
                    .accessibilityIdentifier("effort.save")
                QuietLink("Skip", action: onSkip)
            }
            .pageMargins()
            .padding(.bottom, Space.xs)
        }
    }

    private func row(_ word: EffortWord) -> some View {
        let selected = rpe == word.rawValue
        return Button { rpe = word.rawValue } label: {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(word.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                Text(word.detail(breath: breath))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xs)
            .selectableSurface(selected, shape: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("effort.\(word.rawValue)")
    }
}

/// What the result page shows, worked out once when the workout is saved.
struct LiveResult {
    struct Lift: Identifiable {
        let name: String
        /// "7.5 kg, saved for next time" · "20 kg to 22.5 kg" · "62.5 kg × 8, last time 60 kg × 8"
        let line: String
        var id: String { name }
    }
    struct Exercise: Identifiable {
        let id: Int
        let name: String
        let sets: [String]
    }

    var title: LiveEnd.Title
    var minutes: Int
    var exercises: Int
    /// Drawable muscle → how much it worked, 0 to 1.
    var muscles: [String: Double] = [:]
    var parts: String?
    var lifts: [Lift] = []
    /// Pain, easing back, legs, sore muscles, the heart, what comes next: whole sentences, only the true ones.
    var lines: [String] = []
    var all: [Exercise] = []
    var question: Question?

    enum Question { case goals, experience(ExperienceQuestion, workouts: Int) }
}

/// Canon end 2: what was done and what comes next. No points, no confetti; at most one question below.
struct LiveResultPage: View {
    let result: LiveResult
    /// The watch's average and highest heart rate, when it answers in time.
    var heartRate: HeartRateSummary?
    let onAnswer: (LiveResult.Question, TrainingExperience?) -> Void
    let onDone: () -> Void

    @State private var showsAll = false
    @State private var goals: [Struggle] = []
    @State private var answered: String?

    private static let goalChoices: [Struggle] = [.acceleration, .strength, .verticalJump, .conditioning, .movementQuality, .sportSkill]

    /// The goal in the words somebody new uses; Me > Goals keeps the exact ones.
    private func plain(_ goal: Struggle) -> String {
        switch goal {
        case .acceleration: "Faster"
        case .strength: "Stronger"
        case .verticalJump: "Jump higher"
        case .conditioning: "Last longer"
        case .movementQuality: "Move better"
        case .sportSkill: "Sport skills"
        default: goal.title
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle(LiveEnd.text(result.title), subtitle: LiveEnd.summary(minutes: result.minutes, exercises: result.exercises))
                    if !result.muscles.isEmpty {
                        VStack(alignment: .leading, spacing: Space.s) {
                            TrainingBodyView(brightness: result.muscles, showsLabels: false)
                                .frame(height: 200)
                                .frame(maxWidth: .infinity)
                            if let parts = result.parts { sentence(parts) }
                        }
                    }
                    if !result.lifts.isEmpty {
                        VStack(alignment: .leading, spacing: Space.s) {
                            ForEach(result.lifts) { lift in
                                VStack(alignment: .leading, spacing: Space.xxs) {
                                    Text(verbatim: lift.name).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                                    Text(verbatim: lift.line).font(.subheadline.monospacedDigit()).foregroundStyle(AppTheme.secondaryText)
                                }
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                    if !result.lines.isEmpty || heartRate != nil {
                        VStack(alignment: .leading, spacing: Space.s) {
                            ForEach(result.lines, id: \.self) { sentence($0) }
                            if let heartRate { sentence(tr("Heart: \(heartRate.average) on average, \(heartRate.max) at the top.")) }
                        }
                    }
                    if !result.all.isEmpty { allSets }
                    if let answered { sentence(answered) } else if let question = result.question { ask(question) }
                }
                .pageMargins()
                .padding(.top, Layout.titleTop + Layout.barButton)
                .padding(.bottom, Space.xl)
            }
            Button("Done", action: onDone)
                .buttonStyle(.primary)
                .accessibilityIdentifier("result.done")
                .pageMargins()
                .padding(.bottom, Layout.actionBottom)
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var allSets: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button { withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { showsAll.toggle() } } label: {
                HStack(spacing: Space.s) {
                    Text("All sets").font(.body).foregroundStyle(AppTheme.ink)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .rotationEffect(.degrees(showsAll ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(showsAll ? "Open" : "Closed"))
            if showsAll {
                ForEach(result.all) { exercise in
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(verbatim: exercise.name).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
                        ForEach(Array(exercise.sets.enumerated()), id: \.offset) { _, line in
                            Text(verbatim: line).font(.subheadline.monospacedDigit()).foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    // MARK: At most one question

    @ViewBuilder
    private func ask(_ question: LiveResult.Question) -> some View {
        switch question {
        case .goals:
            VStack(alignment: .leading, spacing: Space.s) {
                QuestionLabel("What do you want to get better at?", detail: "Pick up to 3.")
                WrapLayout(spacing: Space.xs) {
                    ForEach(Self.goalChoices) { goal in
                        let picked = goals.contains(goal)
                        Button {
                            if picked { goals.removeAll { $0 == goal } } else if goals.count < Struggles.maximum { goals.append(goal) }
                        } label: { Chip(plain(goal), isSelected: picked) }
                            .buttonStyle(.pressable)
                            .accessibilityAddTraits(picked ? .isSelected : [])
                    }
                }
                Button("Save") {
                    Struggles.selected = goals
                    NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
                    answered = goals.contains(.sportSkill) ? tr("Saved. Skill drills are in Workout.") : tr("Saved.")
                }
                .buttonStyle(.secondary)
                .disabled(goals.isEmpty)
                .opacity(goals.isEmpty ? 0.45 : 1)
                QuietLink("Not now", action: onDone)
            }
        case .experience(let kind, let workouts):
            VStack(alignment: .leading, spacing: Space.s) {
                if let next = kind.next {
                    QuestionLabel("Ready for a bit more?")
                    sentence(tr("You've done \(workouts) strength workouts."))
                    ChoicePill(title: "Yes, a bit more", isSelected: false) { save(question, next) }
                    ChoicePill(title: "Keep it as it is", isSelected: false) {
                        onAnswer(question, nil)
                        answered = tr("Saved.")
                    }
                } else {
                    QuestionLabel("How long have you done strength training?",
                                  detail: kind == .askAgainAt14 ? "Your workouts can grow a little now." : "It sets how much you start with.")
                    level("I'm new to it", "Less than 6 months") { save(question, .beginner) }
                    level("I know the basics", "6 months to 2 years") { save(question, .intermediate) }
                    level("I train regularly", "More than 2 years") { save(question, .experienced) }
                    QuietLink("Later") {
                        onAnswer(question, nil)
                        onDone()
                    }
                }
            }
        }
    }

    private func save(_ question: LiveResult.Question, _ level: TrainingExperience) {
        onAnswer(question, level)
        answered = tr("Saved. It starts with your next workout.")
    }

    private func level(_ title: String, _ detail: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                Text(detail).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xs)
            .selectableSurface(false, shape: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        }
        .buttonStyle(.pressable)
    }
}
