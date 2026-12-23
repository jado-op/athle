import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

/// Campus's evidence pack (content/src/campus → Generated/CampusPackContent.swift):
/// the full lessons with their claims, sources and visuals, bundled in the app so
/// everything works offline. Foundation only (the engine harness decodes it).
///
/// Kinds of writing stay apart: a block says whether it is our own teaching, a
/// made-up example, a product rule, or evidence that cites claims (each claim cites
/// checked sources). Nothing in the pack is the athlete's data.
public struct CampusPackContent: Decodable, Sendable {
    public private(set) var learningEvidence: CampusLearningEvidence?

    private enum CodingKeys: String, CodingKey {
        case contentVersion, schemaVersion, checked, reviewNote, lessons, claims, visuals, sources
        case eligibility, requires, graph, edgeReasons, pathwayTexts, learningEvidence
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(contentVersion: try c.decode(String.self, forKey: .contentVersion),
                  schemaVersion: try c.decode(Int.self, forKey: .schemaVersion),
                  checked: try c.decode(String.self, forKey: .checked),
                  reviewNote: try c.decode(String.self, forKey: .reviewNote),
                  lessons: try c.decode([CampusRichLesson].self, forKey: .lessons),
                  claims: try c.decode([CampusClaim].self, forKey: .claims),
                  visuals: try c.decode([CampusVisual].self, forKey: .visuals),
                  sources: try c.decode([CampusSource].self, forKey: .sources),
                  eligibility: try c.decodeIfPresent(CampusEligibility.self, forKey: .eligibility),
                  requires: try c.decodeIfPresent([String].self, forKey: .requires),
                  graph: try c.decodeIfPresent(CampusGraph.self, forKey: .graph),
                  edgeReasons: try c.decodeIfPresent([String: String].self, forKey: .edgeReasons),
                  pathwayTexts: try c.decodeIfPresent([String: CampusPathwayText].self, forKey: .pathwayTexts))
        if c.contains(.learningEvidence) {
            let registry = try c.decode(CampusLearningEvidence.self, forKey: .learningEvidence)
            try registry.validate(against: self)
            learningEvidence = registry
        } else if requires?.contains("learning-evidence-v1") == true {
            throw CampusLearningEvidence.Invalid.contract
        }
    }

    fileprivate mutating func attachBundledEvidence(_ json: String) throws {
        let registry = try JSONDecoder().decode(CampusLearningEvidence.self, from: Data(json.utf8))
        try registry.validate(against: self)
        learningEvidence = registry
    }

    public let contentVersion: String
    public let schemaVersion: Int
    public let checked: String
    public let reviewNote: String
    public let lessons: [CampusRichLesson]
    public let claims: [CampusClaim]
    public let visuals: [CampusVisual]
    public let sources: [CampusSource]
    /// Which lessons may be shown (Project 3 §6): old lessons held for review, revoked lessons, held concepts.
    /// Nil only in a pack from before Phase 3.0 — then `CampusCatalog` fails closed.
    public let eligibility: CampusEligibility?
    /// Features this pack needs a build to understand (§17); a pack naming one this build lacks is refused.
    public let requires: [String]?
    /// The knowledge graph (Phase 3.1): concepts, typed edges, pathways — code keys only. Nil in older packs:
    /// Read next then uses the hand-picked links and shared tags.
    public let graph: CampusGraph?
    /// The authored reason for each shipped edge (key "from|to|type", `CampusGraph.Edge.key`), translated like
    /// the lessons — Read next shows it (Phase 3.1B H). Nil in older packs.
    public let edgeReasons: [String: String]?
    /// Each shipped pathway's title and one-sentence summary (translated). Nil in older packs.
    public let pathwayTexts: [String: CampusPathwayText]?

    static let quarantined = CampusPackContent(contentVersion: "unavailable", schemaVersion: 1, checked: "", reviewNote: "",
        lessons: [], claims: [], visuals: [], sources: [], eligibility: CampusEligibility(restricted: ["*"]))

    public static let empty = CampusPackContent(contentVersion: "0", schemaVersion: 1, checked: "", reviewNote: "",
                                                lessons: [], claims: [], visuals: [], sources: [])

    init(contentVersion: String, schemaVersion: Int, checked: String, reviewNote: String,
         lessons: [CampusRichLesson], claims: [CampusClaim], visuals: [CampusVisual], sources: [CampusSource],
         eligibility: CampusEligibility? = nil, requires: [String]? = nil, graph: CampusGraph? = nil,
         edgeReasons: [String: String]? = nil, pathwayTexts: [String: CampusPathwayText]? = nil) {
        self.contentVersion = contentVersion; self.schemaVersion = schemaVersion; self.checked = checked
        self.reviewNote = reviewNote; self.lessons = lessons; self.claims = claims; self.visuals = visuals; self.sources = sources
        self.eligibility = eligibility; self.requires = requires; self.graph = graph
        self.edgeReasons = edgeReasons; self.pathwayTexts = pathwayTexts
    }

    /// Features this build understands (content/src/campus/index.js FEATURE_FIRST_BUILD).
    public static let knownFeatures: Set<String> = ["eligibility", "scenario-semantics"]

    /// False when the pack requires a feature this build can't honour (it is then never installed or used).
    public var isSupported: Bool { Set(requires ?? []).isSubset(of: Self.knownFeatures) }
}

/// A learning pathway's words (content/src/campus/graph.js PATHWAYS): a title and what it walks through.
public struct CampusPathwayText: Decodable, Sendable, Equatable {
    public let title: String
    public let summary: String

    public init(title: String, summary: String) {
        self.title = title
        self.summary = summary
    }
}

