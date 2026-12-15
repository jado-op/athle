import Foundation

/// The in-app picture of the app icon (Apple's renders, `tools/icon-renders.py`). Always the usual logo inside the
/// app (owner, 2026-12-15); the winter edition is only the Home Screen icon (`WinterIcon`), December to February.
enum AppLogo {
    static let winterSettingKey = "ui.winterIcon"

    /// December, January, February.
    static func isWinter(_ date: Date = .now, calendar: Calendar = .current) -> Bool {
        [12, 1, 2].contains(calendar.component(.month, from: date))
    }

    static var winterEnabled: Bool {
        UserDefaults.standard.object(forKey: winterSettingKey) as? Bool ?? true
    }

    /// The asset the app shows: the usual logo all year.
    static var assetName: String { "Logo" }
}
