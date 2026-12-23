import SwiftUI

// "Your health data" (owner, 2026-11-19; shaped by #40, F116): everything Apple Health holds, from What changed → Sleep &
// heart. This morning, sleep, resting heart rate and steps first, the rest in closed groups. A card exists only when
// Health has recent data for it (`HealthWidgetRegistry`).

/// Lays out widgets: the big ones full width, the rest as tiles, two to a row and one height.
struct HealthCards: View {
    let widgets: [HealthWidgetKind]
    let snapshot: HealthSnapshot
    let age: Int
    let readinessDays: [(date: Date, band: ReadinessBand?)]
    let recoveryWord: String?
    let openMetric: (HealthMetric) -> Void
    let openRoute: (HealthWorkout) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// This morning's per-device reading: the same one the recovery card and the check-in use.
    private var morning: HeartMorning { HeartStore.morning() }

    private var full: [HealthWidgetKind] {
        widgets.filter { kind in
            if case .metric(let metric) = kind { return metric.isFeatured }
            return true
        }
    }

    /// The tiles that have something to show (so a pair never holds an empty place).
    private var tiles: [HealthMetric] {
        widgets.compactMap { kind in
            guard case .metric(let metric) = kind, !metric.isFeatured, snapshot.series[metric] != nil, snapshot.summary(metric) != nil else { return nil }
            return metric
        }
    }

    var body: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(full) { card($0) }
            ForEach(Array(stride(from: 0, to: tiles.count, by: columns)), id: \.self) { start in
                HStack(alignment: .top, spacing: Space.s) {
                    ForEach(start..<(start + columns), id: \.self) { index in
                        if index < tiles.count { tile(tiles[index]) } else { Color.clear.frame(maxWidth: .infinity) }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private func card(_ kind: HealthWidgetKind) -> some View {
        switch kind {
        case .recovery:
            HealthRecoveryWidget(reading: HealthRecovery.read(snapshot, morning: morning), readinessDays: readinessDays, word: recoveryWord)
        case .sleep:
            HealthSleepWidget(nights: snapshot.nights)
        case .sleepSchedule:
            if let summary = SleepSchedule.summary(snapshot.nights, now: .now, calendar: .current) {
                HealthSleepScheduleWidget(nights: snapshot.nights, summary: summary)
            }
        case .workouts:
            HealthWorkoutsWidget(workouts: snapshot.workouts, age: age, openRoute: openRoute)
        case .metric(let metric):
            if let series = snapshot.series[metric], let summary = snapshot.summary(metric) {
                HealthMetricCard(summary: summary.reading(morning), series: series) { openMetric(metric) }
            }
        }
    }

    @ViewBuilder
    private func tile(_ metric: HealthMetric) -> some View {
        if let series = snapshot.series[metric], let summary = snapshot.summary(metric) {
            HealthMetricTile(summary: summary.reading(morning), series: series) { openMetric(metric) }
        }
    }
}

/// "Your health data": four cards first, the rest in closed groups with their real counts.
struct MoreHealthInsightsView: View {
    @ObservedObject var model: HealthInsightsViewModel
    let age: Int
    let readinessDays: [(date: Date, band: ReadinessBand?)]
    /// This morning's recovery word as the body page says it.
    var recoveryWord: String? = nil
    /// The steps for each watch (Me → Watch & Health).
    var onDevices: () -> Void = {}

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var openMetric: HealthMetric?
    @State private var openRoute: HealthWorkout?
    @State private var openGroups: Set<HealthWidgetRegistry.Group> = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenTitle("Your health data")
                content.padding(.top, Space.xl)
                Text("Only what your watch, band, phone or apps write to Apple Health, compared with your own usual. Never a diagnosis. Health data stays on your phone.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.xxxl)
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xxxl)
        }
        .scrollIndicators(.hidden)
        .appScreen()
        .navigationTitle("")
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayModeInline()
        .refreshable { await model.load(force: true) }
        .task { await model.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.load() } }
        }
        .sheet(item: $openMetric) { metric in
            if let series = model.snapshot.series[metric], let summary = model.snapshot.summary(metric) {
                HealthMetricDetail(summary: summary.reading(HeartStore.morning()), series: series)
            }
        }
        .sheet(item: $openRoute) { workout in HealthRouteSheet(workout: workout) }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView().tint(AppTheme.ink).frame(maxWidth: .infinity).padding(.vertical, Space.xxxl)
        case .unavailable:
            HealthEmptyState(available: false, onDevices: onDevices) {}
        case .empty:
            HealthEmptyState(available: true, onDevices: onDevices) { await model.connect() }
        case .ready:
            let page = HealthWidgetRegistry.page(model.widgets)
            VStack(alignment: .leading, spacing: Space.l) {
                cards(page.lead)
                ForEach(page.groups, id: \.group) { entry in group(entry.group, entry.widgets) }
            }
        }
    }

    private func cards(_ widgets: [HealthWidgetKind]) -> some View {
        HealthCards(widgets: widgets, snapshot: model.snapshot, age: age, readinessDays: readinessDays, recoveryWord: recoveryWord,
                    openMetric: { openMetric = $0 }, openRoute: { openRoute = $0 })
    }

    private func group(_ group: HealthWidgetRegistry.Group, _ widgets: [HealthWidgetKind]) -> some View {
        let isOpen = openGroups.contains(group)
        return VStack(alignment: .leading, spacing: Space.s) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    if isOpen { openGroups.remove(group) } else { openGroups.insert(group) }
                }
            } label: {
                HStack(spacing: Space.s) {
                    Text(group.title).font(.body).foregroundStyle(AppTheme.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: "\(widgets.count)").font(.body.monospacedDigit()).foregroundStyle(AppTheme.secondaryText)
                    Image(systemName: "chevron.down").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, Layout.tile)
                .frame(minHeight: 52)
                .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(isOpen ? "Open" : "Closed"))
            if isOpen { cards(widgets).transition(.opacity) }
        }
    }
}

/// No data yet: a picture of the way it takes, one line, one button (F117).
struct HealthEmptyState: View {
    let available: Bool
    var onDevices: () -> Void = {}
    let connect: () async -> Void

    @State private var working = false
    @State private var showsPath = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.s) {
                ForEach(Array(["applewatch", "heart.fill", "figure.stand"].enumerated()), id: \.offset) { index, symbol in
                    if index > 0 { Image(systemName: "arrow.right").font(.footnote).foregroundStyle(AppTheme.secondaryText) }
                    Image(systemName: symbol).font(.title2).foregroundStyle(AppTheme.ink)
                        .frame(width: 52, height: 52)
                        .background(AppTheme.tile, in: Circle())
                }
            }
            .accessibilityHidden(true)
            Text(available ? "Connect your watch or phone" : "Apple Health isn't on this device.")
                .scaledFont(size: 22, weight: .regular, relativeTo: .title2)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(available ? "No watch? Your phone still counts steps." : "Your health data needs an iPhone with the Health app. Everything else works as usual.")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
            if available {
                Button {
                    working = true
                    Task {
                        await connect()
                        working = false
                    }
                } label: { Text(working ? "Connecting…" : "Allow in Apple Health").frame(maxWidth: .infinity) }
                    .buttonStyle(.primary)
                    .disabled(working)
                QuietLink("Which devices work?", action: onDevices)
                QuietLink("Already allowed?") { showsPath.toggle() }
                if showsPath {
                    Text("Check Settings, Health, Data Access & Devices, ATHLE.").font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
