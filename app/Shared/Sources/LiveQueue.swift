import Foundation

/// The running workout as a list (#40, CH18): every exercise in it has its own identity, so a swap, "do it later", an
/// addition or an Undo never moves a saved set to another exercise. Foundation only (harness: `LiveQueueTests`).
public struct LiveQueue: Equatable, Sendable {
    /// The three parts an athlete sees, cut like the preview's (`SessionPart`); the engine's blocks stay finer.
    public enum Part: String, Sendable, CaseIterable {
        case warmUp, workout, coolDown

        public init(_ block: SessionBlock?) {
            switch block {
            case .prep: self = .warmUp
            case .cooldown: self = .coolDown
            default: self = .workout
            }
        }

        public var title: String {
            switch self {
            case .warmUp: "Warm-up"
            case .workout: "Workout"
            case .coolDown: "Cool-down"
            }
        }
    }

    public struct Entry: Identifiable, Equatable, Sendable {
        public let id: Int
        public var item: GeneratedPlannedItem
        /// Sets saved on this entry.
        public var logged = 0
        /// "Skip it today": can still be done after all.
        public var skipped = false
        /// Left out by a safety rule (pain, needs a coach…): the list says why, and a tap doesn't start it.
        public var leftOut: IneligibleReason?

        /// It hurt while doing it: it stays out for the rest of this workout, also when the safety check alone would allow it.
        public var hurt: PainArea?

        public var sets: Int { max(item.dose.sets, 1) }
        public var setsDone: Bool { logged >= sets }
        /// Nothing left to do here.
        public var isClosed: Bool { setsDone || skipped || leftOut != nil || hurt != nil }
        public var part: Part { Part(item.block) }
    }

    public private(set) var entries: [Entry] = []
    public private(set) var currentID: Int?
    private var nextID = 0

    public init() {}

    /// `skipped`: positions as `OpenWorkout` keeps them. `logged`: sets already saved per exercise (a workout carried on);
    /// an exercise that stands there twice fills its first place first.
    public init(items: [GeneratedPlannedItem], skipped: Set<Int> = [], logged: [String: Int] = [:]) {
        var remaining = logged
        for (position, item) in items.enumerated() {
            var entry = Entry(id: position, item: item)
            entry.skipped = skipped.contains(position)
            let count = min(remaining[item.itemSlug, default: 0], entry.sets)
            if count > 0 {
                entry.logged = count
                remaining[item.itemSlug, default: 0] -= count
            }
            entries.append(entry)
        }
        nextID = items.count
        currentID = entries.first { !$0.isClosed }?.id ?? entries.first?.id
    }

    // MARK: Reading

    public var isEmpty: Bool { entries.isEmpty }
    public var items: [GeneratedPlannedItem] { entries.map(\.item) }
    public var current: Entry? { currentID.flatMap(entry) }
    public func index(of id: Int) -> Int? { entries.firstIndex { $0.id == id } }
    public func entry(_ id: Int) -> Entry? { entries.first { $0.id == id } }

    /// Positions for `OpenWorkout.skipped`: older versions read left-out exercises the same way.
    public var skippedPositions: [Int] { entries.indices.filter { entries[$0].skipped || entries[$0].leftOut != nil || entries[$0].hurt != nil } }
    /// Positions whose sets are all saved, for the start check (history is never taken away).
    public var donePositions: Set<Int> { Set(entries.indices.filter { entries[$0].setsDone }) }

    public var allClosed: Bool { !entries.isEmpty && entries.allSatisfy(\.isClosed) }
    public var totalLogged: Int { entries.reduce(0) { $0 + $1.logged } }
    public var totalSets: Int { max(1, entries.reduce(0) { $0 + $1.sets }) }
    /// Left out because of a safety rule or because it hurt, not by choice.
    public var keptOutCount: Int { entries.filter { !$0.setsDone && ($0.leftOut != nil || $0.hurt != nil) }.count }

    /// The exercise that comes after this one: the next open one, else the first open one before it.
    public func next(after id: Int?) -> Entry? {
        let position = id.flatMap { index(of: $0) } ?? -1
        return entries.dropFirst(position + 1).first { !$0.isClosed } ?? entries.first { !$0.isClosed && $0.id != id }
    }

