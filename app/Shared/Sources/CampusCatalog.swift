import Foundation

// Project 3, Phase 3.0 (docs/CAMPUS-INTEGRITY-3.0.md): one place decides which Campus lessons exist for the
// athlete. Browse, topic lists, search, Home's and Campus's recommendations, the Watch, "Read next", briefing
// follow-ups, spaced review, the evening question, deep links and `CampusLaunch` all read `campusTopics`,
// which is filtered here — so a lesson held for expert review is never reachable by another road.
// Foundation only (the engine harness tests it).

/// The pack's eligibility block (content/src/campus/legacy.js → `eligibility`). Ids are code keys.
public struct CampusEligibility: Decodable, Sendable, Equatable {
    /// Old Swift lessons that may not be shown: their concept or replacement is held for review, or they sit in a
    /// topic that needs a reviewed concept first (nutrition, supplements, substances).
    public var restricted: [String]
    /// Any lesson withdrawn after release.
    public var revoked: [String]
    /// Concepts whose lessons are all held for review ("being reviewed").
    public var heldConcepts: [String]

    public init(restricted: [String] = [], revoked: [String] = [], heldConcepts: [String] = []) {
        self.restricted = restricted
        self.revoked = revoked
        self.heldConcepts = heldConcepts
    }

    enum CodingKeys: String, CodingKey { case restricted, revoked, heldConcepts }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        restricted = try c.decodeIfPresent([String].self, forKey: .restricted) ?? []
        revoked = try c.decodeIfPresent([String].self, forKey: .revoked) ?? []
        heldConcepts = try c.decodeIfPresent([String].self, forKey: .heldConcepts) ?? []
    }
}

/// What a scenario choice means (Project 3 §11). The pack sends the finer `kind` beside the old verdict.
public enum CampusChoiceSemantics: String, Sendable, Hashable, CaseIterable {
    case appropriate
    case reasonableAlternative = "reasonable_alternative"
    case needsMoreInformation = "needs_more_information"
    case inappropriate
    case misconception
    case potentiallyUnsafe = "potentially_unsafe"

    /// `kind` when the pack has one this build knows and it agrees with the verdict, else the verdict's own reading.
    public init(kind: String?, verdict: CampusScenarioChoice.Verdict) {
        let fallback: CampusChoiceSemantics = switch verdict {
        case .best: .appropriate
        case .reasonable: .reasonableAlternative
        case .moreInfo: .needsMoreInformation
        case .unsafe: .potentiallyUnsafe
        }
        guard let kind, let parsed = CampusChoiceSemantics(rawValue: kind), parsed.agrees(with: verdict) else {
            self = fallback
            return
        }
        self = parsed
    }

    /// The pairs content may send (validated at build time too; an older build reads only the verdict).
    public func agrees(with verdict: CampusScenarioChoice.Verdict) -> Bool {
        switch verdict {
        case .best: self == .appropriate
        case .reasonable: self == .reasonableAlternative
        case .moreInfo: [.needsMoreInformation, .inappropriate, .misconception].contains(self)
        case .unsafe: [.potentiallyUnsafe, .inappropriate, .misconception].contains(self)
        }
    }

    /// Never counted wrong: the best answer, a reasonable one, or "find out more first".
    public var isAcceptable: Bool { [.appropriate, .reasonableAlternative, .needsMoreInformation].contains(self) }
    /// May be offered as a wrong option in a scored review question.
    public var scoresAsWrong: Bool { !isAcceptable }

    /// The reader's label for the choice.
    public var label: String {
        switch self {
        case .appropriate: "Best choice"
        case .reasonableAlternative: "Reasonable too"
        case .needsMoreInformation: "Find out more first"
        case .inappropriate: "Not the best move"
        case .misconception: "A common misconception"
        case .potentiallyUnsafe: "Could be unsafe"
        }
    }
}

/// One scored review question with a stable id (Project 3 §10).
public struct CampusReviewItem: Sendable, Hashable {
    public enum ResponseType: String, Sendable, Hashable { case singleChoice, trueFalse, fill, match }
    /// "<lesson>#<node>" for a pack lesson, "<lesson>#q<index>" for an older quiz.
    public let id: String
    public let lessonID: String
    public let revision: Int
    public let responseType: ResponseType
    public let question: CampusQuestion

