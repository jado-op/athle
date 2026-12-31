import SwiftUI

// The page behind each reading (#40, canon 3.4): the word large, one line, the parts as rows, a line with dots against
// the athlete's own range, then "How this works" — closed in Short, open in Full. There is one page per reading: Recovery
// used to exist twice with two different words for the same morning (B222).

/// The frame every reading page shares.
struct BodyReadingPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) { content() }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xxxl)
        }
        .scrollIndicators(.hidden)
        .appScreen(.hero, sportSlug: nil)
        .navigationTitle(title)
        .navigationBarTitleDisplayModeInline()
        .toolbar(.visible, for: .navigationBar)
    }
}

/// The word large, its number small beside it, one line under it.
struct BodyWordHeader: View {
    let word: String
    var number: String? = nil
    var lines: [String] = []
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            let row = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s))
            row {
                Text(word)
                    .scaledFont(size: 44, weight: .light, relativeTo: .largeTitle)
                    .tracking(-1)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let number {
                    Text(verbatim: number)
                        .scaledFont(size: 22, weight: .light, relativeTo: .title2)
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                Text(line)
                    .font(index == 0 ? .title3 : .body)
                    .foregroundStyle(index == 0 ? AppTheme.ink : AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A chart against the athlete's own range, with 7 days, 4 weeks and 3 months.
struct BodyChart: View {
    var title: String? = nil
    let series: [TwinPoint]
    let band: TwinBand?
    let unit: String
    var tone: Color = AuraTone.body.mark
    var daily = true
    var bins: Calendar.Component? = nil
    var span: Double? = nil
    @State private var range = 28

    private var shown: [TwinPoint] {
        guard daily, let last = series.last?.date, let from = Calendar.current.date(byAdding: .day, value: -range, to: last) else { return series }
        return series.filter { $0.date > from }
    }

    var body: some View {
        if series.count > 1 {
            VStack(alignment: .leading, spacing: Space.s) {
                if let title { Text(title).font(.headline).foregroundStyle(AppTheme.ink) }
                if daily, series.count > 7 {
                    SegmentSwitch(options: [7, 28, 91], selection: $range) { days in days == 7 ? "7 days" : days == 28 ? "4 weeks" : "3 months" }
                }
                SeriesChart(points: shown, band: band, bars: false, unit: unit, tone: tone, daily: daily, bins: bins, span: span)
                    .frame(height: 216)
            }
        }
    }
}

/// What ATHLE already knows from this reading, each line opening how it is known.
struct BodyKnownLines: View {
    let lines: [KnowledgeLine]
    let open: (String) -> Void

    var body: some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: Space.s) {
                Text("What ATHLE knows from this")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityAddTraits(.isHeader)
                RowGroup {
                    ForEach(lines) { line in
                        let opens = line.evidence != nil && !line.safety
                        PlainRow(title: line.text, opens: opens) { if opens { open(line.id) } }
                            .disabled(!opens)
                    }
                }
            }
        }
    }
}

/// The paragraphs inside "How this works", with Detail as its last line where a page has numbers to hide.
struct HowText: View {
    let paragraphs: [String]
    var values: String? = nil
    var showsDetail = true

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let values { Text(verbatim: values).font(.body.monospacedDigit()).foregroundStyle(AppTheme.ink) }
            ForEach(paragraphs, id: \.self) { text in
                Text(text).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showsDetail { DetailControl() }
        }
    }
}

// MARK: - Recovery

struct RecoveryPage: View {
    let today: BodyToday
    /// Resting heart rate, one device, against the athlete's own range (`TwinReadings`).
    let resting: TwinReading?
    let lines: [KnowledgeLine]
    /// When and from what it was read, for the row that explains it.
    let sources: String
    let onCheckIn: () -> Void
    let open: (TwinRoute) -> Void

    var body: some View {
        BodyReadingPage(title: "Recovery") {
            switch today.held {
            case .paused?: BodyWordHeader(word: "Training is paused until a doctor clears you.")
            case .sick?: BodyWordHeader(word: "You're sick, so rest comes first.")
            case nil: header
            }
            if let resting, today.held == nil {
                BodyChart(title: "Resting heart rate", series: resting.series, band: resting.band, unit: "bpm", span: 10)
            }
            if let recovery = today.shownRecovery { rows(recovery) }
            BodyKnownLines(lines: lines) { open(.evidence($0)) }
            HowRow {
                HowText(paragraphs: [
                    "From 67 % it says Good, from 34 % OK, below that Low. An ordinary morning is about 66 %.",
                    "HRV counts most, then your check-in, then resting heart rate and sleep.",
                    "\u{201C}Usually\u{201D} means the middle of your last 4 weeks. It needs 14 nights.",
                    "Recovery alone never decides your workout.",
                    sources,
                ])
            }
        }
    }

