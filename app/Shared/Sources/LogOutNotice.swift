import Foundation
#if canImport(SwiftData)
import SwiftData
#endif

/// What Log out really does, said before it happens (B170, B172, B173). Workouts from Apple Health and workouts told to
/// ATHLE are never uploaded, so "we back everything up first" was not true for them. Until Jacob decides whether told
/// workouts are backed up, the dialog names what is only on this phone and gets deleted.
struct LogOutNotice: Equatable, Sendable {
    /// How the athlete signs in, so the text names the button that brings the data back.
    enum Provider: Equatable, Sendable {
        case apple, google

        /// The account key: "google:<sub>" for Google, Apple's own otherwise.
        init(accountKey: String) { self = accountKey.hasPrefix("google:") ? .google : .apple }
    }

    var provider: Provider
    /// Workouts that came from Apple Health (or Google), in ATHLE's own history.
    var healthWorkouts = 0
    /// Workouts told to ATHLE.
    var toldWorkouts = 0
    var hasEmergencyCard = false
    var hasFirstName = false

    var onlyHere: Int { healthWorkouts + toldWorkouts }

    /// The dialog's text: what comes back, then one sentence for each thing that doesn't.
    var message: String {
        var lines = [provider == .google
            ? tr("What's saved in your account comes back when you sign in with Google.")
            : tr("What's saved in your account comes back when you sign in with Apple.")]
        if healthWorkouts == 1 {
            lines.append(tr("1 workout from Apple Health is only on this phone. It will be deleted here. Apple Health keeps its own copy, but ATHLE only reads back the last 3 days."))
        } else if healthWorkouts > 1 {
            lines.append(tr("\(healthWorkouts) workouts from Apple Health are only on this phone. They will be deleted here. Apple Health keeps its own copies, but ATHLE only reads back the last 3 days."))
        }
        if toldWorkouts == 1 {
            lines.append(tr("1 workout you told ATHLE about is only on this phone. It will be deleted for good."))
        } else if toldWorkouts > 1 {
            lines.append(tr("\(toldWorkouts) workouts you told ATHLE about are only on this phone. They will be deleted for good."))
        }
        if hasEmergencyCard { lines.append(tr("Your emergency card is only on this phone and will be deleted.")) }
        if hasFirstName { lines.append(tr("Your first name is only on this phone too. You can type it in again.")) }
        return lines.joined(separator: "\n\n")
    }

    /// The delete button names a loss when there is one.
    var confirmTitle: String { onlyHere > 0 || hasEmergencyCard ? tr("Log out and delete these") : tr("Log out") }

    /// Me's row "Backed up online": never "All saved" while something can't be.
    static func backupLine(waiting: Int, onlyHere: Int) -> String {
        if waiting > 0 { return tr("\(waiting) waiting to upload") }
        if onlyHere > 0 { return tr("\(onlyHere) only on this phone") }
        return tr("All saved")
    }

    /// "Delete your account?", with the sign-in this athlete really uses.
    static func deleteAccountMessage(_ provider: Provider) -> String {
        switch provider {
        case .apple:
            tr("This permanently deletes your account, everything backed up on our server and everything on this phone, and removes ATHLE from your Apple ID's Sign in with Apple list. If you coach a team, the team is deleted too, for everyone in it. It can't be undone.")
        case .google:
            tr("This permanently deletes your account, everything backed up on our server and everything on this phone. If you coach a team, the team is deleted too, for everyone in it. It can't be undone.")
        }
    }

    /// Not signed in any more (a 401): the way back in that fits this account.
    static func signInAgain(_ provider: Provider) -> String {
        provider == .google ? tr("Log out, then sign in with Google again.") : tr("Log out, then sign in with Apple again.")
    }
}

#if canImport(SwiftData)
extension LogOutNotice {
    /// Counted at the moment the dialog opens.
    @MainActor
    init(athlete: Athlete) {
        let imported = athlete.sessions.filter { HealthWorkoutInbox.isImported($0) }
        let told = imported.filter { HealthWorkoutInbox.isTold($0) && $0.healthKitWorkoutId == nil }.count
        self.init(provider: Provider(accountKey: athlete.appleUserId), healthWorkouts: imported.count - told, toldWorkouts: told,
                  hasEmergencyCard: !EmergencyCard.load().isEmpty, hasFirstName: !(athlete.displayName ?? "").isEmpty)
    }
}
#endif
