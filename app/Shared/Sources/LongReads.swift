import Foundation

/// What a long read says before the long text (#40, F202, F203, F227, decision 15): a title that says what it is about, one
/// line, three steps for this week and the help lines, which always stay open: the general one, and the long read's own. The chapters, all five steps and the sources
/// are unchanged behind "Read it all". Additive: the briefings themselves keep their ids and their text. Foundation only.
public enum LongReads {
    public struct Words: Sendable, Equatable {
        public let title: String
        public let line: String
        public let steps: [String]
        /// The long read's own help line; nil when only the general one stands there.
        public let help: String?
        /// Under every long read, whatever its own line says.
        public let helpAlways: String
        /// Steps that ask for movement or training: they wait while the athlete is sick, paused or something hurts.
        public let trainingSteps: Set<Int>
        /// In the chart's place while there is no data yet.
        public let emptyChart: String
        /// Instead of the paragraph that talks about the athlete's own chart; nil: that paragraph needs no chart.
        public let withoutChart: String?
    }

    static let helpAlways = "If something hurts, or something feels heavy for a while, talk to a parent, your coach or a doctor."

    static let byID: [String: Words] = [
        "sleep-before-games": Words(
            title: "Sleep before a big {event}", line: "One bad night matters less than the week before it.",
            steps: ["Go to bed at about the same time every night.", "Three nights before, go 30 minutes earlier.",
                    "Last 20 minutes: pack, phone away, lights low."],
            help: "Sleeping badly most nights? Talk to someone you trust, your coach or a doctor.", helpAlways: helpAlways,
            trainingSteps: [], emptyChart: "Your nights will show here after a few check-ins.",
            withoutChart: "Many athletes sleep less the night before a {event}. If you do too, that is normal. Trying harder to sleep doesn't help. A plan for that night, and for the week around it, does."),
        "recovery-after-games": Words(
            title: "The two days after a {event}", line: "You often feel it most a day later. Easy movement and sleep help.",
            steps: ["Right after: 5 to 10 easy minutes.", "Next day: only an easy walk, ride or stretching.",
                    "Day two: train normally if the soreness gets less. If not, tell your coach first."],
            help: "Sharp pain, swelling or one sore spot isn't soreness. Stop and get it checked. After a knock to the head: stop and tell an adult.", helpAlways: helpAlways,
            trainingSteps: [0, 1, 2], emptyChart: "Your soreness will show here after a few check-ins.",
            withoutChart: "Soreness after hard work usually peaks one to three days later, then fades. That is why a {event} on Saturday can feel fine that night and heavy on Monday."),
        "reset-after-mistakes": Words(
            title: "When one mistake turns into three", line: "Your head stays on the first one. A short reset breaks the chain.",
            steps: ["Pick one word today.", "In practice, after every mistake: long breath out, your word, next job.",
                    "Before your next {event}, picture one mistake and your reset."],
            help: "Worry that follows you into school or sleep? Talk to someone you trust.", helpAlways: helpAlways,
            trainingSteps: [], emptyChart: "Your evenings will show here once you've answered a few.",
            withoutChart: "Noticing a mistake means you pay attention. This page is about the right moment for it: let go during the {event}, learn after it."),
        "confidence-under-pressure": Words(
            title: "Be ready for the big moment", line: "Confidence grows from things you've really done.",
            steps: ["Write down five things that show you're prepared.", "Build one short routine and use it every time in practice.",
                    "Before your next {event}, picture one hard moment and what you'll do."],
            help: "Worry that follows you into school or sleep? Talk to someone you trust.", helpAlways: helpAlways,
            trainingSteps: [], emptyChart: "Your evenings will show here once you've answered a few.",
            withoutChart: "Confidence often dips after a break, an injury, a run of mistakes or a step up in level. That is normal, and a clear cause has a clear answer."),
        "strength-into-speed": Words(
            title: "Turning strength into speed", line: "Being stronger doesn't make you faster by itself.",
            steps: ["Do fast work first, right after the warm-up, when you're fresh.", "Rest fully between sprints and jumps.",
                    "Stop when they get slower."],
            help: "Sharp pain or swelling: stop and get it checked.", helpAlways: helpAlways,
            trainingSteps: [0, 1, 2], emptyChart: "Your strength and your sprint tests will show here once you have both.",
            withoutChart: nil),
    ]

    /// The words in the athlete's language and sport. A briefing without a row (one that opens after its review) shows its
    /// own title, line and first three steps.
    public static func words(for briefing: Briefing, family: SportFamily) -> Words {
        func say(_ text: String) -> String { family.fill(AppLanguage.t(text)) }
        if let own = byID[briefing.id] {
            return Words(title: say(own.title), line: say(own.line), steps: own.steps.map(say), help: own.help.map(say), helpAlways: say(own.helpAlways), trainingSteps: own.trainingSteps,
                         emptyChart: say(own.emptyChart), withoutChart: own.withoutChart.map(say))
        }
        let steps = briefing.chapters.flatMap(\.blocks).first { $0.kind == .protocol }?.steps ?? []
        return Words(title: say(briefing.title), line: say(briefing.dek), steps: steps.prefix(3).map(say),
                     help: nil, helpAlways: say(helpAlways), trainingSteps: [],
                     emptyChart: say("Your own numbers will show here after a few check-ins."), withoutChart: nil)
    }

    /// The steps to show today: while the athlete is sick, paused or something hurts, the ones that ask for training wait.
    public static func steps(_ words: Words, held: Bool) -> [String] {
        held ? words.steps.enumerated().filter { !words.trainingSteps.contains($0.offset) }.map(\.element) : words.steps
    }

    /// Fitting ones first, read ones last; otherwise the authored order.
    public static func ordered(_ briefings: [Briefing], read: Set<String>, assigned: Set<String>) -> [Briefing] {
        func rank(_ b: Briefing) -> Int { read.contains(b.id) ? 2 : assigned.contains(b.id) ? 0 : 1 }
        return briefings.enumerated().sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }.map(\.element)
    }

    // MARK: The athlete's own chart in words (N063)

    public struct Reading: Sendable, Equatable {
        /// The middle of the ordinary days.
        public let usual: Double
        /// The middle of the days the text talks about.
        public let marked: Double
    }

    /// nil without both kinds of days, or for a chart of two lines.
    public static func reading(_ evidence: TwinEvidence) -> Reading? {
        guard evidence.style == .bars, let usual = median(evidence.points.filter { !$0.marked }.map(\.value)),
              let marked = median(evidence.points.filter(\.marked).map(\.value)) else { return nil }
        return Reading(usual: usual, marked: marked)
    }

    /// "7 h 40 min", "3 of 5", "+4 %".
    public static func text(_ value: Double, unit: String) -> String {
        switch unit {
        case "h": return BodyScores.hours(value)
        case "/5":
            let number = value.rounded() == value ? String(Int(value)) : value.formatted(.number.precision(.fractionLength(1)).locale(AppLanguage.locale))
            return tr("\(number) of 5")
        case "%": return "\(value > 0 ? "+" : "")\(Int(value.rounded())) %"
        default: return "\(value.formatted(.number.precision(.fractionLength(0...1)).locale(AppLanguage.locale))) \(unit)"
        }
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted(), middle = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
    }
}
