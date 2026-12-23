import SwiftUI

// "What changed" (#40, canon 3.4): one page with four parts instead of three lists and three more pages behind them.
// Every row compares the athlete with their own start; a tap shows every step. Records and tests, trends and the health
// data each stand in the part they belong to.

struct WhatChangedPage: View {
    /// A change to open on arrival (the Strength tile opens its own row).
    var open: String? = nil
    @State var part: WhatChanged.Part
    let changes: [TwinChange]
    let records: [PerformanceRecord]
    /// Minutes a week with the athlete's usual range.
    let week: TwinReading?
    /// Kilometres run a week, oldest first.
    let distance: [TwinPoint]
    let mind: MindWidget?
    let hasHealth: Bool
    /// Known lines by part, each with its evidence.
    let lines: [KnowledgeLine]
    let actions: Actions

    struct Actions {
        let evidence: (String) -> Void
        let record: (PerformanceRecord) -> Void
        let addResult: () -> Void
        let tests: () -> Void
        let exercises: () -> Void
        let trends: () -> Void
        let health: () -> Void
    }

    @State private var opened: String?
    @State private var showsAll = false
    @State private var adding = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var evidenceLines: Set<String> { Set(lines.filter { $0.evidence != nil && !$0.safety }.map(\.id)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(alignment: .firstTextBaseline) {
                    ScreenTitle(BodyPage.changed)
                    Spacer(minLength: Space.s)
                    Button { adding = true } label: {
                        Label("Add", systemImage: "plus").font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
                            .frame(minWidth: Layout.barButton, minHeight: Layout.barButton)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                }
                FlowLayout(spacing: Space.xs) {
                    ForEach(WhatChanged.Part.allCases, id: \.self) { chip($0) }
                }
                switch part {
                case .strength: strength
                case .training: training
                case .body: health
                case .mind: head
                }
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xxxl)
        }
        .scrollIndicators(.hidden)
        .appScreen(.hero, sportSlug: nil)
        .navigationTitle("")
        .navigationBarTitleDisplayModeInline()
        .toolbar(.visible, for: .navigationBar)
        .onAppear { if opened == nil { opened = open } }
        .confirmationDialog(AppLanguage.t("What did you do?"), isPresented: $adding, titleVisibility: .visible) {
            Button("Lift") { actions.addResult() }
            Button("Test") { actions.tests() }
            Button("Something else") { actions.addResult() }
        }
    }

