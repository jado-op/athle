#if canImport(WatchConnectivity) && !APP_EXTENSION
import Foundation
import SwiftData
import WatchConnectivity
#if os(watchOS)
import WidgetKit
#endif

/// Log out and Delete account reach the Watch too (B172). It keeps its own copy of the plan, the emergency card, the
/// sign-in and its workouts; before, the next athlete on the phone found the last one's allergies on the wrist, and
/// their workouts went up into the old account.
///
/// The phone remembers when it was last wiped and sends that moment with every plan, so the Watch also hears of it
/// when it was off at the time and a new athlete's plan replaced the message.
enum WatchClear {
    static let stampKey = "cleared"
    static let keepsUnsentKey = "clearedKeepsUnsent"

    #if os(iOS)
    private static let savedStampKey = "watch.clearedAt"
    private static let savedKeepsKey = "watch.clearedKeepsUnsent"

    /// Part of every message to the Watch (`PhoneWatchBridge.sendToday`): empty until this phone was wiped once.
    static var context: [String: Any] {
        let defaults = UserDefaults.standard
        guard let stamp = defaults.object(forKey: savedStampKey) as? Double else { return [:] }
        return [stampKey: stamp, keepsUnsentKey: defaults.bool(forKey: savedKeepsKey)]
    }

    /// A Watch with the app may still have to upload with this phone's sign-in. Not known yet counts as yes.
    static var mayNeedSignIn: Bool {
        guard WCSession.isSupported() else { return false }
        let session = WCSession.default
        return session.activationState != .activated || (session.isPaired && session.isWatchAppInstalled)
    }

    /// Called once the phone is empty. `keepsUnsent`: after a log out the Watch first uploads workouts the server
    /// doesn't have; after Delete account there is nothing left to keep.
    static func announce(keepsUnsent: Bool, now: Date = .now) {
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: savedStampKey)
        UserDefaults.standard.set(keepsUnsent, forKey: savedKeepsKey)
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        try? WCSession.default.updateApplicationContext(context)
    }
    #endif

    #if os(watchOS)
    private static let handledKey = "watch.clearHandled"
    private static let modeKey = "watch.clearing"

    /// The phone was wiped and this Watch still has rows of the last athlete.
    static var isClearing: Bool { UserDefaults.standard.string(forKey: modeKey) != nil }

    /// First thing for every message from the phone. The plan, the emergency card and the answers go at once; the rows
    /// and the sign-in follow in `settle`, where there is a store.
    static func receive(_ message: [String: Any]) {
        let defaults = UserDefaults.standard
        guard let stamp = message[stampKey] as? Double, stamp > defaults.double(forKey: handledKey) else { return }
        let keepsUnsent = message[keepsUnsentKey] as? Bool ?? false
        // Read before the plan goes. After Delete account nothing is kept.
        let pain = keepsUnsent ? WatchPain.unsent(defaults) : nil
        try? FileManager.default.removeItem(at: WatchTodayPayload.deviceURL)
        if let url = WidgetSnapshot.fileURL { try? FileManager.default.removeItem(at: url) }
        let language = defaults.string(forKey: AppLanguage.storageKey)
        if let domain = Bundle.main.bundleIdentifier { defaults.removePersistentDomain(forName: domain) }
        if let language { defaults.set(language, forKey: AppLanguage.storageKey) }
        if let pain { WatchPain.keep(pain, defaults) }
        defaults.set(stamp, forKey: handledKey)
        defaults.set(keepsUnsent ? "upload" : "drop", forKey: modeKey)
        WidgetCenter.shared.reloadAllTimelines()
        NotificationCenter.default.post(name: PhoneWatchBridge.payloadDidChange, object: nil)
    }

    /// A workout is on the wrist right now: its rows stay until it ends.
    @MainActor
    static func hasOpenWorkout(_ context: ModelContext, now: Date = .now) -> Bool {
        let since = now.addingTimeInterval(-6 * 3600)
        let open = FetchDescriptor<Session>(predicate: #Predicate { $0.endedAt == nil && $0.startedAt > since })
        return ((try? context.fetchCount(open)) ?? 0) > 0
    }

    @MainActor private static var settling = false

    /// Uploads what only this Watch has, then deletes the last athlete's rows and sign-in. Offline it waits for the
    /// next time the app opens, unless a new athlete's plan is already here: their workouts must never mix.
    /// True when the Watch is clear.
    @MainActor
    static func settle(context: ModelContext, upload: @MainActor () async -> Void) async -> Bool {
        guard isClearing, !settling, !hasOpenWorkout(context) else { return false }
        settling = true
        defer { settling = false }
        // Long enough for the screens over these rows to close.
        try? await Task.sleep(nanoseconds: 700_000_000)
        if UserDefaults.standard.string(forKey: modeKey) == "upload" {
            if hasUnsent(context) { await upload() }
            if hasUnsent(context), WatchTodayPayload.loadFromDevice() == nil { return false }
        }
        guard !hasOpenWorkout(context) else { return false }
        delete(SetLog.self, context)
        delete(Session.self, context)
        delete(CheckIn.self, context)
        delete(Athlete.self, context)
        do { try context.save() } catch { return false }
        try? KeychainTokenStore().delete()
        UserDefaults.standard.removeObject(forKey: modeKey)
        return true
    }

    @MainActor
    private static func hasUnsent(_ context: ModelContext) -> Bool {
        let sessions = FetchDescriptor<Session>(predicate: #Predicate { $0.syncedAt == nil && $0.endedAt != nil })
        let checkIns = FetchDescriptor<CheckIn>(predicate: #Predicate { $0.syncedAt == nil })
        return ((try? context.fetchCount(sessions)) ?? 0) + ((try? context.fetchCount(checkIns)) ?? 0) > 0
    }

    @MainActor
    private static func delete<T: PersistentModel>(_ type: T.Type, _ context: ModelContext) {
        for row in (try? context.fetch(FetchDescriptor<T>())) ?? [] where !row.isDeleted { context.delete(row) }
    }
    #endif
}
#endif
