import Foundation

/// As much of SwiftData as the backup uses: a context that holds objects, and what "deleted" looks like.
public protocol PersistentModel: AnyObject {
    var isDeleted: Bool { get set }
    var modelContext: ModelContext? { get set }
}

public struct FetchDescriptor<T: PersistentModel> {
    public var predicate: ((T) -> Bool)?
    public init(predicate: ((T) -> Bool)? = nil) { self.predicate = predicate }
}

public final class ModelContext {
    private var rows: [any PersistentModel] = []
    public init() {}
    public func insert(_ row: any PersistentModel) { row.modelContext = self; rows.append(row) }
    public func delete(_ row: any PersistentModel) { row.isDeleted = true; row.modelContext = nil; rows.removeAll { $0 === row } }
    public func save() throws {}
    public func fetch<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> [T] {
        rows.compactMap { $0 as? T }.filter { d.predicate?($0) ?? true }
    }
}
