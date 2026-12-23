import SwiftUI

// The body's scores (owner's notebook 2026-12-08; words first since #40, canon 3.4). They are worked out in
// `BodyScores` (Foundation, harness); this file gathers the athlete's data once, draws the dotted bar and the tiles
// under the figure. The page behind each reading is in `BodyReadingPages`.

/// Today's three scores and last night's sleep, gathered once from the stores (Home and the Twin read the same).
struct BodyToday: Equatable {
    var sleepLast: Double?
    var sleepUsual: Double?
    var recovery: BodyScores.Recovery?
    var strain: BodyScores.Strain
    var muscles: [BodyScores.Muscle]
    /// Today's check-in is in: an empty Recovery is then still learning, not waiting for the check-in.
    var checkedIn = false
    /// Something was ever logged (a workout, a practice, a game). Without it, "ready" and "rest" would be guesses.
    var hasHistory = true
    /// What is still missing for a recovery word, counted by the check-in engine's own rule.
    var wait = BodyPage.RecoveryWait(checkedIn: false, earlier: 0, todayFull: false, watchNights: nil)
    /// Nights known in the last weeks: once one was there, Sleep never goes back to "after your first check-in".
    var sleepNights = 0
    /// Today's check-in against the athlete's usual, only from a full one (never from one tap).
    var checkInZ: Double?
    /// Training is paused or the athlete is sick: no recovery word and no percent anywhere on the page.
    var held: Held?
    /// Heart rate variability and resting heart rate as every page shows them: the same days, the same usual (N069).
    var hrv: Double?
    var hrvUsual: Double?
    var resting: Double?
    var restingUsual: Double?
    /// Two or more body signs are outside the usual this morning.
    var bodySignsOff = false

    enum Held { case paused, sick }

    /// A full check-in today that isn't clearly under the usual.
    var feelsNormal: Bool { checkInZ.map { !DayFacts.RecoveryWord.feelsWorse($0) } ?? false }
    /// The recovery to show: none while held.
    var shownRecovery: BodyScores.Recovery? { held == nil ? recovery : nil }

    static let empty = BodyToday(sleepLast: nil, sleepUsual: nil, recovery: nil, strain: BodyScores.strain([]), muscles: [])
}

