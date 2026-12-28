import Foundation

// A lesson as one page of two minutes (#40, canon 3.5): the title asks, the first sentence answers, then a short paragraph,
// the picture, one question with reasons, the safety text whole and open. Everything else stands unchanged behind "Read the
// rest". Built from the lesson's own blocks and `CampusAnswers`; nothing of the lesson is ever dropped. Foundation only.

public struct CampusShort: Sendable {
    /// One piece of the folded part.
    public enum Part: Hashable, Sendable {
        case block(CampusBlock)
        /// Research: the plain line, and behind "How do we know?" the text, who was studied, the limits and its data charts.
        case research(CampusBlock, charts: [String])
    }

    public let title: String
    /// The first sentence: the compared answer, else the lesson's own opening.
    public let answer: String
    /// True when `answer` is the compared new sentence.
    public let hasAnswer: Bool
    public let teenNote: String?
    public let paragraph: String?
    public let picture: String?
    public let nodes: [CampusScenarioNode]
    public let personalRoute: CampusRoute?
    /// Pain, illness, "talk to somebody" and every safety text, in the lesson's order. Never folded.
    public let open: [Part]
    public let closing: String?
    public let rest: [Part]
    public let minutes: Int
    public let restMinutes: Int

    /// `interval` = the pack's visuals drawn as statistics; they belong to their research block, never to the short part.
    public init(_ lesson: CampusRichLesson, chartType: (String) -> String? = { CampusPackStore.visual($0)?.chartType }) {
        let row = CampusAnswers.row(lesson.id, revision: lesson.revision)
        // A lesson that is still English in this language stays English as a whole.
        func t(_ text: String) -> String { lesson.shownInEnglish ? text : AppLanguage.t(text) }
        let blocks = lesson.blocks.enumerated().map { Self.cleaned($0.element, at: $0.offset, lesson: lesson, known: row != nil, t) }

        title = lesson.shownTitle
        let own: String? = blocks.lazy.compactMap { if case .opening(let text) = $0 { text } else { nil } }.first
        let checked = row.flatMap { $0.checked ? $0 : nil }
        answer = checked.map { t($0.answer) } ?? own ?? ""
        hasAnswer = checked != nil
        teenNote = row == nil ? nil : CampusAnswers.teenNotes[lesson.id].map(t)

        var used: Set<Int> = []
        // The opening leaves the page only when a compared sentence takes its place; then it opens the rest.
        if checked == nil, let i = blocks.firstIndex(where: { if case .opening = $0 { true } else { false } }) { used.insert(i) }

        if row != nil, let written = CampusAnswers.paragraphs[lesson.id] {
            paragraph = t(written)
        } else {
            let first = blocks.firstIndex { if case .explanation = $0 { true } else { false } }
            let index = row.map(\.short) ?? first
            if let index, blocks.indices.contains(index), case .explanation(_, let text, _) = blocks[index] {
                paragraph = text
                used.insert(index)
            } else {
                paragraph = nil
            }
        }

        var shownPicture: String?
        for (i, block) in blocks.enumerated() {
            if case .visual(let id) = block, chartType(id) != nil, chartType(id) != "interval" { shownPicture = id; used.insert(i); break }
        }
        picture = shownPicture

        var shownNodes: [CampusScenarioNode] = []
        var foldedNodes: [CampusScenarioNode] = []
        var route: CampusRoute?
        let scenario = blocks.firstIndex { if case .scenario = $0 { true } else { false } }
        if let scenario, case .scenario(let all, let personal) = blocks[scenario] {
            (shownNodes, foldedNodes) = Self.split(all, lesson: lesson.id, row: row, t)
            route = personal
            used.insert(scenario)
        }
        nodes = shownNodes
        personalRoute = route

        let closingIndex = blocks.lastIndex { if case .closing = $0 { true } else { false } }
        var last: String?
        if let closingIndex, case .closing(let text) = blocks[closingIndex] { last = text; used.insert(closingIndex) }
        if row != nil, let written = CampusAnswers.closings[lesson.id] { last = t(written) }
        closing = last

        var open: [Part] = []
        var rest: [Part] = []
        for (i, block) in blocks.enumerated() {
            if i == scenario, !foldedNodes.isEmpty { rest.append(.block(.scenario(nodes: foldedNodes, personalRoute: nil))) }
            guard !used.contains(i) else {
                // The lesson's own closing line stays readable when another one took its place.
                if i == closingIndex, row != nil, CampusAnswers.closings[lesson.id] != nil { rest.append(.block(block)) }
                continue
            }
            var stays = row?.open.contains(i) ?? false
            switch block {
            case .safety: stays = true
            // A lesson that changed since the comparison: its paragraphs all stay open, so no advice can hide.
            case .explanation where row == nil: stays = true
            default: break
            }
            if case .visual(let id) = block, chartType(id) == "interval",
               case .research(let evidence, let charts)? = rest.last {
                rest[rest.count - 1] = .research(evidence, charts: charts + [id])
                continue
            }
            let part: Part = if case .evidence = block { .research(block, charts: []) } else { .block(block) }
            if stays { open.append(part) } else { rest.append(part) }
        }
        self.open = open
        self.rest = rest

        var texts: [String] = [title, answer, paragraph ?? "", closing ?? ""]
        for node in shownNodes {
            texts.append(node.prompt)
            texts += node.choices.map(\.text)
            texts.append(node.choices.first?.why ?? "")
        }
        texts += open.flatMap(Self.words)
        minutes = Self.minutes(texts, questions: shownNodes.count)
        restMinutes = Self.minutes(rest.flatMap(Self.words), questions: foldedNodes.count)
    }