public struct CampusRichLesson: Decodable, Sendable, Identifiable, Hashable {
    public let id: String
    public let revision: Int
    public let title: String
    public let subcategory: String
    public let subcategoryTitle: String
    public let minutes: Int
    public let minAge: Int
    public let stage: String?
    public let tags: [String]
    public let related: [String]
    /// True when this lesson is the next revision of an older, shorter lesson with the same id.
    public let merged: Bool
    public let changeSummary: String?
    public let reviewState: String
    public let sourceIDs: [String]
    public let blocks: [CampusBlock]
    /// The athlete's language lacks part of this lesson, so all of it is shown in English (Project 3 §14:
    /// never half one language, half another). Set by `ContentL10n.localize`, not by the pack.
    public let shownInEnglish: Bool

    enum CodingKeys: String, CodingKey {
        case id, revision, title, subcategory, subcategoryTitle, minutes, minAge, stage, tags, related, merged, changeSummary, reviewState, sourceIDs, blocks
        case shownInEnglish = "_shownInEnglish"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        revision = try c.decodeIfPresent(Int.self, forKey: .revision) ?? 1
        title = try c.decode(String.self, forKey: .title)
        subcategory = try c.decode(String.self, forKey: .subcategory)
        subcategoryTitle = try c.decodeIfPresent(String.self, forKey: .subcategoryTitle) ?? ""
        minutes = try c.decodeIfPresent(Int.self, forKey: .minutes) ?? 5
        minAge = try c.decodeIfPresent(Int.self, forKey: .minAge) ?? 13
        stage = try c.decodeIfPresent(String.self, forKey: .stage)
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        related = try c.decodeIfPresent([String].self, forKey: .related) ?? []
        merged = try c.decodeIfPresent(Bool.self, forKey: .merged) ?? false
        changeSummary = try c.decodeIfPresent(String.self, forKey: .changeSummary)
        reviewState = try c.decodeIfPresent(String.self, forKey: .reviewState) ?? "draft"
        sourceIDs = try c.decodeIfPresent([String].self, forKey: .sourceIDs) ?? []
        // A block type this build doesn't know is skipped, never a failed lesson.
        blocks = try c.decode([LossyBlock].self, forKey: .blocks).compactMap(\.block)
        shownInEnglish = try c.decodeIfPresent(Bool.self, forKey: .shownInEnglish) ?? false
    }
}

/// One part of a lesson.
public enum CampusBlock: Hashable, Sendable {
    case opening(String)
    case explanation(heading: String?, text: String, productRule: Bool)
    /// Research: the plain line first, then the detail and the claims it cites.
    case evidence(heading: String?, text: String, simple: String?, claimIDs: [String], guidance: Bool)
    case example(heading: String?, text: String)
    case visual(id: String)
    case scenario(nodes: [CampusScenarioNode], personalRoute: CampusRoute?)
    case retrieval(prompt: String, reveal: String, misconception: String?)
    case reflection(prompt: String, sensitive: Bool)
    case safety(text: String, route: CampusRoute)
    case closing(String)
}

public enum CampusRoute: String, Hashable, Sendable, Decodable {
    case checkin, support, emergency
}

public struct CampusScenarioNode: Hashable, Sendable, Decodable {
    public let id: String
    public let prompt: String
    public let next: String?
    public let choices: [CampusScenarioChoice]
}

public struct CampusScenarioChoice: Hashable, Sendable, Decodable {
    /// The four verdicts every build reads (older builds fail a choice with any other value, so this set stays).
    public enum Verdict: String, Hashable, Sendable, Decodable {
        case best, reasonable
        case moreInfo = "more_info"
        case unsafe
    }
    public let text: String
    public let verdict: Verdict
    public let why: String
    /// The finer reading (Project 3 §11), sent beside `verdict` as `kind`; nil in older packs.
    public let kind: String?

    public init(text: String, verdict: Verdict, why: String, kind: String? = nil) {
        self.text = text; self.verdict = verdict; self.why = why; self.kind = kind
    }

    /// What the choice means for feedback and review scoring.
    public var semantics: CampusChoiceSemantics { CampusChoiceSemantics(kind: kind, verdict: verdict) }
}

/// The raw block, decoded loosely so a new field or type never breaks the app.
private struct LossyBlock: Decodable {
    let block: CampusBlock?

    private struct Raw: Decodable {
        let type: String
        let `class`: String?
        let heading: String?
        let text: String?
        let simple: String?
        let claimIDs: [String]?
        let visualID: String?
        let nodes: [CampusScenarioNode]?
        let personalRoute: String?
        let prompt: String?
        let reveal: String?
        let misconception: String?
        let sensitivity: String?
        let route: String?
    }

    init(from decoder: Decoder) throws {
        guard let raw = try? Raw(from: decoder) else { block = nil; return }
        switch raw.type {
        case "opening": block = raw.text.map(CampusBlock.opening)
        case "explanation": block = raw.text.map { .explanation(heading: raw.heading, text: $0, productRule: raw.class == "product_rule") }
        case "evidence":
            block = raw.text.map { .evidence(heading: raw.heading, text: $0, simple: raw.simple, claimIDs: raw.claimIDs ?? [], guidance: raw.class == "guidance") }
        case "example": block = raw.text.map { .example(heading: raw.heading, text: $0) }
        case "visual": block = raw.visualID.map { .visual(id: $0) }
        case "scenario":
            block = raw.nodes.flatMap { $0.isEmpty ? nil : .scenario(nodes: $0, personalRoute: raw.personalRoute.flatMap(CampusRoute.init(rawValue:))) }
        case "retrieval":
            if let prompt = raw.prompt, let reveal = raw.reveal { block = .retrieval(prompt: prompt, reveal: reveal, misconception: raw.misconception) } else { block = nil }
        case "reflection": block = raw.prompt.map { .reflection(prompt: $0, sensitive: raw.sensitivity == "sensitive") }
        case "safety":
            if let text = raw.text { block = .safety(text: text, route: raw.route.flatMap(CampusRoute.init(rawValue:)) ?? .checkin) } else { block = nil }
        case "closing": block = raw.text.map(CampusBlock.closing)
        default: block = nil
        }
    }
}

