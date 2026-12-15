import Foundation

/// Campus's knowledge graph (Project 3, Phase 3.1; content/src/campus/graph.js): which concepts build on,
/// deepen, apply or share a mechanism with which, and the lessons that teach each one. It arrives inside the
/// signed Campus pack and holds code keys only — no text to translate, nothing about the athlete. It only
/// suggests what to read; it never changes a workout and never makes a lesson required.
/// Foundation only (the engine harness tests it).
public struct CampusGraph: Decodable, Sendable, Equatable {
    public enum Relation: String, Sendable, Equatable, CaseIterable {
        case buildsOn = "builds_on"
        case deepens
        case applies
        case sameMechanism = "same_mechanism"
        case contrasts

        public var directed: Bool { self != .sameMechanism && self != .contrasts }
    }

    public struct Concept: Decodable, Sendable, Equatable {
        public let lessons: [String]
        public let contexts: [String]?

        public init(lessons: [String], contexts: [String]? = nil) {
            self.lessons = lessons
            self.contexts = contexts
        }
    }

    public struct Edge: Sendable, Equatable {
        public let from: String
        public let to: String
        public let relation: Relation

        public init(from: String, to: String, relation: Relation) {
            self.from = from
            self.to = to
            self.relation = relation
        }

        /// "from|to|type" as the pack ships it (an undirected edge's ends already sorted) — the key of its reason.
        public var key: String { "\(from)|\(to)|\(relation.rawValue)" }
    }

    public struct Pathway: Decodable, Sendable, Equatable {
        public let id: String
        public let steps: [String]
        /// Steps of the authored pathway left out because they wait for an outside review (never their content).
        public let waiting: Int

        public init(id: String, steps: [String], waiting: Int = 0) {
            self.id = id
            self.steps = steps
            self.waiting = waiting
        }

        private enum CodingKeys: String, CodingKey { case id, steps, waiting }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(String.self, forKey: .id)
            steps = try c.decode([String].self, forKey: .steps)
            waiting = try c.decodeIfPresent(Int.self, forKey: .waiting) ?? 0
        }
    }

    public let version: Int
    public let concepts: [String: Concept]
    public let edges: [Edge]
    public let pathways: [Pathway]

    enum CodingKeys: String, CodingKey { case version, concepts, edges, pathways }

    public init(version: Int = 1, concepts: [String: Concept], edges: [Edge], pathways: [Pathway] = []) {
        self.version = version
        self.concepts = concepts
        self.edges = edges
        self.pathways = pathways
    }

    /// Edges arrive as `[from, to, type]`; a type this build doesn't know (a later pack) is skipped, never fatal.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        concepts = try c.decodeIfPresent([String: Concept].self, forKey: .concepts) ?? [:]
        let raw = try c.decodeIfPresent([[String]].self, forKey: .edges) ?? []
        edges = raw.compactMap { row in
            guard row.count == 3, let relation = Relation(rawValue: row[2]) else { return nil }
            return Edge(from: row[0], to: row[1], relation: relation)
        }
        pathways = try c.decodeIfPresent([Pathway].self, forKey: .pathways) ?? []
    }

    /// Why a lesson is offered next (kept with the suggestion for tests and a later label in the reader).
    public enum Why: String, Sendable, Equatable {
        case readFirst      // a concept this one builds on, not read yet
        case nextStep       // a concept that builds on or goes deeper into this one
        case inPractice     // the same idea used in a situation
        case related        // same mechanism, or easily confused

    }

    public struct Suggestion: Sendable, Equatable {
        public let lessonID: String
        public let why: Why
        /// The edge that led here (`Edge.key`), so the reader can show its authored reason.
        public let edge: String

        public init(lessonID: String, why: Why, edge: String) {
            self.lessonID = lessonID
            self.why = why
            self.edge = edge
        }
    }

    /// The concepts a lesson teaches.
    public func concepts(teaching lessonID: String) -> [String] {
        concepts.filter { $0.value.lessons.contains(lessonID) }.map(\.key).sorted()
    }

    /// What to read after a lesson, by the graph: an unread base first (what this lesson builds on), then the
    /// next step (what builds on or deepens it), then the same idea in practice, then connected ideas. Each
    /// concept offers its first lesson the app can show (`visible`), unread ones before read ones; never the
    /// lesson itself, never twice.
    public func next(after lessonID: String, learned: Set<String>, visible: (String) -> Bool, limit: Int = 2) -> [Suggestion] {
        let here = Set(concepts(teaching: lessonID))
        guard !here.isEmpty else { return [] }
        let sorted = edges.sorted { ($0.from, $0.to, $0.relation.rawValue) < ($1.from, $1.to, $1.relation.rawValue) }
        var ranked: [(String, Why, Edge)] = []
        for edge in sorted where edge.relation == .buildsOn && here.contains(edge.from) && !here.contains(edge.to) {
            let read = (concepts[edge.to]?.lessons ?? []).contains { learned.contains($0) }
            if !read { ranked.append((edge.to, .readFirst, edge)) }
        }
        for edge in sorted where (edge.relation == .buildsOn || edge.relation == .deepens) && here.contains(edge.to) && !here.contains(edge.from) {
            ranked.append((edge.from, .nextStep, edge))
        }
        for edge in sorted where edge.relation == .applies {
            if here.contains(edge.to), !here.contains(edge.from) { ranked.append((edge.from, .inPractice, edge)) }
            if here.contains(edge.from), !here.contains(edge.to) { ranked.append((edge.to, .inPractice, edge)) }
        }
        for edge in sorted where !edge.relation.directed {
            if here.contains(edge.from), !here.contains(edge.to) { ranked.append((edge.to, .related, edge)) }
            if here.contains(edge.to), !here.contains(edge.from) { ranked.append((edge.from, .related, edge)) }
        }
        var seen: Set<String> = [lessonID]
        var fresh: [Suggestion] = []
        var again: [Suggestion] = []
        for (concept, why, edge) in ranked {
            let lessons = (concepts[concept]?.lessons ?? []).filter { visible($0) && !seen.contains($0) }
            guard let pick = lessons.first(where: { !learned.contains($0) }) ?? lessons.first else { continue }
            seen.insert(pick)
            let suggestion = Suggestion(lessonID: pick, why: why, edge: edge.key)
            if learned.contains(pick) { again.append(suggestion) } else { fresh.append(suggestion) }
        }
        return Array((fresh + again).prefix(limit))
    }

    /// A pathway as lessons the app can show now, in order; nil when fewer than three remain.
    public func lessons(on pathway: Pathway, visible: (String) -> Bool) -> [String]? {
        var seen: Set<String> = []
        let ids = pathway.steps.compactMap { step in
            (concepts[step]?.lessons ?? []).first { visible($0) && seen.insert($0).inserted }
        }
        return ids.count >= 3 ? ids : nil
    }
}
