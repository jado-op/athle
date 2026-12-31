import SwiftData
import SwiftUI
#if os(iOS) && !APP_EXTENSION
import UIKit
#endif

/// Me → Reminders: the morning check-in nudge, the evening reflection and
/// game-eve reminders.
struct RemindersSheet: View {
    let athlete: Athlete
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var settings = ReminderScheduler.settings
    @State private var time = Date.now
    @State private var reflectionTime = Date.now
    @State private var denied = false
    @State private var teamUpdates = PushSettings.teamUpdatesOn
    @State private var healthNotes = PushSettings.healthNotesOn
    /// What is saved right now: a refused iPhone permission springs the switches back to it (F284).
    @State private var saved = Snapshot.current
    @State private var applying = false

    private var words: SportLanguage { SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug) }

    private struct Snapshot: Equatable {
        var settings: ReminderScheduler.Settings
        var teamUpdates: Bool
        var healthNotes: Bool
        @MainActor static var current: Snapshot { Snapshot(settings: ReminderScheduler.settings, teamUpdates: PushSettings.teamUpdatesOn, healthNotes: PushSettings.healthNotesOn) }
    }

    private var snapshot: Snapshot { Snapshot(settings: timed(settings), teamUpdates: teamUpdates, healthNotes: healthNotes) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("Reminders", subtitle: "Two a day at most.")

                    VStack(alignment: .leading, spacing: Space.s) {
                    listCard {
                        toggleRow($settings.checkInEnabled, "Morning", "Today's plan", "sun.max.fill", AuraTone.body.mark)
                        if settings.checkInEnabled {
                            divider
                            timeRow($time)
                            sample(tr("Example: Today: Strength · 40 min"))
                        }
                        divider
                        toggleRow($settings.reflectionEnabled, "Evening", "Tomorrow's plan and how today was", "moon.stars.fill", AuraTone.mind.mark)
                        if settings.reflectionEnabled {
                            divider
                            timeRow($reflectionTime)
                            if !settings.checkInEnabled { sample(tr("Example: Tomorrow: Strength · 40 min")) }
                        }
                        divider
                        toggleRow($settings.gameRemindersEnabled, tr("The evening before \(words.event) day"), "A short note the night before", "sportscourt.fill", AuraTone.game.mark)
                        divider
                        toggleRow($settings.bedtimeEnabled, "Bedtime", "30 minutes before, no sound", "bed.double.fill", AuraTone.body.mark)
                        // It only moves the morning and evening, so it isn't there without them.
                        if settings.checkInEnabled || settings.reflectionEnabled {
                            divider
                            toggleRow($settings.smartTiming, "Fit my day", tr("Later at weekends, after \(words.practice)"), "clock.arrow.circlepath", AppTheme.ink)
                        }
                    }

                    if PushSettings.hasTeam {
                        listCard {
                            toggleRow($teamUpdates, "Team updates", "A new workout, a note or a return-to-play step", "person.3.fill", AuraTone.game.mark)
                            if PushSettings.isStaff {
                                divider
                                toggleRow($healthNotes, "Pain reports", "When an athlete shares a new one — no names on the lock screen", "cross.case.fill", AppTheme.danger)
                            }
                        }
                    }

                    if denied {
                        VStack(alignment: .leading, spacing: Space.s) {
                            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                                Image(systemName: "bell.slash")
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .frame(width: 28)
                                    .accessibilityHidden(true)
                                Text("Messages are off for ATHLE.")
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            #if os(iOS) && !APP_EXTENSION
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                            }
                            .buttonStyle(.secondary)
                            #endif
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Layout.tile)
                        .glassSurface()
                    }
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .onChange(of: snapshot) { _, new in
            guard !applying, new != saved else { return }
            Task {
                await commit(new)
                // Changes that came in while this one was saved (a time picker keeps moving). A refusal springs back to
                // `saved`, so this ends.
                while snapshot != saved { await commit(snapshot) }
            }
        }
        .onAppear {
            time = Calendar.current.date(bySettingHour: settings.checkInHour, minute: settings.checkInMinute, second: 0, of: .now) ?? .now
            reflectionTime = Calendar.current.date(bySettingHour: settings.reflectionHour, minute: settings.reflectionMinute, second: 0, of: .now) ?? .now
        }
        // On opening and on the way back from Settings.
        .task(id: scenePhase) {
            if scenePhase == .active { denied = await ReminderScheduler.isBlocked() }
        }
    }

    /// Glyph column (28) + gap (12): dividers and the time rows start where the text does.
    private static let textInset: CGFloat = 28 + Space.s

    private var divider: some View {
        Divider().overlay(AppTheme.hairline).padding(.leading, Self.textInset)
    }

    private func listCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xxs)
            .glassSurface()
    }

    private func toggleRow(_ isOn: Binding<Bool>, _ title: String, _ detail: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: Space.s) {
            // Unslop: one quiet icon colour; only a warning keeps its red.
            Image(systemName: icon)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(tint == AppTheme.danger ? AppTheme.danger : AppTheme.secondaryText)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(AppTheme.ink)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Space.xs)
            Toggle(title, isOn: isOn)
                .labelsHidden()
                .tint(AppTheme.controlOn)
        }
        .padding(.vertical, Space.s)
        .frame(minHeight: 56)
    }

    private func timeRow(_ selection: Binding<Date>) -> some View {
        DatePicker("Time", selection: selection, displayedComponents: .hourAndMinute)
            .foregroundStyle(AppTheme.ink)
            .tint(AppTheme.accent)
            .padding(.leading, Self.textInset)
            .padding(.vertical, Space.xs)
            .frame(minHeight: 56)
    }

    /// One example message under the first switch that is on, so the athlete knows what will arrive.
    private func sample(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(AppTheme.quietText)
            .padding(.leading, Self.textInset)
            .padding(.bottom, Space.s)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The settings with the picked times in them.
    private func timed(_ base: ReminderScheduler.Settings) -> ReminderScheduler.Settings {
        var out = base
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        out.checkInHour = parts.hour ?? 7
        out.checkInMinute = parts.minute ?? 15
        let evening = Calendar.current.dateComponents([.hour, .minute], from: reflectionTime)
        out.reflectionHour = evening.hour ?? 20
        out.reflectionMinute = evening.minute ?? 30
        return out
    }

    /// Whether a switch went from off to on: only that needs iPhone's permission. Turning one off or changing a time
    /// always saves, also while messages are blocked.
    private func turnsOn(_ new: Snapshot) -> Bool {
        (new.settings.checkInEnabled && !saved.settings.checkInEnabled)
            || (new.settings.reflectionEnabled && !saved.settings.reflectionEnabled)
            || (new.settings.gameRemindersEnabled && !saved.settings.gameRemindersEnabled)
            || (new.settings.bedtimeEnabled && !saved.settings.bedtimeEnabled)
            || (new.teamUpdates && !saved.teamUpdates) || (new.healthNotes && !saved.healthNotes)
    }

    /// Saves at once (F284). If iPhone refuses to show messages, a switch just turned on springs back and the button to
    /// iPhone Settings shows.
    @MainActor private func commit(_ new: Snapshot) async {
        applying = true
        defer { applying = false }
        let wantsPush = PushSettings.hasTeam && (new.teamUpdates || (PushSettings.isStaff && new.healthNotes))
        if new.settings.anyEnabled || wantsPush {
            let granted = await ReminderScheduler.requestAuthorization()
            if !granted { denied = true }
            if !granted, turnsOn(new) {
                settings = saved.settings
                teamUpdates = saved.teamUpdates
                healthNotes = saved.healthNotes
                time = Calendar.current.date(bySettingHour: saved.settings.checkInHour, minute: saved.settings.checkInMinute, second: 0, of: .now) ?? .now
                reflectionTime = Calendar.current.date(bySettingHour: saved.settings.reflectionHour, minute: saved.settings.reflectionMinute, second: 0, of: .now) ?? .now
                return
            }
        }
        ReminderScheduler.settings = new.settings
        PushSettings.teamUpdatesOn = new.teamUpdates
        PushSettings.healthNotesOn = new.healthNotes
        saved = new
        let games = AthleteStats.upcomingCompetitions(athlete).map { (date: $0.date, kind: $0.kind.rawValue.capitalized) }
        let tomorrow = PlanStore.shared.eveningLines()
        await ReminderScheduler.reschedule(games: games, tomorrow: tomorrow)
        if wantsPush { await PushSettings.enable() } else { await PushSettings.syncIfNeeded() }
    }
}