// MARK: Claims and sources

public struct CampusClaim: Decodable, Sendable, Identifiable, Hashable {
    public let id: String
    public let statement: String
    public let population: String?
    public let limitations: [String]
    public let evidenceClass: String
    public let sourceIDs: [String]
    public let effect: CampusEffect?

    enum CodingKeys: String, CodingKey { case id, statement, population, limitations, evidenceClass, sourceIDs, effect }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        statement = try c.decode(String.self, forKey: .statement)
        population = try c.decodeIfPresent(String.self, forKey: .population)
        limitations = try c.decodeIfPresent([String].self, forKey: .limitations) ?? []
        evidenceClass = try c.decodeIfPresent(String.self, forKey: .evidenceClass) ?? "empirical"
        sourceIDs = try c.decodeIfPresent([String].self, forKey: .sourceIDs) ?? []
        effect = try? c.decodeIfPresent(CampusEffect.self, forKey: .effect)
    }
}

/// A study's number, exactly as the source reports it. Fields that don't apply stay nil.
public struct CampusEffect: Decodable, Sendable, Hashable {
    public struct Interval: Decodable, Sendable, Hashable {
        public let type: String
        public let level: Double?
        public let lower: Double
        public let upper: Double
    }
    public let type: String
    public let metric: String?
    public let value: Double?
    public let units: String?
    public let nullValue: Double?
    public let interval: Interval?
    public let lower: Double?
    public let upper: Double?
    public let numerator: Int?
    public let denominator: Int?
}

public struct CampusSource: Decodable, Sendable, Identifiable, Hashable {
    public let id: String
    public let authors: String?
    public let year: Int?
    public let title: String
    public let url: String
    public let kind: String?
    public let design: String?
    public let population: String?
    public let finding: String?
    public let limitation: String?
    public let doi: String?
    public let living: Bool?

    /// "Dunlosky et al. (2013)".
    public var shortCitation: String {
        let who = authors ?? "Unsigned"
        return year.map { "\(who) (\($0))" } ?? who
    }
}

// MARK: Visuals

/// A chart or diagram. Every visual has a text table, the accessible fallback.
public struct CampusVisual: Decodable, Sendable, Identifiable, Hashable {
    public struct Table: Decodable, Sendable, Hashable {
        public let columns: [String]
        public let rows: [[String]]

        enum CodingKeys: String, CodingKey { case columns, rows }
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            columns = try c.decodeIfPresent([String].self, forKey: .columns) ?? []
            rows = (try c.decodeIfPresent([[Cell]].self, forKey: .rows) ?? []).map { $0.map(\.text) }
        }
        /// A cell may be a string or a number in the JSON.
        struct Cell: Decodable {
            let text: String
            init(from decoder: Decoder) throws {
                let c = try decoder.singleValueContainer()
                if let s = try? c.decode(String.self) { text = s }
                else if let d = try? c.decode(Double.self) { text = d.formatted() }
                else { text = "" }
            }
        }
    }
    public struct IntervalRow: Decodable, Sendable, Hashable {
        public let label: String
        public let value: Double
        public let lower: Double
        public let upper: Double
        public let intervalType: String?
        public let sensitivity: Bool?
    }
    public struct Panel: Decodable, Sendable, Hashable {
        public let label: String
        public let metric: String?
        public let nullValue: Double?
        public let scale: String?
        public let units: String?
        public let rows: [IntervalRow]?
        /// Icon arrays.
        public let marked: Int?
        public let total: Int?
    }
    public struct Row: Decodable, Sendable, Hashable {
        public let label: String
        public let value: Double?
        public let lower: Double?
        public let upper: Double?
        public let highlight: Bool?
    }
    public struct Point: Decodable, Sendable, Hashable {
        public let label: String
        public let value: Double?
        public let note: String?
    }
    public struct Card: Decodable, Sendable, Hashable {
        public let title: String
        public let placeholder: String?
    }
    public struct Step: Decodable, Sendable, Hashable {
        public let title: String
        public let text: String?
    }
    public struct Branch: Decodable, Sendable, Hashable {
        public let label: String
        public let title: String
        public let safety: Bool?
    }
    public struct Column: Decodable, Sendable, Hashable {
        public let title: String
        public let items: [String]
    }
    public struct Player: Decodable, Sendable, Hashable {
        public let label: String
        public let side: String?
        public let x: Double
        public let y: Double
    }

    public let id: String
    public let chartType: String
    public let title: String
    public let caption: String
    public let altText: String
    public let evidenceClass: String
    public let synthetic: Bool?
    public let advanced: Bool?
    public let limitationLabel: String?
    public let populationLabel: String?
    public let units: String?
    public let panels: [Panel]?
    public let rows: [Row]?
    public let denominator: Int?
    public let denominatorLabel: String?
    public let points: [Point]?
    public let cards: [Card]?
    public let editable: Bool?
    public let steps: [Step]?
    public let branches: [Branch]?
    public let columns: [Column]?
    public let labels: [String]?
    public let players: [Player]?
    public let space: Player?
    public let sourceIDs: [String]?
    public let table: Table

    /// Made-up numbers (never the athlete's own, never written to Health).
    public var isIllustrative: Bool { synthetic == true || evidenceClass == "illustrative" }
}

// MARK: The downloaded pack

