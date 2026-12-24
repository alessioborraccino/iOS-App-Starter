/// Resolves once at initialization, using the current shared container.
@propertyWrapper public struct Injected<Value> {
    public let wrappedValue: Value

    public init(_ keyPath: KeyPath<DIContainer, Dependency<Value>>) where Value: Sendable {
        wrappedValue = DIContainer.shared[keyPath: keyPath]()
    }

    @MainActor public init(_ keyPath: KeyPath<DIContainer, MainActorDependency<Value>>) {
        wrappedValue = DIContainer.shared[keyPath: keyPath]()
    }
}
