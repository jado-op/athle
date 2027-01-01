import SwiftData
import SwiftUI

/// The pencil on a logged workout (owner, 2026-12-03: "add an edit button like a pencil at the side of a logged
/// workout where you can change stuff"): effort, minutes, every set's reps, weight and time, or a set removed. Saved
/// in place, sent again to the backup (the server upserts by clientId and drops sets that are gone), and the plan and
/// the twin read it again. Nothing is preset that wasn't logged.
struct SessionEditSheet: View {
    let session: Session
    let catalogue: Catalogue

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var effort: Int?
    @State private var minutes: Int
    @State private var rows: [Row]
    /// As it was logged: closing asks only when something changed.
    @State private var opened: Filled
    @State private var askSave = false
    @FocusState private var focused: Bool
    private let unit = WeightUnit.current
    /// The clientId from when the sheet opened: read without touching a workout that is being removed.
    private let clientId: String
    /// The workout became practice or isn't training: the sheet closes and draws nothing of it any more (B089).
    @State private var leaving = false
    /// Three figures of a number pad at the athlete's text size.
    @ScaledMetric(relativeTo: .body) private var countWidth: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var weightWidth: CGFloat = 56

    /// Numbers are kept as the typed text and read on Save: a number pad has no Return key, so a value-bound field
    /// could still hold the last digits uncommitted when Save is tapped.
    struct Row: Identifiable, Equatable {
        let id: String
        let slug: String
        var reps: String
        /// In the athlete's own unit (kg or lb).
        var weight: String
        var seconds: String
        let timed: Bool
        let weighted: Bool
        var removed = false
        /// Added here ("Add a set"): inserted on Save.
        var isNew = false
    }

    private struct Filled: Equatable {
        var effort: Int?
        var minutes: Int
        var rows: [Row]
    }

    private var hasUnsaved: Bool {
        // A set added and taken out again changes nothing.
        Filled(effort: effort, minutes: minutes, rows: rows.filter { !($0.isNew && $0.removed) }) != opened
    }

    /// A workout from Apple Health or told: it stays on this phone (never synced).
    private var imported: Bool { HealthWorkoutInbox.isImported(session) }
    /// From Apple Health (not told): what it was and what it trained can be changed (owner, 2026-12-08: "watch workouts
    /// more editable: select what done").
    private var fromHealth: Bool { imported && !HealthWorkoutInbox.isTold(session) }
    @State private var changingWhat = false

    init(session: Session, catalogue: Catalogue) {
        self.session = session
        self.catalogue = catalogue
        clientId = session.clientId
        let unit = WeightUnit.current
        _effort = State(initialValue: session.sessionRPE)
        _minutes = State(initialValue: session.minutes)
        let rows = Self.rows(of: session, unit: unit)
        _rows = State(initialValue: rows)
        _opened = State(initialValue: Filled(effort: session.sessionRPE, minutes: session.minutes, rows: rows))
    }

    static func rows(of session: Session, unit: WeightUnit) -> [Row] {
        session.sets.sorted { $0.setIndex < $1.setIndex }.map { set in
            Row(id: set.id, slug: set.itemSlug, reps: set.reps.map(String.init) ?? "",
                weight: set.weightKg.map { SessionEditSheet.text(unit.value(kg: $0)) } ?? "",
                seconds: set.seconds.map(String.init) ?? "", timed: set.seconds != nil, weighted: set.weightKg != nil)
        }
    }

    /// Exercises in the order they were done, each with its sets still kept.
    private var groups: [(slug: String, indices: [Int])] {
        var order: [String] = []
        var grouped: [String: [Int]] = [:]
        for (index, row) in rows.enumerated() where !row.removed {
            if grouped[row.slug] == nil { order.append(row.slug) }
            grouped[row.slug, default: []].append(index)
        }
        return order.map { ($0, grouped[$0] ?? []) }
    }

    var body: some View {
        Group {
            if leaving || SessionRemoval.isGone(session) { Color.clear.appScreen() } else { page }
        }
        .onReceive(NotificationCenter.default.publisher(for: SessionRemoval.leaving)) { note in
            guard SessionRemoval.isLeaving(note, clientId) else { return }
            leaving = true
            changingWhat = false
            dismiss()
        }
    }