    /// The first sentence of the answer, for the card ("Not while you train."). One of a word or two says too little alone.
    public var firstSentence: String? { hasAnswer ? Self.firstSentence(answer) : nil }

    static func firstSentence(_ text: String) -> String {
        let ends: Set<Character> = [".", "?", "!", "。", "？", "！"]
        let chars = Array(text)
        for i in chars.indices where ends.contains(chars[i]) {
            var end = i + 1
            while end < chars.count, "\"”»」'’".contains(chars[end]) { end += 1 }
            let wide = chars[i] == "。" || chars[i] == "？" || chars[i] == "！"
            guard end == chars.count || wide || chars[end] == " " else { continue }
            let sentence = String(chars[..<end])
            let enough = wide ? sentence.count > 7 : sentence.split(separator: " ").count > 2
            if enough || end == chars.count { return sentence }
        }
        return text
    }

    /// Everything of the short part, to be read aloud.
    public var spoken: String {
        var parts: [String] = [title, answer]
        parts += [teenNote, paragraph].compactMap { $0 }
        parts += nodes.map(\.prompt)
        if let closing { parts.append(closing) }
        parts += open.flatMap(Self.words)
        return parts.filter { !$0.isEmpty }.joined(separator: "\n\n")
    }

    // MARK: Pieces

    /// The first question (with its third answer), and the last one when it is about pain; the others stay in the rest.
    private static func split(_ all: [CampusScenarioNode], lesson id: String, row: CampusAnswer?, _ t: (String) -> String)
        -> (shown: [CampusScenarioNode], folded: [CampusScenarioNode]) {
        guard let first = all.first else { return ([], []) }
        guard row != nil else { return (all, []) }
        let pain = row?.painQuestion == true && all.count > 1 ? all.last : nil
        let last = pain.map { CampusScenarioNode(id: $0.id, prompt: $0.prompt, next: nil, choices: $0.choices) }
        var shown: CampusScenarioNode
        var folded = Array(all.dropFirst(1).dropLast(pain == nil ? 0 : 1))
        if let own = CampusAnswers.questions[id] {
            shown = CampusScenarioNode(id: own.id, prompt: t(own.prompt), next: last?.id,
                                       choices: own.choices.map { CampusScenarioChoice(text: t($0.text), verdict: $0.verdict, why: t($0.why), kind: $0.kind) })
            folded.insert(first, at: 0)
        } else {
            let third = CampusAnswers.thirdChoice[id].map { CampusScenarioChoice(text: t($0.text), verdict: $0.verdict, why: t($0.why), kind: $0.kind) }
            shown = CampusScenarioNode(id: first.id, prompt: first.prompt, next: last?.id,
                                       choices: first.choices + (first.choices.count < 3 ? [third].compactMap { $0 } : []))
        }
        // Each folded question leads to the next folded one.
        let chained = folded.enumerated().map { i, node in
            CampusScenarioNode(id: node.id, prompt: node.prompt, next: i + 1 < folded.count ? folded[i + 1].id : nil, choices: node.choices)
        }
        return ([shown] + [last].compactMap { $0 }, chained)
    }

    /// The block with this build's words: reworded Recovery and Trained today texts, a plain line for research that had none, no "A made-up
    /// example." under a tag that says Example.
    private static func cleaned(_ block: CampusBlock, at index: Int, lesson: CampusRichLesson, known: Bool,
                                _ t: (String) -> String) -> CampusBlock {
        guard known else { return block }
        let words = lesson.shownInEnglish ? [:] : CampusAnswers.reworded[lesson.id] ?? [:]
        switch block {
        case .explanation(let heading, let text, let rule):
            return .explanation(heading: words["\(index).heading"].map(t) ?? heading, text: words["\(index)"].map(t) ?? text, productRule: rule)
        case .evidence(let heading, let text, let simple, let claims, let guidance):
            return .evidence(heading: heading, text: text, simple: words["\(index).simple"].map(t) ?? simple ?? CampusAnswers.plainLines["\(lesson.id)#\(index)"].map(t),
                             claimIDs: claims, guidance: guidance)
        case .example(let heading, let text):
            var body = words["\(index)"].map(t) ?? text
            if CampusAnswers.madeUpLead[lesson.id] == index { body = withoutFirstSentence(body) }
            return .example(heading: heading, text: body)
        case .scenario(let nodes, let route):
            guard !words.isEmpty else { return block }
            return .scenario(nodes: nodes.map { node in
                CampusScenarioNode(id: node.id, prompt: words["\(index).\(node.id)"].map(t) ?? node.prompt, next: node.next,
                                   choices: node.choices.enumerated().map { i, choice in
                                       CampusScenarioChoice(text: words["\(index).\(node.id).\(i)"].map(t) ?? choice.text,
                                                            verdict: choice.verdict, why: choice.why, kind: choice.kind)
                                   })
            }, personalRoute: route)
        default:
            return block
        }
    }

