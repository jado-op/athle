import SwiftUI

/// Whether a parent's OK is still missing (under 16 in the EU, `ParentConsent`).
/// Reads the same UserDefaults keys through `@AppStorage`, so a view using it
/// redraws the moment the answer arrives.
struct ParentConsentGate: DynamicProperty {
    @AppStorage(ParentConsentStore.statusKey) private var statusRaw = ""
    @AppStorage(ParentConsentStore.neededUntilKey) private var neededUntil: Double = 0

    var isNeeded: Bool {
        ParentConsent.allowsServer(neededUntil: neededUntil > 0 ? Date(timeIntervalSince1970: neededUntil) : nil,
                                   approved: statusRaw == ParentConsentStore.Status.approved.rawValue) == false
    }
}

@MainActor
enum ParentConsentRegion {
    /// The phone's region decides, read whenever the birth date is known.
    static func refresh(birthDate: Date) {
        ParentConsentStore.refresh(birthDate: birthDate, regionCode: Locale.current.region?.identifier)
    }
}

/// Where a server feature would be while a parent's OK is missing: one calm
/// line and "Ask a parent". Checks the answer when it appears and on every
/// return to the app (at most every few minutes), never in a loop.
struct ParentConsentCard: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(ParentConsentStore.statusKey) private var statusRaw = ""
    @State private var asking = false
    @State private var checking = false

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    private var status: ParentConsentStore.Status { ParentConsentStore.Status(rawValue: statusRaw) ?? .notAsked }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(line)
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if status == .pending {
                Button(checking ? "Checking…" : "Check again") { Task { await check(force: true) } }
                    .buttonStyle(.secondary)
                    .disabled(checking)
                Button("Ask someone else") { asking = true }
                    .buttonStyle(.quiet)
            } else {
                Button("Ask a parent") { asking = true }
                    .buttonStyle(.secondary)
            }
        }
        .cardStyle()
        .sheet(isPresented: $asking) { AskParentSheet() }
        .task(id: scenePhase) {
            if scenePhase == .active { await check(force: false) }
        }
    }

    private var line: String {
        switch status {
        case .pending:
            ParentConsentStore.parentEmail().map { tr("Waiting for \($0) to answer. Until then, everything stays on this phone.") }
                ?? tr("Waiting for your parent to answer. Until then, everything stays on this phone.")
        case .declined:
            "Your parent said no, so everything stays on this phone. Your training works the same."
        case .expired:
            "The request ran out after 14 days. Everything stays on this phone until a parent agrees."
        case .notAsked, .approved:
            "You're under 16, so a parent agrees before anything leaves this phone — backup, teams and sharing. Your training works the same."
        }
    }

    private func check(force: Bool) async {
        checking = true
        await ParentConsentCheck.checkIfDue(apiClient: apiClient, force: force)
        checking = false
    }
}

/// The athlete types a parent's email; the parent gets one email with what ATHLE keeps on its server and decides on the
/// page it links to. Once it is sent, this sheet says so (F006): closing without a word made people send it twice.
struct AskParentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var firstName = ""
    @State private var sending = false
    @State private var message: String?
    @State private var showsFacts = false
    /// The address the email went to; the sheet is the confirmation then.
    @State private var sentTo: String?

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    if let sentTo { sent(to: sentTo) } else { form }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
        }
        .appScreen()
    }

    @ViewBuilder
    private func sent(to address: String) -> some View {
        ScreenTitle(tr("Email sent to \(address)."), subtitle: "It can take 10 minutes.")
            .padding(.bottom, Space.s)
        Button("Done") { dismiss() }
            .buttonStyle(.primary)
    }

    @ViewBuilder
    private var form: some View {
        ScreenTitle("Ask a parent", subtitle: "They get an email and decide there.")
            .padding(.bottom, Space.s)
        TextField("Your first name (optional)", text: $firstName)
            #if os(iOS)
            .textContentType(.givenName)
            #endif
            .font(.title3)
            .fieldSurface()
        TextField("Parent's email", text: $email)
            #if os(iOS)
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .textContentType(.emailAddress)
            #endif
            .autocorrectionDisabled()
            .font(.title3)
            .fieldSurface()
        if let message {
            Text(message)
                .font(.caption)
                .foregroundStyle(AppTheme.danger)
        }
        Button(sending ? "Sending…" : "Send the email") { Task { await send() } }
            .buttonStyle(.primary)
            .disabled(sending || !trimmedEmail.contains("@") || !trimmedEmail.contains("."))
        facts
            .padding(.top, Space.xs)
    }

    /// Closed until tapped: what the parent says yes to, and what we can and can't read. Keep in step with
    /// `CONSENT_FACTS` (backend/src/routes/consent.js), the parent's email and page.
    private var facts: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Button { showsFacts.toggle() } label: {
                HStack {
                    Text("What are they agreeing to?")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                    Spacer(minLength: Space.s)
                    Image(systemName: showsFacts ? "chevron.up" : "chevron.down")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if showsFacts {
                ForEach(["Sign-in and a backup on our server", "Your coach's team, if you join one",
                         "Parent summary and shared workouts"], id: \.self) { line in
                    Label(line, systemImage: "checkmark")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(["Apple Health records stay on this phone. What you save in the app, like hours of sleep, is backed up.",
                         "Your reflections, pain notes and interview answers are locked before they're backed up, so we can't read them. Notes on practices and games aren't locked yet."],
                        id: \.self) { line in
                    Text(line)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func send() async {
        sending = true
        defer { sending = false }
        message = nil
        let name = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let address = trimmedEmail.lowercased()
        do {
            let created = try await apiClient.askParent(email: address, firstName: name.isEmpty ? nil : name)
            ParentConsentStore.saveRequest(id: created.id, secret: created.pollSecret, parentEmail: address)
            sentTo = address
        } catch APIClient.APIError.http(status: 400, _) {
            message = "That doesn't look like an email address."
        } catch APIClient.APIError.http(status: 429, _) {
            message = "You've asked a few times already. Try again in an hour."
        } catch {
            message = "Couldn't reach the server — check your connection."
        }
    }
}
