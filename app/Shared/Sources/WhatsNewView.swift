#if os(iOS)
import SwiftUI

/// The "What's new" sheet (`WhatsNew`): a title, one line per change, one button. Opened by `MainTabView` after the
/// first-run Health ask, never on top of another sheet.
struct WhatsNewView: View {
    let items: [WhatsNewItem]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        QuestionStep(
            question: "What's new in ATHLE",
            hint: version,
            buttonTitle: "Continue",
            onClose: { dismiss() },
            onContinue: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: Space.l) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(AppTheme.secondaryText)
                            .frame(width: 28)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(item.title)
                                .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                                .foregroundStyle(AppTheme.ink)
                            Text(item.detail)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .cardStyle()
        }
    }

    private var version: String? {
        RatingMoment.appVersion().map { tr("Version \($0)") }
    }
}
#endif