    private var page: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    Headline([.strong("Edit"), .soft(" · " + session.startedAt.formatted(.dateTime.weekday(.wide).month().day()))], size: 30)
                    VStack(alignment: .leading, spacing: Layout.section) {
                        VStack(alignment: .leading, spacing: Space.s) {
                            Text("How hard was it?").font(.headline).foregroundStyle(AppTheme.ink)
                            EffortScale(rating: $effort)
                        }
                        // The workout's numbers: one group of cards, 12 apart.
                        VStack(alignment: .leading, spacing: Space.s) {
                            if fromHealth { whatCard }
                            minutesRow
                            ForEach(groups, id: \.slug) { group in exercise(group.slug, group.indices) }
                            if rows.contains(where: \.removed) {
                                Button("Bring back removed sets") {
                                    withAnimation { for index in rows.indices { rows[index].removed = false } }
                                }
                                .buttonStyle(.quiet)
                            }
                        }
                    }
                }
                .pageMargins()
                .padding(.top, Space.s)
                .padding(.bottom, Space.xxl)
            }
            .scrollDismissesKeyboard(.interactively)
            .appScreen()
            .navigationTitle("Edit workout")
            .navigationBarTitleDisplayModeInline()
            .toolbar {
                #if os(iOS)
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = false }
                }
                #endif
            }
            // The popup rule: ✓ saves, ✕ closes, and asks first when something was changed.
            .sheetBar("Edit workout", onClose: { if hasUnsaved { askSave = true } else { dismiss() } }) {
                ConfirmCircleButton { save() }
            }
            .asksToSave($askSave, unsaved: hasUnsaved, save: save, leave: { dismiss() })
            .sheet(isPresented: $changingWhat) {
                let sport = session.athlete.flatMap { $0.activeSport ?? $0.sports.first }
                WorkoutCheckSheet(session: session, catalogue: catalogue,
                                  sports: session.athlete.map(SportVisibility.sports(for:)) ?? [],
                                  sportSlug: sport?.sportSlug, formatSlug: sport?.formatSlug, editing: true) {
                    afterChangingWhat()
                }
            }
        }
    }

    /// What it was and what it trained, as answered, with one way to change all of it.
    private var whatCard: some View {
        let answer = HealthWorkoutInbox.answer(for: session)
        let parts = (answer?.bands.keys.sorted { $0.rawValue < $1.rawValue }.map(\.title) ?? [])
            + (answer?.cardio == true ? ["cardio"] : [])
        let list = PlanExplanation.list(parts)
        let detail = parts.isEmpty ? "Not said yet" : list.prefix(1).uppercased() + list.dropFirst()
        return Button { changingWhat = true } label: {
            HStack(spacing: Space.s) {
                Image(systemName: WorkoutTagging.symbol(forActivity: HealthWorkoutInbox.activity(of: session)))
                    .font(.system(size: 17))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(HealthWorkoutInbox.activity(of: session)).font(.headline).foregroundStyle(AppTheme.ink)
                    Text(detail).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
                Spacer(minLength: 0)
                Text("Change").font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(AppTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.pressable)
        .accessibilityHint("What it was, how hard, what it trained, the exercises")
    }

    /// Back from "Change": a workout that became practice or was removed is gone; else read its sets and effort again.
    private func afterChangingWhat() {
        guard !leaving, !SessionRemoval.isGone(session) else { leaving = true; dismiss(); return }
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        guard HealthWorkoutInbox.isImported(session) else { leaving = true; dismiss(); return }
        effort = session.sessionRPE
        // Sets typed here but not saved yet stay; picked or dropped exercises follow the answer.
        let fresh = Self.rows(of: session, unit: unit)
        let typed = Dictionary(rows.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let slugs = Set(fresh.map(\.slug))
        opened = Filled(effort: session.sessionRPE, minutes: session.minutes, rows: fresh)
        rows = fresh.map { typed[$0.id] ?? $0 } + rows.filter { row in row.isNew && slugs.contains(row.slug) }
    }

    private var minutesRow: some View {
        HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text("Minutes").font(.headline).foregroundStyle(AppTheme.ink)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(minutes)")
                        .scaledFont(size: 28, weight: .light, relativeTo: .title, monospacedDigit: true)
                        .foregroundStyle(AppTheme.ink)
                        .contentTransition(.numericText())
                    Text("min").font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
                .accessibilityElement(children: .combine)
            }
            Spacer(minLength: 0)
            // V9: the app's round − / + (glass minus, charcoal plus), 5 min a step.
            HStack(spacing: Space.s) {
                StepCircle(kind: .minus, size: 44, label: "Decrease minutes") {
                    withAnimation(.smooth(duration: 0.2)) { minutes = max(0, minutes - 5) }
                }
                .disabled(minutes <= 0)
                StepCircle(kind: .plus, size: 44, label: "Increase minutes") {
                    withAnimation(.smooth(duration: 0.2)) { minutes = min(max(300, session.minutes), minutes + 5) }
                }
            }
        }
        .cardStyle()
    }

    private func exercise(_ slug: String, _ indices: [Int]) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                ItemThumbnail(item: catalogue.item(slug), size: 40)
                Text(catalogue.item(slug)?.name ?? displayName(forSlug: slug))
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
            }
            ForEach(Array(indices.enumerated()), id: \.element) { number, index in
                setRow(number + 1, index)
            }
            Button {
                let last = indices.last.map { rows[$0] }
                withAnimation(.easeInOut(duration: 0.2)) {
                    rows.append(Row(id: "new-" + UUID().uuidString, slug: slug, reps: last?.reps ?? "", weight: last?.weight ?? "",
                                    seconds: last?.seconds ?? "", timed: last?.timed ?? false, weighted: last?.weighted ?? false, isNew: true))
                }
            } label: {
                Label("Add a set", systemImage: "plus")
                    .font(.subheadline.weight(.medium))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.quiet)
        }
        .cardStyle()
    }

    /// One line where it fits; on a narrow phone, in a longer language or with large text the label and the button stand
    /// above the fields (B239).
    private func setRow(_ number: Int, _ index: Int) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.xs) {
                Text(verbatim: "\(number)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(minWidth: 20, alignment: .leading)
                    .accessibilityLabel(tr("Set \(number)"))
                fields(index)
                Spacer(minLength: 0)
                removeButton(number, index)
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Space.xs) {
                    Text(verbatim: tr("Set \(number)"))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer(minLength: 0)
                    removeButton(number, index)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Space.xs) { fields(index) }
                    VStack(alignment: .leading, spacing: Space.xs) { fields(index) }
                }
            }
        }
    }

    @ViewBuilder
    private func fields(_ index: Int) -> some View {
        if rows[index].timed {
            field($rows[index].seconds, unit: "s")
        } else {
            field($rows[index].reps, unit: "reps")
        }
        if rows[index].weighted || !rows[index].timed {
            field($rows[index].weight, unit: unit == .kg ? "kg" : "lb", decimal: true)
        }
    }

    private func removeButton(_ number: Int, _ index: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { rows[index].removed = true }
        } label: {
            Image(systemName: "minus.circle")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(tr("Remove set \(number)"))
    }

    static func text(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        return rounded == rounded.rounded() ? String(Int(max(-1e9, min(1e9, rounded)))) : String(rounded)
    }

    /// "62,5" and "62.5" both read; empty = not logged.
    static func number(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        // A typo like 20 nines is not a set: nothing past 100,000 is kept.
        guard let v = Double(cleaned), v.isFinite, v < 100_000 else { return nil }
        return max(0, v)
    }

    private func field(_ text: Binding<String>, unit: String, decimal: Bool = false) -> some View {
        HStack(spacing: Space.xxs) {
            TextField("–", text: text)
                #if os(iOS)
                .keyboardType(decimal ? .decimalPad : .numberPad)
                #endif
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focused)
                .frame(width: decimal ? weightWidth : countWidth)
            Text(unit)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, Space.xs)
        // As tall as the remove button beside it.
        .frame(minHeight: 44)
        // V9: a field is glass with a bright edge (fieldSurface's look, kept compact to fit three in a row).
        .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.control, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
    }

    private func save() {
        // New sets, after the exercise's last one.
        for row in rows where row.isNew && !row.removed {
            let reps = Self.number(row.reps).map { Int(min($0, 10_000).rounded()) }
            let seconds = Self.number(row.seconds).map { Int(min($0, 100_000).rounded()) }
            let kg = Self.number(row.weight).map { unit.kg(from: $0) }
            guard reps != nil || seconds != nil || kg != nil else { continue }
            let index = (session.sets.map(\.setIndex).max() ?? -1) + 1
            let set = SetLog(itemSlug: row.slug, setIndex: index, reps: reps, weightKg: kg, seconds: row.timed ? seconds : nil, session: session)
            modelContext.insert(set)
            // A push-up set added here counts like one logged in the workout (B101).
            PushUpStore.addWorkoutSet(id: set.clientId, slug: row.slug, reps: reps, setIndex: index, date: session.startedAt)
        }
        for row in rows where !row.isNew {
            guard let set = session.sets.first(where: { $0.id == row.id }) else { continue }
            if row.removed {
                PushUpStore.removeWorkoutSet(id: set.clientId)
                modelContext.delete(set)
                continue
            }
            let reps = Self.number(row.reps).map { Int(min($0, 10_000).rounded()) }
            let seconds = Self.number(row.seconds).map { Int(min($0, 100_000).rounded()) }
            let kg = Self.number(row.weight).map { unit.kg(from: $0) }
            let weightChanged = abs((kg ?? -1) - (set.weightKg ?? -1)) > 0.05
            if set.reps != reps {
                set.reps = reps
                // The push-up counter follows the set's new count, on the day it was counted.
                PushUpStore.changeWorkoutSet(id: set.clientId, slug: set.itemSlug, reps: reps, setIndex: set.setIndex)
            }
            if weightChanged { set.weightKg = kg }
            if row.timed, set.seconds != seconds { set.seconds = seconds }
        }
        if session.sessionRPE != effort {
            session.sessionRPE = effort.map { max(1, $0) }
            HealthWorkoutInbox.changeRating(effort, for: session)
        }
        if session.minutes != minutes {
            session.minutes = minutes
            if session.endedAt != nil { session.endedAt = session.startedAt.addingTimeInterval(Double(minutes) * 60) }
        }
        // Changed since its last upload: send it again. A Health or told workout stays on this phone (never synced).
        if !imported { session.syncedAt = nil }
        try? modelContext.save()
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        dismiss()
    }
}
