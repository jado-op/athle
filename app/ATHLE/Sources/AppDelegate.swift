import UIKit
import UserNotifications

/// Push notifications: Apple hands the app its device token here, and a
/// notification arriving or being tapped refreshes and routes the app.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationRouter.shared
        Task { @MainActor in await PushSettings.registerIfAllowed() }
        // Background delivery needs its observer queries registered at every launch.
        HealthSync.startIfAllowed()
        // A SwiftUI app runs in scenes, so UIKit never calls `applicationDidBecomeActive`; this notification does arrive.
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            Task { await AppDelegate.clearOldReflections() }
        }
        return true
    }

    /// B039: reflection reminders of an earlier night leave the Notification Center once the app is open.
    nonisolated static func clearOldReflections() async {
        let center = UNUserNotificationCenter.current()
        let current = await MainActor.run { DayKey.of(ReflectionSheet.reflectionDay()) }
        let old = await center.deliveredNotifications().filter {
            $0.request.identifier.hasPrefix(ReminderScheduler.reflectionIdentifier)
                && (($0.request.content.userInfo["day"] as? String).map { $0 != current } ?? false)
        }.map(\.request.identifier)
        if !old.isEmpty { center.removeDeliveredNotifications(withIdentifiers: old) }
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        Task { @MainActor in await PushSettings.didRegister(token: token) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        // Simulator, no network, or notifications off: nothing to do — reminders still work locally.
    }

    /// A push woke the app in the background: fetch what changed before the athlete opens it.
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        let finish = FetchCompletion(completionHandler)
        Task { @MainActor in
            await LiveUpdates.shared.pushReceived()
            finish.call(.newData)
        }
    }
}

private final class FetchCompletion: @unchecked Sendable {
    private let handler: (UIBackgroundFetchResult) -> Void
    init(_ handler: @escaping (UIBackgroundFetchResult) -> Void) { self.handler = handler }
    func call(_ result: UIBackgroundFetchResult) { handler(result) }
}

/// Shows team notifications as banners while the app is open, and opens the
/// right screen when one is tapped.
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationRouter()

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if notification.request.content.userInfo["kind"] != nil {
            Task { @MainActor in await LiveUpdates.shared.pushReceived() }
        }
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        // Our own reminders: straight to the check-in or the reflection.
        let userInfo = response.notification.request.content.userInfo
        let reminderDay = userInfo["day"] as? String
        if let firstRaw = userInfo["route"] as? String {
            Task { @MainActor in
                var raw = firstRaw
                // B039: an evening reminder tapped after its night (past 05:00) would open the new day's reflection and
                // save it under today. Open the morning check-in instead.
                if raw == IntentRoute.reflection.rawValue, let day = reminderDay,
                   day != DayKey.of(ReflectionSheet.reflectionDay()) {
                    raw = IntentRoute.checkIn.rawValue
                }
                // "today" (the game note) is a route once IntentRoute has that case; until then the app just opens.
                if let route = IntentRoute(rawValue: raw) {
                    IntentRoute.set(route)
                    NotificationCenter.default.post(name: IntentRoute.didChange, object: route.rawValue)
                }
            }
        }
        let kind = response.notification.request.content.userInfo["kind"] as? String
        if kind != nil {
            Task { @MainActor in
                PushRoute.shared.open(kind: kind)
                await LiveUpdates.shared.pushReceived()
            }
        }
        completionHandler()
    }
}
