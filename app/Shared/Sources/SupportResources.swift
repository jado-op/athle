import Foundation

/// "Need to talk to someone?" — who to call, by country. Configured here;
/// the phone's region picks the entry (Germany: Nummer gegen Kummer).
public struct SupportResource: Equatable, Sendable {
    public let name: String
    /// Dialable digits for a tel: link, or nil when there is no single number.
    public let phone: String?
    /// The number as people write it.
    public let display: String?
    public let detail: String
    public let emergency: String
    public let website: String?
}

public enum SupportResources {
    /// Region code (ISO 3166) → resource. Add a country here.
    public static let byRegion: [String: SupportResource] = [
        "DE": SupportResource(name: "Nummer gegen Kummer", phone: "116111", display: "116 111",
                              detail: "Kinder- und Jugendtelefon: free and anonymous, Monday to Saturday, 2–8 pm.",
                              emergency: "112", website: "https://www.nummergegenkummer.de"),
        "AT": SupportResource(name: "Rat auf Draht", phone: "147", display: "147",
                              detail: "Free and anonymous, any time.", emergency: "112", website: "https://www.rataufdraht.at"),
        "CH": SupportResource(name: "Pro Juventute 147", phone: "147", display: "147",
                              detail: "Free and confidential, any time — also by chat and text.", emergency: "112",
                              website: "https://www.147.ch"),
        "US": SupportResource(name: "988 Suicide & Crisis Lifeline", phone: "988", display: "988",
                              detail: "Call or text, free, any time.", emergency: "911", website: "https://988lifeline.org"),
        "GB": SupportResource(name: "Childline", phone: "08001111", display: "0800 1111",
                              detail: "Free and confidential, any time.", emergency: "999", website: "https://www.childline.org.uk"),
        // Added 2026-12-15 (Project 3 §15), each checked against the service's own or a government page that day.
        "FR": SupportResource(name: "3114", phone: "3114", display: "3114",
                              detail: "National suicide prevention line: free and confidential, any time.", emergency: "112",
                              website: "https://www.sante.fr/le-numero-national-de-prevention-du-suicide-0"),
        "ES": SupportResource(name: "Línea 024", phone: "024", display: "024",
                              detail: "Free and confidential, any time.", emergency: "112",
                              website: "https://www.sanidad.gob.es/linea024/"),
        "IT": SupportResource(name: "Telefono Azzurro", phone: "19696", display: "1.96.96",
                              detail: "For children and teenagers: free, any time — also by chat.", emergency: "112",
                              website: "https://azzurro.it"),
        "BR": SupportResource(name: "CVV", phone: "188", display: "188",
                              detail: "Emotional support: free, any time.", emergency: "192",
                              website: "https://cvv.org.br"),
        "CA": SupportResource(name: "Kids Help Phone", phone: "18006686868", display: "1-800-668-6868",
                              detail: "Free, any time, in English or French. Or text CONNECT to 686868, or call or text 988.",
                              emergency: "911", website: "https://kidshelpphone.ca"),
        "AU": SupportResource(name: "Kids Helpline", phone: "1800551800", display: "1800 55 1800",
                              detail: "For ages 5 to 25: free, any time, also from a mobile.", emergency: "000",
                              website: "https://kidshelpline.com.au"),
        "JP": SupportResource(name: "チャイルドライン", phone: "0120997777", display: "0120-99-7777",
                              detail: "Up to age 18: free, every day 4–9 pm (closed 29 December to 3 January).", emergency: "119",
                              website: "https://childline.or.jp"),
    ]

    /// Anywhere else.
    public static let fallback = SupportResource(
        name: "Someone you trust", phone: nil, display: nil,
        detail: "Talk to a parent, a coach, a teacher or another adult you trust.",
        emergency: "your local emergency number", website: nil)

    public static func resource(region: String?) -> SupportResource {
        region.flatMap { byRegion[$0.uppercased()] } ?? fallback
    }
}
