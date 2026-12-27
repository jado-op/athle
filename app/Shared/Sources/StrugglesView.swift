import SwiftUI

/// Me → My Development Goals: up to three goals the training leans towards.
struct StrugglesSheet: View {
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected = Struggles.selected

    @State private var showsMore = Struggles.selected.contains { !Struggle.firstSix.contains($0) }

    var body: some View {
        StepScaffold(
            title: "What do you want to get better at?",
            subtitle: tr("Pick up to \(Struggles.maximum)."),
            onClose: { dismiss() },
            onConfirm: {
                Struggles.selected = selected
                onSaved()
                dismiss()
            }
        ) {
            VStack(alignment: .leading, spacing: Space.s) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)], spacing: Space.s) {
                    ForEach(Struggle.firstSix) { struggle in tile(struggle) }
                }
                if showsMore {
                    VStack(spacing: Space.s) {
                        ForEach(Struggle.moreGoals) { struggle in
                            Button { toggle(struggle) } label: {
                                OptionRow(title: struggle.plainTitle, subtitle: struggle.whatChanges,
                                          systemImage: struggle.systemImage, isSelected: selected.contains(struggle))
                            }
                            .buttonStyle(.pressable)
                            .opacity(!selected.contains(struggle) && selected.count >= Struggles.maximum ? 0.45 : 1)
                        }
                    }
                } else {
                    Button("More goals") { withAnimation(.easeOut(duration: 0.2)) { showsMore = true } }
                        .buttonStyle(.secondary)
                }
                if selected.count >= Struggles.maximum {
                    Text(tr("That's \(Struggles.maximum). Tap one to swap it."))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
        }
    }

    private func toggle(_ struggle: Struggle) {
        if selected.contains(struggle) {
            selected.removeAll { $0 == struggle }
        } else if selected.count < Struggles.maximum {
            selected.append(struggle)
        }
    }

    private func tile(_ struggle: Struggle) -> some View {
        let isOn = selected.contains(struggle)
        return Button { toggle(struggle) } label: {
            VStack(spacing: Space.xs) {
                Image(systemName: struggle.systemImage)
                    .font(.system(size: 24, weight: .regular))
                    .accessibilityHidden(true)
                Text(struggle.plainTitle)
                    .scaledFont(size: 15, weight: .medium, relativeTo: .subheadline)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(AppTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 88)
            .padding(Space.s)
            .glassSurface()
            .overlay(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous).stroke(AppTheme.ink.opacity(isOn ? 0.8 : 0), lineWidth: 1.5))
        }
        .buttonStyle(.pressable)
        .opacity(!isOn && selected.count >= Struggles.maximum ? 0.45 : 1)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