    /// "Warm-up · 1 of 3": counted inside the part (canon conflict 17).
    public func place(of id: Int) -> (part: Part, number: Int, count: Int)? {
        guard let entry = entry(id) else { return nil }
        let same = entries.filter { $0.part == entry.part }
        guard let index = same.firstIndex(where: { $0.id == id }) else { return nil }
        return (entry.part, index + 1, same.count)
    }

    /// Only a workout ATHLE built has parts; an own list is just counted.
    public var hasParts: Bool { entries.contains { $0.item.block != nil } }

    /// "3 of 5 exercises done": the workout part only; one set counts as done with it. `warmUpOnly`: nothing else yet.
    public var exercisesDone: (done: Int, count: Int, warmUpOnly: Bool) {
        let main = entries.filter { $0.part == .workout }
        let counted = main.isEmpty ? entries : main
        let done = counted.filter { $0.logged > 0 }.count
        return (done, counted.count, done == 0 && totalLogged > 0)
    }

    // MARK: Changing

    private mutating func change(_ id: Int, _ body: (inout Entry) -> Void) {
        guard let index = index(of: id) else { return }
        body(&entries[index])
    }

    /// Go there. A skipped exercise is open again (B073); one left out for safety isn't.
    @discardableResult
    public mutating func select(_ id: Int) -> Bool {
        guard let entry = entry(id), (entry.leftOut == nil && entry.hurt == nil) || entry.setsDone else { return false }
        change(id) { $0.skipped = false }
        currentID = id
        return true
    }

    /// Saves one set on the entry.
    public mutating func log(_ id: Int) { change(id) { $0.logged += 1 } }

    /// Undo: the set is gone and the exercise is open again.
    public mutating func unlog(_ id: Int) { change(id) { $0.logged = max(0, $0.logged - 1); $0.skipped = false } }

    public mutating func skip(_ id: Int) { change(id) { $0.skipped = true } }

    public mutating func setSets(_ id: Int, to sets: Int) { change(id) { $0.item.dose.sets = max(1, sets) } }

    /// "One more set", said out loud. Up to ten in all, and always one more: the answer never says something that isn't true.
    public mutating func addSets(_ id: Int, _ more: Int) {
        guard let entry = entry(id), more > 0 else { return }
        setSets(id, to: min(entry.sets + more, max(10, entry.sets + 1)))
    }

    /// "It's taken. Do it later": behind the next open exercise of the same part, never into another part.
    public func laterPosition(_ id: Int) -> Int? {
        guard let from = index(of: id), !entries[from].isClosed else { return nil }
        let part = entries[from].part
        return entries.indices.first { $0 > from && entries[$0].part == part && !entries[$0].isClosed }
    }

    /// True when it moved; the current exercise is then the one that took its place.
    @discardableResult
    public mutating func moveLater(_ id: Int) -> Bool {
        guard let from = index(of: id), let to = laterPosition(id) else { return false }
        let next = entries[to].id
        let entry = entries.remove(at: from)
        entries.insert(entry, at: to)
        if currentID == id { currentID = next }
        return true
    }

    /// Another exercise in its place. Sets already saved stay with the old one, the new one gets the sets that are left.
    @discardableResult
    public mutating func swap(_ id: Int, with item: GeneratedPlannedItem) -> Int? {
        guard let index = index(of: id), !entries[index].setsDone else { return nil }
        let new = Entry(id: nextID, item: item)
        nextID += 1
        let logged = entries[index].logged
        if logged == 0 {
            entries[index] = new
        } else {
            let left = entries[index].sets - logged
            entries[index].item.dose.sets = logged
            entries[index].skipped = false
            entries.insert(new, at: index + 1)
            entries[index + 1].item.dose.sets = max(1, min(left, item.dose.sets))
        }
        if currentID == id { currentID = new.id }
        return new.id
    }

