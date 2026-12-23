import SwiftUI

/// §15/§17: the one Apple Health ask, with the reason before the system page (#40, F272). It never opens by itself: the
/// check-in's sleep question and Me → Watch & Health open it. Everything here is optional; "Not now" leaves the whole app
/// working and asks nobody twice.
struct HealthPermissionView: View {
    var onFinished: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @AppStorage("healthPermissionAsked") private var asked = false
    @State private var isRequesting = false
    @State private var details = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        QuestionStep(
            question: "Let your phone fill this in",
            hint: "Sleep, heart and workouts from your watch, band or ring. Stays on this phone. Never shared, never sold.",
            buttonTitle: isRequesting ? "Connecting…" : "Connect Apple Health",
            buttonEnabled: !isRequesting,
            onClose: { finish() },
            tone: .body,
            secondaryTitle: "Not now",
            onSecondary: { finish() },
            onContinue: request
        ) {
            Button { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { details.toggle() } } label: {
                HStack(spacing: Space.s) {
                    Text("What exactly?")
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(details ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(details ? "Open" : "Closed"))
            if details {
                VStack(alignment: .leading, spacing: Space.m) {
                    reason("moon.zzz.fill", "Sleep",
                           "Reads how long you actually slept, so your morning check-in fills itself in instead of you guessing.")
                    reason("heart.fill", "Resting heart rate", "If it's higher than normal, the check-in asks how you feel.")
                    reason("figure.run", "Workouts",
                           "A run or game your watch recorded lightens the gym that day. Each session you finish is saved to Health, once.")
                    reason("waveform.path.ecg", "More readings",
                           "Heart-rate variability, activity, VO2 max, temperature and more: only what your watch, band or phone actually records.")
                    reason("hand.raised.fill", "Stays private",
                           "Health data stays on your phone and is only used inside the app. Never for ads, never shared, never sold.")
                }
                .cardStyle()
            }
        }
    }

    private func reason(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            // Unslop: one quiet glyph colour in a 28 pt column, no tinted tiles.
            Image(systemName: icon)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(AppTheme.ink)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func request() {
        isRequesting = true
        Task {
            await HealthKitManager.shared.requestAuthorization()
            // Only a real ask counts: this also starts the background reading.
            asked = true
            isRequesting = false
            finish()
            await HealthDataRepository.shared.reset()
            HealthSync.startIfAllowed()
        }
    }

    private func finish() {
        onFinished()
        dismiss()
    }
}
