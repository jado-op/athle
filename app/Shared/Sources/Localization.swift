import Foundation
#if canImport(SwiftUI)
import SwiftUI
#endif

// Languages (owner, 2026-12-11: "mach alles in verschiedenen Sprachen, die sich mit der iPhone-Sprache ändern, aber auch
// über die Einstellungen geändert werden können"): English, German, Spanish, French, Portuguese (Brazil), Italian, Japanese.
//
// How it works, one system for the iPhone, the Watch and the Linux harness:
// - The English sentence in the code is the key. `AppLanguage.t("Start")` looks it up in the chosen language's
//   `<lang>.lproj/Localizable.strings` and falls back to the English when there is no translation.
// - `Text`, `Button`, `Toggle`, `Label`, `navigationTitle` and `accessibilityLabel` given a plain `String` (a literal or a
//   variable — the engine's sentences included) look it up by themselves (the overloads at the bottom), so most code
//   needs no change at all.
// - A sentence with values inside uses `tr("You slept \(hours) and your recovery is \(percent).")`: the key keeps `%@`
//   for each value ("You slept %@ and your recovery is %@."), a translation may reorder them with `%1$@`, `%2$@`.
// - `tools/l10n.mjs extract` collects every key from the sources into `l10n/en.json`; translations live in
//   `l10n/<lang>.json` and `tools/l10n.mjs build` writes the `.strings` files.

public enum AppLanguage {
    /// The app's languages, in the order the picker shows them.
    public static let supported = ["en", "de", "es", "fr", "pt-BR", "it", "ja"]
    /// The athlete's choice; missing or "" = follow the iPhone.
    public static let storageKey = "ui.language"

    /// Each language in its own words (the picker never translates these).
    public static func nativeName(_ code: String) -> String {
        switch code {
        case "en": "English"
        case "de": "Deutsch"
        case "es": "Español"
        case "fr": "Français"
        case "pt-BR": "Português (Brasil)"
        case "it": "Italiano"
        case "ja": "日本語"
        default: code
        }
    }

    /// The chosen code, or nil = the iPhone's language.
    public static var chosen: String? {
        guard let code = UserDefaults.standard.string(forKey: storageKey), supported.contains(code) else { return nil }
        return code
    }

    /// The language in use now.
    public static var current: String { Store.shared.current }

    /// The locale that matches it (dates and numbers follow the language when the athlete picked one).
    /// B175: the language the athlete picked plus the phone's own region, so the clock style (24 h or AM/PM), the first
    /// weekday and number format stay the phone's. pt-BR already has a region.
    public static var locale: Locale {
        guard let code = chosen else { return .autoupdatingCurrent }
        let id = code.replacingOccurrences(of: "-", with: "_")
        if code.contains("-") { return Locale(identifier: id) }
        if let region = Locale.autoupdatingCurrent.region?.identifier, !region.isEmpty {
            return Locale(identifier: "\(id)_\(region)")
        }
        return Locale(identifier: id)
    }

    /// B175: the user's calendar with this locale, for weekday and month names made in code.
    public static var calendar: Calendar {
        var calendar = Calendar.autoupdatingCurrent
        calendar.locale = locale
        return calendar
    }

    /// B177: widgets and the Watch run in their own process, so the phone sends its language along. nil clears an
    /// earlier choice (the phone follows the iPhone). Never called on the phone itself.
    public static func adopt(_ code: String?) {
        let defaults = UserDefaults.standard
        let wanted = code.flatMap { supported.contains($0) ? $0 : nil }
        guard defaults.string(forKey: storageKey) != wanted else { return }
        if let wanted { defaults.set(wanted, forKey: storageKey) } else { defaults.removeObject(forKey: storageKey) }
        Store.shared.reset()
    }

    /// Pick a language (nil = like the iPhone). Text in the app changes at once; system texts (alerts from iOS,
    /// permission prompts) follow at the next launch.
    public static func set(_ code: String?) {
        let defaults = UserDefaults.standard
        if let code, supported.contains(code) {
            defaults.set(code, forKey: storageKey)
            defaults.set([code], forKey: "AppleLanguages")
        } else {
            defaults.removeObject(forKey: storageKey)
            defaults.removeObject(forKey: "AppleLanguages")
        }
        Store.shared.reset()
        NotificationCenter.default.post(name: changed, object: nil)
    }

    public static let changed = Notification.Name("AppLanguage.changed")

    /// The English sentence in the current language.
    public static func t(_ english: String) -> String {
        guard let found = find(english) else { return english.isEmpty ? english : inSentence(english) ?? english }
        return found
    }

    /// A title said inside a sentence ("Aerobic base" → "your sport needs aerobic base") is the title's own translation:
    /// lower case at its start, except in German, where nouns keep their capital.
    private static func inSentence(_ english: String) -> String? {
        guard let first = english.first, first.isLowercase, english.count <= 40, !english.contains("%"),
              let title = find(first.uppercased() + english.dropFirst()) else { return nil }
        return current == "de" ? title : title.prefix(1).lowercased() + title.dropFirst()
    }

    private static func find(_ english: String) -> String? {
        #if DEBUG
        if let probe { return probe(english) }
        #endif
        return Store.shared.lookup(english)
    }

    #if DEBUG
    /// Tests only: stands in for a translation, so a sentence that was put together without one shows (`MixedLanguageTests`).
    @TaskLocal static var probe: (@Sendable (String) -> String?)?
    #endif

