import SwiftData
import SwiftUI

/// Workouts a coach assigned, kept on this phone so Home can show today's
/// even offline (refreshed with every backup; not backed up itself).
enum CoachAssignments {
    static let cacheKey = "teamsCache.assignments"

    static var cached: [APIClient.Assignment] {
        get { UserDefaults.standard.data(forKey: cacheKey).flatMap { try? JSONDecoder().decode([APIClient.Assignment].self, from: $0) } ?? [] }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: cacheKey) }
    }

    static func today(calendar: Calendar = .current) -> [APIClient.Assignment] {
        let key = CampusReview.dayKey(.now, calendar: calendar)
        return cached.filter { $0.date == key }
    }

    @MainActor
    static func refresh(apiClient: APIClient) async {
        guard !DemoData.isEnabled, let token = try? KeychainTokenStore().read() else { return }
        let from = CampusReview.dayKey(.now, calendar: .current)
        if let assignments = try? await apiClient.myAssignments(from: from, sessionToken: token) {
            cached = assignments
        }
    }

    /// An assignment as a session the live workout screen can run.
    static func session(_ assignment: APIClient.Assignment, catalogue: Catalogue) -> GeneratedSession {
        let items = assignment.items.enumerated().map { index, item in
            let known = catalogue.item(item.itemSlug)
            let dose = Dose(kind: item.seconds != nil ? "time" : "reps", sets: item.sets, reps: item.reps, seconds: item.seconds)
            return GeneratedPlannedItem(
                itemSlug: item.itemSlug, order: index, dose: dose, restSec: known?.restSeconds ?? 60,
                rationale: "Assigned by your coach.", quality: known?.qualities.max { $0.value < $1.value }?.key ?? ""
            )
        }
        return GeneratedSession(date: .now, title: assignment.title, focusQualities: [],
                                estimatedMinutes: max(10, items.reduce(0) { $0 + $1.dose.sets * 2 }), items: items)
    }
}

/// Pain and training pauses, sent to the server — which keeps them only
/// while the athlete shares health with a team (My team → Share health).
/// Offline, a note waits with its day and goes out once there is a connection (`HealthOutboxSender`, in order, at most
/// a week; XS01). Signed out or in demo mode nothing is kept.
enum HealthShare {
    @MainActor
    static func send(kind: String, areas: [PainArea] = [], level: PainLevel? = nil, day: Date = .now) {
        HealthOutboxSender.add(kind: kind, areas: areas, level: level, day: day)
    }
}

/// Coach announcements, kept on this phone so Home can show them offline.
enum TeamAnnouncements {
    static let cacheKey = "teamsCache.announcements"
    static let seenKey = "teamsCache.announcementsSeen"

    static var cached: [APIClient.Announcement] {
        get { UserDefaults.standard.data(forKey: cacheKey).flatMap { try? JSONDecoder().decode([APIClient.Announcement].self, from: $0) } ?? [] }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: cacheKey) }
    }

    /// The newest one from the last three days the athlete hasn't closed.
    static var current: APIClient.Announcement? {
        let seen = Set(UserDefaults.standard.stringArray(forKey: seenKey) ?? [])
        let cutoff = Date.now.addingTimeInterval(-3 * 86_400)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return cached.first { announcement in
            guard !seen.contains(announcement.id) else { return false }
            guard let date = formatter.date(from: announcement.createdAt) else { return true }
            return date >= cutoff
        }
    }

    static func markSeen(_ id: String) {
        let seen = (UserDefaults.standard.stringArray(forKey: seenKey) ?? []) + [id]
        UserDefaults.standard.set(Array(seen.suffix(50)), forKey: seenKey)
    }

    @MainActor
    static func refresh(apiClient: APIClient) async {
        guard !DemoData.isEnabled, let token = try? KeychainTokenStore().read() else { return }
        if let announcements = try? await apiClient.myAnnouncements(sessionToken: token) {
            // A coach's private shout-out shows the same way, marked as just for you.
            let shoutouts = ((try? await apiClient.myShoutouts(sessionToken: token)) ?? [])
                .map { APIClient.Announcement(id: "s-" + $0.id, teamId: "", teamName: ($0.teamName.map { $0 + " · " } ?? "") + "Just for you", text: $0.text, createdAt: $0.createdAt) }
            cached = (shoutouts + announcements).sorted { $0.createdAt > $1.createdAt }
        }
    }
}

// MARK: - Athlete: my team

/// A team code and name that wait for a parent's yes (under 16 in the EU, F255): kept on this phone, so the athlete
/// doesn't type them again. Not backed up, nothing else reads it.
enum PendingTeamJoin {
    struct Entry: Codable, Equatable {
        var code: String
        var name: String
        var teamName: String?
    }

    static let key = "teamsCache.pendingJoin"

    static var current: Entry? {
        get { UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Entry.self, from: $0) } }
        set {
            if let newValue { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key) }
            else { UserDefaults.standard.removeObject(forKey: key) }
        }
    }
}

/// "Apple" and "Google" for someone who has no account yet: teams need one (N023, F255). Signs this phone's athlete in
/// the same way Me → Account does, then tells the page.
struct TeamSignInCard: View {
    let athlete: Athlete
    var onSignedIn: () -> Void
    @Environment(\.modelContext) private var modelContext
    @State private var linking = false
    @State private var message: String?

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let message {
                Text(message).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.danger)
            }
            if linking {
                ProgressView().frame(maxWidth: .infinity, minHeight: 56)
            } else {
                AppleSignInButton(
                    onSuccess: { identityToken, rawNonce, authorizationCode in
                        let client = apiClient
                        let birth = athlete.birthDate
                        let id = athlete.id
                        link {
                            try await client.signInWithApple(identityToken: identityToken, rawNonce: rawNonce, birthDate: birth,
                                                             authorizationCode: authorizationCode, athleteId: id)
                        }
                    },
                    onFailure: { _ in message = "Sign in didn't finish — try again." }
                )
                .frame(height: 56)
                .clipShape(Capsule())
                if GoogleSignIn.isAvailable {
                    GoogleSignInButton { signInWithGoogle() }
                }
            }
        }
    }

    private func signInWithGoogle() {
        message = nil
        let client = apiClient
        let birth = athlete.birthDate
        let id = athlete.id
        Task {
            do {
                let google = try await GoogleSignIn().signIn()
                link {
                    try await client.signInWithGoogle(idToken: google.idToken, rawNonce: google.rawNonce, birthDate: birth, athleteId: id)
                }
            } catch GoogleSignInFailure.cancelled {
            } catch {
                message = "Sign in didn't finish — try again."
            }
        }
    }

    private func link(_ request: @escaping @Sendable () async throws -> APIClient.AuthResponse) {
        linking = true
        message = nil
        let context = modelContext
        let client = apiClient
        Task {
            do {
                let response = try await request()
                try? KeychainTokenStore().save(response.sessionToken)
                athlete.id = response.athlete.id
                athlete.appleUserId = response.athlete.appleUserId
                try? context.save()
                await CloudSync.sync(athlete: athlete, context: context, apiClient: client)
                await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: client, full: true)
                linking = false
                onSignedIn()
            } catch {
                linking = false
                message = "Couldn't sign in — check your connection and try again."
            }
        }
    }
}