#if canImport(CryptoKit)
/// Commit a verified release as one directory rename. Never fall back across a
/// withdrawal boundary. The redundant copy is from the SAME signed release.
enum CampusSignedCache {
    /// The public half of the server's signing key (`backend/routes/campus.js`, key id campus-2026-12).
    static let publicKey = "I3Fh9v6f6Kz8RTPq6XMP1IE5CMq7G1oSBs7PbaOKzgg="
    static let maxBytes = 8_000_000

    struct Envelope: Codable {
        let manifest: String
        let signature: String
    }

    struct Manifest: Decodable, Equatable {
        let release: Int
        let schemaVersion: Int
        let sha256: String
        let bytes: Int
        let minimumAppBuild: Int
        let alg: String
        /// Pack features a build must understand (Project 3 §17); absent on older servers = none.
        let requires: [String]?
    }

    /// Whether a verified manifest may be installed by this build: the right signature scheme and schema, a
    /// newer release, a build at least the manifest's minimum, and every required feature known to this build
    /// (checked before download, again on the decoded pack). Explicit features and the build number both hold.
    static func accepts(_ manifest: Manifest, activeRelease: Int, appBuild: Int,
                        knownFeatures: Set<String> = CampusPackContent.knownFeatures) -> Bool {
        manifest.alg == "Ed25519"
            && manifest.schemaVersion == CampusPackCache.schemaVersion
            && manifest.release > activeRelease
            && manifest.minimumAppBuild <= appBuild
            && Set(manifest.requires ?? []).isSubset(of: knownFeatures)
            && manifest.bytes > 0 && manifest.bytes <= maxBytes
    }

    /// The manifest, only when its signature is valid for this exact text.
    static func verified(_ envelope: Envelope, key: String = publicKey) -> Manifest? {
        guard let text = envelope.manifest.data(using: .utf8),
              let signature = Data(base64Encoded: envelope.signature),
              let raw = Data(base64Encoded: key),
              let publicKey = try? Curve25519.Signing.PublicKey(rawRepresentation: raw),
              publicKey.isValidSignature(signature, for: text) else { return nil }
        return try? JSONDecoder().decode(Manifest.self, from: text)
    }

    static var build: Int {
        let value = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return Int(value.split(separator: ".").first ?? "") ?? 0
    }
    private static let lock = NSLock()
    private static let prefix = "signed-"
    enum Invalid: Error { case policy, payload }
    private struct Head {
        let url: URL
        let manifest: Manifest
    }

    private static let legacyFiles = ["release.json", "pack.json", "pack.previous.json", "release.previous.json",
                                      "pack.incoming.json"]

    // Unauthenticated metadata can only raise the recovery floor. It can never
    // authorize a payload, same-release repair, or a change in eligibility.
    private struct ReleaseHint: Decodable { let release: Int }
    private struct ReceiptHint: Decodable { let manifest: String }
    private static func releaseHint(_ file: URL) -> Int {
        guard let bytes = try? Data(contentsOf: file) else { return 0 }
        let decoder = JSONDecoder()
        if let receipt = try? decoder.decode(ReceiptHint.self, from: bytes) {
            return (try? decoder.decode(ReleaseHint.self, from: Data(receipt.manifest.utf8)).release) ?? 0
        }
        return (try? decoder.decode(ReleaseHint.self, from: bytes).release) ?? 0
    }

    private static func recoveryFloor(_ dir: URL) throws -> Int {
        var floor = campusPackRelease
        for name in ["campus-receipt", "release.json", "release.previous.json"] {
            floor = max(floor, releaseHint(dir.appendingPathComponent(name)))
        }
        let entries = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
        for url in entries where url.lastPathComponent.hasPrefix(prefix) {
            floor = max(floor, Int(url.lastPathComponent.dropFirst(prefix.count)) ?? 0)
            for name in ["receipt", "receipt.backup"] {
                floor = max(floor, releaseHint(url.appendingPathComponent(name)))
            }
        }
        return floor
    }