enum BodyScoresStore {
    /// `history` is the gym planner's own (`GymHistoryBuilder`), nil until the catalogue has loaded.
    @MainActor
    static func today(_ athlete: Athlete, history: GymHistory?, now: Date = .now, calendar: Calendar = .current) -> BodyToday {
        let sleep = sleepNights(athlete, now: now, calendar: calendar)
        let todayKey = DayKey.of(now, calendar: calendar)
        let last = sleep[todayKey]
        let usual = TwinBand.sleep(sleep.filter { $0.key < todayKey }.sorted { $0.key < $1.key }.map(\.value))?.usual

        let morning = HeartStore.morning(now: now, calendar: calendar)
        var input = BodyScores.RecoveryInput()
        input.hrvRecent = morning.variabilityRecent
        input.hrvUsual = morning.variabilityUsual
        // Resting heart only from the latest two mornings (the same rule the check-in note reads).
        input.restingLatest = morning.usual == nil ? nil : morning.lastTwo.last
        input.restingUsual = morning.usual
        input.sleepLast = last
        input.sleepUsual = usual
        input.checkInZ = athlete.checkIns.first { calendar.isDate($0.date, inSameDayAs: now) }?.readinessZ
        input.breathingRaised = morning.breathingRaised
        // Never on its own (a cycle, a warm room): only next to another sign, the rule `HeartMorning.signs` uses.
        input.temperatureRaised = morning.temperatureCounts
        var recovery = BodyScores.recovery(input)
        // Sick or concussed: the body is busy getting well, whatever the watch says.
        let status = DayStatusStore.status()
        if status == .sick || status == .concussion, var r = recovery, r.percent > 33 {
            r.percent = 33
            r.band = .low
            r.parts.insert(.init(name: status == .sick ? "You're ill" : "Head injury", value: "rest first", pull: -1), at: 0)
            recovery = r
        }

        var efforts: [BodyScores.Effort] = athlete.sessions
            .filter { calendar.isDate($0.startedAt, inSameDayAs: now) && ($0.endedAt != nil || !$0.sets.isEmpty) }
            .map { BodyScores.Effort(minutes: $0.minutes, rpe: $0.sessionRPE, name: SessionKinds.kind(of: $0.clientId) == .mobility ? "Stretching" : "Workout",
                                     sessionID: $0.clientId) }
        // A saved log means practice took place, also when nobody said how it went (B107).
        if let practice = PracticeLogStore.log(on: todayKey, sportSlug: athlete.activeSport?.sportSlug) {
            let minutes = practice.minutes ?? PracticeSchedule.time(on: now, calendar: calendar).map { $0.end - $0.start }.flatMap { $0 > 0 ? $0 : nil }
            if let minutes {
                efforts.append(.init(minutes: minutes, rpe: practice.rpe ?? (practice.hard > 0 ? practice.hard * 2 : nil), name: "Practice"))
            }
        }
        let games = HealthWorkoutInbox.gameWorkouts
        let evenings = CompetitionStore.evenings()
        for game in athlete.competitions where calendar.isDate(game.date, inSameDayAs: now) {
            let evening = evenings[game.id].map { (played: $0.played, minutes: $0.minutes, rpe: $0.rpe) }
            let watch = games[game.id].flatMap { $0.count >= 2 ? (minutes: $0[0], effort: $0[1]) : nil }
            if let effort = BodyScores.game(evening: evening, watch: watch) { efforts.append(effort) }
        }

        var tired: Set<GymRegion> = []
        for (region, level) in AthleteContextStore.signals(on: now).fatigue where level >= 2 { tired.insert(region) }
        let hasHistory = !athlete.sessions.isEmpty || !PracticeLogStore.logs.isEmpty || !games.isEmpty
            || athlete.competitions.contains { $0.date < now } || !ExternalWorkoutStore.recent.isEmpty
        // Nothing ever logged: no region is "ready", it is unknown.
        let muscles = hasHistory ? history.map { BodyScores.muscles($0, full: fullRegions(athlete, history: $0, now: now), tired: tired) } ?? [] : []

        let checkIn = athlete.checkIns.first { calendar.isDate($0.date, inSameDayAs: now) }
        let full = checkIn != nil && !OneTapCheckIns.isWholeDay(now, calendar: calendar)
        var body = BodyToday(sleepLast: last, sleepUsual: usual, recovery: recovery, strain: BodyScores.strain(efforts), muscles: muscles,
                             checkedIn: checkIn != nil, hasHistory: hasHistory)
        let start = calendar.startOfDay(for: now)
        let since = calendar.date(byAdding: .day, value: -28, to: now) ?? now
        // The same days `CheckInStore.submit` hands the engine.
        let earlier = athlete.checkIns.filter { $0.date < start && $0.date >= since && !OneTapCheckIns.isWholeDay($0.date, calendar: calendar) }.count
        let learning = WearableRead.recovery(morning) == .learning
        let nights = learning ? Set(HeartSignals.oneSource(HeartStore.resting, now: now, calendar: calendar).map { calendar.startOfDay(for: $0.date) }).count : 0
        body.wait = BodyPage.RecoveryWait(checkedIn: checkIn != nil, earlier: earlier, todayFull: full, watchNights: nights > 0 ? nights : nil)
        body.sleepNights = sleep.count
        body.checkInZ = full ? checkIn?.readinessZ : nil
        // The head in today's report pauses too, before the status is set (`DayFacts.isPaused`).
        body.held = status == .concussion || DayFactsBuilder.pain(on: now, calendar: calendar).head ? .paused : status == .sick || IllnessStore.answer(on: now, calendar: calendar) == .yes ? .sick : nil
        (body.hrv, body.hrvUsual) = (morning.variabilityRecent, morning.variabilityUsual)
        (body.resting, body.restingUsual) = (morning.lastTwo.last, morning.usual)
        body.bodySignsOff = morning.signs >= 2
        return body
    }

