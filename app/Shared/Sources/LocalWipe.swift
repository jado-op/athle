import Foundation
import SwiftData
import UserNotifications
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Removes every trace of the athlete from this device: all SwiftData rows,
/// every setting and bit of progress in UserDefaults, the session token in
/// the Keychain, scheduled reminders and the widget's snapshot. Used by
/// "Log out" (after a final backup) and "Delete account" (after the server
/// confirmed the deletion). Downloaded exercise packs stay — they're the
/// same for everyone and hold nothing personal.
@MainActor
public enum LocalWipe {
    /// Posted first, so the root view swaps the signed-in screens out
    /// before their rows disappear underneath them.
    public static let willWipe = Notification.Name("LocalWipe.willWipe")
    /// Posted after a wipe so views holding onboarding state can reset.
    public static let didWipe = Notification.Name("LocalWipe.didWipe")
    /// True from the first notice to the last: the root view reads it when it is rebuilt mid-wipe, so a fresh view
    /// never shows signed-in screens over rows that are being deleted (its own @State starts over).
    public private(set) static var isWiping = false
    /// This phone's own settings, not the athlete's: they stay through log out and delete (the language one
    /// also keys the root view — wiping it rebuilt the app mid-wipe, owner's crash 2026-12-15).
    static let deviceKeys = ["ui.language", "ui.darkMode"]

    /// `keepParentConsent`: log out keeps a parent's OK (under 16 in the EU,
    /// `ParentConsent`) so the same athlete can sign back in; deleting forgets it.
    public static func wipe(context: ModelContext, tokenStore: any TokenStore = KeychainTokenStore(),
                            keepParentConsent: Bool = false) async {
        isWiping = true
        NotificationCenter.default.post(name: willWipe, object: nil)
        // Long enough for an open sheet (Me) to finish closing before its rows go.
        try? await Task.sleep(nanoseconds: 700_000_000)

        #if os(iOS) && !APP_EXTENSION
        // The next athlete on this phone must not receive this one's Fitbit or Pixel Watch data: forgotten here before
        // the rest goes, so a read under way writes nothing back; Google itself is told in the background.
        let googleToken = GoogleHealthSync.shared.forgetOnThisPhone()
        #endif
        // A "Delete twin" the server hasn't heard of yet waits for this account to sign in again.
        let account = (try? context.fetch(FetchDescriptor<Athlete>()))?.first { !$0.isGuest }?.id
        let twinDeletion = keepParentConsent
            ? TwinDeletionKept.forLogOut(account: account, waitingSince: CloudSync.twinDeletedAt, kept: TwinDeletionKept.load()) : nil
        PushSettings.forget(tokenStore: tokenStore)
        #if os(iOS) && !APP_EXTENSION
        // The Watch uses this same sign-in, and after a log out it first uploads workouts only it has: ending the sign-in now
        // would lose them. It then stays in the list of devices, where it can be logged out.
        if !WatchClear.mayNeedSignIn { DeviceSessions.endThisOne(tokenStore: tokenStore) }
        #endif
        let consent = keepParentConsent ? ParentConsentStore.snapshot() : [:]
        wipeData(context: context, tokenStore: tokenStore, defaults: .standard)
        ParentConsentStore.restore(consent)

        twinDeletion?.save()
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()

        // Everything of the athlete's in the shared container: the widget's day, the plan record, the emergency card.
        for url in [WidgetSnapshot.fileURL, PlanStore.fileURL, EmergencyCard.fileURL] {
            if let url { try? FileManager.default.removeItem(at: url) }
        }
        #if os(iOS) && !APP_EXTENSION
        if let googleToken { Task { await GoogleHealthSync.revoke(googleToken) } }
        #endif
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        PlanStore.shared.reset()
        CheckInSheet.forgetUnfinished()
        ReflectionSheet.forgetUnfinished()
        DataExport.clear()
        #if os(iOS) && !APP_EXTENSION
        ProStore.shared.signedOut()
        // The Watch lets go of its copy too. After a log out it first uploads what only it has.
        WatchClear.announce(keepsUnsent: keepParentConsent)
        #endif

        isWiping = false
        NotificationCenter.default.post(name: didWipe, object: nil)
    }

    #if targetEnvironment(simulator)
    /// A simulator test that begins as a new athlete: settings and the shared files of the run before go. The store itself is in memory.
    static func forTests() {
        if let domain = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: domain) }
        for url in [WidgetSnapshot.fileURL, PlanStore.fileURL, EmergencyCard.fileURL] {
            if let url { try? FileManager.default.removeItem(at: url) }
        }
    }
    #endif

    /// The store, the token and the settings — everything that's data.
    static func wipeData(context: ModelContext, tokenStore: any TokenStore, defaults: UserDefaults) {
        // Children before parents, so no cascade ever touches a row that's
        // already gone.
        deleteAll(SetLog.self, context)
        deleteAll(Session.self, context)
        deleteAll(PlannedItem.self, context)
        deleteAll(PlannedSession.self, context)
        deleteAll(Plan.self, context)
        deleteAll(CheckIn.self, context)
        deleteAll(SkillBlock.self, context)
        deleteAll(CoachReport.self, context)
        deleteAll(Competition.self, context)
        deleteAll(AthleteSport.self, context)
        deleteAll(DownloadedPack.self, context)
        deleteAll(Athlete.self, context)
        try? context.save()

        try? tokenStore.delete()

        let kept = deviceKeys.compactMap { key in defaults.object(forKey: key).map { (key, $0) } }
        if defaults === UserDefaults.standard, let domain = Bundle.main.bundleIdentifier {
            defaults.removePersistentDomain(forName: domain)
        } else {
            for key in defaults.dictionaryRepresentation().keys { defaults.removeObject(forKey: key) }
        }
        for (key, value) in kept { defaults.set(value, forKey: key) }
        // Pain the Watch still holds from this athlete is never filed for the next one (S3).
        WatchPain.forgetAthletes(defaults)
        // iOS's own texts and dates follow the language chosen in the app (`AppLanguage.set` keeps both), never one
        // nobody chose.
        if let language = defaults.string(forKey: AppLanguage.storageKey) { defaults.set([language], forKey: "AppleLanguages") }
    }

    /// Row by row rather than a store-level batch delete, so the context
    /// knows every object is gone.
    private static func deleteAll<T: PersistentModel>(_ type: T.Type, _ context: ModelContext) {
        for row in (try? context.fetch(FetchDescriptor<T>())) ?? [] where !row.isDeleted {
            context.delete(row)
        }
    }
}
