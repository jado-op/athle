import AppIntents
import Foundation

/// Siri and Shortcuts: "Start my workout in ATHLE", "Check in with
/// ATHLE", "Log practice in ATHLE", "Evening reflection in
/// ATHLE", and "What's my plan today in ATHLE?" — answered from the
/// same snapshot the widget shows, without opening the app.
extension IntentRoute {
    /// B035: stores the route and also tells an app that is already open, so nothing waits for the next opening.
    @MainActor
    static func send(_ route: IntentRoute) {
        set(route)
        NotificationCenter.default.post(name: didChange, object: route.rawValue)
    }
}

struct StartWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Start today's workout"
    static let description = IntentDescription("Opens ATHLE on today's workout.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRoute.send(.workout)
        return .result()
    }
}

struct CheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "Morning check-in"
    static let description = IntentDescription("Opens the 30-second morning check-in.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRoute.send(.checkIn)
        return .result()
    }
}

struct ReflectionIntent: AppIntent {
    static let title: LocalizedStringResource = "Evening reflection"
    static let description = IntentDescription("Opens the one-minute evening reflection.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRoute.send(.reflection)
        return .result()
    }
}

struct LogPracticeIntent: AppIntent {
    static let title: LocalizedStringResource = "Log practice"
    static let description = IntentDescription("Opens the practice log for today.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRoute.send(.logPractice)
        return .result()
    }
}

/// "Tell ATHLE": say what's going on ("my legs are dead", "did chest and
/// back for an hour"); the app opens on Tell ATHLE with the words read,
/// and nothing changes until the athlete confirms.
struct TellIntent: AppIntent {
    static let title: LocalizedStringResource = "Tell ATHLE"
    static let description = IntentDescription("Tell ATHLE what's going on — a workout, tired legs, a game. You confirm the changes in the app.")
    static let openAppWhenRun = true

    @Parameter(title: "What's going on", requestValueDialog: "What's going on?")
    var text: String

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRoute.tell(text)
        NotificationCenter.default.post(name: IntentRoute.didChange, object: IntentRoute.tell.rawValue)
        return .result()
    }
}

struct TodaysPlanIntent: AppIntent {
    static let title: LocalizedStringResource = "What's my plan today"
    static let description = IntentDescription("Says today's training without opening the app.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // Said in the app's language (tr); "\(…)" keeps the dialog from being looked up a second time.
        guard let snapshot = WidgetSnapshot.load(), snapshot.isCurrent else {
            return .result(dialog: "\(tr("Open ATHLE once today and I'll know your plan."))")
        }
        if snapshot.isGameDay { return .result(dialog: "\(tr("It's game day. No workout — save your energy."))") }
        // B228: a finished workout is not read out again.
        if snapshot.doneToday == true {
            return .result(dialog: "\(tr("Done for today")). \(tr("Recovery is training too."))")
        }
        if let title = snapshot.sessionTitle, let minutes = snapshot.sessionMinutes {
            let line = snapshot.checkedIn
                ? tr("\(AppLanguage.t(title)), about \(minutes) minutes, \(snapshot.exerciseCount) exercises.")
                : tr("\(AppLanguage.t(title)), about \(minutes) minutes, \(snapshot.exerciseCount) exercises. You haven't checked in yet.")
            return .result(dialog: "\(line)")
        }
        return .result(dialog: "\(tr("No workout planned today. Rest is part of the plan."))")
    }
}

struct ATHLEShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartWorkoutIntent(), phrases: ["Start my workout in \(.applicationName)", "Start training with \(.applicationName)"],
                    shortTitle: "Start workout", systemImageName: "play.fill")
        AppShortcut(intent: CheckInIntent(), phrases: ["Check in with \(.applicationName)", "Morning check-in in \(.applicationName)"],
                    shortTitle: "Check in", systemImageName: "sun.max.fill")
        AppShortcut(intent: LogPracticeIntent(), phrases: ["Log practice in \(.applicationName)", "Log my practice with \(.applicationName)"],
                    shortTitle: "Log practice", systemImageName: "square.and.pencil")
        AppShortcut(intent: ReflectionIntent(), phrases: ["Evening reflection in \(.applicationName)", "Reflect on my day with \(.applicationName)"],
                    shortTitle: "Reflect", systemImageName: "moon.stars.fill")
        AppShortcut(intent: TellIntent(), phrases: ["Tell \(.applicationName)", "Tell \(.applicationName) something", "Update \(.applicationName)"],
                    shortTitle: "Tell ATHLE", systemImageName: "text.bubble")
        AppShortcut(intent: TodaysPlanIntent(), phrases: ["What's my plan today in \(.applicationName)", "What's my training today in \(.applicationName)"],
                    shortTitle: "Today's plan", systemImageName: "calendar")
    }
}
