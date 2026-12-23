import SwiftUI

/// The "What's new" sheet (`WhatsNew`): a title, one line per change, one button. Opened by `MainTabView`
/// after an update only, never on top of another sheet (`FirstOpen`).
struct WhatsNewView: View {
    let items: [WhatsNewItem]
    /// A line was tapped: the sheet closes, then its place opens.
    var onOpen: (WhatsNewPlace) -> Void = { _ in }
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        QuestionStep(
            question: "New in ATHLE",
            buttonTitle: "OK",
            onClose: { dismiss() },
            onContinue: { dismiss() }
        ) {
            VStack(alignment: .leading, spacing: Space.l) {
                ForEach(items, id: \.self) { item in
                    if let place = item.place {
                        Button { dismiss(); onOpen(place) } label: { line(item, opens: true) }.buttonStyle(.pressable)
                    } else {
                        line(item, opens: false)
                    }
                }
            }
            .cardStyle()
            // How much the pages show (adaptation-final 2.8): lit as `DetailLevel.settle` set it, changed with one tap.
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Texts are shorter now. How much do you want to see?")
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                DetailControl()
            }
            .cardStyle()
        }
        // Seen only once it is really on screen (B037).
        .onAppear { FirstOpen.markSeen() }
    }

    private func line(_ item: WhatsNewItem, opens: Bool) -> some View {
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
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if opens {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.mutedText)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
