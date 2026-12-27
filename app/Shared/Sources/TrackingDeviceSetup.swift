import Foundation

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

    /// What the athlete picked, kept on this phone (never synced; it only shapes setup help).
    static var saved: Set<TrackingDevice> {
        get { Set((UserDefaults.standard.stringArray(forKey: storageKey) ?? []).compactMap(TrackingDevice.init(rawValue:))) }
        set { UserDefaults.standard.set(newValue.map(\.rawValue).sorted(), forKey: storageKey) }
    }
}

/// Until Google has reviewed ATHLE only its test users can sign in there, so nobody else gets a button that Google refuses
/// (F273, decision 11). THE SWITCH: set `isDone` to true after the approval and every place shows its button again.
enum GoogleReview {
    static let isDone = false

    /// Set on this phone once Google let somebody sign in (only its test users get that far), or with `-google.testUser YES`.
    static let testKey = "google.testUser"

    /// The line that stands where the button would be.
    static let waitingLine = "Fitbit and Pixel Watch aren't ready for everyone yet. You can type in your sleep until then."

    /// "Connect with Google" for a Fitbit or Pixel Watch: after the review, for test users, and for whoever is connected already.
    static func offersWatch(connected: Bool, _ defaults: UserDefaults = .standard) -> Bool {
        GoogleHealthSync.isAvailable && (isDone || connected || defaults.bool(forKey: testKey))
    }

    /// "Sign in with Google" to make an account. Under "Welcome back" it always stands, for people who already use it (XD16).
    @MainActor static func offersNewAccount(_ defaults: UserDefaults = .standard) -> Bool {
        GoogleSignIn.isAvailable && (isDone || defaults.bool(forKey: testKey))
    }
}