    @discardableResult
    public mutating func add(_ item: GeneratedPlannedItem) -> Int {
        entries.append(Entry(id: nextID, item: item))
        nextID += 1
        currentID = entries[entries.count - 1].id
        return nextID - 1
    }

    /// What the one start check says now (`TodayEngine.startCheck`, asked with `items`): lighter doses, and what is left out.
    /// An exercise whose reason is gone is open again. Returns the ids newly left out.
    public mutating func apply(items: [GeneratedPlannedItem], leftOut: [Int: IneligibleReason]) -> [Int] {
        guard items.count == entries.count else { return [] }
        var new: [Int] = []
        for position in entries.indices {
            entries[position].item = items[position]
            let reason = entries[position].setsDone ? nil : leftOut[position]
            if reason != nil, entries[position].leftOut == nil { new.append(entries[position].id) }
            entries[position].leftOut = reason
        }
        return new
    }

    /// "Skip this exercise" after "something hurts", and everything else that loads the place: out for the whole workout.
    public mutating func stop(_ id: Int, hurt area: PainArea) { change(id) { $0.hurt = area } }

    /// Can be done after all: skipped by the athlete, not left out for safety.
    public var skippedByChoice: [Entry] { entries.filter { $0.skipped && !$0.setsDone && $0.leftOut == nil && $0.hurt == nil } }

    /// Out until the start check says otherwise (`apply`).
    public mutating func leaveOut(_ ids: [Int], _ reason: IneligibleReason) {
        for id in ids { change(id) { if !$0.setsDone { $0.leftOut = reason } } }
    }
}

// MARK: - Short on time

/// The bus comes earlier than the workout ends. What goes first is the order the planner itself uses for a day with less time
/// (`SessionBuilder.fit`), applied to what is still open. It only ever takes away: whole exercises, or a set of the strength
/// work (never under two). Rest, weight and what is already saved stay as they are, and nothing is deleted: what goes is
/// skipped like by hand, so the list still opens it.
extension LiveQueue {
    /// What the planner knows about this workout and the running list doesn't.
    public struct Plan: Sendable {
        /// The light session on the day before a game: its sharp drill outlives the light lift.
        var isPrimer = false
        /// Endurance or easy movement is the workout itself here, not its finisher.
        var keepsConditioning = false
        var isCore = false
        var conditioningMinutes: Int?

        public init(_ decision: SessionDecision?) {
            guard let decision else { return }
            isPrimer = decision.sessionType == .primer
            keepsConditioning = [.conditioning, .recovery].contains(decision.sessionType)
            isCore = decision.gymFocus == .core
            conditioningMinutes = decision.conditioningMinutes > 0 ? decision.conditioningMinutes : nil
        }
    }

    /// The rest of the workout for the minutes there are.
    public struct Shorter: Equatable, Sendable {
        public let queue: LiveQueue
        public let seconds: Int
        /// False when even the shortest that is still this workout takes longer: said, never hidden.
        public let fits: Bool
        /// Still to do, in its order.
        public let stays: [Entry]
        /// Was still to do and goes, in its order.
        public let goes: [Entry]
        /// Strength work that stays with fewer sets than before.
        public let fewerSets: Set<Int>
        public var minutes: Int { max(1, (seconds + 59) / 60) }
    }

    /// About how long the open rest takes, by the one model every plan uses (`SessionDuration`).
    public func secondsLeft(_ plan: Plan, loaded: (String) -> Bool) -> Int {
        let open = entries.filter { !$0.isClosed }
        let lifted = entries.contains { $0.item.block == .primaryStrength && $0.logged > 0 }
        let items = open.map { entry in
            var item = entry.item
            item.dose.sets = entry.sets - entry.logged
            // The lighter sets before a heavy lift are behind somebody who has done the first one.
            if entry.logged > 0 { item.rampSets = 0 }
            // Not the first lift of the workout any more, only of what is left: one lighter set, like planned.
            else if item.rampSets == nil, lifted { item.rampSets = 1 }
            return item
        }
        let started = open.filter { $0.logged > 0 }.reduce(0) { $0 + $1.item.restSec }
        return SessionDuration.of(items, loaded: loaded, conditioningMinutes: plan.conditioningMinutes).totalSeconds + started
    }