    /// Regions whose week is full, by the rule the plan uses (`TodayEngine.trainingDay`): what the plan holds back is
    /// never called ready here (B232).
    @MainActor
    static func fullRegions(_ athlete: Athlete, history: GymHistory, now: Date = .now) -> Set<GymRegion> {
        guard let sport = athlete.activeSport else { return [] }
        let stage = TrainingStage.of(age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: now), experience: .current)
        let phase = PhaseCalculator.phase(today: now, seasonStart: sport.seasonStart, seasonEnd: sport.seasonEnd)
        return WeekBalance.fullRegions(history.groupSets, stage: stage, phase: phase)
    }

    /// Hours asleep by morning: the check-in's answer, a measured night over it (measured counts for more).
    private static func sleepNights(_ athlete: Athlete, now: Date, calendar: Calendar) -> [String: Double] {
        var nights: [String: Double] = [:]
        let since = calendar.date(byAdding: .day, value: -40, to: now) ?? now
        for checkIn in athlete.checkIns where checkIn.date >= since {
            if let hours = checkIn.sleepHours, hours > 0 { nights[DayKey.of(checkIn.date, calendar: calendar)] = hours }
        }
        let first = DayKey.of(since, calendar: calendar)
        for (day, hours) in MeasuredSleepStore.all() where day >= first && hours > 0 { nights[day] = hours }
        return nights
    }
}

// MARK: - The dotted glass bar

/// The owner's progress display: dots are checkpoints (one per tenth), and the part reached sits under a liquid-glass
/// bubble like a highlighter — the dots inside it lit, the ones ahead still open rings. It fills once when its value
/// arrives (data arriving is a reason to move); Reduce Motion shows it filled at once.
struct DotProgressBar: View {
    /// 0…1.
    var value: Double
    var dots: Int = 10
    /// Height of the bar; the dots scale with it.
    var height: CGFloat = 14
    /// A lit point (a spark), only where the engine says something matters.
    var lit = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Double = 0

    private var reached: Int { BodyScores.dots(shown, of: dots) }

    var body: some View {
        GeometryReader { proxy in
            let pitch = (proxy.size.width - height) / CGFloat(max(dots - 1, 1))
            let dot = max(3, height * 0.32)
            let cover = reached == 0 ? 0 : min(proxy.size.width, CGFloat(reached - 1) * pitch + height)
            ZStack(alignment: .leading) {
                // The track: faint, so the bar reads as a place with room left.
                Capsule().fill(AppTheme.ink.opacity(0.06))
                // The glass bubble over what's reached.
                if cover > 0 {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(Capsule().fill(LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.12)],
                                                               startPoint: .top, endPoint: .bottom)))
                        .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.95), Color.white.opacity(0.25)],
                                                                       startPoint: .top, endPoint: .bottom), lineWidth: 0.75))
                        .shadow(color: Color.black.opacity(0.1), radius: 3, x: 0, y: 1.5)
                        .frame(width: cover)
                }
                ForEach(0..<dots, id: \.self) { index in
                    let on = index < reached
                    Group {
                        if on {
                            Circle().fill(lit && index == reached - 1 ? AppTheme.spark : AppTheme.ink.opacity(0.85))
                        } else {
                            Circle().strokeBorder(AppTheme.ink.opacity(0.3), lineWidth: 1)
                        }
                    }
                    .frame(width: dot, height: dot)
                    .position(x: height / 2 + CGFloat(index) * pitch, y: proxy.size.height / 2)
                }
            }
        }
        .frame(height: height)
        .onAppear { fill(to: value) }
        .onChange(of: value) { _, new in fill(to: new) }
        .accessibilityElement()
        .accessibilityLabel(tr("\(BodyScores.dots(value, of: dots)) of \(dots)"))
    }

    private func fill(to target: Double) {
        let clamped = min(max(target, 0), 1)
        if reduceMotion { shown = clamped } else { withAnimation(.easeOut(duration: 0.7)) { shown = clamped } }
    }
}

