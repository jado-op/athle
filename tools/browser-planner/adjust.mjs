// The browser has no app bundle, no notifications, no network session and no atomic file writes. These are the only lines of the
// app's own files that change for the browser build, always in the copy, never in the app. None of them decides anything about
// training. If the app's file no longer has the expected text the build stops, so an adjustment can't silently miss.
//   node adjust.mjs <copied sources> <app checkout>
import fs from 'node:fs'; import path from 'node:path';
const [dir, app] = process.argv.slice(2);
function edit(name, steps) {
  const file = path.join(dir, name); let s = fs.readFileSync(file, 'utf8');
  for (const [from, to] of steps) {
    const next = s.replace(from, to);
    if (next === s) throw new Error(`${name}: expected text not found (${String(from).slice(0, 70)}). Look at the app's change, then update adjust.mjs.`);
    s = next;
  }
  fs.writeFileSync(file, s);
}
edit('BuiltInPack.swift', [[/, options: \.atomic\)/g, ')']]);
edit('CampusPack.swift', [[/, options: \.atomic\)/g, ')']]);
edit('TellLexicon.swift', [[/    \/\/\/ Fetches the server's lexicon[^\n]*\n    public func refresh\([\s\S]*?\n    }\n/, '']]);
edit('Localization.swift', [
  [/public static var chosen: String\? \{\n[\s\S]*?\n    }\n/, 'public static var chosen: String? { Store.shared.code }\n'],
  [/public static var locale: Locale \{\n[\s\S]*?\n    }\n/, 'public static var locale: Locale { Locale(identifier: Store.shared.code == "de" ? "de_DE" : "en_US") }\n'],
  [/\n *NotificationCenter\.default\.post\([^\n]*/, ''],
  [/(final class Store: @unchecked Sendable \{\n *static let shared = Store\(\)\n)[\s\S]*?\n    }\n}\n/, `$1        // The page hands over the same translation files the app reads from its bundle.
        var code = "en"
        var ui: [String: String] = [:]
        var texts: [String: String] = [:]
        var current: String { code }
        func reset() {}
        func lookup(_ english: String) -> String? { code == "en" ? nil : ui[english] }
        func content(_ english: String) -> String? { code == "en" ? nil : texts[english] ?? ui[english] }
        static func content(_ english: String, in bundle: Bundle?) -> String? { nil }
        var hasContent: Bool { code != "en" && !texts.isEmpty }
    }
}
`],
]);

// Two rules live in app files that need the whole app. Their text is cut out of the app's file, never written again here.
function cut(name, from) {
  const s = fs.readFileSync(path.join(app, 'app/Shared/Sources', name), 'utf8'), at = s.indexOf(from), end = s.indexOf(from.startsWith(' ') ? '\n    }\n' : '\n}\n', at);
  if (at < 0 || end < 0) throw new Error(`${name}: "${from.trim()}" not found`);
  return s.slice(at, end) + (from.startsWith(' ') ? '\n    }\n' : '\n}\n');
}
const busy = cut('DayStatus.swift', 'public enum BusyDays {').replaceAll('for: .now)', 'for: BrowserClock.now)').replaceAll('Date()', 'BrowserClock.now').replaceAll('UserDefaults = .day', 'MemoryDefaults = .shared');
fs.writeFileSync(path.join(dir, 'CutFromApp.swift'), `import Foundation
/// The page's "now": the prototype's day, not the computer's.
public enum BrowserClock { public nonisolated(unsafe) static var now = Date() }
/// Days off live in memory: the browser's UserDefaults crashes when a list is saved in it. Nothing is kept between questions anyway.
public final class MemoryDefaults: @unchecked Sendable {
    public static let shared = MemoryDefaults()
    private var lists: [String: [String]] = [:]
    public func stringArray(forKey key: String) -> [String]? { lists[key] }
    public func set(_ value: [String], forKey key: String) { lists[key] = value }
}
${busy}
public enum ProGate {
${cut('ProGate.swift', '    public static func competitionsForTaper(')}}
`);
