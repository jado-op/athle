import SwiftUI

/// A reminder, widget, Siri or a coach's message opens the page it is about, also while a sheet stands over the tabs
/// (B024, B031): first everything that is open closes, then the page opens. A running workout is never closed; the
/// request waits until it is over.
@MainActor
enum RouteGate {
    /// Whoever presents sheets over the tabs closes them when this arrives (`.closesForRoutes`).
    nonisolated static let closeSheets = Notification.Name("RouteGate.closeSheets")

    static var workoutOnScreen: Bool { SessionLogger.openOnScreen != nil }

    /// True once the tabs are free. False: a workout is on screen or a sheet stayed open, so keep the request.
    static func clear() async -> Bool {
        guard !workoutOnScreen else { return false }
        guard TabTop.somethingIsOpen else { return true }
        NotificationCenter.default.post(name: closeSheets, object: nil)
        for _ in 0..<40 {
            try? await Task.sleep(for: .milliseconds(50))
            if !TabTop.somethingIsOpen { return true }
        }
        return false
    }
}

extension View {
    /// Close this page's own sheets when a reminder or widget needs to show something else.
    func closesForRoutes(_ close: @escaping () -> Void) -> some View {
        onReceive(NotificationCenter.default.publisher(for: RouteGate.closeSheets)) { _ in close() }
    }
}

/// The two everyday buttons and the paused page, opened from any tab (`MainTabView` holds the sheets):
/// `@Environment(\.dayDoors) private var doors` … `doors?.hurts()`. A page that is itself a sheet uses `.painPage` and
/// `.changeToday` instead.
struct DayDoors {
    let hurts: () -> Void
    let change: () -> Void
    /// The head injury page, and nothing else.
    let paused: () -> Void
}

private struct DayDoorsKey: EnvironmentKey {
    static var defaultValue: DayDoors? { nil }
}

extension EnvironmentValues {
    var dayDoors: DayDoors? {
        get { self[DayDoorsKey.self] }
        set { self[DayDoorsKey.self] = newValue }
    }
}

enum DayDoor: String, Identifiable {
    case hurts, change, paused
    var id: String { rawValue }
}

/// The page behind each door.
struct DayDoorPage: View {
    let door: DayDoor
    let athlete: Athlete
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        switch door {
        case .hurts: PainPage()
        case .change: ChangeTodaySheet(athlete: athlete)
        case .paused: HeadInjurySheet()
        }
    }
}

/// The head injury page as a sheet of its own.
struct HeadInjurySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ConcussionGuideContent()
                .sheetBar(onClose: { dismiss() })
        }
    }
}
