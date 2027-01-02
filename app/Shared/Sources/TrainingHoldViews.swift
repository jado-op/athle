import SwiftUI

/// Why there's no guided training right now, in one calm sentence, and what stays open (stage 1C). The words come from the
/// rule that decided (`TrainingGate`); nothing here is medical advice of its own.
struct TrainingHoldMessage: View {
    let check: StartCheck
    var size: CGFloat = 20

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Not today")
                .font(.system(size: size, weight: .light))
                .foregroundStyle(AppTheme.ink)
            Text(check.sentence ?? "")
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(footnote)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("training.hold")
    }

    private var footnote: String {
        guard let hold = check.hold else { return "You can still look at every exercise." }
        return hold.allowsGentle ? "Easy mobility is still there if you feel like moving. If you answered by mistake, change it in your check-in."
            : "You can still look at every exercise and everything you've logged."
    }
}

/// A Start button, or the reason there's none today. Asks the one gate each time it's drawn.
@MainActor
struct GatedStart<Start: View>: View {
    let session: GeneratedSession
    let athlete: Athlete?
    var coach = false
    @ViewBuilder let start: () -> Start
    /// Redrawn when something is told while this is on screen.
    @State private var revision = 0

    private var check: StartCheck? {
        _ = revision
        guard let athlete else { return nil }
        return TodayEngine.startCheck(session.items, decision: session.decision, coach: coach, athlete: athlete,
                                      catalogue: CatalogueLoader.load(from: AppConfig.packsDirectory()))
    }

    var body: some View {
        Group {
            if let check, check.isBlocked {
                TrainingHoldMessage(check: check)
                    .padding(Layout.tile)
                    .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                start()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in revision += 1 }
    }
}