    public init(id: String, lessonID: String, revision: Int, responseType: ResponseType, question: CampusQuestion) {
        self.id = id
        self.lessonID = lessonID
        self.revision = revision
        self.responseType = responseType
        self.question = question
    }
}

public enum CampusCatalog {
    /// Used only if a pack has no eligibility block (a pack from before Phase 3.0): every old lesson in these
    /// topics and the old pain lesson stay hidden. Fails closed, never open.
    public static let reviewRequiredTopics: Set<String> = ["nutrition", "supplements", "substances"]
    public static let failClosedLessons: Set<String> = ["pain"]

    public enum Status: Equatable, Sendable {
        case available
        /// Held for an outside expert review (not shown anywhere).
        case underReview
        /// Withdrawn after release.
        case revoked
        /// No such lesson in this build.
        case unknown
    }

    /// The eligibility the app uses: the pack's, or the closed fallback.
    public static var eligibility: CampusEligibility? { CampusPackStore.shared.eligibility }

    /// The library with every held, revoked or (without an eligibility block) high-stakes old lesson removed.
    public static func visibleTopics(_ topics: [CampusTopic], eligibility: CampusEligibility?) -> [CampusTopic] {
        let hidden: Set<String>
        if let eligibility {
            hidden = eligibility.restricted.contains("*")
                ? Set(topics.flatMap(\.lessons).map(\.id))
                : Set(eligibility.restricted).union(eligibility.revoked)
        } else {
            let packIDs = Set(CampusPackStore.shared.lessons.map(\.id))
            let risky = topics.filter { reviewRequiredTopics.contains($0.id) }.flatMap(\.lessons).map(\.id).filter { !packIDs.contains($0) }
            hidden = Set(risky).union(failClosedLessons)
        }
        return topics.map { topic in
            CampusTopic(id: topic.id, title: topic.title, subtitle: topic.subtitle, systemImage: topic.systemImage,
                        lessons: topic.lessons.filter { !hidden.contains($0.id) })
        }
    }

    /// Every lesson the library shows.
    public static var visibleIDs: Set<String> { visibleIDStore.value }
    /// Follows `campusTopics`, so a list built again for a new language never disagrees with what may open.
    private static let visibleIDStore = PerLanguage { Set(campusTopics.flatMap(\.lessons).map(\.id)) }

    public static func isVisible(_ id: String) -> Bool { visibleIDs.contains(id) }

    public static func status(of id: String) -> Status {
        if isVisible(id) { return .available }
        let e = eligibility
        if e?.revoked.contains(id) == true { return .revoked }
        if e?.restricted.contains(id) == true || failClosedLessons.contains(id) { return .underReview }
        if allLessonIDs.contains(id) { return .underReview }
        return .unknown
    }

    /// Every lesson this build knows (shown or not), so a held id reads "being reviewed", not "unknown".
    static var allLessonIDs: Set<String> {
        Set(allCampusTopics.flatMap(\.lessons).map(\.id)).union(CampusPackStore.shared.lessons.map(\.id))
    }

    /// A topic with nothing left to show (today: Nutrition, Supplements, Substances while under review).
    public static func isUnderReview(topic: CampusTopic) -> Bool {
        topic.lessons.isEmpty && reviewRequiredTopics.contains(topic.id)
    }

    /// Lessons whose main job is getting help (an emergency route, or the old "when to get help" lesson):
    /// opened without using the free allowance (Project 3 §8). Safety guidance itself lives outside the library.
    public static func isHelpLesson(_ id: String) -> Bool {
        if id == "ps-mental-health" { return true }
        guard let lesson = CampusPackStore.lesson(id) else { return false }
        return lesson.blocks.contains { block in
            if case .safety(_, let route) = block { return route == .emergency }
            return false
        }
    }

    /// The learned lessons that still count (held or retired lessons are kept in history, not in the count).
    /// Every lesson the library shows is learned.
    public static func allRead(_ learned: Set<String>) -> Bool { !visibleIDs.isEmpty && visibleIDs.isSubset(of: learned) }

    public static func countedLearned(_ learned: Set<String>) -> Set<String> { learned.intersection(visibleIDs) }

    // MARK: Review

