import Foundation
import SwiftData

/// Signing in again on a phone that still holds the athlete's data, after the sign-in ended (`BackupProblem.needsSignIn`).
/// Nothing is wiped: what waited goes up under the same account. Another account gets nothing and changes nothing here.
@MainActor
public enum SignInAgain {
    public enum Outcome: Equatable, Sendable {
        /// The same account. `saved`: everything that waited is on the server now; else it goes on by itself.
        case resumed(saved: Bool)
        /// A different account signed in. This phone keeps its athlete; changing accounts means logging out first.
        case otherAccount
        /// The server knows no account for this sign-in: it was deleted, or it is another Apple or Google account. None was made.
        case noAccount
        case parentNeeded
        case offline
        case failed
    }

    /// `request` is the provider's sign-in WITHOUT a birth date (`signInWithApple(…, birthDate: nil)`): the server then only
    /// signs in to an account that exists and never makes a new one.
    public static func finish(athlete: Athlete, context: ModelContext, apiClient: APIClient,
                              tokenStore: any TokenStore = KeychainTokenStore(), now: Date = .now,
                              _ request: () async throws -> APIClient.AuthResponse) async -> Outcome {
        guard !athlete.isDeleted, athlete.modelContext != nil, !athlete.isGuest else { return .failed }
        let response: APIClient.AuthResponse
        do {
            response = try await request()
        } catch APIClient.APIError.http(status: 400, code: .some("missing_birth_date")) {
            return .noAccount
        } catch {
            switch BackupProblem(error) {
            case .parentNeeded: return .parentNeeded
            case .offline: return .offline
            default: return .failed
            }
        }
        // Logged out while the provider's window was open: nothing here belongs to this sign-in any more.
        let stillHere = !athlete.isDeleted && athlete.modelContext != nil
        guard stillHere, response.athlete.id.caseInsensitiveCompare(athlete.id) == .orderedSame,
              response.athlete.appleUserId == athlete.appleUserId else {
            // Not kept, so it doesn't stay in that account's list of devices either.
            try? await apiClient.signOutThisDevice(sessionToken: response.sessionToken)
            return stillHere ? .otherAccount : .failed
        }
        do { try tokenStore.save(response.sessionToken) } catch {
            try? await apiClient.signOutThisDevice(sessionToken: response.sessionToken)
            return .failed
        }
        BackupHealth.signedInAgain()
        if response.parentConsentApproved { ParentConsentStore.recordAccountApproval() }

        // Every upload names its workout, set, day or document: one that had arrived before is the same one, never a second.
        let queue = SyncQueue(apiClient: apiClient, tokenStore: tokenStore, modelContext: context)
        let sessions = await queue.drainPendingSessions()
        let checkIns = await queue.drainPendingCheckIns()
        let reached = await CloudSync.sync(athlete: athlete, context: context, apiClient: apiClient, tokenStore: tokenStore, now: now)
        return .resumed(saved: reached && CloudSync.leftOut.isEmpty && sessions.failed == 0 && checkIns.failed == 0)
    }
}
