public typealias MainActorParameterizedDependency<Parameter, Value> = ThrowingMainActorParameterizedDependency<Parameter, Value, Never>

/// Keeps non-Sendable arguments and results on the main actor during construction.
public struct ThrowingMainActorParameterizedDependency<Parameter, Value, Failure: Error>: Sendable {
    private let constructor: Dependency<@MainActor @Sendable (Parameter) throws(Failure) -> Value>

    init(constructor: Dependency<@MainActor @Sendable (Parameter) throws(Failure) -> Value>) {
        self.constructor = constructor
    }

    @MainActor public func callAsFunction(_ parameter: Parameter) throws(Failure) -> Value {
        try constructor()(parameter)
    }

    public func register(_ create: @escaping @MainActor @Sendable (Parameter) throws(Failure) -> Value) {
        constructor.register { create }
    }

    public func reset() { constructor.reset() }
}

// Swift 6.4.4 crashes in ComputeSideEffects when optimizing the generic throws(Never) call in a scene factory.
extension ThrowingMainActorParameterizedDependency where Failure == Never {
    @MainActor public func callAsFunction(_ parameter: Parameter) -> Value {
        constructor()(parameter)
    }
}