/// My team. Without a team: three small pages — the code, the name with a picture of what the coach sees, "You're in".
/// With a team: the team's page (F241, F254, F255, F256).
struct MyTeamView: View {
    /// From a team link or QR code: already filled in.
    var initialCode: String? = nil
    @Environment(\.dismiss) private var dismiss
    @Query private var athletes: [Athlete]
    @State private var teams: APIClient.Teams?
    @State private var code = ""
    @State private var nickname = ""
    @State private var step = JoinStep.code
    @State private var teamName: String?
    @State private var working = false
    /// What went wrong with the last thing the athlete did (joining, leaving, reporting).
    @State private var message: String?
    /// A report went out.
    @State private var thanks: String?
    /// Only "can't reach the server" while reading the teams; gone when they load (B190).
    @State private var loadError: String?
    @State private var signedOut = false
    @State private var teamToLeave: APIClient.Teams.Joined?
    @State private var joiningAnother = false
    @State private var showsTrainerForm = false
    @State private var trainerCode = ""
    @State private var trainerTeam: APIClient.Teams.Staffed?
    @State private var joinedName: String?
    /// Joining shares daily data with an adult: the athlete agrees to exactly what, first.
    @State private var agreed = false
    /// Under 16 in the EU: joining waits for a parent's OK.
    var consent = ParentConsentGate()

