import Foundation

/// NOT encryption. Only "the right key opens it, another one doesn't", so the rules around the real one can run on Linux.
public struct SymmetricKey: Sendable, Equatable {
    public enum Size { case bits256 }
    let id: UUID
    public init(size: Size) { id = UUID() }
}

public enum AES {
    public enum GCM {
        public struct SealedBox { public var combined: Data?; public init(combined: Data) throws { self.combined = combined } }
        public static func seal(_ data: Data, using key: SymmetricKey) throws -> SealedBox { try SealedBox(combined: Data(key.id.uuidString.utf8) + data) }
        public static func open(_ box: SealedBox, using key: SymmetricKey) throws -> Data {
            guard let all = box.combined, all.prefix(36) == Data(key.id.uuidString.utf8) else { throw CocoaError(.coderInvalidValue) }
            return Data(all.dropFirst(36))
        }
    }
}

public enum SHA256 {
    /// The whole input: two documents have the same "hash" exactly when they are the same.
    public static func hash(data: Data) -> [UInt8] { [UInt8](data) }
}