    /// The highest release any record here names, verified or not; nil when a record is there but its number
    /// can't be read. Only used to decide that the bundled pack is not older than what this device had.
    private static func highestRecorded(_ dir: URL) -> Int? {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return nil }
        for url in entries where url.lastPathComponent.hasPrefix(prefix) {
            guard let n = Int(url.lastPathComponent.dropFirst(prefix.count)), n > 0,
                  url.lastPathComponent == prefix + String(n) else { return nil }
        }
        // The anchor is written before its slot, so an unreadable one may name a release no slot shows.
        let anchor = dir.appendingPathComponent("campus-receipt")
        if fm.fileExists(atPath: anchor.path), releaseHint(anchor) <= 0 { return nil }
        // `recoveryFloor` starts at the bundle: equal to it means nothing recorded is newer.
        return try? recoveryFloor(dir)
    }

    private static func head(_ dir: URL, key: String) throws -> Head? {
        let fm = FileManager.default
        guard fm.fileExists(atPath: dir.path) else { return nil }
        let entries = try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
        var latest: (Int, URL)?
        for url in entries where url.lastPathComponent.hasPrefix(prefix) {
            guard let n = Int(url.lastPathComponent.dropFirst(prefix.count)), n > 0,
                  url.lastPathComponent == prefix + String(n) else { throw Invalid.policy }
            if n > (latest?.0 ?? 0) { latest = (n, url) }
        }
        // An independent receipt also survives loss of the entire payload directory.
        let anchor = dir.appendingPathComponent("campus-receipt")
        let record = (try? Data(contentsOf: anchor)).flatMap {
            try? JSONDecoder().decode(Envelope.self, from: $0)
        }.flatMap { verified($0, key: key) }
        if record == nil, releaseHint(anchor) > (latest?.0 ?? 0) { throw Invalid.policy }
        if let record, record.release > (latest?.0 ?? 0) {
            return Head(url: dir.appendingPathComponent(prefix + String(record.release)), manifest: record)
        }
        guard let (release, url) = latest else {
            if fm.fileExists(atPath: anchor.path) { throw Invalid.policy }
            return nil
        }
        var found: Manifest? = record?.release == release ? record : nil
        for name in ["receipt", "receipt.backup"] {
            guard let bytes = try? Data(contentsOf: url.appendingPathComponent(name)),
                  let envelope = try? JSONDecoder().decode(Envelope.self, from: bytes),
                  let m = verified(envelope, key: key), m.release == release else { continue }
            if let found, found != m { throw Invalid.policy }
            found = m
        }
        guard let found else { throw Invalid.policy }
        return Head(url: url, manifest: found)
    }

    private static func validated(_ bytes: Data, _ m: Manifest) -> CampusPackContent? {
        guard bytes.count == m.bytes, CampusPackCache.sha256Hex(bytes) == m.sha256,
              let json = String(data: bytes, encoding: .utf8),
              let p = CampusPackStore.decode(json), !p.lessons.isEmpty, p.eligibility != nil,
              p.schemaVersion == m.schemaVersion, p.isSupported,
              Set(p.requires ?? []) == Set(m.requires ?? []) else { return nil }
        return p
    }

    private static func read(_ h: Head, _ name: String) -> CampusPackContent? {
        guard let bytes = try? Data(contentsOf: h.url.appendingPathComponent(name)) else { return nil }
        return validated(bytes, h.manifest)
    }

    // A missing legacy receipt with remaining bytes is ambiguous. Never guess an older floor.
    private static func legacy(_ dir: URL) throws -> CampusPackCache.Info? {
        if let info = CampusPackCache.info(in: dir) {
            guard info.release >= releaseHint(dir.appendingPathComponent("release.previous.json")) else {
                throw Invalid.policy
            }
            return info
        }
        for file in legacyFiles
        where FileManager.default.fileExists(atPath: dir.appendingPathComponent(file).path) {
            throw Invalid.policy
        }
        return nil
    }

    static func load(in dir: URL, key: String = publicKey, appBuild: Int = build) -> CampusPackContent? {
        lock.lock(); defer { lock.unlock() }
        do {
            // No signed release was ever accepted on this device, so nothing here is
            // authenticated: an old unsigned cache (readable or not) is never shown and
            // never proves a withdrawal. The bundled pack, signed into this build, is used
            // (owner decision, #22 comment 7794532301), so the library stays readable
            // offline. The old cache still raises the recovery floor in `eligible`.
            guard let h = try head(dir, key: key) else { return nil }
            guard h.manifest.release > campusPackRelease else { return nil }
            guard accepts(h.manifest, activeRelease: campusPackRelease, appBuild: appBuild),
                  let pack = read(h, "pack") ?? read(h, "pack.backup") else { throw Invalid.payload }
            return pack
        } catch {
            // An app update can ship a bundle at or above every release recorded here. Then the bundle is no
            // rollback and its own withdrawals apply; staying closed would hide the library until a release
            // above the bundle exists (`accepts`). Anything newer or unreadable stays closed.
            return highestRecorded(dir) == campusPackRelease ? nil : .quarantined
        }
    }

    static func wants(_ m: Manifest, in dir: URL, key: String = publicKey, appBuild: Int = build) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return (try? eligible(m, in: dir, key: key, appBuild: appBuild)) == true
    }

    private static func eligible(_ m: Manifest, in dir: URL, key: String, appBuild: Int) throws -> Bool {
        guard accepts(m, activeRelease: campusPackRelease, appBuild: appBuild) else { return false }
        do {
            if let h = try head(dir, key: key) {
                if m.release != h.manifest.release { return m.release > h.manifest.release }
                return m == h.manifest && (read(h, "pack") == nil || read(h, "pack.backup") == nil)
            }
            guard let old = try legacy(dir) else { return true }
            // Re-establish a signed identity for an old cache, never trust its metadata as authentication.
            return m.release > old.release || (m.release == old.release && m.sha256 == old.sha256 && m.schemaVersion == old.schemaVersion)
        } catch Invalid.policy {
            // The caller verifies the envelope and payload again under this lock.
            return m.release > (try recoveryFloor(dir))
        }
    }

    static func commit(_ bytes: Data, envelope: Envelope, in dir: URL,
                       key: String = publicKey, appBuild: Int = build) throws {
        lock.lock(); defer { lock.unlock() }
        guard let m = verified(envelope, key: key),
              try eligible(m, in: dir, key: key, appBuild: appBuild),
              validated(bytes, m) != nil else { throw Invalid.payload }
        let fm = FileManager.default
        // This process serializes writers. Never promote an interrupted stage.
        for url in (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        where url.lastPathComponent.hasPrefix(".incoming-") {
            try? fm.removeItem(at: url)
        }
        let destination = dir.appendingPathComponent(prefix + String(m.release))
        let repair = fm.fileExists(atPath: destination.path)
        let stage = repair ? destination : dir.appendingPathComponent(".incoming-" + UUID().uuidString)
        try fm.createDirectory(at: stage, withIntermediateDirectories: true)
        defer { if !repair { try? fm.removeItem(at: stage) } }
        let receipt = try JSONEncoder().encode(envelope)
        for suffix in ["", ".backup"] {
            try receipt.write(to: stage.appendingPathComponent("receipt" + suffix), options: .atomic)
            try bytes.write(to: stage.appendingPathComponent("pack" + suffix), options: .atomic)
        }
        // The atomic receipt is the withdrawal boundary. A crash before the rename
        // leaves the new identity repairable and suppresses older lessons.
        try receipt.write(to: dir.appendingPathComponent("campus-receipt"), options: .atomic)
        if !repair { try fm.moveItem(at: stage, to: destination) }
        // Only retire older generations after the complete new snapshot is visible.
        for url in (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [] {
            let name = url.lastPathComponent
            if legacyFiles.contains(name) || (name.hasPrefix(prefix) && name != destination.lastPathComponent) {
                try? fm.removeItem(at: url)
            }
        }
    }
}
#endif

/// Legacy cache format. New iPhone downloads use CampusSignedCache.
public enum CampusPackCache {
    public static let schemaVersion = 1
    public struct Info: Codable, Equatable, Sendable {
        public var release: Int
        public var sha256: String
        public var schemaVersion: Int
        public init(release: Int, sha256: String, schemaVersion: Int) {
            self.release = release
            self.sha256 = sha256
            self.schemaVersion = schemaVersion
        }
    }

    public static var directory: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("campus", isDirectory: true)
    }

    public static func info(in dir: URL? = directory) -> Info? {
        guard let dir, let data = try? Data(contentsOf: dir.appendingPathComponent("release.json")) else { return nil }
        return try? JSONDecoder().decode(Info.self, from: data)
    }

    /// The downloaded pack, or nil (then the bundled one is used).
    public static func load(from dir: URL? = directory, bundledRelease: Int = campusPackRelease) -> CampusPackContent? {
        guard let dir, let info = info(in: dir), info.release > bundledRelease, info.schemaVersion == schemaVersion,
              let data = try? Data(contentsOf: dir.appendingPathComponent("pack.json")),
              let hash = sha256Hex(data), hash == info.sha256,
              let json = String(data: data, encoding: .utf8),
              let pack = CampusPackStore.decode(json), !pack.lessons.isEmpty, pack.isSupported else {
            return loadPrevious(from: dir, bundledRelease: bundledRelease)
        }
        return pack
    }

    /// The last pack that worked (kept by `install`), when the current one fails its checks.
    static func loadPrevious(from dir: URL?, bundledRelease: Int) -> CampusPackContent? {
        guard let dir, let data = try? Data(contentsOf: dir.appendingPathComponent("release.previous.json")),
              let info = try? JSONDecoder().decode(Info.self, from: data),
              info.release > bundledRelease, info.schemaVersion == schemaVersion,
              let packData = try? Data(contentsOf: dir.appendingPathComponent("pack.previous.json")),
              let hash = sha256Hex(packData), hash == info.sha256,
              let json = String(data: packData, encoding: .utf8),
              let pack = CampusPackStore.decode(json), !pack.lessons.isEmpty, pack.isSupported else { return nil }
        return pack
    }

    /// Writes a verified pack: the new file first, then its release record (a crash in between leaves a
    /// record that no longer matches the file, so the bundled pack is used). The last pack is kept beside it.
    public static func install(_ pack: Data, info: Info, in dir: URL? = directory) throws {
        guard let dir else { return }
        let fm = FileManager.default
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let current = dir.appendingPathComponent("pack.json")
        let previous = dir.appendingPathComponent("pack.previous.json")
        let incoming = dir.appendingPathComponent("pack.incoming.json")
        try pack.write(to: incoming, options: .atomic)
        let record = dir.appendingPathComponent("release.json")
        let previousRecord = dir.appendingPathComponent("release.previous.json")
        if fm.fileExists(atPath: current.path) {
            try? fm.removeItem(at: previous)
            try? fm.removeItem(at: previousRecord)
            try fm.moveItem(at: current, to: previous)
            if fm.fileExists(atPath: record.path) { try? fm.copyItem(at: record, to: previousRecord) }
        }
        try fm.moveItem(at: incoming, to: current)
        try JSONEncoder().encode(info).write(to: dir.appendingPathComponent("release.json"), options: .atomic)
    }

    public static func sha256Hex(_ data: Data) -> String? {
        #if canImport(CryptoKit)
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        #else
        return nil // Linux (the engine harness): no downloaded packs there.
        #endif
    }
}

