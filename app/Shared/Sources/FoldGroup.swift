import SwiftUI

/// A closed line that opens in place. Not `DisclosureGroup`: the Watch, which compiles these files too, has none.
struct FoldGroup<Content: View>: View {
    let title: String
    @State private var isOpen = false
    private let content: () -> Content

    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Button { isOpen.toggle() } label: {
                HStack(spacing: Space.xs) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: Space.xs)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(isOpen ? "Shown" : "Hidden")
            if isOpen { content() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
