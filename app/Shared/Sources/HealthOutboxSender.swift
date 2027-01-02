import Foundation

/// Sends what waits in `HealthOutbox`, oldest first, and stops at the first one that has to wait.
@MainActor
enum HealthOutboxSender {
    private static var sending = false

    static func add(kind: String, areas: [PainArea] = [], level: PainLevel? = nil, day: Date = .now) {
        // Without an account there is no team to tell; nothing is kept.
        guard !DemoData.isEnabled, (try? KeychainTokenStore().read()) != nil else { return }
        HealthOutbox.add(HealthNote(day: DayKey.of(day), kind: kind, areas: areas.map(\.rawValue), level: level?.rawValue))
        Task { await flush(apiClient: APIClient(baseURL: AppConfig.backendBaseURL)) }
    }

    static func flush(apiClient: APIClient) async {
        guard !DemoData.isEnabled, !sending else { return }
        sending = true
        defer { sending = false }
        for _ in 0..<50 {
            guard let note = HealthOutbox.waiting().first, let token = try? KeychainTokenStore().read() else { return }
            do {
                try await apiClient.postHealthNote(day: note.day, kind: note.kind, areas: note.areas, level: note.level, sessionToken: token)
                HealthOutbox.removeFirst(note)
            } catch let error as APIClient.APIError {
                guard case .http(let status, _) = error, HealthOutbox.answer(status: status) == .refused else {
                    BackupHealth.note(error, sentWith: token, tokenStore: KeychainTokenStore())
                    return
                }
                HealthOutbox.removeFirst(note)
            } catch {
                return
            }
        }
    }
}

/// The names of the athlete's teams and whether each sees pain, as last read from the server: the pain page says who
/// sees it also without internet. Under `teamsCache.` like the team's other copies on this phone.
enum TeamSharing {
    struct Team: Codable, Equatable {
        var name: String
        var shares: Bool
    }

    static let key = "teamsCache.sharing"

    /// nil: never read on this phone. Then the page says nothing about a team, because it doesn't know.
    static var teams: [Team]? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([Team].self, from: $0) }
    }

    static func save(_ joined: [APIClient.Teams.Joined]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(joined.map { Team(name: $0.name, shares: $0.shareHealth ?? false) }), forKey: key)
    }

    @MainActor static func refresh(apiClient: APIClient) async {
        guard !DemoData.isEnabled, let token = try? KeychainTokenStore().read(),
              let teams = try? await apiClient.teams(sessionToken: token) else { return }
        save(teams.member)
    }

    /// The line on the pain page: who sees this. No team, no line.
    static var painLine: String? {
        guard let teams, !teams.isEmpty else { return nil }
        let sharing = teams.filter(\.shares).map(\.name)
        guard !sharing.isEmpty else { return tr("Your team can't see this. Tell your coach yourself.") }
        return tr("\(sharing.joined(separator: ", ")) staff can see where it hurts and how much. Tell them yourself too.")
    }
}