    enum JoinStep { case code, details, done }

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    private var members: [APIClient.Teams.Joined] { teams?.member ?? [] }
    private var showsTeamPage: Bool { !members.isEmpty && !joiningAnother && step != .done }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    header
                    if let loadError {
                        Text(loadError).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.danger)
                    }
                    if let message {
                        Text(message).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.danger)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let thanks {
                        Text(thanks).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    // An athletic trainer's health board comes first, also for someone who is in no team as an athlete.
                    if showsTeamPage || step == .code {
                        ForEach(teams?.trainer ?? []) { team in
                            Button { trainerTeam = team } label: {
                                ListRow(systemImage: "cross.case.fill", color: AppTheme.danger, title: team.name, detail: "You're the athletic trainer")
                                    .cardStyle(padding: Layout.tile)
                            }
                            .buttonStyle(.pressable)
                        }
                    }
                    if showsTeamPage {
                        ForEach(members) { team in teamSection(team, showsName: members.count > 1) }
                        bottomLinks
                    } else {
                        switch step {
                        case .code: codePage; trainerLink
                        case .details: detailsPage
                        case .done: donePage
                        }
                    }
                    if showsTrainerForm, showsTeamPage || step == .code { trainerForm }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .liveReload { await load() }
            .onAppear { start() }
            .sheet(item: $trainerTeam) { team in
                TrainerHealthView(teamID: team.id, teamName: team.name)
            }
            .confirmationDialog("Leave this team?", isPresented: Binding(
                get: { teamToLeave != nil }, set: { if !$0 { teamToLeave = nil } }
            ), titleVisibility: .visible) {
                Button("Leave", role: .destructive) {
                    if let team = teamToLeave { Task { await leave(team) } }
                    teamToLeave = nil
                }
                Button("Cancel", role: .cancel) { teamToLeave = nil }
            } message: {
                Text("Your coach stops seeing your readiness and training.")
            }
        }
        .appScreen()
    }

    // MARK: Pages

    @ViewBuilder private var header: some View {
        if showsTeamPage {
            if let only = members.first, members.count == 1 {
                ScreenTitle(only.name, subtitle: tr("You're \(only.nickname) here."))
                    .padding(.bottom, Space.s)
            } else {
                ScreenTitle("My teams").padding(.bottom, Space.s)
            }
        } else {
            switch step {
            case .code: ScreenTitle("What's your team code?", subtitle: "Your coach gives it to you. It's 6 letters and numbers.")
                    .padding(.bottom, Space.s)
            case .details: ScreenTitle(teamName.map { tr("Join \($0)") } ?? tr("Join this team"))
                    .padding(.bottom, Space.s)
            case .done: ScreenTitle("You're in.").padding(.bottom, Space.s)
            }
        }
    }

    /// Page 1: one big code field, the scan button is in it.
    private var codePage: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            CodeField(placeholder: "Team code, like K7MP3Q", text: $code)
            Button(working ? "Looking…" : "Next") { Task { await next() } }
                .buttonStyle(.primary)
                .disabled(working || code.trimmingCharacters(in: .whitespaces).count < 6)
        }
    }

    /// Page 2: the team's name, what to call the athlete, a sample of the coach's row.
    private var detailsPage: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("What should your coach call you?")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
            TextField("Name your coach will see", text: $nickname)
                .font(.title3)
                .fieldSurface()
            Text("Your coach sees only the name you type here.")
                .font(.footnote).foregroundStyle(AppTheme.secondaryText)
            coachSees(joining: true)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Example").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                Text(tr("\(sampleName) · Ready · 3 workouts, 140 min"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                Text("Last 14 days: 9 check-ins, 7 ready, 2 steady")
                    .font(.footnote).foregroundStyle(AppTheme.secondaryText)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(Layout.tile)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: AppTheme.controlCornerRadius))
            if consent.isNeeded {
                Text("You're under 16, so a parent has to say yes first. We'll keep the code.")
                    .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                ParentConsentCard()
            } else if signedOut, let athlete = athletes.first {
                Text("Teams need an account.")
                    .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
                TeamSignInCard(athlete: athlete) {
                    signedOut = false
                    Task { await load() }
                }
            } else {
                Toggle("I'm OK with that", isOn: $agreed)
                    .font(.subheadline.weight(.medium))
                    .tint(AppTheme.accent)
                Button(working ? "Joining…" : "Join") { Task { await join() } }
                    .buttonStyle(.primary)
                    .disabled(working || !agreed || nickname.trimmingCharacters(in: .whitespaces).count < 2)
            }
            Button("Not this team") {
                PendingTeamJoin.current = nil
                reset()
            }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: 44)
        }
        .onAppear { savePending() }
        .onChange(of: nickname) { savePending() }
    }

    /// Everything the coach gets, always the whole list (canon 3.6: every fact stays).
    private func coachSees(joining: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            if joining {
                Text("Your coach sees:").font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
            }
            ForEach(["Your team name, not your real name",
                     "Every day, for the last 14 days: if you checked in, and if you're ready, steady or should go easy",
                     "This week: how many workouts and minutes"], id: \.self) { line in
                Label(line, systemImage: "eye")
                    .font(.footnote).foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Never what you write. Never your page What ATHLE knows about you.")
                .font(.footnote).foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if joining {
                Text("Pain only if you turn it on later.")
                    .font(.footnote).foregroundStyle(AppTheme.secondaryText)
            }
            Text("Leave any time.")
                .font(.footnote).foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sampleName: String { nickname.trimmingCharacters(in: .whitespaces).count >= 2 ? nickname : "Maya" }

    /// Page 3: confirmed, and the one switch for pain — off.
    private var donePage: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Workouts and messages from your coach show up on Home.")
                .font(.body).foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let team = members.first(where: { $0.name == joinedName }) ?? members.last {
                ShareHealthToggle(team: team)
            }
            Button("Done") {
                // Notifications are asked only now, after the athlete has seen what joining does.
                Task { await PushSettings.enable() }
                reset()
            }
            .buttonStyle(.primary)
        }
    }

    /// One team: what the coach sees, the pain switch, what the coach sent.
    private func teamSection(_ team: APIClient.Teams.Joined, showsName: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .center) {
                if showsName {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(team.name).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                        Text(tr("You're \(team.nickname) here.")).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                    }
                }
                Spacer(minLength: 0)
                teamMenu(team)
            }
            FoldGroup("What your coach sees") { coachSees(joining: false) }
            .cardStyle(padding: Layout.tile)
            ShareHealthToggle(team: team)
            fromCoach(team)
        }
    }

    @ViewBuilder private func fromCoach(_ team: APIClient.Teams.Joined) -> some View {
        let workouts = CoachAssignments.cached.filter { $0.teamId == team.id && $0.date >= DayKey.of(.now) }.sorted { $0.date < $1.date }.prefix(3)
        let notes = TeamAnnouncements.cached.filter { $0.teamId == team.id }.prefix(3)
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("From your coach").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
            if workouts.isEmpty && notes.isEmpty {
                Text("Nothing from your coach yet.").font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            ForEach(Array(workouts), id: \.id) { workout in
                Text(verbatim: "\(Self.weekday(workout.date)) · \(workout.title) · \(Self.exercises(workout.items.count))")
                    .font(.subheadline).foregroundStyle(AppTheme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ForEach(Array(notes), id: \.id) { note in
                Text(note.text).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle(padding: Layout.tile)
    }

    private static func weekday(_ key: String) -> String {
        let reader = DateFormatter()
        reader.calendar = Calendar(identifier: .gregorian)
        reader.locale = Locale(identifier: "en_US_POSIX")
        reader.dateFormat = "yyyy-MM-dd"
        guard let date = reader.date(from: key) else { return key }
        let writer = DateFormatter()
        writer.setLocalizedDateFormatFromTemplate("EEE")
        return writer.string(from: date)
    }

    private static func exercises(_ n: Int) -> String {
        n == 1 ? tr("1 exercise") : tr("\(n) exercises")
    }

    @ViewBuilder private func teamMenu(_ team: APIClient.Teams.Joined) -> some View {
        #if os(iOS)
        Menu {
            Button("Report this team") { Task { await report(team) } }
            Button("Leave this team", role: .destructive) { teamToLeave = team }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("More")
        #else
        EmptyView()
        #endif
    }

    private var bottomLinks: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button("Join another team") { startAnother() }
                .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: 44)
            trainerLink
        }
    }

    private var trainerLink: some View {
        Button("I'm the athletic trainer") { showsTrainerForm.toggle() }
            .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            .frame(minHeight: 44)
    }

    private var trainerForm: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Athletic trainer").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
            Text("The person who looks after injuries. Enter the trainer code the coach gave you. You'll see the pain reports and training pauses athletes choose to share.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            CodeField(placeholder: "Trainer code", text: $trainerCode)
            if consent.isNeeded {
                ParentConsentCard()
            } else if signedOut, let athlete = athletes.first {
                Text("Teams need an account.")
                    .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.ink)
                TeamSignInCard(athlete: athlete) {
                    signedOut = false
                    Task { await load() }
                }
            } else {
                Button("Join as athletic trainer") { Task { await joinAsTrainer() } }
                    .buttonStyle(.secondary)
                    .disabled(working || trainerCode.count < 6)
            }
        }
        .cardStyle()
    }

    // MARK: Actions

    /// A link or QR code brings the code: page 1 is skipped. A code that waited for a parent's yes comes back by itself.
    private func start() {
        if let initialCode, code.isEmpty {
            code = initialCode
            // Someone who is in a team already gets the new team's page, not the old one's.
            joiningAnother = true
            Task { await next() }
        } else if code.isEmpty, let pending = PendingTeamJoin.current {
            code = pending.code
            nickname = pending.name
            teamName = pending.teamName
            joiningAnother = true
            step = .details
        }
    }

    private func savePending() {
        guard consent.isNeeded, code.count >= 6 else { return }
        PendingTeamJoin.current = PendingTeamJoin.Entry(code: code.trimmingCharacters(in: .whitespaces).uppercased(),
                                                       name: nickname, teamName: teamName)
    }

    private func reset() {
        step = .code
        code = ""
        nickname = ""
        teamName = nil
        agreed = false
        joiningAnother = false
        message = nil
        joinedName = nil
    }

    private func startAnother() {
        reset()
        joiningAnother = true
    }

    /// Page 1 → 2: ask the server whose code this is. Works signed out too.
    private func next() async {
        let entered = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard entered.count >= 6 else { return }
        working = true
        message = nil
        if DemoTeams.isOn {
            teamName = "Varsity Soccer"
            step = .details
            working = false
            return
        }
        do {
            let info = try await apiClient.lookUpCode(entered)
            guard info.kind == "team" else {
                message = Self.joinMessage(for: APIClient.APIError.http(status: 404, code: "no_such_team"))
                working = false
                return
            }
            code = entered
            teamName = info.name
            step = .details
        } catch {
            message = Self.joinMessage(for: error)
        }
        working = false
    }

    private func join() async {
        guard let token = try? KeychainTokenStore().read() else {
            signedOut = true
            return
        }
        working = true
        do {
            try await apiClient.joinTeam(code: code.trimmingCharacters(in: .whitespaces).uppercased(), nickname: nickname, sessionToken: token)
            PendingTeamJoin.current = nil
            message = nil
            joinedName = teamName
            step = .done
            await load()
            await CoachAssignments.refresh(apiClient: apiClient)
        } catch {
            message = Self.joinMessage(for: error)
        }
        working = false
    }

    private func joinAsTrainer() async {
        guard let token = try? KeychainTokenStore().read() else {
            signedOut = true
            return
        }
        working = true
        do {
            try await apiClient.joinAsTrainer(code: trainerCode.uppercased(), sessionToken: token)
            Task { await PushSettings.enable() }
            trainerCode = ""
            showsTrainerForm = false
            message = nil
            await load()
        } catch {
            message = Self.joinMessage(for: error)
        }
        working = false
    }

    /// A report says thanks only when it was sent (B183).
    private func report(_ team: APIClient.Teams.Joined) async {
        thanks = nil
        do {
            try await apiClient.report(kind: "team", target: team.id, sessionToken: try? KeychainTokenStore().read())
            message = nil
            thanks = tr("Thanks — we'll look at \(team.name) within 24 hours. You can also leave the team.")
        } catch {
            message = "Couldn't send the report — check your connection and try again."
        }
    }

    /// Leaving closes the question only when the server did it (B183): otherwise the coach still sees the athlete.
    private func leave(_ team: APIClient.Teams.Joined) async {
        thanks = nil
        guard let token = try? KeychainTokenStore().read() else {
            message = "You're signed out on this phone, so the team couldn't be left. Sign in and try again."
            return
        }
        do {
            try await apiClient.leaveTeam(id: team.id, sessionToken: token)
            message = nil
            await load()
            // The team's workouts leave Home with it.
            await CoachAssignments.refresh(apiClient: apiClient)
        } catch {
            message = "Couldn't leave the team — check your connection and try again. Until then your coach still sees you."
        }
    }

    private func load() async {
        if DemoTeams.isOn { teams = DemoTeams.joined; return }
        guard let token = try? KeychainTokenStore().read() else {
            signedOut = true
            if step == .code, members.isEmpty { loadError = nil }
            return
        }
        signedOut = false
        do {
            let fresh = try await apiClient.teams(sessionToken: token)
            teams = fresh
            loadError = nil
            TeamSharing.save(fresh.member)
            PushSettings.noteTeams(fresh)
        } catch {
            if teams == nil { loadError = "Couldn't reach the server — check your connection." }
        }
    }

    /// What went wrong, and what to do about it.
    static func joinMessage(for error: Error) -> String {
        guard case APIClient.APIError.http(let status, let code) = error else {
            return "Couldn't reach the server — check your connection and try again."
        }
        switch (status, code) {
        case (_, "no_such_team"?): return "No team has that code. Check it with your coach — it's 6 letters and numbers."
        case (_, "invalid_code"?): return "A team code is 6 letters and numbers, like QA5P5Y."
        case (_, "invalid_nickname"?): return "Use 2–20 letters or numbers for your name on the team."
        case (_, "team_full"?): return "That team is full (80 athletes). Ask your coach."
        case (_, "you_coach_this_team"?): return "You're this team's coach on this account. Update the app to also join it as an athlete."
        case (401, _): return "You're signed out on this phone. Log out and sign in again, then join."
        default: return tr("Something went wrong on our side (error \(status)). Try again in a minute.")
        }
    }
}