    /// The minutes to choose from: less than what is left takes, and at most one that is too short for this workout (then the
    /// answer says so). Empty when there is nothing to shorten: an own list or a coach's workout (theirs to cut), or little left.
    public func shorterMinutes(_ plan: Plan, loaded: (String) -> Bool) -> [Int] {
        guard hasParts, !allClosed else { return [] }
        let full = secondsLeft(plan, loaded: loaded)
        let least = shortened(to: 0, plan, loaded: loaded).seconds
        guard full - least >= 150 else { return [] }
        let choices = [5, 10, 15, 20, 30, 45, 60, 75].filter { $0 * 60 < full }
        let tooShort = choices.filter { $0 * 60 < least }
        return Array(choices.dropFirst(max(0, tooShort.count - 1)))
    }

    /// What comes next today at a known time, when this workout would run into it.
    public struct NextUp: Equatable, Sendable {
        public let isGame: Bool
        public let start: Date
        /// About when the workout ends as it is now.
        public let end: Date
        /// The most that leaves the ten minutes before it starts, else what leaves the most time; nil when even the shortest isn't over by then.
        public let fits: Int?
    }

    /// The first practice or game still ahead today, only when the workout ends less than ten minutes before it or later.
    /// Both times are said and the athlete decides: ATHLE doesn't know the way there.
    public func nextUp(_ starts: [(isGame: Bool, start: Date)], now: Date, restSeconds: Int = 0, _ plan: Plan, loaded: (String) -> Bool) -> NextUp? {
        guard let next = starts.filter({ $0.start > now }).min(by: { $0.start < $1.start }) else { return nil }
        let choices = shorterMinutes(plan, loaded: loaded)
        let end = now.addingTimeInterval(Double(secondsLeft(plan, loaded: loaded) + restSeconds))
        // The same ten minutes for the warning and for the answer: a version that ends as practice starts isn't in time either.
        let inTime = next.start.addingTimeInterval(-600)
        guard !choices.isEmpty, end > inTime else { return nil }
        let ends = choices.compactMap { minutes -> (minutes: Int, end: Date)? in
            let shorter = shortened(to: minutes, plan, loaded: loaded)
            return shorter.fits ? (minutes, now.addingTimeInterval(Double(shorter.seconds + restSeconds))) : nil
        }
        let fits = ends.last { $0.end <= inTime } ?? ends.first { $0.end <= next.start }
        return NextUp(isGame: next.isGame, start: next.start, end: end, fits: fits?.minutes)
    }

    /// The best use of the minutes there are: the least important goes until it fits, then whatever still fits comes back, the
    /// most important first.
    public func shortened(to minutes: Int, _ plan: Plan, loaded: (String) -> Bool) -> Shorter {
        var queue = self
        var lighter: Set<SessionBlock> = []
        var steps: [[Entry]] = []
        for _ in 0..<64 where queue.secondsLeft(plan, loaded: loaded) > minutes * 60 {
            let before = queue.entries
            guard queue.takeLeastImportant(plan, lighter: &lighter) else { break }
            steps.append(zip(before, queue.entries).filter { $0 != $1 }.map(\.0))
        }
        let fits = queue.secondsLeft(plan, loaded: loaded) <= minutes * 60
        if fits {
            for step in steps.reversed() {
                var more = queue
                for old in step { more.change(old.id) { $0 = Self.back(old, $0) } }
                if more.secondsLeft(plan, loaded: loaded) <= minutes * 60 { queue = more }
            }
        }
        let pairs = Array(zip(entries, queue.entries))
        return Shorter(queue: queue, seconds: queue.secondsLeft(plan, loaded: loaded), fits: fits,
                       stays: queue.entries.filter { !$0.isClosed },
                       goes: pairs.filter { !$0.isClosed && $1.skipped }.map(\.0),
                       fewerSets: Set(pairs.filter { !$1.isClosed && $1.sets < $0.sets }.map(\.0.id)))
    }