    /// Fill `%@` / `%1$@` placeholders with the values in order (`%%` is a percent sign).
    public static func fill(_ template: String, _ args: [String]) -> String {
        guard template.contains("%") else { return template }
        var out = ""
        var next = 0
        let chars = Array(template)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            guard c == "%", i + 1 < chars.count else { out.append(c); i += 1; continue }
            if chars[i + 1] == "%" { out.append("%"); i += 2; continue }
            if chars[i + 1] == "@" {
                out += next < args.count ? args[next] : ""
                next += 1
                i += 2
                continue
            }
            // %1$@ … %9$@
            if i + 3 < chars.count, let n = chars[i + 1].wholeNumberValue, chars[i + 2] == "$", chars[i + 3] == "@" {
                out += n - 1 < args.count && n >= 1 ? args[n - 1] : ""
                i += 4
                continue
            }
            out.append(c)
            i += 1
        }
        return out
    }

    final class Store: @unchecked Sendable {
        static let shared = Store()
        private let lock = NSLock()
        private var resolved: String?
        private var bundle: Bundle?

        var current: String {
            lock.lock(); defer { lock.unlock() }
            return resolveLocked()
        }

        func reset() {
            lock.lock(); defer { lock.unlock() }
            resolved = nil
            bundle = nil
        }

        private func resolveLocked() -> String {
            if let resolved { return resolved }
            let code = AppLanguage.chosen
                ?? Bundle.preferredLocalizations(from: AppLanguage.supported, forPreferences: Locale.preferredLanguages).first
                ?? "en"
            resolved = code
            if code != "en", let path = Bundle.main.path(forResource: code, ofType: "lproj") {
                bundle = Bundle(path: path)
            } else {
                bundle = nil
            }
            return code
        }

        /// nil: English is the language, or there is no translation.
        func lookup(_ english: String) -> String? {
            lock.lock()
            _ = resolveLocked()
            let bundle = self.bundle
            lock.unlock()
            guard let bundle, !english.isEmpty else { return nil }
            let missing = "\u{1}"
            let found = bundle.localizedString(forKey: english, value: missing, table: "Localizable")
            return found == missing ? nil : found
        }

        /// Content text (lessons, guides, exercises): `Content.strings` first, then the UI table; nil = no translation.
        func content(_ english: String) -> String? {
            lock.lock()
            _ = resolveLocked()
            let bundle = self.bundle
            lock.unlock()
            return Self.content(english, in: bundle)
        }

        static func content(_ english: String, in bundle: Bundle?) -> String? {
            guard let bundle, !english.isEmpty else { return nil }
            let missing = "\u{1}"
            let found = bundle.localizedString(forKey: english, value: missing, table: "Content")
            if found != missing { return found }
            let ui = bundle.localizedString(forKey: english, value: missing, table: "Localizable")
            return ui == missing ? nil : ui
        }

        /// The bundle has content translations at all (else a pack needn't be walked).
        var hasContent: Bool {
            lock.lock()
            _ = resolveLocked()
            let bundle = self.bundle
            lock.unlock()
            return bundle?.path(forResource: "Content", ofType: "strings") != nil
        }
    }
}

/// A sentence with values in it, translated: `tr("Ready \(day)")`.
public struct Tr: ExpressibleByStringInterpolation, Sendable {
    public var key: String
    public var args: [String]

    public init(stringLiteral value: String) {
        key = value.replacingOccurrences(of: "%", with: "%%")
        args = []
    }

    public init(stringInterpolation: StringInterpolation) {
        key = stringInterpolation.key
        args = stringInterpolation.args
    }

    public struct StringInterpolation: StringInterpolationProtocol, Sendable {
        var key = ""
        var args: [String] = []
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {
            key += literal.replacingOccurrences(of: "%", with: "%%")
        }
        public mutating func appendInterpolation<T>(_ value: T) {
            key += "%@"
            args.append(String(describing: value))
        }
    }
}

public func tr(_ text: Tr) -> String {
    // A value that is itself a word the app knows ("race", "Soccer", "Legs") is said in the language too.
    AppLanguage.fill(AppLanguage.t(text.key), text.args.map(AppLanguage.t))
}

#if canImport(SwiftUI)
// Plain strings shown by SwiftUI go through the language (non-generic beats SwiftUI's generic `StringProtocol` inits,
// and a literal picks `String` over `LocalizedStringKey`). User text that isn't a key comes back unchanged.
public extension Text {
    init(_ content: String) {
        self.init(verbatim: AppLanguage.t(content))
    }
}

public extension Button where Label == Text {
    init(_ title: String, action: @escaping () -> Void) {
        self.init(action: action) { Text(verbatim: AppLanguage.t(title)) }
    }

    init(_ title: String, role: ButtonRole?, action: @escaping () -> Void) {
        self.init(role: role, action: action) { Text(verbatim: AppLanguage.t(title)) }
    }
}

public extension Toggle where Label == Text {
    init(_ title: String, isOn: Binding<Bool>) {
        self.init(isOn: isOn) { Text(verbatim: AppLanguage.t(title)) }
    }
}

public extension Label where Title == Text, Icon == Image {
    init(_ title: String, systemImage: String) {
        self.init { Text(verbatim: AppLanguage.t(title)) } icon: { Image(systemName: systemImage) }
    }
}

public extension View {
    func navigationTitle(_ title: String) -> some View {
        navigationTitle(Text(verbatim: AppLanguage.t(title)))
    }

    func accessibilityLabel(_ label: String) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibilityLabel(Text(verbatim: AppLanguage.t(label)))
    }
}
#endif

public extension Sequence where Element == String {
    /// Several short texts in one line ("Legs · Power"), each said in the athlete's language. A joined line is never
    /// found as a whole again, so its pieces have to be looked up before they are joined.
    func said(_ separator: String) -> String {
        map { AppLanguage.t($0) }.joined(separator: separator)
    }
}

public extension String {
    /// A name inside a sentence ("your soccer season"): lowercased, except in German, where nouns keep their capital.
    var inSentence: String { AppLanguage.current == "de" ? self : lowercased() }
}
