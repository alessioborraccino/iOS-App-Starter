public typealias Dependency<Value: Sendable> = ThrowingDependency<Value, Never>

/// A typed handle. Resolving a retained handle also honors later overrides and resets.
public struct ThrowingDependency<Value: Sendable, Failure: Error>: Sendable {
    public enum Scope: Sendable {
        case transient
        case cached
    }

    private let resolve: @Sendable () throws(Failure) -> Value
    private let override: @Sendable (@escaping @Sendable () throws(Failure) -> Value) -> Void
    private let restore: @Sendable () -> Void
    private let evict: @Sendable () -> Void

    init(
        resolve: @escaping @Sendable () throws(Failure) -> Value,
        override: @escaping @Sendable (@escaping @Sendable () throws(Failure) -> Value) -> Void,
        restore: @escaping @Sendable () -> Void,
        evict: @escaping @Sendable () -> Void
    ) {
        self.resolve = resolve
        self.override = override
        self.restore = restore
        self.evict = evict
    }

    public func callAsFunction() throws(Failure) -> Value { try resolve() }
    public func register(_ create: @escaping @Sendable () throws(Failure) -> Value) { override(create) }
    public func reset() { restore() }
    public func resetCache() { evict() }
}
