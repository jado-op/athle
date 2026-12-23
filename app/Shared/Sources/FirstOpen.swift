import Foundation

/// Nothing opens by itself on a first launch (#40, decision 16): What's new only after an update, and only once it can
/// really be seen (B037: it popped up over a check-in, or was marked seen without having been shown). Foundation only
/// (harness: `FirstOpenTests`).
public enum FirstOpen {
    public enum News: Equatable, Sendable {
        case show([WhatsNewItem])
        /// Nothing to tell on this build: remember it, silently.
        case remember
        case nothing
    }

    /// `hasHistory`: the athlete trained or checked in before; then a phone without a remembered build was updated from
    /// one that had no such sheet. Without it everything is new, and What's new would tell a newcomer nothing.
    public static func news(currentBuild: Int?, lastSeenBuild: Int?, hasHistory: Bool, releases: [WhatsNewRelease] = WhatsNew.releases) -> News {
        guard let currentBuild else { return .nothing }
        if let lastSeenBuild, currentBuild <= lastSeenBuild { return .nothing }
        guard lastSeenBuild != nil || hasHistory,
              let items = WhatsNew.items(currentBuild: currentBuild, lastSeenBuild: lastSeenBuild, releases: releases) else { return .remember }
        return .show(items)
    }

    public static func news(hasHistory: Bool, info: [String: Any]? = Bundle.main.infoDictionary, _ defaults: UserDefaults = .standard) -> News {
        news(currentBuild: WhatsNew.build(from: info?["CFBundleVersion"] as? String),
             lastSeenBuild: defaults.object(forKey: WhatsNew.lastSeenKey) as? Int, hasHistory: hasHistory)
    }

    /// Called when the sheet is on screen, or when there was nothing to tell.
    public static func markSeen(info: [String: Any]? = Bundle.main.infoDictionary, _ defaults: UserDefaults = .standard) {
        guard let current = WhatsNew.build(from: info?["CFBundleVersion"] as? String) else { return }
        defaults.set(max(current, defaults.object(forKey: WhatsNew.lastSeenKey) as? Int ?? 0), forKey: WhatsNew.lastSeenKey)
    }

    /// The winter icon: only after the athlete's own yes in Settings, because iOS shows a message of its own when an
    /// icon changes (F318, F320). Whoever wears it already keeps it.
    public static func winterIcon(stored: Bool?, wearing: Bool) -> Bool { stored ?? wearing }
}