// MARK: The store

/// The pack, decoded once at launch: a downloaded, verified pack when it is newer than the
/// bundled one (`CampusPackCache`), else the bundled pack. An undecodable pack means no rich
/// lessons: the older short lessons stay, nothing crashes.
public enum CampusPackStore {
    /// Decoded again when the athlete picks another language (`ContentL10n`).
    public static var shared: CampusPackContent { indexed.value.pack }

    public static func decode(_ json: String) -> CampusPackContent? {
        decode(json, companion: campusLearningEvidenceJSON)
    }

    static func decode(_ json: String, companion: String) -> CampusPackContent? {
        guard json.data(using: .utf8) != nil else { return nil }
        do {
            var pack = try JSONDecoder().decode(CampusPackContent.self, from: ContentL10n.localize(json))
            // Only the exact generated payload can inherit the companion registry.
            if json.utf8.elementsEqual(campusPackJSON.utf8) {
                // Optional companion failure must not hide safety blocks. Inline
                // registries still go through strict decoding above.
                try? pack.attachBundledEvidence(companion)
            } else if pack.learningEvidence != nil && pack.requires?.contains("learning-evidence-v1") != true {
                return nil
            }
            return pack
        } catch { return nil }
    }

    private struct Indexed {
        let pack: CampusPackContent
        let lessonsByID: [String: CampusRichLesson]
        let claimsByID: [String: CampusClaim]
        let visualsByID: [String: CampusVisual]
        let sourcesByID: [String: CampusSource]
        init(_ pack: CampusPackContent) {
            self.pack = pack
            let hidden = Set((pack.eligibility?.revoked ?? []) + (pack.eligibility?.restricted ?? []))
            lessonsByID = Dictionary(pack.lessons.filter { !hidden.contains($0.id) }.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            claimsByID = Dictionary(pack.claims.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            visualsByID = Dictionary(pack.visuals.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            sourcesByID = Dictionary(pack.sources.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        }
    }

    private static let indexed = PerLanguage { Indexed(resolve()) }

    /// The pack this launch shows: an accepted signed download newer than the bundle, else the bundled
    /// pack. A damaged signed release shows `.quarantined` (never an older release). A download committed
    /// while the app runs is read on the next launch, or when the athlete picks another language: the pack and
    /// the library lists (`campusTopics`) are then built again together.
    static func resolve(in dir: URL? = CampusPackCache.directory, bundled: String = campusPackJSON,
                        key: String? = nil, appBuild: Int? = nil) -> CampusPackContent {
        #if canImport(CryptoKit)
        if let dir, let downloaded = CampusSignedCache.load(in: dir, key: key ?? CampusSignedCache.publicKey,
                                                           appBuild: appBuild ?? CampusSignedCache.build) {
            return downloaded
        }
        #endif
        return decode(bundled) ?? .quarantined
    }
    private static var lessonsByID: [String: CampusRichLesson] { indexed.value.lessonsByID }
    private static var claimsByID: [String: CampusClaim] { indexed.value.claimsByID }
    private static var visualsByID: [String: CampusVisual] { indexed.value.visualsByID }
    private static var sourcesByID: [String: CampusSource] { indexed.value.sourcesByID }

    public static func lesson(_ id: String) -> CampusRichLesson? { lessonsByID[id] }
    public static func claim(_ id: String) -> CampusClaim? { claimsByID[id] }
    public static func visual(_ id: String) -> CampusVisual? { visualsByID[id] }
    public static func source(_ id: String) -> CampusSource? { sourcesByID[id] }

    /// The sources a lesson cites, in the order it cites them.
    public static func sources(for lesson: CampusRichLesson) -> [CampusSource] { lesson.sourceIDs.compactMap(source) }

    /// Lessons the older library doesn't have yet, for a topic (they join its list).
    public static func newLessons(inTopic topicID: String, existing: Set<String>) -> [CampusLesson] {
        shared.lessons.filter { $0.subcategory == topicID && !existing.contains($0.id) }.map(\.summary)
    }

    /// Spaced-review questions for a rich lesson: each scenario step with a best answer.
    public static func questions(for id: String) -> [CampusQuestion] { reviewItems(for: id).map(\.question) }

    /// Scored review questions from a rich lesson's scenario steps (Project 3 §10). A review question has one
    /// right answer, so only the step's first appropriate choice and the choices that are clearly not
    /// appropriate are offered; reasonable alternatives and "needs more information" choices are left out
    /// (they are never wrong, so they can't be scored as wrong). A step left with fewer than two choices
    /// is not reviewed.
    public static func reviewItems(for id: String) -> [CampusReviewItem] {
        guard let lesson = lesson(id) else { return [] }
        var out: [CampusReviewItem] = []
        for block in lesson.blocks {
            guard case .scenario(let nodes, _) = block else { continue }
            for node in nodes {
                guard let question = node.reviewQuestion else { continue }
                out.append(CampusReviewItem(id: "\(id)#\(node.id)", lessonID: id,
                                            revision: lesson.revision, responseType: .singleChoice, question: question))
            }
        }
        return out
    }
}

public extension CampusRichLesson {
    /// The lesson as the library lists, searches and reads it aloud, in the library's
    /// shape (teaching cards, the athlete example last, three things to keep). Everything
    /// comes from the lesson's own blocks; nothing is added.
    var summary: CampusLesson {
        var sections: [CampusSection] = []
        var example: CampusSection?
        var closing: String?
        var reveals: [String] = []
        var bestWhy: String?
        for block in blocks {
            switch block {
            case .opening(let text): sections.append(CampusSection(heading: title, body: text))
            case .explanation(let heading, let text, _): sections.append(CampusSection(heading: heading ?? title, body: text))
            case .evidence(let heading, let text, let simple, _, _):
                sections.append(CampusSection(heading: heading ?? "What research says", body: [text, simple].compactMap { $0 }.joined(separator: "\n\n")))
            case .example(let heading, let text):
                if example == nil { example = CampusSection(heading: CampusLesson.exampleHeading, body: [heading, text].compactMap { $0 }.joined(separator: ": ")) }
                else { sections.append(CampusSection(heading: heading ?? CampusLesson.exampleHeading, body: text)) }
            case .scenario(let nodes, _):
                if bestWhy == nil, let best = nodes.lazy.flatMap(\.choices).first(where: { $0.verdict == .best }) { bestWhy = best.why }
                if example == nil, let first = nodes.first { example = CampusSection(heading: CampusLesson.exampleHeading, body: first.prompt) }
            case .retrieval(_, let reveal, _): reveals.append(reveal)
            case .safety(let text, _): sections.append(CampusSection(heading: "Safety first", body: text))
            case .closing(let text): closing = text
            default: break
            }
        }
        if let example { sections.append(example) }
        let keep = Array(([closing] + reveals.map(Optional.some) + [bestWhy]).compactMap { $0 }.prefix(3))
        // The title and the length of the page that opens (B131, F205); the title it was written with stays the first heading,
        // so search and Tell still find it.
        return CampusLesson(id: id, title: shownTitle, minutes: short.minutes, sections: sections, takeaways: keep)
    }

    /// Short text a screen reader or search can use.
    var plainText: String { summary.sections.map { "\($0.heading). \($0.body)" }.joined(separator: " ") }
}

/// Which updated lessons the athlete has opened since they changed: an updated
/// lesson the athlete learned before shows "Updated" until they open it again.
/// Completion history is never touched.
public enum CampusRevisionSeen {
    public static let key = "campus.revisionSeen"

    public static func seen(_ id: String, defaults: UserDefaults = .standard) -> Int {
        (defaults.dictionary(forKey: key) as? [String: Int])?[id] ?? 1
    }

    public static func markSeen(_ id: String, revision: Int, defaults: UserDefaults = .standard) {
        var all = (defaults.dictionary(forKey: key) as? [String: Int]) ?? [:]
        all[id] = max(all[id] ?? 1, revision)
        defaults.set(all, forKey: key)
    }

    /// True for a learned lesson whose content changed since the athlete last read it.
    public static func isUpdated(_ id: String, learned: Bool, defaults: UserDefaults = .standard) -> Bool {
        guard learned, let lesson = CampusPackStore.lesson(id), lesson.merged else { return false }
        return lesson.revision > seen(id, defaults: defaults)
    }
}

/// Curriculum metadata only. No learner state, outcome history or inferred understanding.
public struct CampusLearningEvidence: Codable, Equatable, Sendable {
    public struct Objective: Codable, Equatable, Sendable {
        public let id, concept: String
        public let revision: Int
    }
    public struct Mapping: Codable, Equatable, Sendable {
        public enum Role: String, Codable, Sendable { case primary, secondary }
        public enum Method: String, Codable, Sendable {
            case recognition, application, explanation, recall
            case selfAssessed = "self_assessed"
        }
        public let objective: String
        public let role: Role
        public let method: Method
    }
    public struct Item: Codable, Equatable, Sendable {
        public enum Response: String, Codable, Sendable {
            case singleChoice = "single_choice"
            case thinkReveal = "think_reveal"
        }
        public enum Scoring: String, Codable, Sendable {
            case oneBest = "one_best"
            case selfCheck = "self_check"
            case unscored
        }
        public let id, lesson: String
        public let lessonRevision, itemRevision, mappingRevision, scoringRevision: Int
        public let response: Response
        public let scoring: Scoring
        public let mappings: [Mapping]

        /// A choice in scored review can address at most one objective. Reader
        /// exploration, missing answers, uncertainty and reveals are never scored.
        public enum Interaction: Sendable {
            case encountered, read, explored, uncertain, revealed
            case reviewChoice(correct: Bool)
        }
        public func directObjective(for interaction: Interaction) -> String? {
            guard case .reviewChoice = interaction, scoring == .oneBest else { return nil }
            return mappings.first { $0.role == .primary }?.objective
        }
    }

    public let version: Int
    public let objectives: [Objective]
    public let items: [Item]

    enum Invalid: Error { case contract }
    func validate(against pack: CampusPackContent) throws {
        guard version == 1, pack.schemaVersion == 1, let graph = pack.graph,
              let policy = pack.eligibility else { throw Invalid.contract }
        let hidden = Set(policy.restricted + policy.revoked)
        var concepts = [String: String]()
        for o in objectives {
            guard o.revision > 0, !o.concept.isEmpty, o.id.hasPrefix("obj." + o.concept + "."),
                  !policy.heldConcepts.contains(o.concept),
                  graph.concepts[o.concept]?.lessons.contains(where: { !hidden.contains($0) }) == true,
                  concepts.updateValue(o.concept, forKey: o.id) == nil else { throw Invalid.contract }
        }
        var expected = [String: (String, Int, Item.Scoring)]()
        var lessons = Set<String>()
        for l in pack.lessons {
            guard !hidden.contains(l.id), lessons.insert(l.id).inserted, l.revision > 0,
                  !l.id.isEmpty, !l.id.contains("#") else { throw Invalid.contract }
            for block in l.blocks {
                switch block {
                case .scenario(let nodes, _):
                    for n in nodes {
                        guard !n.id.isEmpty, n.id != "retrieval", !n.id.contains("#"),
                              n.choices.allSatisfy({ $0.kind == $0.semantics.rawValue }),
                              expected.updateValue((l.id, l.revision, n.reviewQuestion == nil ? .unscored : .oneBest),
                                                   forKey: l.id + "#" + n.id) == nil else { throw Invalid.contract }
                    }
                case .retrieval:
                    guard expected.updateValue((l.id, l.revision, .selfCheck),
                                               forKey: l.id + "#retrieval") == nil else { throw Invalid.contract }
                default: break
                }
            }
        }
        for item in items {
            guard let (lesson, revision, scoring) = expected.removeValue(forKey: item.id),
                  lesson == item.lesson, revision == item.lessonRevision, scoring == item.scoring,
                  item.response == (scoring == .selfCheck ? .thinkReveal : .singleChoice),
                  item.itemRevision > 0, item.mappingRevision > 0, item.scoringRevision > 0,
                  item.mappings.filter({ $0.role == .primary }).count == (item.mappings.isEmpty ? 0 : 1)
            else { throw Invalid.contract }
            var linked = Set<String>()
            for link in item.mappings {
                let choice = link.method == .recognition || link.method == .application
                guard choice == (item.response == .singleChoice), linked.insert(link.objective).inserted,
                      let key = concepts[link.objective], graph.concepts[key]?.lessons.contains(lesson) == true
                else { throw Invalid.contract }
            }
        }
        guard expected.isEmpty else { throw Invalid.contract }
    }
}

private extension CampusScenarioNode {
    var reviewQuestion: CampusQuestion? {
        guard let best = choices.firstIndex(where: { $0.semantics == .appropriate }) else { return nil }
        let indices = choices.indices.filter { $0 == best || choices[$0].semantics.scoresAsWrong }
        guard indices.count >= 2, let answer = indices.firstIndex(of: best) else { return nil }
        return .choice(prompt: prompt, options: indices.map { choices[$0].text },
                       answer: answer, explain: choices[best].why)
    }
}
