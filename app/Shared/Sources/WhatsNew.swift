import Foundation

/// "What's new" (owner, 2026-12-16): one sheet on the first launch and on the first launch after an update — never
/// otherwise. Each release with something worth telling adds a `WhatsNewRelease` at the top of `releases`, keyed by the
/// first build that has it. Foundation-only (harness: `WhatsNewTests`).
public struct WhatsNewItem: Hashable, Sendable {
    public let symbol: String
    public let title: String
    public let detail: String

    public init(symbol: String, title: String, detail: String) {
        self.symbol = symbol
        self.title = title
        self.detail = detail
    }
}

public struct WhatsNewRelease: Sendable {
    /// The first build that has these changes.
    public let build: Int
    public let items: [WhatsNewItem]
}

public enum WhatsNew {
    /// The build the athlete last saw the sheet for (or opened the app on).
    public static let lastSeenKey = "whatsNew.lastSeenBuild"
    /// At most this many lines, newest release first, so a long gap between updates stays one short sheet.
    public static let maxItems = 5

    /// Newest first. Plain English sentences: the sheet looks each one up in the athlete's language.
    public static let releases: [WhatsNewRelease] = [
        WhatsNewRelease(build: 282, items: [
            WhatsNewItem(symbol: "figure.strengthtraining.traditional", title: "A clearer exercise figure",
                         detail: "Real depth, and positions corrected movement by movement. Tap the figure to step through them."),
            WhatsNewItem(symbol: "globe", title: "ATHLE in your language",
                         detail: "English, German, Spanish, French, Portuguese, Italian and Japanese. Change it in Me → Settings → Language."),
            WhatsNewItem(symbol: "applewatch", title: "A new Apple Watch app",
                         detail: "Today's plan, your recovery, push-ups and the live workout, right on your wrist."),
            WhatsNewItem(symbol: "book", title: "Learning paths in Campus",
                         detail: "Lessons now lead into each other, and each one tells you why it comes next."),
        ]),
    ]

    /// The build number of a `CFBundleVersion` like "282" or a local "255.1".
    public static func build(from version: String?) -> Int? {
        guard let version, let first = version.split(separator: ".").first else { return nil }
        return Int(first)
    }

    /// What to show now, or nil. `lastSeenBuild` nil = the first launch on this phone (or the first since this sheet
    /// exists): the newest release this build has. An update: every release after the last one seen, up to this build.
    /// The same build again, or an update with nothing to tell: nil.
    public static func items(currentBuild: Int, lastSeenBuild: Int?, releases: [WhatsNewRelease] = releases) -> [WhatsNewItem]? {
        let shipped = releases.filter { $0.build <= currentBuild }.sorted { $0.build > $1.build }
        let picked: [WhatsNewRelease]
        if let lastSeenBuild {
            guard currentBuild > lastSeenBuild else { return nil }
            picked = shipped.filter { $0.build > lastSeenBuild }
        } else {
            picked = Array(shipped.prefix(1))
        }
        let items = Array(picked.flatMap(\.items).prefix(maxItems))
        return items.isEmpty ? nil : items
    }

    /// Reads and records in one step: the caller shows what it returns, and the same build never asks again.
    public static func takeItems(info: [String: Any]? = Bundle.main.infoDictionary,
                                 defaults: UserDefaults = .standard) -> [WhatsNewItem]? {
        guard let current = build(from: info?["CFBundleVersion"] as? String) else { return nil }
        let last = defaults.object(forKey: lastSeenKey) as? Int
        let shown = items(currentBuild: current, lastSeenBuild: last)
        if last.map({ current > $0 }) ?? true { defaults.set(current, forKey: lastSeenKey) }
        return shown
    }
}
