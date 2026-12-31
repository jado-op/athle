import SwiftUI

/// "Train something else" (F079, canon 3.2): six plain rows. Each opens its page, never the workout itself.
struct OtherTrainingSheet: View {
    enum Choice { case gym, mode(WorkoutMode), skillPlans, drills(GeneratedSession), own }
    struct Row: Identifiable {
        let kind: OtherTraining
        var minutes: Int?
        /// Nothing can be built for it today.
        var closed = false
        var id: String { kind.rawValue }
    }

    let rows: [Row]
    /// Today's drills from saved skill plans.
    let drills: [SkillPlanDay]
    let line: String?
    /// "Easy movement" instead of "Stretching" on game days and right after being sick.
    let easyDay: Bool
    /// "After training" for the sports that say so.
    var afterPractice = "After practice"
    let onPick: (Choice) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScreenTitle("Train something else", subtitle: line)
                    if !drills.isEmpty {
                        RowGroup {
                            ForEach(Array(drills.enumerated()), id: \.element.block.id) { index, day in
                                if index > 0 { hairline }
                                PlainRow(title: tr("\(day.skillName) drills"), value: tr("\(day.session.estimatedMinutes) min")) { onPick(.drills(day.session)) }
                            }
                        }
                    }
                    let own = rows.filter { $0.kind == .own }, others = rows.filter { $0.kind != .own }
                    if !others.isEmpty {
                        RowGroup {
                            ForEach(Array(others.enumerated()), id: \.element.id) { index, row in
                                if index > 0 { hairline }
                                view(row)
                            }
                        }
                    }
                    if !own.isEmpty { RowGroup { ForEach(own) { view($0) } } }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
    }

    private var hairline: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    @ViewBuilder
    private func view(_ row: Row) -> some View {
        switch row.kind {
        case .gym: PlainRow(title: "Gym", value: "You choose what and how long") { onPick(.gym) }
        case .afterPractice: mode(afterPractice, .afterPractice, row)
        case .stretching: mode(easyDay ? "Easy movement" : "Stretching", .mobility, row)
        case .noEquipment: mode("No equipment", .travel, row)
        case .skillPlans: PlainRow(title: "Skill plans", value: "Get better at one skill") { onPick(.skillPlans) }
        case .own: PlainRow(title: "Make your own workout") { onPick(.own) }
        }
    }

    private func mode(_ title: String, _ mode: WorkoutMode, _ row: Row) -> some View {
        PlainRow(title: title, value: row.closed ? "Not today" : row.minutes.map { tr("\($0) min") }, opens: !row.closed) { onPick(.mode(mode)) }
            .disabled(row.closed)
    }
}

/// My workouts: the ones the athlete made or got with a code, and ATHLE's workouts they changed for good.
struct MyWorkoutsSheet: View {
    enum Choice { case open(CustomWorkout), edit(CustomWorkout), share(CustomWorkout), new, code, planned(PlanSlot) }

    let catalogue: Catalogue
    let onPick: (Choice) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var workouts = MyWorkoutsStore.load()
    @State private var changed = PlanCustomizationStore.load().sessions
    @State private var deleting: CustomWorkout?
    @State private var undoing: PlanSlot?

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("My workouts", subtitle: workouts.isEmpty && changed.isEmpty ? "Make your own, or add one from a friend with a code." : nil)
                    if !workouts.isEmpty {
                        RowGroup {
                            ForEach(Array(workouts.enumerated()), id: \.element.id) { index, workout in
                                if index > 0 { hairline }
                                row(workout)
                            }
                        }
                    }
                    RowGroup {
                        PlainRow(title: "Make your own workout") { onPick(.new) }
                        hairline
                        PlainRow(title: "Add with a code") { onPick(.code) }
                    }
                    if !changed.isEmpty { changedSection }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .onReceive(NotificationCenter.default.publisher(for: MyWorkoutsStore.changed)) { _ in workouts = MyWorkoutsStore.load() }
        .confirmationDialog(AppLanguage.t("Delete this workout?"), isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            if let deleting {
                Button("Delete", role: .destructive) { MyWorkoutsStore.delete(deleting.id) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(AppLanguage.t("Undo your changes to this workout?"), isPresented: Binding(get: { undoing != nil }, set: { if !$0 { undoing = nil } }), titleVisibility: .visible) {
            if let undoing {
                Button("Undo my changes", role: .destructive) {
                    PlanCustomizationStore.setWorkout(nil, for: undoing)
                    changed = PlanCustomizationStore.load().sessions
                    NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("ATHLE builds this workout for you again.")
        }
    }

    private var hairline: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    private func row(_ workout: CustomWorkout) -> some View {
        HStack(spacing: Space.xs) {
            Button { onPick(.open(workout)) } label: {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    // The athlete's own name, never looked up.
                    Text(verbatim: workout.title).font(.body).foregroundStyle(AppTheme.ink)
                    Text(verbatim: size(workout)).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            #if os(iOS)
            Menu {
                Button { onPick(.edit(workout)) } label: { Label("Change it", systemImage: "slider.horizontal.3") }
                Button { onPick(.share(workout)) } label: { Label("Share", systemImage: "qrcode") }
                Button(role: .destructive) { deleting = workout } label: { Label("Delete", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(tr("More for \(workout.title)"))
            #endif
        }
    }

    private func size(_ workout: CustomWorkout) -> String {
        let size = workout.items.count == 1 ? tr("\(workout.estimatedMinutes) min · 1 exercise") : tr("\(workout.estimatedMinutes) min · \(workout.items.count) exercises")
        return workout.shareCode.map { tr("\(size) · shared as \($0)") } ?? size
    }

    /// Workouts of the week the athlete kept their own version of: open them, or let ATHLE build them again.
    private var changedSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel("Workouts you changed", detail: "ATHLE doesn't change these any more.")
            RowGroup {
                ForEach(Array(changed.keys.sorted().enumerated()), id: \.element) { index, key in
                    if index > 0 { hairline }
                    if let slot = PlanSlot(key: key), let workout = changed[key] {
                        HStack(spacing: Space.s) {
                            Button { onPick(.planned(slot)) } label: {
                                VStack(alignment: .leading, spacing: Space.xxs) {
                                    Text(slot.name).font(.body).foregroundStyle(AppTheme.ink)
                                    Text(workout.title).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                                }
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.pressable)
                            Button("Undo changes") { undoing = slot }
                            .buttonStyle(.secondaryCompact)
                        }
                    }
                }
            }
        }
    }
}

extension PlanSlot {
    init?(key: String) {
        if key.hasPrefix("gym-"), let index = Int(key.dropFirst(4)) {
            self = .gym(index)
        } else if key.hasPrefix("mode-"), let mode = WorkoutMode(rawValue: String(key.dropFirst(5))) {
            self = .mode(mode)
        } else {
            return nil
        }
    }

    var name: String {
        switch self {
        case .gym(let index): tr("Gym day \(index + 1)")
        case .mode(let mode): mode.title
        }
    }
}
