import SwiftData
import SwiftUI

/// Two questions the setup leaves out, as Home messages (`LaterAsk` says when each is due). One at a time, "Not now" for good.
@MainActor
enum LaterAsks {
    static func due(_ athlete: Athlete, now: Date = .now) -> LaterAsk? {
        guard !DemoData.isEnabled else { return nil }
        let days = JoinDay.daysSince(TodayEngine.joinDay(athlete), today: now)
        if LaterAsk.seasonIsDue(seasonUnknown: SeasonAnswer.isUnknown(), daysSinceJoining: days,
                                checkedInToday: AthleteStats.todaysCheckIn(athlete) != nil, closed: LaterAsk.isClosed(.season)) { return .season }
        if LaterAsk.saveIsDue(isGuest: athlete.isGuest, daysSinceJoining: days, workouts: athlete.countedSessions.count,
                              checkIns: athlete.checkIns.count, closed: LaterAsk.isClosed(.saveProgress)) { return .saveProgress }
        return nil
    }
}

/// The message itself, with the page behind its button.
struct LaterAskCard: View {
    let ask: LaterAsk
    let athlete: Athlete
    /// Answered, or closed for good.
    let onDone: () -> Void
    @State private var opened = false
    private var consent = ParentConsentGate()

    init(ask: LaterAsk, athlete: Athlete, onDone: @escaping () -> Void) {
        self.ask = ask
        self.athlete = athlete
        self.onDone = onDone
    }

    private var text: String {
        switch ask {
        case .season: "Is your season on right now? Your workouts stay short until ATHLE knows."
        case .saveProgress:
            consent.isNeeded ? "Save your progress. A parent has to say yes first. Training works without it."
                : "Save your progress. New phone? Your plan and workouts come back."
        }
    }

    private var button: String {
        switch ask {
        case .season: "Answer"
        case .saveProgress: consent.isNeeded ? "Ask a parent" : "Sign in"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(text)
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FitRow(spacing: Space.xs) {
                Button { opened = true } label: { Text(button).frame(maxWidth: .infinity) }
                Button { close() } label: { Text("Not now").frame(maxWidth: .infinity) }
            }
            .buttonStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle(padding: Layout.tile)
        .accessibilityIdentifier("home.later.\(ask.rawValue)")
        .sheet(isPresented: $opened) {
            switch ask {
            case .season: SeasonAskPage(athlete: athlete) { opened = false; onDone() }
            case .saveProgress:
                if consent.isNeeded { AskParentSheet() } else { SaveProgressPage(athlete: athlete, onSaved: { opened = false; onDone() }, onNo: { opened = false; close() }) }
            }
        }
    }

    private func close() {
        LaterAsk.close(ask)
        onDone()
    }
}

/// "Is your season on right now?": one month instead of two dates. "Not sure" keeps the sport's usual months, and the workouts
/// stay short until somebody knows.
struct SeasonAskPage: View {
    let athlete: Athlete
    let onDone: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    private enum Answer { case on, later, unsure }
    @State private var answer: Answer?
    @State private var month: Date?

    private var isComplete: Bool { answer == .unsure || (answer != nil && month != nil) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            PageWithButton(button: "Save", enabled: isComplete, underBar: true, action: save) {
                QuestionTitle("Is your season on right now?")
                VStack(spacing: Space.s) {
                    ChoicePill(title: "Yes", isSelected: answer == .on) { pick(.on) }
                    ChoicePill(title: "Not yet", isSelected: answer == .later) { pick(.later) }
                    ChoicePill(title: "Not sure", isSelected: answer == .unsure) { pick(.unsure) }
                }
                if let answer, answer != .unsure {
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel(answer == .on ? "Until when?" : "When does it start?")
                        WrapLayout(spacing: Space.xs) {
                            ForEach(SeasonAsk.months(), id: \.self) { first in
                                Button { month = first } label: { Chip(Self.name(first), isSelected: month == first) }
                                    .buttonStyle(.pressable)
                            }
                        }
                    }
                }
            } link: { EmptyView() }
        }
        .appScreen()
    }

    private func pick(_ new: Answer) {
        guard answer != new else { return }
        answer = new
        month = nil
        // Only a US phone gets the usual month filled in: the stored months are US school seasons.
        guard new != .unsure, SeasonAsk.prefills(region: Locale.current.region?.identifier), let usual else { return }
        month = SeasonAsk.months().first { Calendar.current.isDate($0, equalTo: new == .on ? usual.end : usual.start, toGranularity: .month) }
    }

    private var usual: (start: Date, end: Date)? {
        athlete.activeSport.flatMap { allSportsBySlug[$0.sportSlug] }.map { SeasonDefaults.dates(for: $0) }
    }

    private func save() {
        LaterAsk.close(.season)
        if let answer, answer != .unsure, let month, let sport = athlete.activeSport {
            let dates = answer == .on ? SeasonAsk.on(untilMonth: month, usual: usual) : SeasonAsk.later(fromMonth: month, usual: usual)
            sport.seasonStart = dates.start
            sport.seasonEnd = max(dates.start, dates.end)
            try? modelContext.save()
            SeasonAnswer.markAnswered()
            NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        }
        dismiss()
        onDone()
    }

    private static func name(_ month: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = AppLanguage.locale
        formatter.setLocalizedDateFormatFromTemplate("LLLL")
        return formatter.string(from: month)
    }
}

/// "Save your progress": the same sign-in as in Me, on a page of its own (F004).
struct SaveProgressPage: View {
    let athlete: Athlete
    let onSaved: () -> Void
    let onNo: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    AccountLinkCard(athlete: athlete, onSignedIn: onSaved)
                    Text("We don't ask for your name or email. Apple Health data stays on this phone.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    QuietLink("Not now", action: onNo)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
    }
}