// MARK: - The tiles under the figure

/// Sleep, HRV and Strength: small tiles that exist only with data, each opening the chart of exactly its value. Nothing
/// rotates; what changed has its own row and page. At the accessibility text sizes each takes the full width.
struct BodyTiles: View {
    /// The nights of the last seven days, oldest first, with their real count.
    let sleep: [TwinPoint]
    let today: BodyToday
    let hrv: [TwinPoint]
    /// The lift that moved most (`WhatChanged.lift`): the same number as its row on What changed.
    let lift: TwinChange?
    let onSleep: () -> Void
    let onHRV: () -> Void
    let onStrength: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    static func hasAny(sleep: [TwinPoint], today: BodyToday, lift: TwinChange?) -> Bool { !sleep.isEmpty || today.hrv != nil || lift != nil }

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: Space.s) { tiles }
        } else {
            FitTiles(spacing: Space.s) { tiles }
        }
    }

    @ViewBuilder private var tiles: some View {
        if !sleep.isEmpty {
            let average = sleep.map(\.value).reduce(0, +) / Double(sleep.count)
            tile(sleep.count == 1 ? tr("Sleep, 1 night") : tr("Sleep, \(sleep.count) nights"), BodyScores.hours(average),
                 today.sleepUsual.map { tr("Usually \(BodyScores.hours($0))") }, points: sleep, action: onSleep)
        }
        if let value = today.hrv {
            tile("HRV", tr("\(Int(value.rounded())) ms"), today.hrvUsual.map { tr("Usually \(Int($0.rounded()))") } ?? tr("last 3 nights"),
                 points: Array(hrv.suffix(14)), action: onHRV)
                .accessibilityLabel(tr("Heart rate variability, last 3 nights: \(Int(value.rounded())) milliseconds"))
        }
        if let lift {
            tile("Strength", lift.change, lift.name, points: lift.points, action: onStrength)
        }
    }

    private func tile(_ title: String, _ value: String, _ note: String?, points: [TwinPoint], action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                Text(value)
                    .scaledFont(size: 22, weight: .light, relativeTo: .title2)
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.ink)
                if let note { Text(note).font(.caption).foregroundStyle(AppTheme.secondaryText) }
                Spacer(minLength: 0)
                if points.count > 1 { TwinSparkline(points: points, tone: AppTheme.ink).frame(height: 22) }
            }
            .multilineTextAlignment(.leading)
            .padding(Layout.tile)
            .frame(maxWidth: .infinity, minHeight: 112, maxHeight: .infinity, alignment: .topLeading)
            .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1))
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
    }
}

/// Up to three equal columns of one height (a single tile takes the full width), so no value is squeezed into a fixed
/// width.
struct FitTiles: SwiftUI.Layout {
    var spacing: CGFloat = Space.s

    private func column(_ width: CGFloat, _ count: Int) -> CGFloat { max(0, (width - spacing * CGFloat(count - 1)) / CGFloat(max(count, 1))) }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let offered = proposal.width ?? 320
        let width = offered.isFinite ? offered : 320
        let share = column(width, subviews.count)
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: share, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let share = column(bounds.width, subviews.count)
        for (index, view) in subviews.enumerated() {
            view.place(at: CGPoint(x: bounds.minX + CGFloat(index) * (share + spacing), y: bounds.minY),
                       proposal: ProposedViewSize(width: share, height: bounds.height))
        }
    }
}