    @ViewBuilder private var header: some View {
        if let recovery = today.shownRecovery {
            // Two body signs and no answer yet: the question comes before any word about the morning.
            let asks = today.bodySignsOff && !today.checkedIn
            VStack(alignment: .leading, spacing: Space.l) {
                BodyWordHeader(word: recovery.band.word, number: "\(recovery.percent) %",
                               lines: ["How rested you are this morning, compared with your normal.",
                                       asks ? "Two of your body signs are outside your usual. How do you feel?" : BodyPage.recoverySentence(recovery)]
                                   + (recovery.band == .low && today.checkedIn ? ["Your plan takes your check-in into account."] : []))
                if asks { checkIn("Check in") }
            }
        } else {
            VStack(alignment: .leading, spacing: Space.l) {
                BodyWordHeader(word: "Not known yet", lines: today.wait.lines)
                if today.wait.offersCheckIn { checkIn(today.checkedIn ? "Do a full check-in" : "Check in") }
            }
        }
    }

    private func checkIn(_ title: String) -> some View {
        Button(action: onCheckIn) { Text(title).frame(maxWidth: .infinity) }.buttonStyle(.primary)
    }

    /// Every reading that exists. HRV, resting heart rate and sleep open their own chart, the check-in today's answers.
    private func rows(_ recovery: BodyScores.Recovery) -> some View {
        RowGroup {
            ForEach(recovery.parts, id: \.self) { part in
                PlainRow(title: name(part), value: value(part), opens: target(part) != nil || part.sign == .checkIn) {
                    if let route = target(part) { open(route) } else if part.sign == .checkIn { onCheckIn() }
                }
            }
        }
    }

    private func name(_ part: BodyScores.Part) -> String {
        switch part.sign {
        case .hrv?: "HRV"
        case .resting?: "Resting heart rate"
        case .sleep?: "Sleep"
        case .checkIn?: "Check-in"
        case .breathing?: "Breathing at night"
        case .temperature?: "Wrist temperature"
        case nil: part.name
        }
    }

    private func value(_ part: BodyScores.Part) -> String {
        switch part.sign {
        case .hrv?:
            guard let now = today.hrv, let usual = today.hrvUsual else { return part.value }
            return tr("\(Int(now.rounded())) ms, usually \(Int(usual.rounded()))")
        case .resting?:
            guard let now = today.resting, let usual = today.restingUsual else { return part.value }
            return tr("\(Int(now.rounded())), usually \(Int(usual.rounded()))")
        case .sleep?:
            guard let last = today.sleepLast, let usual = today.sleepUsual else { return part.value }
            return tr("\(BodyScores.hours(last)), usually \(BodyScores.hours(usual))")
        case .checkIn?: return part.pull <= -0.12 ? "lower than usual" : part.pull >= 0.12 ? "better than usual" : "as usual"
        case .breathing?, .temperature?: return "higher than usual"
        case nil: return part.value
        }
    }

    private func target(_ part: BodyScores.Part) -> TwinRoute? {
        switch part.sign {
        case .hrv?: .hrv
        case .resting?: .resting
        case .sleep?: .reading(.sleep)
        default: nil
        }
    }
}

// MARK: - HRV and resting heart rate

/// One body sign with its own chart. HRV opens HRV, never a chart of another measurement (B112).
struct BodySignPage: View {
    enum Sign { case hrv, resting }
    let sign: Sign
    let today: BodyToday
    let series: [TwinPoint]
    let band: TwinBand?
    let lines: [KnowledgeLine]
    let open: (TwinRoute) -> Void

    private var value: Double? { sign == .hrv ? today.hrv : today.resting }
    private var usual: Double? { sign == .hrv ? today.hrvUsual : today.restingUsual }
    private var meaning: String {
        sign == .hrv ? "How much the time between your heartbeats changes. Only compare it with yourself."
            : "How often your heart beats in a minute while you rest. Only compare it with yourself."
    }

    /// HRV is read over three nights and says so; the newest single night stands in the chart.
    private var basis: [String] {
        guard value != nil else { return [tr("No reading in the last days.")] }
        let usually = usual.map { sign == .hrv ? tr("The last 3 nights. Usually \(Int($0.rounded())) ms.") : tr("Last night. Usually \(Int($0.rounded())).") }
        return [usually ?? (sign == .hrv ? tr("The last 3 nights. ATHLE is still learning your normal.") : tr("Last night. ATHLE is still learning your normal."))]
    }

