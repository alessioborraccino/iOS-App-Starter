private import FactoryKit

public final class DIContainer: Sendable {
    // Factory keys by result type and key. Include the namespace and signature to isolate registrations.
    private struct Entry<Namespace, Signature, Value: Sendable>: Sendable {
        let value: Value
    }

    /// Shared resolutions follow FactoryKit's current task-local container.
    public static let shared = DIContainer(storage: nil)
    private let ownedStorage: FactoryKit.Container?
    private var storage: FactoryKit.Container { ownedStorage ?? .shared }

    private init(storage: FactoryKit.Container?) { ownedStorage = storage }

    public convenience init() { self.init(storage: FactoryKit.Container()) }

    // Match the main-actor overload's argument count so default arguments don't bias isolation inference.
    public func dependency<Namespace, Value: Sendable, Failure: Error>(
        namespace: Namespace.Type = DIContainer.self,
        key: StaticString = #function,
        _ create: @escaping @Sendable () throws(Failure) -> Value
    ) -> ThrowingDependency<Value, Failure> {
        dependency(namespace: namespace, key: key, scope: .transient, create)
    }

    public func dependency<Namespace, Value: Sendable, Failure: Error>(
        namespace: Namespace.Type = DIContainer.self,
        key: StaticString = #function,
        scope: ThrowingDependency<Value, Failure>.Scope,
        _ create: @escaping @Sendable () throws(Failure) -> Value
    ) -> ThrowingDependency<Value, Failure> {
        typealias Handle = ThrowingDependency<Value, Failure>
        typealias Service = Entry<Namespace, Handle, Value>
        typealias ReportFailure = (Failure) -> Void

        // FactoryKit skips nil entries. Report errors to this resolution only, so failures never enter the cache.
        @Sendable func adapt(
            _ constructor: @escaping @Sendable () throws(Failure) -> Value
        ) -> @Sendable (ReportFailure) -> Service? {
            { report in
                do throws(Failure) {
                    return Service(value: try constructor())
                } catch {
                    report(error)
                    return nil
                }
            }
        }

        // A full Factory reset also removes the scope, so reapply it on access.
        @Sendable func registration() -> ParameterFactory<ReportFailure, Service?> {
            let factory = ParameterFactory<ReportFailure, Service?>(self.storage, key: key, adapt(create))
            return switch scope {
                case .transient: factory
                case .cached: factory.cached
            }
        }
        return Handle(
            resolve: { () throws(Failure) in
                var failure: Failure?
                let resolved = registration().resolve({ failure = $0 })
                if let service = resolved {
                    return service.value
                }
                guard let error = failure else {
                    preconditionFailure("A dependency must produce a value or report an error")
                }
                throw error
            },
            override: { replacement in registration().register(factory: adapt(replacement)) },
            restore: { registration().reset(.all) },
            evict: { registration().reset(.scope) }
        )
    }

    public func parameterizedDependency<Namespace, Parameter: Sendable, Value: Sendable, Failure: Error>(
        namespace: Namespace.Type = DIContainer.self,
        key: StaticString = #function,
        _ create: @escaping @Sendable (Parameter) throws(Failure) -> Value
    ) -> ThrowingParameterizedDependency<Parameter, Value, Failure> {
        typealias Handle = ThrowingParameterizedDependency<Parameter, Value, Failure>
        typealias Service = Entry<Namespace, Handle, Result<Value, Failure>>
        // FactoryKit requires a nonthrowing factory. Keep the error transport inside this adapter.
        @Sendable func adapt(
            _ constructor: @escaping @Sendable (Parameter) throws(Failure) -> Value
        ) -> @Sendable (Parameter) -> Service {
            { parameter in
                Service(value: Result { () throws(Failure) in try constructor(parameter) })
            }
        }
        // A retained handle can cross task-local container boundaries.
        @Sendable func registration() -> ParameterFactory<Parameter, Service> {
            ParameterFactory(self.storage, key: key, adapt(create))
        }
        return Handle(
            resolve: { parameter throws(Failure) in try registration()(parameter).value.get() },
            override: { replacement in registration().register(factory: adapt(replacement)) },
            restore: { registration().reset(.all) }
        )
    }

    public func dependency<Namespace, Value, Failure: Error>(
        namespace: Namespace.Type = DIContainer.self,
        key: StaticString = #function,
        _ create: @escaping @MainActor @Sendable () throws(Failure) -> Value
    ) -> ThrowingMainActorDependency<Value, Failure> {
        ThrowingMainActorDependency(
            constructor: dependency(namespace: namespace, key: key) { create }
        )
    }

    public func parameterizedDependency<Namespace, Parameter, Value, Failure: Error>(
        namespace: Namespace.Type = DIContainer.self,
        key: StaticString = #function,
        _ create: @escaping @MainActor @Sendable (Parameter) throws(Failure) -> Value
    ) -> ThrowingMainActorParameterizedDependency<Parameter, Value, Failure> {
        ThrowingMainActorParameterizedDependency(
            constructor: dependency(namespace: namespace, key: key) { create }
        )
    }

    public func reset() { storage.reset() }
    public func resetCache() { storage.reset(options: .scope) }
}
