/// A parameterized dependency whose constructor cannot throw.
public typealias ParameterizedDependency<Parameter: Sendable, Value: Sendable> =
    ThrowingParameterizedDependency<Parameter, Value, Never>

/// A transient dependency constructed with a parameter supplied at resolution time.
public struct ThrowingParameterizedDependency<Parameter: Sendable, Value: Sendable, Failure: Error>: Sendable {
    private let resolve: @Sendable (Parameter) throws(Failure) -> Value
    private let override: @Sendable (@escaping @Sendable (Parameter) throws(Failure) -> Value) -> Void
    private let restore: @Sendable () -> Void

    init(
        resolve: @escaping @Sendable (Parameter) throws(Failure) -> Value,
        override: @escaping @Sendable (@escaping @Sendable (Parameter) throws(Failure) -> Value) -> Void,
        restore: @escaping @Sendable () -> Void
    ) {
        self.resolve = resolve
        self.override = override
        self.restore = restore
    }

    public func callAsFunction(_ parameter: Parameter) throws(Failure) -> Value { try resolve(parameter) }
    public func register(_ create: @escaping @Sendable (Parameter) throws(Failure) -> Value) { override(create) }
    public func reset() { restore() }
}
