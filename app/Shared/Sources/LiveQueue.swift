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