    /// One step taken back: a skipped exercise is open again as it is now, a lighter one has its set again.
    private static func back(_ old: Entry, _ now: Entry) -> Entry {
        var entry = now
        if now.skipped, !old.skipped { entry.skipped = false } else { entry.item.dose.sets = max(now.sets, old.sets) }
        return entry
    }

    /// One step of the planner's order. `lighter`: the strength work that has given its one set already. False when nothing
    /// more can go without taking the workout itself away.
    private mutating func takeLeastImportant(_ plan: Plan, lighter: inout Set<SessionBlock>) -> Bool {
        // Finished exercises count: with two of three warm-up moves done, the third isn't one of "the last two".
        func count(_ block: SessionBlock) -> Int { entries.filter { $0.item.block == block && ($0.setsDone || !$0.isClosed) }.count }
        func lastOpen(_ block: SessionBlock) -> Int? { entries.last { $0.item.block == block && !$0.isClosed }?.id }

        if count(.cooldown) > 1, let id = lastOpen(.cooldown), leave(id) { return true }
        if plan.isCore, let id = lastOpen(.skill), leave(id) { return true }
        if let id = entries.first(where: { $0.item.block == .skill && !$0.isClosed && $0.item.dose.kind == "time" && ($0.item.dose.seconds ?? 0) >= 600 })?.id,
           leave(id) { return true }
        if count(.accessory) > 2, let id = leastAccessory, leave(id) { return true }
        if count(.power) > 1, let id = lastOpen(.power), leave(id) { return true }
        if count(.prep) > 3, let id = lastOpen(.prep), leave(id) { return true }
        if count(.secondaryStrength) > 1, let id = lastOpen(.secondaryStrength), leave(id) { return true }
        // The planner puts no finisher on a short strength day (`SessionPlanner`: under 50 minutes), so it goes before the
        // strength work gives anything.
        if !plan.keepsConditioning, let id = lastOpen(.conditioning), leave(id) { return true }
        if count(.accessory) > 1, let id = leastAccessory, leave(id) { return true }
        for block in [SessionBlock.secondaryStrength, .primaryStrength] where lighter.insert(block).inserted {
            if oneSetFewer(block) { return true }
        }
        if let id = lastOpen(.secondaryStrength), leave(id) { return true }
        if let id = lastOpen(.power), leave(id) { return true }
        if count(.prep) > 2, let id = lastOpen(.prep), leave(id) { return true }
        if let id = leastAccessory, leave(id) { return true }
        // The athlete's own additions go after ATHLE's smaller work, never before it.
        if let id = entries.last(where: { $0.item.block == nil && !$0.isClosed })?.id, leave(id) { return true }
        if plan.isPrimer {
            if let id = lastOpen(.primaryStrength), leave(id) { return true }
        } else {
            if let id = lastOpen(.skill), leave(id) { return true }
            if count(.primaryStrength) > 1, let id = lastOpen(.primaryStrength), leave(id) { return true }
        }
        if count(.mobility) > 1, let id = lastOpen(.mobility), leave(id) { return true }
        return oneSetFewer(.primaryStrength)
    }

    /// The pulling that balances the pressing goes last, like in the planner.
    private var leastAccessory: Int? {
        let open = entries.filter { $0.item.block == .accessory && !$0.isClosed }
        return (open.last { !$0.item.rationale.hasPrefix("A bit more pulling than pushing") } ?? open.last)?.id
    }

    /// Skips it, unless it is the last open exercise of the workout itself: then "Save what I did" is the honest end.
    private mutating func leave(_ id: Int) -> Bool {
        guard let entry = entry(id) else { return false }
        if entry.part == .workout, !entries.contains(where: { $0.id != id && $0.part == .workout && !$0.isClosed }) { return false }
        skip(id)
        return true
    }

    /// One set less on every open exercise of the block, never under two and never under what is saved.
    private mutating func oneSetFewer(_ block: SessionBlock) -> Bool {
        var changed = false
        for entry in entries where entry.item.block == block && !entry.isClosed && entry.sets > max(2, entry.logged + 1) {
            setSets(entry.id, to: entry.sets - 1)
            changed = true
        }
        return changed
    }
}
