import Foundation

// What the Campus page shows first (#40, canon 3.5): one card, one lesson, one reason. It only words what was already
// picked: today's reading (`CampusRecommend`), else the next lesson of the start series, else the area read least.

public struct CampusCard: Sendable, Equatable {
    /// A lesson as the card needs it.
    public struct Lesson: Sendable, Equatable {
        public var id: String
        public var title: String
        public var line: String?
        public var minutes: Int

        public init(id: String, title: String, line: String? = nil, minutes: Int) {
            self.id = id; self.title = title; self.line = line; self.minutes = minutes
        }
    }

    public struct Facts: Sendable, Equatable {
        public var read = 0
        /// Today's reading or situation picked it; `line` is the reason.
        public var picked: Lesson?
        public var next: Lesson?
        /// Opened and not finished.
        public var opened: Lesson?
        /// A new lesson was finished today.
        public var doneToday = false
        /// New lessons left today on free; nil on Pro.
        public var left: Int?
        public var limit = 3
        /// Pain is open, or the athlete is sick.
        public var unwell = false
        public var paused = false

        public init() {}
    }

    public let label: String
    public let title: String
    public let line: String?
    /// "1 new lesson left today." – only then.
    public let allowance: String?
    /// The one button; nil when only a quiet link stands there.
    public let button: String?
    public let link: String?
    public let lessonID: String?
    /// The link opens Pro instead of a lesson.
    public let opensPro: Bool
    /// The only coloured card on the page; plain glass while something hurts, sick or paused.
    public let coloured: Bool

    /// nil: no lesson fits now (all read, or only ones that wait while something hurts).
    public static func decide(_ f: Facts) -> CampusCard? {
        let t = AppLanguage.t
        if f.unwell || f.paused {
            guard let lesson = f.next else { return nil }
            return CampusCard(label: t("Lessons"), title: lesson.title, line: nil, allowance: nil, button: nil, link: tr("Read, \(lesson.minutes) min"),
                              lessonID: lesson.id, opensPro: false, coloured: false)
        }
        if let lesson = f.opened {
            return CampusCard(label: t("Keep reading"), title: lesson.title, line: nil, allowance: nil, button: t("Keep reading"), link: nil,
                              lessonID: lesson.id, opensPro: false, coloured: true)
        }
        guard let lesson = f.picked ?? f.next else { return nil }
        if f.left == 0 {
            return CampusCard(label: t("Done for today"), title: tr("That was today's \(f.limit) new lessons."),
                              line: t("More tomorrow. Read ones stay open."), allowance: nil, button: nil, link: t("Keep learning · Pro"),
                              lessonID: nil, opensPro: true, coloured: true)
        }
        let allowance = f.left == 1 ? t("1 new lesson left today.") : nil
        if f.doneToday {
            return CampusCard(label: t("Done for today"), title: tr("Next: \(lesson.title)"), line: nil, allowance: allowance, button: nil,
                              link: t("Read one more"), lessonID: lesson.id, opensPro: false, coloured: true)
        }
        let label = f.picked != nil ? "Picked for you" : f.read == 0 ? "Start here" : "Today's lesson"
        return CampusCard(label: t(label), title: lesson.title, line: lesson.line, allowance: allowance,
                          button: tr("Read, \(lesson.minutes) min"), link: nil, lessonID: lesson.id, opensPro: false, coloured: true)
    }
}

/// Which lesson comes next when no reading picked one (F222).
public enum CampusStart {
    /// Five different topics first, the easiest one at the start.
    static let newcomer = ["adaptation", "sr-how-much", "ps-reset", "tr-practice-counts", "ts-soreness"]
    /// For athletes who already train regularly.
    static let trained = ["ts-sets-reps", "sr-how-much", "ps-routines", "ts-in-season", "positioning"]

    /// About the body or about something that hurts: never offered while pain is open (the safety pages answer that).
    static let aboutTheBody: Set<String> = ["ts-soreness", "rc-cold-water", "rest-days", "sc-low-energy", "tr-prevention-programs", "ps-imagery"]

    /// - watch: a watch sends readings. Lessons about them wait until then.
    /// - careful: something hurts, or the athlete is sick or paused: a neutral lesson.
    public static func next(learned: Set<String>, regular: Bool, watch: Bool, careful: Bool = false,
                            topics: [CampusTopic] = campusTopics) -> CampusLesson? {
        func fits(_ lesson: CampusLesson, in topic: CampusTopic) -> Bool {
            !learned.contains(lesson.id) && (watch || topic.id != "body-signals")
                && !(careful && (["injury-anatomy", "body-signals", "training-science"].contains(topic.id) || aboutTheBody.contains(lesson.id)))
        }
        func open(_ id: String) -> CampusLesson? {
            for topic in topics { if let lesson = topic.lessons.first(where: { $0.id == id }) { return fits(lesson, in: topic) ? lesson : nil } }
            return nil
        }
        let series = regular ? trained : newcomer
        for id in series { if let lesson = open(id) { return lesson } }
        // Then the area read least, its easiest unread lesson (the topics stand in level order already).
        let areas = [GrowArea.recovery, .mental, .training, .nutrition]
        let ranked = areas.enumerated().compactMap { order, area -> (share: Double, order: Int, lesson: CampusLesson)? in
            let own = area.topicIDs.compactMap { id in topics.first { $0.id == id } }
            let all = own.flatMap(\.lessons)
            guard let lesson = own.lazy.compactMap({ topic in topic.lessons.first { fits($0, in: topic) } }).first else { return nil }
            return (Double(all.filter { learned.contains($0.id) }.count) / Double(max(all.count, 1)), order, lesson)
        }
        if let least = ranked.min(by: { ($0.share, $0.order) < ($1.share, $1.order) }) { return least.lesson }
        // Everything else is read: what waited for a watch.
        return careful ? nil : topics.flatMap(\.lessons).first { !learned.contains($0.id) }
    }
}

/// The lesson that was opened and not finished, and how far (additive keys; "Start Campus over" forgets them with the rest).
public enum CampusPlace {
    static let lessonKey = "campus.openLesson", blockKey = "campus.openBlock"

    public static func lesson(_ defaults: UserDefaults = .standard) -> String? { defaults.string(forKey: lessonKey) }

    public static func block(in lesson: String, _ defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: lessonKey) == lesson ? defaults.string(forKey: blockKey) : nil
    }

    /// May this lesson open? Read ones and help lessons always, new ones while the day's allowance lasts (`left`, nil = Pro),
    /// and the one that was begun and not finished (`begun`): there is only ever one, so nothing else gets around the limit.
    public static func opens(_ id: String, learned: Set<String>, left: Int?, begun: String?) -> Bool {
        learned.contains(id) || CampusCatalog.isHelpLesson(id) || left != 0 || begun == id
    }

    public static func keep(_ lesson: String, block: String?, _ defaults: UserDefaults = .standard) {
        defaults.set(lesson, forKey: lessonKey)
        if let block { defaults.set(block, forKey: blockKey) } else { defaults.removeObject(forKey: blockKey) }
    }

    public static func done(_ lesson: String, _ defaults: UserDefaults = .standard) {
        guard defaults.string(forKey: lessonKey) == lesson else { return }
        defaults.removeObject(forKey: lessonKey)
        defaults.removeObject(forKey: blockKey)
    }
}
