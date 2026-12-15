import SwiftUI

/// The watch, band or ring an athlete tracks sleep or training with (owner, 2026-12-15: "ins app onboarding eine
/// frage… nutzt du ein device zum tracking… welches von liste der unterstützten oder andere, die in Apple Health
/// schreiben"). Every one of them reaches ATHLE the same way it does in Me → Apple Health: through Health, or —
/// Fitbit and Pixel Watch, which don't write to Health — through Google (`GoogleHealthSync`). No brand code beyond
/// naming its own app in a sentence.
enum TrackingDevice: String, CaseIterable, Hashable {
    case appleWatch, garmin, fitbit, pixelWatch, oura, whoop, polar, suunto, coros, withings, other

    static let storageKey = "setup.trackingDevices"

    var title: String {
        switch self {
        case .appleWatch: "Apple Watch"
        case .garmin: "Garmin"
        case .fitbit: "Fitbit"
        case .pixelWatch: "Pixel Watch"
        case .oura: "Oura Ring"
        case .whoop: "WHOOP"
        case .polar: "Polar"
        case .suunto: "Suunto"
        case .coros: "COROS"
        case .withings: "Withings"
        case .other: "Another one that writes to Apple Health"
        }
    }

    /// Reads through Google rather than Health.
    var viaGoogle: Bool { self == .fitbit || self == .pixelWatch }

    /// The device's own app, where Apple Health is turned on (nil: Apple Watch writes by itself; other: unknown).
    var appName: String? {
        switch self {
        case .garmin: "Garmin Connect"
        case .oura: "Oura"
        case .whoop: "WHOOP"
        case .polar: "Polar Flow"
        case .suunto: "Suunto"
        case .coros: "COROS"
        case .withings: "Withings"
        case .appleWatch, .fitbit, .pixelWatch, .other: nil
        }
    }

    /// The list shown: Fitbit and Pixel Watch only while this build can sign in to Google.
    static var offered: [TrackingDevice] {
        allCases.filter { !$0.viaGoogle || GoogleHealthSync.isAvailable }
    }

    /// What the athlete picked, kept on this phone (never synced; it only shapes setup help).
    static var saved: Set<TrackingDevice> {
        get { Set((UserDefaults.standard.stringArray(forKey: storageKey) ?? []).compactMap(TrackingDevice.init(rawValue:))) }
        set { UserDefaults.standard.set(newValue.map(\.rawValue).sorted(), forKey: storageKey) }
    }
}

/// "Do you track sleep or training with a device?" — Yes / No, and with Yes the list (several allowed).
struct TrackingDeviceQuestion: View {
    @Binding var tracks: Bool?
    @Binding var devices: Set<TrackingDevice>

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            AnswerList([true, false], title: { $0 ? "Yes" : "No, not right now" }, isSelected: { tracks == $0 }) { answer in
                tracks = answer
                if !answer { devices = [] }
            }
            if tracks == true {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionSubtitle("Which one? Pick all you wear.")
                    ForEach(TrackingDevice.offered, id: \.self) { device in
                        let on = devices.contains(device)
                        Button {
                            if on { devices.remove(device) } else { devices.insert(device) }
                        } label: {
                            AnswerRow(title: device.title, isSelected: on) { EmptyView() }
                        }
                        .buttonStyle(.pressable)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .sensoryFeedback(Haptics.pick, trigger: devices)
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: tracks)
    }
}

/// The step after the device question: connect what was picked, now or later (Me → Apple Health does the same).
struct TrackingDeviceConnect: View {
    let devices: Set<TrackingDevice>

    @ObservedObject private var google = GoogleHealthSync.shared
    @AppStorage("healthPermissionAsked") private var healthAsked = false
    @State private var requestingHealth = false

    private var healthDevices: [TrackingDevice] {
        TrackingDevice.allCases.filter { devices.contains($0) && !$0.viaGoogle }
    }
    private var googleDevices: [TrackingDevice] {
        TrackingDevice.allCases.filter { devices.contains($0) && $0.viaGoogle }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            if !healthDevices.isEmpty { healthCard }
            if !googleDevices.isEmpty { googleCard }
            Text("Skip it if you like: Me → Apple Health connects any device later. Everything in ATHLE works without one.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Through Apple Health

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text("Apple Health")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            ForEach(healthDevices, id: \.self) { device in
                deviceHelp(device)
            }
            step(healthDevices.contains(where: { $0 != .appleWatch }) ? "Then allow ATHLE to read Health: sleep, heart, activity and workouts."
                 : "Allow ATHLE to read Health: sleep, heart, activity and workouts.")
            if healthAsked {
                Label("Done", systemImage: "checkmark.circle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
            } else {
                Button(requestingHealth ? "Connecting…" : "Allow in Apple Health", action: allowHealth)
                    .buttonStyle(.secondary)
                    .disabled(requestingHealth || !HealthKitManager.shared.isAvailable)
            }
            Text("Health data stays on your phone and is only used inside the app.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle()
    }

    @ViewBuilder
    private func deviceHelp(_ device: TrackingDevice) -> some View {
        switch device {
        case .appleWatch:
            step("Apple Watch writes to Health by itself.")
        case .garmin:
            step("Garmin: in Garmin Connect tap More (☰) → Settings → Connected Apps → Apple Health, turn on everything it offers, then sync your watch once.")
        case .other:
            step("Your device: in its own app, turn on Apple Health (usually under Settings → Connected apps or Integrations) and let it write.")
        default:
            if let app = device.appName {
                step(tr("\(device.title): in the \(app) app, turn on Apple Health (usually under Settings → Connected apps or Integrations) and let it write."))
            }
        }
    }

    private func allowHealth() {
        requestingHealth = true
        Task {
            _ = await HealthKitManager.shared.requestAuthorization()
            healthAsked = true
            requestingHealth = false
            await HealthDataRepository.shared.reset()
            HealthSync.startIfAllowed()
        }
    }

    // MARK: Through Google (Fitbit, Pixel Watch)

    private var googleCard: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(googleDevices.count > 1 ? "Fitbit and Pixel Watch" : googleDevices[0].title)
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            Text(google.connected
                 ? "Connected through Google. Workouts, sleep, resting heart rate, HRV, breathing rate and temperature come in like any watch's."
                 : "They don't write to Apple Health. Sign in with the Google account your Fitbit app uses, and ATHLE reads your workouts, sleep and heart data straight from Google.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let problem = google.problem {
                Text(problem)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if google.connected {
                Label("Connected", systemImage: "checkmark.circle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
            } else {
                Button(google.working ? "Connecting…" : "Connect with Google") {
                    Task { await google.connect() }
                }
                .buttonStyle(.secondary)
                .disabled(google.working)
            }
            Text("Read only, and only on this phone. The Google sign-in is kept in this phone's keychain.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle()
    }

    private func step(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
            Image(systemName: "circle.fill")
                .font(.system(size: 5))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