    private func chip(_ option: WhatChanged.Part) -> some View {
        let picked = option == part
        return Button {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                part = option
                showsAll = false
            }
        } label: {
            Text(option.title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, Space.m)
                .frame(minHeight: Layout.barButton)
                .selectableSurface(picked, shape: Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }

    // MARK: The four parts

    /// One list for lifts, tests and the athlete's own entries: a lift stands here once, in the athlete's unit.
    private var strength: some View {
        let rows = WhatChanged.changes(changes, .strength)
        let still = records.filter { record in !rows.contains { $0.id == "perf.\(record.id)" } }
        return VStack(alignment: .leading, spacing: Space.m) {
            if rows.isEmpty, still.isEmpty {
                empty("Your best lifts show up here by themselves.", "Your first change shows about two weeks after your first weight, once you lift more.")
            }
            changeRows(rows)
            let listed = showsAll ? still : Array(still.prefix(max(0, 6 - rows.count)))
            if !listed.isEmpty {
                RowGroup {
                    ForEach(listed) { record in
                        PlainRow(title: record.name, value: record.best.map { AppLanguage.fill(AppLanguage.t("best %@"), [record.formatted($0.value)]) }) { actions.record(record) }
                    }
                }
            }
            showAll(rows.count + still.count)
            RowGroup {
                PlainRow(title: "Test yourself", action: actions.tests)
                PlainRow(title: "Add a result", action: actions.addResult)
                PlainRow(title: "Every exercise", value: ProAccess.isPro ? nil : "Pro", action: actions.exercises)
            }
        }
    }

    private var training: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            let rows = WhatChanged.changes(changes, .training)
            let trained = week?.series.contains { $0.value > 0 } ?? false
            if rows.isEmpty, !trained { empty("Your weeks show here after four weeks of training.", nil) }
            changeRows(rows)
            if let week, trained {
                if let line = BodyPage.weekLine(week.series) {
                    Text(line).font(.body).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
                }
                BodyChart(title: "Time a week", series: week.series, band: week.band, unit: "min", tone: AuraTone.training.mark, daily: false, bins: .weekOfYear)
            }
            if distance.filter({ $0.value > 0 }).count >= 2 {
                BodyChart(title: "Running distance a week",
                          series: distance.map { TwinPoint(date: $0.date, value: DistanceUnits.value(km: $0.value)) },
                          band: nil, unit: DistanceUnits.unit(), tone: AuraTone.training.mark, daily: false, bins: .weekOfYear)
            }
            BodyKnownLines(lines: lines.filter { $0.id == "body.easyRuns" || $0.id == "training.distance" }, open: actions.evidence)
            RowGroup { PlainRow(title: "Trends", value: "Last 30 days", action: actions.trends) }
        }
    }

    private var health: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            let rows = WhatChanged.changes(changes, .body)
            if rows.isEmpty { empty("Your first change shows after about four weeks of nights.", nil) }
            changeRows(rows)
            RowGroup { PlainRow(title: "All health data", value: hasHealth ? nil : "Connect a watch or phone", action: actions.health) }
        }
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            let rows = WhatChanged.changes(changes, .mind)
            if rows.isEmpty { empty("Your first change shows after about four weeks of check-ins.", nil) }
            changeRows(rows)
            if let mind { mind }
        }
    }

    private func empty(_ title: String, _ detail: String?) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(title).font(.title3).foregroundStyle(AppTheme.ink)
            if let detail { Text(detail).font(.subheadline).foregroundStyle(AppTheme.secondaryText) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func showAll(_ count: Int) -> some View {
        if count > 6, !showsAll {
            QuietLink(verbatim: tr("Show all \(count)")) { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { showsAll = true } }
        }
    }

    // MARK: One change

    @ViewBuilder
    private func changeRows(_ rows: [TwinChange]) -> some View {
        // Beyond six the rest waits for "Show all"; the one that was asked for is never cut.
        ForEach(Array(rows.enumerated()).filter { showsAll || $0.offset < 6 || $0.element.id == open }, id: \.element.id) { _, change in row(change) }
    }

    private func row(_ change: TwinChange) -> some View {
        let isOpen = opened == change.id
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { opened = isOpen ? nil : change.id }
            } label: {
                HStack(spacing: Space.s) {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(change.name).font(.body).foregroundStyle(AppTheme.ink)
                        Text(change.line).font(.footnote).monospacedDigit().foregroundStyle(AppTheme.secondaryText)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.xs)
                    let weeks = WhatChanged.weeks(change)
                    Text(weeks == 1 ? tr("1 week") : tr("\(weeks) weeks")).font(.footnote).foregroundStyle(AppTheme.secondaryText)
                    Image(systemName: "chevron.down").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, Layout.tile)
                .padding(.vertical, Space.s)
                .frame(minHeight: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(isOpen ? "Open" : "Closed"))
            if isOpen {
                VStack(alignment: .leading, spacing: Space.s) {
                    SeriesChart(points: change.points, band: nil, bars: false, unit: change.unit, tone: tone, daily: false)
                        .frame(height: 140)
                    steps(change)
                    if let record = records.first(where: { "perf.\($0.id)" == change.id }) {
                        Button("All results") { actions.record(record) }.buttonStyle(.secondaryCompact)
                    }
                    if let lineID = change.lineID, evidenceLines.contains(lineID) {
                        Button(BodyPage.howKnown) { actions.evidence(lineID) }.buttonStyle(.secondaryCompact)
                    }
                }
                .padding(.horizontal, Layout.tile)
                .padding(.bottom, Layout.tile)
                .transition(.opacity)
            }
        }
        // V9: a row you can press is glass; the open one is the brighter plate.
        .background(isOpen ? AppTheme.selectedPlate : AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
    }

    private var tone: Color {
        switch part {
        case .strength, .training: AuraTone.training.mark
        case .body: AuraTone.body.mark
        case .mind: AuraTone.mind.mark
        }
    }

    /// Every step the value changed, newest first, back to the start.
    private func steps(_ change: TwinChange) -> some View {
        let points = change.points
        var rows: [(date: Date, value: String, delta: String)] = []
        for index in stride(from: points.count - 1, to: 0, by: -1) {
            let delta = points[index].value - points[index - 1].value
            guard abs(delta) > 1e-9 else { continue }
            rows.append((points[index].date, TwinFormat.value(points[index].value, change.unit), TwinChanges.signed(delta, unit: change.unit)))
        }
        if let first = points.first { rows.append((first.date, TwinFormat.value(first.value, change.unit), AppLanguage.t("start"))) }
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack {
                    Text(row.date.formatted(Date.FormatStyle(locale: AppLanguage.locale).day().month(.abbreviated))).foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    Text(row.value).foregroundStyle(AppTheme.ink)
                    Text(row.delta).foregroundStyle(AppTheme.secondaryText).frame(minWidth: 96, alignment: .trailing)
                }
                .font(.subheadline)
                .monospacedDigit()
                .padding(.vertical, Space.s)
                .overlay(alignment: .top) { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
