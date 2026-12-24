public typealias MainActorDependency<Value> = ThrowingMainActorDependency<Value, Never>

/// Resolves a fresh value on the main actor, including non-Sendable values.
public struct ThrowingMainActorDependency<Value, Failure: Error>: Sendable {
    private let constructor: Dependency<@MainActor @Sendable () throws(Failure) -> Value>

    init(constructor: Dependency<@MainActor @Sendable () throws(Failure) -> Value>) {
        self.constructor = constructor
    }

    @MainActor public func callAsFunction() throws(Failure) -> Value {
        try constructor()()
    }

    public func register(_ create: @escaping @MainActor @Sendable () throws(Failure) -> Value) {
        constructor.register { create }
    }

    public func reset() { constructor.reset() }
}

// Swift 6.4.4 crashes in ComputeSideEffects when optimizing the generic throws(Never) call in a scene factory.
extension ThrowingMainActorDependency where Failure == Never {
    @MainActor public func callAsFunction() -> Value {
        constructor()()
    }
}