// MARK: - Coach mode

/// For coaches: make a team, share its code, see the team's readiness and
/// assign workouts.
struct CoachView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var teams: APIClient.Teams?
    @State private var newTeamName = ""
    @State private var working = false
    @State private var message: String?
    /// "Couldn't reach the server" while reading the teams: gone as soon as they load (B190).
    @State private var loadError: String?
    @State private var justMade = false
    @State private var openTeam: APIClient.Teams.Coached?

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle(teams?.coaching.isEmpty == false ? "Your teams" : "Name your team",
                                subtitle: teams?.coaching.isEmpty == false ? nil : "Then invite your athletes. You see who checked in and how they are, and you can send workouts.")
                        .padding(.bottom, Space.s)
                    if let loadError {
                        Text(loadError).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.danger)
                    }
                    if let message {
                        Text(message).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.danger)
                    }
                    ForEach(teams?.coaching ?? []) { team in
                        Button { openTeam = team } label: {
                            HStack(spacing: Space.s) {
                                Image(systemName: "sportscourt")
                                    .font(.system(size: 17, weight: .regular))
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .frame(width: 28)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: Space.xxs) {
                                    Text(team.name).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                                    Text(tr("\(countedNoun(team.memberCount, "athlete")) · code \(team.code)")).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                            }
                            .cardStyle(padding: Layout.tile)
                        }
                        .buttonStyle(.pressable)
                    }
                    if !(teams?.coaching ?? []).isEmpty || !(teams?.trainer ?? []).isEmpty {
                        CoachDashboardCard()
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text("New team").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
                        TextField("Team name, e.g. Varsity Soccer", text: $newTeamName)
                            .font(.title3)
                            .fieldSurface()
                        Button(working ? "Creating…" : "Create team") {
                            Task {
                                guard let token = try? KeychainTokenStore().read() else { return }
                                working = true
                                do {
                                    let before = Set((teams?.coaching ?? []).map(\.id))
                                    let name = newTeamName.trimmingCharacters(in: .whitespaces)
                                    try await apiClient.createTeam(name: name, sessionToken: token)
                                    newTeamName = ""
                                    message = nil
                                    Task { await PushSettings.enable() }
                                    await load()
                                    // The new team opens by itself, and its invite with it.
                                    if let made = teams?.coaching.first(where: { !before.contains($0.id) }) {
                                        justMade = true
                                        openTeam = made
                                    }
                                } catch {
                                    message = "Couldn't create the team — check your connection."
                                }
                                working = false
                            }
                        }
                        .buttonStyle(.primary)
                        .disabled(working || newTeamName.trimmingCharacters(in: .whitespaces).count < 2)
                    }
                    .cardStyle()
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .liveReload { await load() }
            .sheet(item: $openTeam, onDismiss: { justMade = false; Task { await load() } }) { team in
                TeamBoardView(team: team, opensInvite: justMade)
            }
        }
        .appScreen()
    }

    private func load() async {
        if DemoTeams.isOn { teams = DemoTeams.teams; return }
        guard let token = try? KeychainTokenStore().read() else {
            message = "Sign in to use coach mode."
            return
        }
        do {
            let fresh = try await apiClient.teams(sessionToken: token)
            teams = fresh
            loadError = nil
            PushSettings.noteTeams(fresh)
        } catch {
            if teams == nil { loadError = "Couldn't reach the server — check your connection." }
        }
    }
}

/// One team, for the coach: readiness today, training this week, workouts sent.
struct TeamBoardView: View {
    let team: APIClient.Teams.Coached
    /// A team just made: its invite opens by itself once, when the board is empty (F260).
    var opensInvite = false

    @Environment(\.dismiss) private var dismiss
    @State private var board: APIClient.TeamReadiness?
    @State private var assignments: [APIClient.Assignment] = []
    @State private var assigning = false
    @State private var confirmDelete = false
    @State private var failed = false
    @State private var inviting = false
    @State private var showingPaywall = false
    @State private var announcements: [APIClient.Announcement] = []
    @State private var newAnnouncement = ""
    @State private var posting = false
    @State private var trainerCode: String?
    @State private var noteFor: NoteTarget?
    @State private var sideline = false
    @State private var messaging = false
    @State private var showsTrainer = false
    @State private var showsDashboard = false
    @State private var openMember: String?
    @State private var autoInvited = false
    @Environment(\.workoutContext) private var context
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isWide: Bool { sizeClass == .regular }
    #else
    private let isWide = false
    #endif