    var body: some View {
        BodyReadingPage(title: sign == .hrv ? "HRV" : "Resting heart rate") {
            BodyWordHeader(word: value.map { sign == .hrv ? tr("\(Int($0.rounded())) ms") : tr("\(Int($0.rounded())) bpm") } ?? "No reading",
                           lines: [meaning] + basis)
            BodyChart(series: series, band: band, unit: sign == .hrv ? "ms" : "bpm", span: sign == .hrv ? nil : 10)
            BodyKnownLines(lines: lines) { open(.evidence($0)) }
            HowRow {
                HowText(paragraphs: sign == .hrv
                    ? ["HRV is short for heart rate variability.", "One low morning means little. ATHLE looks at several.",
                       "Your normal is the middle of your last 4 weeks, on one watch. It needs 14 nights."]
                    : ["Hard training, short sleep, stress or a cold starting can push it up for a few days.",
                       "It counts as higher after two mornings in a row, at least 3 beats over your normal.",
                       "Your normal is the middle of your last 4 weeks, on one watch. It needs 14 nights."], showsDetail: false)
            }
        }
    }
}

// MARK: - Sleep

struct SleepPage: View {
    let today: BodyToday
    let reading: TwinReading
    let lines: [KnowledgeLine]
    let onCheckIn: () -> Void
    let onConnect: () -> Void
    let open: (TwinRoute) -> Void

    @State private var remind = ReminderScheduler.settings.bedtimeEnabled
    /// Offered once per visit: only after a short night while the reminder is off, and it stays while it is being set.
    @State private var offersReminder = false

    private var isShort: Bool { today.sleepLast.map { reading.band?.isLit($0) ?? false } ?? false }

    private var line: String {
        let nights = min(reading.series.suffix(28).count, 14)
        guard let last = today.sleepLast else { return tr("Tell ATHLE how you slept in your check-in, or connect a watch.") }
        guard let band = reading.band else { return tr("\(nights) of 14 nights. Then you see what's normal for you.") }
        if band.isLit(last) { return tr("Short for you. You usually sleep \(BodyScores.hours(band.usual)).") }
        return last > band.high ? tr("Longer than usual for you.") : tr("As usual for you.")
    }

    /// The middle of the last two weeks' bedtimes, from ten of them.
    private var bedtime: String? {
        let calendar = Calendar.current
        let since = DayKey.of(calendar.date(byAdding: .day, value: -14, to: .now) ?? .now)
        let recent = MeasuredSleepStore.bedtimes().filter { $0.key >= since }.map(\.value)
        guard recent.count >= 10, let middle = TwinKnowledgeEngine.median(recent) else { return nil }
        return tr("about \(SleepSchedule.clock(middle))")
    }

    var body: some View {
        BodyReadingPage(title: "Sleep") {
            BodyWordHeader(word: today.sleepLast.map(BodyScores.hours) ?? "No night yet today", lines: [line])
            if today.sleepLast == nil {
                VStack(spacing: Space.xs) {
                    if !today.checkedIn {
                        Button(action: onCheckIn) { Text("Check in").frame(maxWidth: .infinity) }.buttonStyle(.primary)
                    }
                    QuietLink("Connect a watch", action: onConnect)
                }
            }
            BodyChart(series: reading.series, band: reading.band, unit: "h", bins: .day, span: 2.5)
            if bedtime != nil || offersReminder {
                RowGroup {
                    if let bedtime { PlainRow(title: "Bedtime", value: bedtime, opens: false) {}.allowsHitTesting(false) }
                    if offersReminder {
                        Toggle(isOn: $remind) { Text("Remind me at bedtime").font(.body).foregroundStyle(AppTheme.ink) }
                            .tint(AppTheme.controlOn)
                            .frame(minHeight: 48)
                    }
                }
            }
            BodyKnownLines(lines: lines) { open(.evidence($0)) }
            HowRow {
                HowText(paragraphs: [
                    "Your normal is the middle of your last 28 nights. Short means at least an hour less.",
                    "Two short nights out of three make your workout a bit shorter.",
                    "If ATHLE picks your gym workout, one night under 7 hours makes it shorter, and under 6 hours there is no heavy leg work.",
                ], showsDetail: false)
            }
        }
        .onAppear { if isShort, !remind { offersReminder = true } }
        .onChange(of: remind) { _, on in save(on) }
    }

