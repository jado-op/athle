import SwiftUI

/// The rows of Me and Settings (#40 F232, BT09): the right side holds a real value; when title and value don't fit on one
/// line (a long German word, large text) the value goes under the title in full. Nothing is cut to dots.
struct MeCard<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(spacing: 0) { content() }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xxs)
            .glassSurface()
    }
}

/// Glyph column (28) + gap (12): the divider starts where the text does.
struct MeDivider: View {
    var body: some View { Divider().overlay(AppTheme.hairline).padding(.leading, 28 + Space.s) }
}

struct MeRow: View {
    let title: String
    var value: String = ""
    let icon: String
    /// Only a warning keeps red.
    var warning = false
    /// The one small spark dot on the first missing answer (F231).
    var dot = false
    var chevron = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            MeRowBody(title: title, value: value, icon: icon, warning: warning, dot: dot) {
                if chevron { MeChevron() }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
    }
}

struct MeChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.medium))
            .foregroundStyle(AppTheme.secondaryText)
            .accessibilityHidden(true)
    }
}

/// Title and value on one line when both fit, else the value under the title (never `lineLimit` cuts).
struct MeRowBody<Trailing: View>: View {
    let title: String
    var value: String = ""
    let icon: String
    var warning = false
    var dot = false
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.s) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(warning ? AppTheme.danger : AppTheme.secondaryText)
                .frame(width: 28)
                .accessibilityHidden(true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.xs) {
                    titleText.fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: Space.xs)
                    if !value.isEmpty { valueText.fixedSize(horizontal: true, vertical: false) }
                }
                VStack(alignment: .leading, spacing: Space.xxs) {
                    titleText.fixedSize(horizontal: false, vertical: true)
                    if !value.isEmpty { valueText.fixedSize(horizontal: false, vertical: true) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if dot {
                Circle().fill(AppTheme.spark).frame(width: 8, height: 8)
                    .accessibilityHidden(true)
            }
            trailing()
        }
        .padding(.vertical, Space.xs)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    private var titleText: some View {
        Text(title)
            .scaledFont(size: 17, weight: .medium, relativeTo: .body)
            .foregroundStyle(warning ? AppTheme.danger : AppTheme.ink)
            .multilineTextAlignment(.leading)
    }

    private var valueText: some View {
        Text(value)
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondaryText)
            .multilineTextAlignment(.leading)
    }
}

/// A section: small label, then its content.
struct MeSection<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(title, subtitle: subtitle)
            content()
        }
    }
}

/// A toggle row in the same shape as the others.
struct MeToggleRow: View {
    let title: String
    let icon: String
    var line: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MeRowBody(title: title, value: "", icon: icon) {
                Toggle(title, isOn: $isOn).labelsHidden().tint(AppTheme.controlOn)
            }
            if let line {
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.leading, 28 + Space.s)
                    .padding(.bottom, Space.xs)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// The two safety tiles (F229): red icons, side by side; stacked at large text.
struct MeSafetyTiles: View {
    var onSafety: () -> Void
    var onEmergency: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s)) : AnyLayout(HStackLayout(spacing: Space.s))
        layout {
            tile("Safety & help", icon: "cross.case.fill", action: onSafety)
            tile("Emergency card", icon: "staroflife.fill", action: onEmergency)
        }
    }

    private func tile(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Space.s) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundStyle(AppTheme.danger)
                    .accessibilityHidden(true)
                Text(title)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
            .padding(Layout.tile)
            .glassSurface(cornerRadius: Radius.tile)
        }
        .buttonStyle(.pressable)
    }
}

/// A closed row that opens in place. Not `DisclosureGroup`: the Watch, which compiles these files too, has none.
struct FoldRow<Content: View>: View {
    let title: String
    @Binding var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { withAnimation(.smooth) { isOpen.toggle() } } label: {
                HStack(spacing: Space.xs) {
                    Text(title)
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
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
            .accessibilityAddTraits(isOpen ? .isSelected : [])
            if isOpen { content() }
        }
    }
}
