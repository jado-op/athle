import SwiftUI

/// F281 (#40): someone tells the athlete that the Today widget and Siri exist. Once, after the 5th check-in, as one
/// notice on Home with three steps; afterwards it lives in Me > Settings > "Lock Screen, widgets & Siri".
public enum WidgetHelp {
    /// The one flag (additive; an older app never reads it).
    static let key = "ui.widgetHelp.seen"
    public static let afterCheckIns = 5

    /// True once: five check-ins done and the notice neither shown-and-answered nor dismissed.
    public static func shouldOffer(checkIns: Int, _ defaults: UserDefaults = .standard) -> Bool {
        checkIns >= afterCheckIns && !defaults.bool(forKey: key)
    }

    /// "Show me how" and "No thanks" both end it: the notice never comes back.
    public static func markSeen(_ defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: key)
    }

    /// Three steps to add the widget, in the order they are done.
    public static let steps = ["Hold your Lock Screen", "Tap Customize", "Pick ATHLE"]
    /// Three sentences to say to Siri: phrases AppShortcuts.swift really registers (translated as in l10n/system.json).
    public static let phrases = ["What's my plan today in ATHLE", "Check in with ATHLE", "Tell ATHLE"]
}

#if !os(watchOS) && !APP_EXTENSION
/// The three steps with the three Siri sentences: the page behind "Show me how" and the Me > Settings row.
struct WidgetHelpSteps: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text("See your day without opening ATHLE.")
                .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                .foregroundStyle(AppTheme.ink)
            ForEach(Array(WidgetHelp.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text("\(index + 1)")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(width: 26, height: 26)
                        .background(AppTheme.fill, in: Circle())
                    Text(step)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                }
            }
            Text("Say to Siri")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .padding(.top, Space.xs)
            ForEach(WidgetHelp.phrases, id: \.self) { phrase in
                Text(verbatim: "\u{201C}\(AppLanguage.t(phrase))\u{201D}")
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.card)
    }
}

/// Home's notice (once): one picture-free card, two buttons.
struct WidgetHelpNotice: View {
    let onShow: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.system(size: 20, weight: .light))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
            Text("See your day without opening ATHLE.")
                .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                .foregroundStyle(AppTheme.ink)
            ButtonRow {
                Button("Show me how") { WidgetHelp.markSeen(); onShow() }.buttonStyle(.primaryCompact)
                Button("No thanks") { WidgetHelp.markSeen(); onDismiss() }.buttonStyle(.secondaryCompact)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.card)
        .appSurface(.info, cornerRadius: Radius.tile)
    }
}
#endif