    struct NoteTarget: Identifiable {
        let memberId: String
        let nickname: String
        var id: String { memberId }
        init(_ memberId: String, _ nickname: String) { self.memberId = memberId; self.nickname = nickname }
    }

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.section) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        ScreenTitle(team.name, subtitle: summaryLine)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .overlay(alignment: .topTrailing) { teamMenu }
                            .padding(.bottom, Space.s)
                        if failed {
                            Text("Couldn't load the team — check your connection.")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.danger)
                        }
                    }
                    if let members = board?.members, !members.isEmpty {
                        readinessSection(members)
                        actionButtons
                        if !assignments.isEmpty { assignmentsSection }
                    } else if board != nil {
                        invitePage
                    } else if !failed {
                        ProgressView().frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .liveReload { await load() }
            .proFeature(isPresented: $showingPaywall, athlete: context?.athlete, feature: .coachWorkouts)
            .sheet(isPresented: $inviting) {
                CodeShareSheet(title: "Invite athletes", subtitle: "They scan the QR code, open the link, or enter the code in Me → My team.",
                               link: .team(team.code), message: tr("Join our team “\(team.name)” in ATHLE"))
            }
            .sheet(isPresented: $assigning, onDismiss: { Task { await load() } }) {
                AssignWorkoutSheet(teamID: team.id)
            }
            .sheet(isPresented: $messaging, onDismiss: { Task { await load() } }) {
                VStack(spacing: 0) {
                    SheetTopBar(onLeading: { messaging = false })
                    ScrollView {
                        announcementsSection
                            .padding(.horizontal, Layout.page)
                            .padding(.top, Layout.titleTop)
                            .padding(.bottom, Space.xl)
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .appScreen()
            }
            .sheet(isPresented: $showsTrainer) {
                VStack(spacing: 0) {
                    SheetTopBar(onLeading: { showsTrainer = false })
                    ScrollView {
                        trainerSection
                            .padding(.horizontal, Layout.page)
                            .padding(.top, Layout.titleTop)
                            .padding(.bottom, Space.xl)
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .appScreen()
            }
            .sheet(isPresented: $showsDashboard) {
                VStack(spacing: 0) {
                    SheetTopBar(onLeading: { showsDashboard = false })
                    ScrollView {
                        CoachDashboardCard()
                            .padding(.horizontal, Layout.page)
                            .padding(.top, Layout.titleTop)
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .appScreen()
            }
            .sheet(item: $noteFor) { target in
                ShoutoutSheet(teamID: team.id, memberId: target.memberId, nickname: target.nickname, athlete: context?.athlete)
            }
            #if os(iOS) && !APP_EXTENSION
            .fullScreenCover(isPresented: $sideline, onDismiss: { Task { await load() } }) {
                SidelineView(team: team)
            }
            #endif
            .confirmationDialog("Delete \(team.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete team", role: .destructive) {
                    Task {
                        if let token = try? KeychainTokenStore().read() { try? await apiClient.deleteOrLeaveTeam(id: team.id, sessionToken: token) }
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Athletes are removed from it and its workouts disappear. Their own data stays theirs.")
            }
        }
        .appScreen()
    }

    /// "5 checked in · 1 to look at": who needs the coach first is told before the list.
    private var summaryLine: String? {
        guard let members = board?.members, !members.isEmpty else { return nil }
        let checked = members.filter(\.checkedInToday).count
        let look = members.filter { BoardBand.needsALook($0) }.count
        return look == 0 ? tr("\(checked) checked in") : tr("\(checked) checked in · \(look) to look at")
    }

    @ViewBuilder private var teamMenu: some View {
        #if os(iOS)
        Menu {
            Button("Invite athletes") { inviting = true }
            Button("Athletic trainer code") { showsTrainer = true }
            #if !APP_EXTENSION
            if !isWide { Button("Sideline mode") { sideline = true } }
            #endif
            Button("On a computer") { showsDashboard = true }
            Button("Delete this team", role: .destructive) { confirmDelete = true }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("More")
        #else
        EmptyView()
        #endif
    }

    /// An empty team shows only its invite.
    private var invitePage: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Invite your athletes").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
            Text(tr("Code \(team.code) — give it to your athletes to join."))
                .font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            Button { inviting = true } label: { Label("Send the link", systemImage: "qrcode") }
                .buttonStyle(.primary)
        }
        .cardStyle()
    }

    private var actionButtons: some View {
        HStack(spacing: Space.s) {
            Button { messaging = true } label: { Label("Message", systemImage: "text.bubble") }
                .buttonStyle(.secondary)
            // The readiness board is free for coaches; sending workouts is Pro.
            Button { if ProAccess.isPro { assigning = true } else { showingPaywall = true } } label: {
                Label("Workout", systemImage: "paperplane.fill")
            }
            .buttonStyle(.primary)
        }
    }

    private func readinessSection(_ members: [APIClient.TeamReadiness.Member]) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            #if os(iOS) && !APP_EXTENSION
            if isWide {
                Button { sideline = true } label: {
                    Label("Sideline mode — full screen, refreshes itself", systemImage: "rectangle.grid.2x2.fill")
                }
                .buttonStyle(.secondary)
            }
            #endif
            if isWide {
                ReadinessGrid(members: members)
            } else {
                let ordered = BoardBand.sorted(members)
                VStack(spacing: 0) {
                    ForEach(Array(ordered.enumerated()), id: \.offset) { index, member in
                        memberRow(member)
                        if index < ordered.count - 1 { Divider().overlay(AppTheme.hairline) }
                    }
                }
                .cardStyle(padding: Layout.tile)
            }
        }
    }

    /// One line per athlete; a tap opens the 14 days, the week and a note.
    private func memberRow(_ member: APIClient.TeamReadiness.Member) -> some View {
        let id = member.memberId ?? member.nickname
        let open = openMember == id
        let paused = member.health?.paused == true
        return VStack(alignment: .leading, spacing: Space.xs) {
            Button { openMember = open ? nil : id } label: {
                HStack(spacing: Space.s) {
                    Circle().fill(paused ? AppTheme.danger : color(member.checkedInToday ? member.readiness : nil)).frame(width: 14, height: 14)
                    Text(member.nickname).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                    Spacer(minLength: Space.xs)
                    Text(paused ? "Paused" : (member.checkedInToday ? label(member.readiness) : "Not checked in yet"))
                        .font(.subheadline)
                        .foregroundStyle(member.checkedInToday || paused ? AppTheme.ink : AppTheme.secondaryText)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            // Pain and a pause are never behind a tap.
            if let health = member.health, health.paused || health.pain != nil {
                HealthLine(health: health).padding(.leading, 14 + Space.s)
            }
            if open {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(tr("\(member.sessionsThisWeek) workouts · \(member.minutesThisWeek) min · \(member.checkInsThisWeek) check-ins this week"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    if let trend = member.trend {
                        TrendDots(trend: trend, color: color)
                    }
                    if let missed = member.missedThisWeek, missed > 0 {
                        Text((missed == 1 ? tr("\(missed) check-in missed this week") : tr("\(missed) check-ins missed this week")))
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    if let memberId = member.memberId {
                        Button("Send a note") { noteFor = NoteTarget(memberId, member.nickname) }
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .frame(minHeight: 44)
                    }
                }
                .padding(.leading, 14 + Space.s)
            }
        }
    }

    private var assignmentsSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Workouts you sent", subtitle: "They show on each athlete's Home screen on that day, ready to start.")
            ForEach(assignments) { assignment in
                HStack(spacing: Space.s) {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(assignment.title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                        Text(tr("\(assignment.date) · \(assignment.items.count) exercises")).font(.caption).foregroundStyle(AppTheme.secondaryText)
                    }
                    Spacer()
                    Button {
                        Task {
                            if let token = try? KeychainTokenStore().read() {
                                try? await apiClient.deleteAssignment(teamID: team.id, id: assignment.id, sessionToken: token)
                            }
                            await load()
                        }
                    } label: {
                        Image(systemName: "trash").foregroundStyle(AppTheme.secondaryText).frame(width: 44, height: 44)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(tr("Delete \(assignment.title)"))
                }
                .cardStyle(padding: Layout.tile)
            }
        }
    }

    private func color(_ band: String?) -> Color {
        switch band {
        case "GREEN": AppTheme.green
        case "AMBER": AppTheme.amber
        case "RED": AppTheme.danger
        default: AppTheme.fill
        }
    }

    private func label(_ band: String?) -> String {
        switch band {
        case "GREEN": "Ready"
        case "AMBER": "Steady"
        case "RED": "Go easy"
        default: "Checked in"
        }
    }

    /// One-way messages to the team: they show on every athlete's Home.
    private var announcementsSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Announcements", subtitle: "One-way: the team reads them on Home. No replies.")
            HStack(spacing: Space.s) {
                TextField("e.g. Practice moves to 5 pm tomorrow", text: $newAnnouncement, axis: .vertical)
                    .lineLimit(1...3)
                    .fieldSurface()
                Button(posting ? "…" : "Send") { Task { await postAnnouncement() } }
                    .buttonStyle(.secondaryCompact)
                    .disabled(posting || newAnnouncement.trimmingCharacters(in: .whitespaces).count < 2 || newAnnouncement.count > 300)
            }
            ForEach(announcements) { announcement in
                HStack(alignment: .top, spacing: Space.s) {
                    Text(announcement.text)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button {
                        Task {
                            if let token = try? KeychainTokenStore().read() {
                                try? await apiClient.deleteAnnouncement(teamID: team.id, id: announcement.id, sessionToken: token)
                            }
                            await load()
                        }
                    } label: {
                        Image(systemName: "trash").foregroundStyle(AppTheme.secondaryText).frame(width: 44, height: 44)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Delete the announcement")
                }
                .cardStyle(padding: Layout.tile)
            }
        }
    }

    /// The athletic trainer's code: they see shared pain reports and training pauses only.
    private var trainerSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Athletic trainer", subtitle: "With this code a trainer sees the pain reports and training pauses athletes choose to share. Nothing else.")
            if let trainerCode {
                Text(trainerCode)
                    .scaledFont(size: 30, weight: .light, design: .monospaced, relativeTo: .largeTitle)
                    .foregroundStyle(AppTheme.ink)
                    #if os(iOS)
                    .textSelection(.enabled)
                    #endif
                Text("They enter it in Me → My team → I'm the athletic trainer.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                Button("Switch it off and remove trainers", role: .destructive) {
                    Task {
                        if let token = try? KeychainTokenStore().read() {
                            try? await apiClient.deleteTrainerCode(teamID: team.id, sessionToken: token)
                            self.trainerCode = nil
                        }
                    }
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.danger)
                .frame(minHeight: 44)
            } else {
                Button("Make a trainer code") {
                    Task {
                        if let token = try? KeychainTokenStore().read() {
                            trainerCode = try? await apiClient.makeTrainerCode(teamID: team.id, sessionToken: token)
                        }
                    }
                }
                .buttonStyle(.secondary)
            }
        }
    }

    private func postAnnouncement() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        posting = true
        do {
            try await apiClient.postAnnouncement(teamID: team.id, text: newAnnouncement, sessionToken: token)
            newAnnouncement = ""
            await load()
        } catch APIClient.APIError.http(status: 400, _) {
            failed = true
        } catch {
            failed = true
        }
        posting = false
    }

    private func load() async {
        if DemoTeams.isOn { board = DemoTeams.board; return }
        guard let token = try? KeychainTokenStore().read() else { return }
        if trainerCode == nil { trainerCode = team.trainerCode }
        let calendar = Calendar.current
        let today = CampusReview.dayKey(.now, calendar: calendar)
        let weekStart = CampusLog.weekKey(.now, calendar: calendar)
        do {
            board = try await apiClient.teamReadiness(teamID: team.id, today: today, weekStart: weekStart, sessionToken: token)
            assignments = try await apiClient.teamAssignments(teamID: team.id, from: today, sessionToken: token)
            announcements = (try? await apiClient.teamAnnouncements(teamID: team.id, sessionToken: token)) ?? []
            failed = false
            if opensInvite, !autoInvited, board?.members.isEmpty == true { autoInvited = true; inviting = true }
        } catch {
            failed = true
        }
    }
}

/// Pick a day, a title and exercises from the library; send it to the team.
struct AssignWorkoutSheet: View {
    let teamID: String

    @Environment(\.dismiss) private var dismiss
    @State private var catalogue = Catalogue()
    @State private var date = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var title = ""
    @State private var note = ""
    @State private var search = ""
    @State private var chosen: [APIClient.Assignment.Item] = []
    @State private var sending = false
    @State private var failed = false

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    private var results: [CatalogueItem] {
        guard !search.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        return Array(CatalogueSearch.rank(Array(catalogue.itemsBySlug.values), query: search).prefix(12))
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle("Send a workout", subtitle: "It appears on your athletes' Home screen on that day.")
                        .padding(.bottom, Space.s)
                    DatePicker("Day", selection: $date, in: Date.now..., displayedComponents: .date)
                        .font(.body.weight(.medium))
                    field("Title, e.g. Recovery day", text: $title)
                    field("Note for the team (optional)", text: $note)
                    Text("Exercises").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
                    ForEach(Array(chosen.enumerated()), id: \.offset) { index, item in
                        HStack {
                            VStack(alignment: .leading, spacing: Space.xxs) {
                                Text(catalogue.item(item.itemSlug)?.name ?? item.itemSlug).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                                Text(item.seconds.map { tr("\(item.sets) × \($0) s") } ?? "\(item.sets) × \(item.reps ?? 10)")
                                    .font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                            }
                            Spacer()
                            Button { chosen.remove(at: index) } label: {
                                Image(systemName: "minus.circle").font(.title3.weight(.light)).foregroundStyle(AppTheme.danger)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.pressable)
                            .accessibilityLabel("Remove")
                        }
                        .cardStyle(padding: Layout.tile)
                    }
                    field("Search exercises to add", text: $search)
                    ForEach(results, id: \.slug) { item in
                        Button {
                            let dose = item.defaultDose
                            let seconds = dose.kind == "time" ? (dose.seconds ?? 30) : nil
                            chosen.append(.init(itemSlug: item.slug, sets: max(1, min(dose.sets, 10)), reps: seconds == nil ? (dose.reps ?? 10) : nil, seconds: seconds))
                            search = ""
                        } label: {
                            Label(item.name, systemImage: "plus.circle")
                                .font(.body)
                                .foregroundStyle(AppTheme.ink)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                    }
                    if failed {
                        Text("Couldn't send it — check your connection.").foregroundStyle(AppTheme.danger)
                    }
                    Button(sending ? "Sending…" : "Send to the team") { Task { await send() } }
                        .buttonStyle(.primary)
                        .disabled(sending || chosen.isEmpty || title.trimmingCharacters(in: .whitespaces).count < 2)
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .task { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
        }
        .appScreen()
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .font(.title3)
            .fieldSurface()
    }

    private func send() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        sending = true
        do {
            let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
            try await apiClient.assignWorkout(teamID: teamID, date: CampusReview.dayKey(date, calendar: .current),
                                              title: title.trimmingCharacters(in: .whitespaces),
                                              note: trimmedNote.isEmpty ? nil : trimmedNote, items: chosen, sessionToken: token)
            dismiss()
        } catch {
            failed = true
        }
        sending = false
    }
}

// MARK: - Parent summary

/// A private link to this week's summary, for a parent — or the same by email every Sunday. Only numbers, never
/// anything the athlete wrote. The page says what the parent really sees (F259), one choice first (F241).
struct ParentSummaryView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var athletes: [Athlete]
    @State private var link: URL?
    /// A link made on this visit hasn't been sent yet: "Send a link", later "Send again".
    @State private var justMade = false
    @State private var loading = true
    /// Either request threw: the page doesn't know whether a link or an address exists, so it offers nothing to
    /// change (B180). Reset at the start of `load()`.
    @State private var loadFailed = false
    /// A change (new link, switch off) didn't go through.
    @State private var actionFailed = false
    @State private var email: APIClient.ParentEmail?
    @State private var emailDraft = ""
    @State private var emailMessage: String?
    @State private var choosingEmail = false
    @State private var confirmsNewLink = false
    /// No account on this phone: the page lives on the server, so it needs one.
    @State private var signedOut = false
    /// Under 16 in the EU: the parent page waits for a parent's OK.
    var consent = ParentConsentGate()

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle("Weekly update for a parent",
                                subtitle: "They see your workouts, sleep, ready and tired days, games, lessons and test results. If you're low on energy most days, they see that too.")
                        .padding(.bottom, Space.s)
                    if consent.isNeeded {
                        ParentConsentCard()
                    } else if loading {
                        ProgressView().frame(maxWidth: .infinity)
                    } else if signedOut {
                        Text("The parent update needs an account.")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if let athlete = athletes.first {
                            TeamSignInCard(athlete: athlete) {
                                signedOut = false
                                loading = true
                                Task { await load() }
                            }
                        }
                    } else if loadFailed {
                        VStack(alignment: .leading, spacing: Space.s) {
                            Text("Couldn't reach the server — check your connection.").foregroundStyle(AppTheme.danger)
                            Button("Try again") { Task { await load() } }.buttonStyle(.secondary)
                        }
                    } else {
                        sample
                        if link == nil && email == nil {
                            choice
                        } else {
                            if link != nil { linkStatus }
                            if email != nil || choosingEmail { emailSection }
                            if link == nil && email != nil { addLinkRow }
                            if link != nil && email == nil && !choosingEmail { addEmailRow }
                        }
                        if actionFailed {
                            Text("Couldn't reach the server — check your connection.").foregroundStyle(AppTheme.danger)
                        }
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .task { await load() }
        }
        .appScreen()
    }

    /// A small picture of what the parent's page holds.
    private var sample: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("Example").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            HStack(spacing: Space.m) {
                sampleStat("3", tr("workouts"))
                sampleStat("140", tr("minutes"))
                sampleStat("6/7", tr("check-ins"))
            }
            Text("They also see how many check-ins and evening reflections you did.")
                .font(.footnote).foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Never what you write.")
                .font(.footnote.weight(.medium)).foregroundStyle(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func sampleStat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(value).scaledFont(size: 28, weight: .light, relativeTo: .title).foregroundStyle(AppTheme.ink)
            Text(label).font(.caption).foregroundStyle(AppTheme.secondaryText)
        }
    }

    /// Nothing is on yet: link or email.
    private var choice: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button { Task { await make() } } label: { Label("Send a link", systemImage: "link") }
                .buttonStyle(.primary)
            if !choosingEmail {
                Button { choosingEmail = true } label: { Label("Email every Sunday", systemImage: "envelope") }
                    .buttonStyle(.secondary)
            }
            if choosingEmail { emailSection }
        }
    }

    private var addEmailRow: some View {
        Button("Email every Sunday") { choosingEmail = true }
            .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            .frame(minHeight: 44)
    }

    private var addLinkRow: some View {
        Button("Send a link") { Task { await make() } }
            .font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            .frame(minHeight: 44)
    }

    /// "Link is on", Send again, and the rest behind the dots. The web address is never shown.
    private var linkStatus: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack {
                Label("Link is on", systemImage: "checkmark.circle")
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.green)
                Spacer(minLength: 0)
                #if os(iOS)
                Menu {
                    Button("Make a new link") { confirmsNewLink = true }
                    Button("Turn off", role: .destructive) { Task { await switchOff() } }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("More")
                #endif
            }
            #if os(iOS) && !APP_EXTENSION
            if let link {
                ShareLink(item: link, message: Text("My training week in ATHLE — this page updates every day.")) {
                    Label(justMade ? "Send a link" : "Send again", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.primary)
            }
            #endif
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .confirmationDialog("Make a new link?", isPresented: $confirmsNewLink, titleVisibility: .visible) {
            Button("Make a new link") { Task { await make() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The old link stops working.")
        }
    }

    /// The same summary by email every Sunday, once the parent confirms.
    private var emailSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let email {
                HStack {
                    Label(email.confirmed ? tr("Sent to \(email.email) every Sunday") : tr("Waiting for \(email.email) to confirm"),
                          systemImage: email.confirmed ? "checkmark.circle.fill" : "envelope.badge")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(email.confirmed ? AppTheme.green : AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    #if os(iOS)
                    Menu {
                        Button("Stop the emails", role: .destructive) { Task { await removeEmail() } }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppTheme.secondaryText)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("More")
                    #endif
                }
                if !email.confirmed {
                    Text("We sent them an email. Nothing else goes out until they confirm.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            } else {
                Text("Every Sunday by email").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
                Text("A parent gets this week's numbers every Sunday. They confirm first, and every email has a stop link.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                TextField("Parent's email", text: $emailDraft)
                    #if os(iOS)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()
                    .fieldSurface()
                Button("Send the confirmation") { Task { await saveEmail() } }
                    .buttonStyle(.secondary)
                    .disabled(!emailDraft.contains("@") || !emailDraft.contains("."))
            }
            if let emailMessage {
                Text(emailMessage).font(.caption).foregroundStyle(AppTheme.danger)
            }
        }
        // Full width, left-aligned, like the card above (N071) — before the card style.
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func saveEmail() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        do {
            email = try await apiClient.setParentEmail(emailDraft.trimmingCharacters(in: .whitespaces), sessionToken: token)
            emailMessage = nil
        } catch APIClient.APIError.http(status: 400, _) {
            emailMessage = "That doesn't look like an email address."
        } catch APIClient.APIError.http(status: 429, _) {
            emailMessage = "You just changed it — try again in a few minutes."
        } catch {
            emailMessage = "Couldn't reach the server — check your connection."
        }
    }

    private func removeEmail() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        do {
            try await apiClient.deleteParentEmail(sessionToken: token)
            email = nil
            choosingEmail = false
        } catch {
            emailMessage = "Couldn't reach the server — check your connection."
        }
    }

    /// Reads the link and the address. A failure of either is a failed load, never "no link" (B180).
    private func load() async {
        loadFailed = false
        defer { loading = false }
        if DemoTeams.isOn { link = DemoTeams.parentLink; email = DemoTeams.parentEmail; return }
        guard let token = try? KeychainTokenStore().read() else { signedOut = true; return }
        do {
            link = try await apiClient.parentLink(sessionToken: token)
            email = try await apiClient.parentEmail(sessionToken: token)
        } catch {
            loadFailed = true
        }
    }

    private func make() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        do { link = try await apiClient.makeParentLink(sessionToken: token); justMade = true; actionFailed = false } catch { actionFailed = true }
    }

    private func switchOff() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        do { try await apiClient.deleteParentLink(sessionToken: token); link = nil; actionFailed = false } catch { actionFailed = true }
    }
}


