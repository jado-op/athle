import SwiftUI

/// Me isn't a tab any more (the Academy took its place, owner 2026-11-17):
/// it opens from this round button at the top left of every main tab.
struct OpenMeAction {
    let run: () -> Void
    func callAsFunction() { run() }
}

private struct OpenMeKey: EnvironmentKey {
    static var defaultValue: OpenMeAction? { nil }
}

extension EnvironmentValues {
    var openMe: OpenMeAction? {
        get { self[OpenMeKey.self] }
        set { self[OpenMeKey.self] = newValue }
    }
}

/// The athlete's initial in a glass circle; opens Me.
struct ProfileButton: View {
    let name: String?
    @Environment(\.openMe) private var openMe

    private var initial: String? {
        guard let first = name?.trimmingCharacters(in: .whitespaces).first else { return nil }
        return String(first).uppercased()
    }

    var body: some View {
        if let openMe {
            Button { openMe() } label: {
                Group {
                    if let initial {
                        Text(initial).font(.headline.weight(.medium))
                    } else {
                        Image(systemName: "person.fill").font(.system(size: 16, weight: .medium))
                    }
                }
                .foregroundStyle(AppTheme.ink)
                // The same 44 pt round button as every other top-bar button.
                .frame(width: Layout.barButton, height: Layout.barButton)
                .glassCapsule()
                .overlay { Circle().strokeBorder(AppTheme.brightRed.opacity(0.35), lineWidth: 1) }
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("Me, profile and settings")
        }
    }
}

/// The tab's name beside the profile button (owner, 2026-12-09: "die Tabs sollen deren Namen oben anzeigen
/// in der Leiste, wo das Profil auch ist").
struct TabTitle: View {
    let title: String
    /// One line for a name that says little by itself ("Short lessons"). Dropped at the accessibility sizes.
    var line: String? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
            if let line, !typeSize.isAccessibilitySize {
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint(line.map(AppLanguage.t) ?? "")
        .accessibilityAddTraits(.isHeader)
    }
}

/// What the top bar's day chip and search ask for. Home answers itself; on the other tabs the request
/// goes to Home (where every day and search sheet lives) and the app switches there.
@MainActor
final class TopBarRoute: ObservableObject {
    static let shared = TopBarRoute()
    enum Request: Equatable { case today, search }
    /// Asked on another tab, waiting for Home to open it.
    @Published var pending: Request?
    /// Raised when the day changes, so every tab's chip reads it again.
    @Published var revision = 0
}

struct TopBarAction {
    let run: (TopBarRoute.Request) -> Void
    func callAsFunction(_ request: TopBarRoute.Request) { run(request) }
}

private struct TopBarActionKey: EnvironmentKey {
    static var defaultValue: TopBarAction? { nil }
}

extension EnvironmentValues {
    var topBarAction: TopBarAction? {
        get { self[TopBarActionKey.self] }
        set { self[TopBarActionKey.self] = newValue }
    }
}

/// The one top bar of every tab (owner, 2026-12-09; #40): profile and the tab's name on the left, search on the right. A
/// chip stands between them only when the day isn't normal: Sick, Travel, Holiday open "Change today", Paused opens the
/// head injury page and nothing else (B150). "Normal day" is gone; its job is the button Change today.
struct TabTopBar: View {
    let name: String?
    let title: String
    /// Missing: the area's own line, for the two names that need one.
    var line: String? = nil
    @Environment(\.topBarAction) private var action
    @Environment(\.dayDoors) private var doors
    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject private var route = TopBarRoute.shared
    @State private var appeared = 0

    private var status: DayStatus { _ = route.revision; _ = appeared; return DayStatusStore.status() }

    private var chipTitle: String {
        switch status {
        case .active: ""
        case .sick: "Sick"
        case .concussion: "Paused"
        case .travel: "Travel"
        case .holiday: "Holiday"
        }
    }

    private var ownLine: String? {
        line ?? (title == AreaNames.body ? AreaNames.bodyLine : title == AreaNames.campus ? AreaNames.campusLine : nil)
    }

    /// The day that isn't normal. At the accessibility sizes there is room for one letter at most: the symbol stands for it
    /// (VoiceOver reads the word, and the sheet behind it says it in full).
    private var chipLabel: some View {
        HStack(spacing: Space.xs) {
            Image(systemName: status.systemImage).accessibilityHidden(true)
            if !typeSize.isAccessibilitySize {
                Text(chipTitle)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .minimumScaleFactor(0.85)
            }
        }
    }

    var body: some View {
        HStack(spacing: Space.xs) {
            ProfileButton(name: name)
            TabTitle(title: title, line: ownLine)
                // Gets its room first; at the largest text it shrinks a little instead of pushing the page off the screen.
                .minimumScaleFactor(0.6)
                .layoutPriority(1)
                .padding(.horizontal, Space.xxs)
            Spacer(minLength: Space.xxs)
            if status != .active, let doors {
                Button { if status == .concussion { doors.paused() } else { doors.change() } } label: {
                    chipLabel
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, Space.s)
                        .frame(minHeight: 40)
                        .glassCapsule()
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(AppLanguage.t(chipTitle))
                .accessibilityIdentifier("day.status")
            }
            if let action {
                Button { action(.search) } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .frame(width: 40, height: 40)
                        .glassCapsule()
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Search")
                .accessibilityHint("Find any part of the app, a workout, a lesson or an exercise")
            }
        }
        .onAppear { appeared += 1 }
    }
}

/// The top bar for tabs without one of their own.
struct ProfileButtonBar: View {
    let name: String?
    var title: String = ""

    var body: some View {
        TabTopBar(name: name, title: title)
    }
}