    static func withoutFirstSentence(_ text: String) -> String {
        guard let end = text.firstIndex(where: { $0 == "." || $0 == "。" }) else { return text }
        let rest = text[text.index(after: end)...].trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? text : rest
    }

    static func words(_ part: Part) -> [String] {
        switch part {
        case .research(let block, _):
            if case .evidence(let heading, let text, let simple, _, _) = block { return [heading ?? "", simple ?? text] }
            return []
        case .block(let block):
            switch block {
            case .opening(let text), .closing(let text), .safety(let text, _): return [text]
            case .explanation(let heading, let text, _), .example(let heading, let text): return [heading ?? "", text]
            case .scenario(let nodes, _): return nodes.flatMap { [$0.prompt] + $0.choices.map(\.text) }
            case .retrieval(let prompt, let reveal, _): return [prompt, reveal]
            case .reflection(let prompt, _): return [prompt]
            case .visual, .evidence: return []
            }
        }
    }

    /// 200 words a minute (as the long reads; Japanese 400 characters) plus 20 seconds a question, at least one minute.
    static func minutes(_ texts: [String], questions: Int) -> Int {
        let text = texts.joined(separator: " ")
        let wide = text.unicodeScalars.filter { $0.value >= 0x3040 && $0.value <= 0x9FFF }.count
        let reading = wide > text.count / 3 ? Double(wide) / 400 : Double(text.split(whereSeparator: \.isWhitespace).count) / 200
        return max(1, Int((reading + Double(questions) / 3).rounded()))
    }
}

public extension CampusRichLesson {
    /// The title the app shows: the compared new one, else the lesson's own.
    var shownTitle: String {
        guard let row = CampusAnswers.row(id, revision: revision), row.checked else { return title }
        return shownInEnglish ? row.title : AppLanguage.t(row.title)
    }

    /// The title before the new one, when they differ (a search word, and "earlier: …" in lists of read lessons).
    var earlierTitle: String? { shownTitle == title ? nil : title }

    var short: CampusShort { CampusShort(self) }
}

// MARK: - Review

/// A review question with three answers (F208). One is best; an answer that is reasonable too is never counted wrong.
public struct CampusReviewQuestion: Sendable, Hashable {
    public let item: CampusReviewItem
    /// Option index → why it is all right as well.
    public let acceptable: [Int: String]

    /// nil: the question has no single best answer.
    static func make(_ node: CampusScenarioNode, lesson: CampusRichLesson) -> CampusReviewQuestion? {
        guard let best = node.choices.firstIndex(where: { $0.semantics == .appropriate }) else { return nil }
        let wrong = node.choices.indices.filter { node.choices[$0].semantics.scoresAsWrong }
        guard let sure = wrong.first else { return nil }
        // Best, one clearly wrong, then whatever the lesson has as a third: another wrong one or a reasonable one.
        let third = node.choices.indices.first { $0 != best && $0 != sure }
        let shown = ([best, sure] + [third].compactMap { $0 }).sorted()
        guard let answer = shown.firstIndex(of: best) else { return nil }
        var fine: [Int: String] = [:]
        for (position, index) in shown.enumerated() where index != best && node.choices[index].semantics.isAcceptable {
            fine[position] = node.choices[index].why
        }
        let question = CampusQuestion.choice(prompt: node.prompt, options: shown.map { node.choices[$0].text },
                                             answer: answer, explain: node.choices[best].why)
        return CampusReviewQuestion(item: CampusReviewItem(id: "\(lesson.id)#\(node.id)", lessonID: lesson.id, revision: lesson.revision,
                                                           responseType: .singleChoice, question: question), acceptable: fine)
    }
}

extension CampusReviewQuestion {
    /// The questions of a review: for a full lesson the one of its short part, for an older card lesson its own. A full lesson
    /// whose short question has no single best answer asks its other scored ones, so a due lesson never holds its place unasked.
    static func forLessons(_ ids: [String]) -> [CampusReviewQuestion] {
        ids.flatMap { id -> [CampusReviewQuestion] in
            guard CampusCatalog.isVisible(id) else { return [] }
            let short = CampusPackStore.lesson(id).map { lesson in lesson.short.nodes.compactMap { make($0, lesson: lesson) } } ?? []
            return short.isEmpty ? CampusReview.items(for: [id]).map { CampusReviewQuestion(item: $0, acceptable: [:]) } : short
        }
    }
}