/// The last 14 days of a member's readiness, oldest first.
struct TrendDots: View {
    let trend: [String?]
    let color: (String?) -> Color

    var body: some View {
        HStack(spacing: Space.xxs) {
            ForEach(Array(trend.enumerated()), id: \.offset) { _, band in
                Circle()
                    .fill(band == nil ? AppTheme.fill : color(band))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr("\(trend.compactMap { $0 }.count) check-ins in the last 14 days"))
    }
}

/// Shared health, in words: where it hurts and since when; paused training.
struct HealthLine: View {
    let health: APIClient.HealthStatus

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            if health.paused {
                Label(tr("Training paused\(health.pausedSince.map { " since \(HealthLine.day($0))" } ?? "") — head injury"), systemImage: "pause.circle.fill")
                    .foregroundStyle(AppTheme.danger)
            }
            if let pain = health.pain {
                Label(tr("Pain: \(pain.areas.joined(separator: ", "))\(pain.level.map { " (\(HealthLine.level($0)))" } ?? "") · \(HealthLine.day(pain.day))"), systemImage: "bandage.fill")
                    .foregroundStyle(AppTheme.danger)
            }
        }
        .font(.caption.weight(.medium))
    }

    static func level(_ raw: String) -> String {
        PainLevel(rawValue: raw)?.title.lowercased() ?? raw
    }

    static func day(_ key: String) -> String {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, let date = Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return key }
        if Calendar.current.isDateInToday(date) { return "today" }
        if Calendar.current.isDateInYesterday(date) { return "yesterday" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

/// For an athletic trainer: the health notes members share with the team.
struct TrainerHealthView: View {
    let teamID: String
    let teamName: String

    @Environment(\.dismiss) private var dismiss
    @State private var health: APIClient.TeamHealth?
    @State private var failed = false
    @State private var recording: RtpTarget?

    struct RtpTarget: Identifiable {
        let memberId: String
        let nickname: String
        let step: Int
        var id: String { memberId }
    }
    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle(teamName, subtitle: "Pain reports and training pauses from athletes who share them. Never a diagnosis.")
                        .padding(.bottom, Space.s)
                    if failed {
                        Text("Couldn't load — check your connection.").foregroundStyle(AppTheme.danger)
                    }
                    if let members = health?.members {
                        if members.isEmpty {
                            EmptyNote(systemImage: "cross.case", title: "No athlete shares health with this team yet.")
                        }
                        ForEach(members, id: \.nickname) { member in
                            VStack(alignment: .leading, spacing: Space.xs) {
                                Text(member.nickname).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                                if !member.paused && member.pain == nil {
                                    Text("Nothing reported in the last 14 days.").font(.caption).foregroundStyle(AppTheme.secondaryText)
                                }
                                HealthLine(health: member)
                                if let step = member.rtpStep {
                                    Text(tr("Return to play: step \(step) — \(ConcussionGuide.steps.first { $0.number == step }?.title ?? "")"))
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(AppTheme.ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                if health?.role == "trainer", (member.paused || member.rtpStep != nil), let memberId = member.memberId {
                                    Button("Record a return-to-play step") { recording = RtpTarget(memberId: memberId, nickname: member.nickname, step: member.rtpStep ?? 1) }
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(AppTheme.ink)
                                        .frame(minHeight: 44)
                                }
                                if member.painDays > 1 {
                                    Text(tr("Pain on \(member.painDays) of the last 14 days")).font(.caption).foregroundStyle(AppTheme.secondaryText)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .cardStyle()
                        }
                    } else if !failed {
                        ProgressView().frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .sheet(item: $recording, onDismiss: { Task { await reload() } }) { target in
                RtpRecordSheet(teamID: teamID, target: target)
            }
            .liveReload {
                guard let token = try? KeychainTokenStore().read() else { failed = true; return }
                do {
                    health = try await apiClient.teamHealth(teamID: teamID, sessionToken: token)
                    failed = false
                } catch {
                    if health == nil { failed = true }
                }
            }
        }
        .appScreen()
    }
}


/// Consent, per team: share pain reports and training pauses with the coach
/// and the team's athletic trainer. Off unless the athlete turns it on.
struct ShareHealthToggle: View {
    let team: APIClient.Teams.Joined
    @State private var isOn: Bool
    @State private var failed = false
    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    init(team: APIClient.Teams.Joined) {
        self.team = team
        _isOn = State(initialValue: team.shareHealth ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Toggle(isOn: Binding(get: { isOn }, set: { newValue in
                isOn = newValue
                Task { await save(newValue) }
            })) {
                Text("Share pain with the team")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
            }
            .tint(AppTheme.accent)
            Text(failed ? "Couldn't save — check your connection." : tr("\(team.name)'s coach and athletic trainer see where it hurts, how much, and if a head injury stopped your training. Never what you write."))
                .font(.caption)
                .foregroundStyle(failed ? AppTheme.danger : AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        // On the text edge of the team card above it.
        .padding(.horizontal, Layout.tile)
    }

    private func save(_ share: Bool) async {
        guard let token = try? KeychainTokenStore().read() else {
            // Signed out nothing is shared: the switch never says otherwise.
            if !DemoTeams.isOn { failed = true; isOn = !share }
            return
        }
        do {
            try await apiClient.setShareHealth(teamID: team.id, share: share, sessionToken: token)
            failed = false
            // The pain page names who sees it, right from now.
            await TeamSharing.refresh(apiClient: apiClient)
            // Today's pain or pause, so the coach doesn't wait for the next one.
            if share {
                if let pain = PainStore.report() { HealthShare.send(kind: "pain", areas: pain.areas, level: pain.level) }
                if DayStatusStore.status() == .concussion { HealthShare.send(kind: "paused") }
            }
        } catch {
            failed = true
            isOn = !share
        }
    }
}


/// A coach's private, positive note to one athlete (free: one a week each; Pro: no limit).
struct ShoutoutSheet: View {
    let teamID: String
    let memberId: String
    let nickname: String
    let athlete: Athlete?
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var message: String?
    @State private var weeklyLimitReached = false
    @State private var showingPro = false
    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            VStack(alignment: .leading, spacing: Space.s) {
                ScreenTitle(tr("A note for \(nickname)"), subtitle: "Private, just for them. Make it specific.")
                    .padding(.bottom, Space.s)
                TextField("e.g. Great call on the switch in the second half", text: $text, axis: .vertical)
                    .lineLimit(2...5)
                    .fieldSurface()
                if weeklyLimitReached {
                    Text(tr("You already sent \(nickname) a note this week. With Pro you can send as many as you like."))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Upgrade") { showingPro = true }
                        .buttonStyle(.primary)
                } else {
                    if let message { Text(message).font(.caption).foregroundStyle(AppTheme.danger) }
                    Button("Send") { Task { await send() } }
                        .buttonStyle(.primary)
                        .disabled(text.trimmingCharacters(in: .whitespaces).count < 3 || text.count > 200)
                }
                Spacer()
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Layout.titleTop)
            .padding(.bottom, Layout.actionBottom)
            .proFeature(isPresented: $showingPro, athlete: athlete, feature: .coachNotes)
        }
        .appScreen()
        .presentationDetents([.medium])
    }

    private func send() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        do {
            try await apiClient.sendShoutout(teamID: teamID, memberId: memberId, text: text, sessionToken: token)
            dismiss()
        } catch APIClient.APIError.http(status: 429, _) {
            weeklyLimitReached = true
        } catch APIClient.APIError.http(status: 400, _) {
            message = "Keep it under 200 characters and friendly."
        } catch {
            message = "Couldn't reach the server — check your connection."
        }
    }
}


extension TrainerHealthView {
    func reload() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        if let fresh = try? await APIClient(baseURL: AppConfig.backendBaseURL).teamHealth(teamID: teamID, sessionToken: token) { health = fresh }
    }
}

/// The athletic trainer records which return-to-play step an athlete is on.
struct RtpRecordSheet: View {
    let teamID: String
    let target: TrainerHealthView.RtpTarget
    @Environment(\.dismiss) private var dismiss
    @State private var step = 1
    @State private var note = ""
    @State private var failed = false

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle(target.nickname, subtitle: "Which return-to-play step are they on? You decide — the app only records it.")
                        .padding(.bottom, Space.s)
                    ForEach(ConcussionGuide.steps, id: \.number) { item in
                        Button { step = item.number } label: {
                            OptionRow(title: "\(item.number). \(item.title)", subtitle: nil, systemImage: nil, isSelected: step == item.number)
                        }
                        .buttonStyle(.pressable)
                    }
                    TextField("Note (optional), e.g. 15 min bike, no symptoms", text: $note, axis: .vertical)
                        .lineLimit(1...3)
                        .fieldSurface()
                    if step >= 5 {
                        Text("Step 5 and up need a doctor's clearance (in writing where your school requires it).")
                            .font(.caption.weight(.medium)).foregroundStyle(AppTheme.danger).fixedSize(horizontal: false, vertical: true)
                    }
                    if failed { Text("Couldn't save — check your connection.").font(.caption).foregroundStyle(AppTheme.danger) }
                    Button(tr("Record step \(step)")) { Task { await save() } }.buttonStyle(.primary)
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .onAppear { step = target.step }
    }

    private func save() async {
        guard let token = try? KeychainTokenStore().read() else { return }
        do {
            try await APIClient(baseURL: AppConfig.backendBaseURL).recordRtp(teamID: teamID, memberId: target.memberId, step: step,
                                                                          note: note.isEmpty ? nil : note, sessionToken: token)
            dismiss()
        } catch {
            failed = true
        }
    }
}