    /// Scored review questions for a lesson, each with a stable id. A lesson the evidence pack has rebuilt is
    /// reviewed from the pack (its old quiz may test text the new lesson no longer teaches); an older lesson
    /// from its own quiz. Held, revoked or unknown lessons have none.
    public static func reviewItems(for lessonID: String) -> [CampusReviewItem] {
        guard isVisible(lessonID) else { return [] }
        if CampusPackStore.lesson(lessonID) != nil { return CampusPackStore.reviewItems(for: lessonID) }
        let pool = campusQuestions[lessonID] ?? campusQuestionsV6[lessonID] ?? []
        return pool.enumerated().map { index, question in
            let type: CampusReviewItem.ResponseType = switch question {
            case .choice: .singleChoice
            case .trueFalse: .trueFalse
            case .fill: .fill
            case .match: .match
            }
            return CampusReviewItem(id: "\(lessonID)#q\(index)", lessonID: lessonID, revision: 1, responseType: type, question: question)
        }
    }

    public static func isReviewable(_ lessonID: String) -> Bool { !reviewItems(for: lessonID).isEmpty }

    /// Which lessons a review moves on (Project 3 §10): a lesson advances only when it had questions in the
    /// session and none of them was answered wrong. A wrong answer, or a question that can't be traced to its
    /// lesson, never counts as success.
    public static func reviewOutcome(items: [CampusReviewItem], wrong: Set<CampusQuestion>) -> (advanced: Set<String>, missed: Set<String>) {
        var asked: Set<String> = []
        var missed: Set<String> = []
        for item in items {
            asked.insert(item.lessonID)
            if wrong.contains(item.question) { missed.insert(item.lessonID) }
        }
        // A wrong answer to a question that is in no item of this session: every lesson asked stays back.
        let known = Set(items.map(\.question))
        if !wrong.isSubset(of: known) { missed = asked }
        return (asked.subtracting(missed), missed)
    }

    // MARK: - A question told to ATHLE (§16)

    /// Shown lessons that answer a question typed into Tell ("Why are rest days important?"):
    /// words of the question found in a lesson's title count most, then its topic, headings and
    /// takeaways. A lesson needs a word in its title or two elsewhere; at most `limit`, best first.
    /// Only lessons Campus shows (restricted and held ones never come up); never a diagnosis.
    public static func lessons(answering question: String, in topics: [CampusTopic] = campusTopics, limit: Int = 3) -> [CampusLesson] {
        let asked = Set(words(question))
        guard !asked.isEmpty else { return [] }
        var scored: [(lesson: CampusLesson, score: Int, order: Int)] = []
        var order = 0
        for topic in topics {
            let topicWords = Set(words(topic.title))
            for lesson in topic.lessons {
                order += 1
                let title = asked.intersection(words(lesson.title)).count
                let rest = asked.intersection(topicWords.union(lesson.sections.flatMap { words($0.heading) })
                    .union(lesson.takeaways.flatMap { words($0) })).count
                let score = title * 3 + rest
                if title > 0 || rest >= 2 { scored.append((lesson, score, order)) }
            }
        }
        var seen = Set<String>()
        return scored.sorted { $0.score != $1.score ? $0.score > $1.score : $0.order < $1.order }
            .map(\.lesson).filter { seen.insert($0.id).inserted }.prefix(limit).map { $0 }
    }

    /// Content words, lowercased, a plural "s" dropped: "rest days" → ["rest", "day"].
    static func words(_ text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.letters.inverted).compactMap { word in
            guard word.count >= 3, !stopWords.contains(word) else { return nil }
            return word.count > 4 && word.hasSuffix("s") && !word.hasSuffix("ss") ? String(word.dropLast()) : word
        }
    }

    static let stopWords: Set<String> = [
        "the", "and", "for", "are", "why", "what", "how", "does", "did", "should", "can", "could", "would", "you", "your",
        "with", "that", "this", "when", "which", "who", "need", "important", "good", "bad", "really", "much", "many", "more",
        "less", "about", "from", "into", "after", "before", "get", "have", "has", "was", "were", "will", "best", "way", "any",
        "warum", "wieso", "wie", "ist", "sind", "und", "der", "die", "das", "ich", "mein", "meine", "brauche", "wichtig",
    ]
}