    private func save(_ on: Bool) {
        guard on != ReminderScheduler.settings.bedtimeEnabled else { return }
        Task {
            if on {
                guard await ReminderScheduler.requestAuthorization() else {
                    remind = false
                    return
                }
            }
            var settings = ReminderScheduler.settings
            settings.bedtimeEnabled = on
            ReminderScheduler.settings = settings
            NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        }
    }
}

// MARK: - Trained today

struct TrainedTodayPage: View {
    let today: BodyToday
    /// Minutes a week, this week last (`TwinReadings`).
    let week: TwinReading?
    let lines: [KnowledgeLine]
    let onRate: (String) -> Void
    let onWeek: () -> Void
    let open: (TwinRoute) -> Void

    var body: some View {
        BodyReadingPage(title: BodyPage.trained) {
            BodyWordHeader(word: today.strain.shown ?? "Nothing logged today",
                           number: today.strain.parts.isEmpty || today.strain.mostlyUnrated ? nil : tr("\(today.strain.text) of 10"),
                           lines: ["How much you've trained today. There is no target."])
            if !today.strain.parts.isEmpty {
                RowGroup {
                    ForEach(Array(today.strain.parts.enumerated()), id: \.offset) { _, part in
                        // An unrated workout asks; practice and games are asked by their own card and the evening.
                        let asks = part.rpe == nil && part.sessionID != nil
                        PlainRow(title: part.name, value: value(part), opens: asks) { if let id = part.sessionID, asks { onRate(id) } }
                            .allowsHitTesting(asks)
                    }
                }
            }
            if let week {
                VStack(alignment: .leading, spacing: Space.s) {
                    if let line = BodyPage.weekLine(week.series) {
                        Text(line).font(.body).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    if week.series.contains(where: { $0.value > 0 }) {
                        BodyChart(title: "Your weeks", series: week.series, band: week.band, unit: "min", tone: AuraTone.training.mark,
                                  daily: false, bins: .weekOfYear)
                    }
                }
            }
            RowGroup { PlainRow(title: "See your week on the body", action: onWeek) }
            BodyKnownLines(lines: lines) { open(.evidence($0)) }
            HowRow {
                HowText(paragraphs: ["Minutes times how hard it felt, added up on a scale from 0 to 10. Each extra hour counts a little less.",
                                     "Minutes you didn't rate count as medium. If that's half of the day or more, you only see the minutes."],
                        values: today.strain.parts.isEmpty || today.strain.mostlyUnrated ? nil : tr("\(today.strain.text) of 10"))
            }
        }
    }

    private func value(_ part: BodyScores.Effort) -> String {
        if let rpe = part.rpe { return tr("\(part.minutes) min, \(BodyPage.effortWord(rpe))") }
        return part.sessionID != nil ? tr("\(part.minutes) min. How hard was it?") : tr("\(part.minutes) min, not rated")
    }
}

// MARK: - Muscles

struct MusclesPage: View {
    let today: BodyToday
    let lines: [KnowledgeLine]
    let onWeek: () -> Void
    let open: (TwinRoute) -> Void

    var body: some View {
        BodyReadingPage(title: BodyPage.muscles) {
            BodyWordHeader(word: BodyPage.muscleLines(today.muscles).first ?? "", lines: [
                today.muscles.isEmpty ? "Log a workout or practice, and ATHLE shows which muscles need rest." : "Which muscles are ready for hard work, and which need rest.",
            ])
            if !today.muscles.isEmpty {
                RowGroup {
                    ForEach(today.muscles) { muscle in
                        row(muscle)
                    }
                }
                RowGroup { PlainRow(title: "See your week on the body", action: onWeek) }
            }
            BodyKnownLines(lines: lines) { open(.evidence($0)) }
            HowRow {
                HowText(paragraphs: ["1 is ready, 4 is very tired.",
                                     "After hard work, legs rest about three days, upper body two, core one. After easy work it's less. If yours need longer, ATHLE adds time."],
                        values: BodyPage.muscleNumbers(today.muscles))
            }
        }
    }

    private func row(_ muscle: BodyScores.Muscle) -> some View {
        let state = !muscle.known ? "Nothing logged lately" : muscle.weekFull && muscle.score <= 2 && muscle.readyIn == nil ? "Enough this week" : muscle.word
        let note = state == "Enough this week" ? nil : BodyPage.muscleNote(muscle)
        return HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(muscle.label).font(.body).foregroundStyle(AppTheme.ink).frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: Space.xxs) {
                Text(state).font(.body).foregroundStyle(AppTheme.ink)
                if let note { Text(note).font(.footnote).foregroundStyle(AppTheme.secondaryText) }
            }
            .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, Space.xs)
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
    }
}
