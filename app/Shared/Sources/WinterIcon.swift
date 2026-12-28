#if os(iOS) && !APP_EXTENSION
import SwiftUI
import UIKit

/// The winter edition of the app icon (owner, 2026-12-07: "use the new logo usually, the winter
/// version when it is winter season"): AppIconWinter from December to February, the usual icon the
/// rest of the year — once the athlete turned it on in Settings (`ui.winterIcon` = true; #40, decision 16). iOS shows
/// a message of its own when an icon changes, and on a first launch that was the first thing a newcomer saw (F318,
/// F320). Whoever wears the winter icon already keeps it, without a new message.
enum WinterIcon {
    static let storageKey = AppLogo.winterSettingKey
    static let name = "AppIconWinter"

    static var enabled: Bool { AppLogo.winterEnabled }

    /// Puts the icon that fits today and the setting in place (no change, no call). The icon never changes back by
    /// itself in spring: iOS shows its alert on every change, so the way back waits for the athlete's own touch of the
    /// switch or a yes to the spring notice (`userInitiated`, F320).
    @MainActor static func apply(date: Date = .now, userInitiated: Bool = false) async {
        // iOS's "You have changed the icon" note covers the screen of a demo launch (screenshots, UI tests).
        guard !DemoData.isEnabled else { return }
        let app = UIApplication.shared
        guard app.supportsAlternateIcons else { return }
        // Worn from before the switch became a yes: that counts as one.
        if AppLogo.winterChoice == nil, FirstOpen.winterIcon(stored: nil, wearing: app.alternateIconName == name) {
            UserDefaults.standard.set(true, forKey: storageKey)
        }
        let wearing = app.alternateIconName == name
        let wanted: String? = enabled && AppLogo.isWinter(date) ? name : nil
        guard wearing != (wanted != nil) else { return }
        // Winter icon worn, season over, switch still on: only the athlete's own action takes it off.
        if wearing, enabled, !userInitiated { return }
        try? await app.setAlternateIconName(wanted)
    }
}

/// Home's notice, once (F320): the snow edition of the icon is offered, never put on by itself.
struct WinterIconNotice: View {
    let onAnswer: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Image(systemName: "snowflake")
                .font(.system(size: 20, weight: .light))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
            Text(AppLanguage.t(WinterIconOffer.title))
                .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                .foregroundStyle(AppTheme.ink)
            ButtonRow {
                Button(AppLanguage.t(WinterIconOffer.useIt)) {
                    WinterIconOffer.answer(use: true)
                    Task { @MainActor in await WinterIcon.apply(userInitiated: true) }
                    onAnswer()
                }
                .buttonStyle(.primaryCompact)
                Button(AppLanguage.t(WinterIconOffer.noThanks)) {
                    WinterIconOffer.answer(use: false)
                    onAnswer()
                }
                .buttonStyle(.secondaryCompact)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.card)
        .appSurface(.info, cornerRadius: Radius.tile)
    }
}
#endif
