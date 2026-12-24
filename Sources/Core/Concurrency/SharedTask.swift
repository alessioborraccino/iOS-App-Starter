/// Shares one load across callers and retains successful results until invalidated.
/// Cancelling one caller does not cancel the shared load. Cancellation is checked
/// before starting and after waiting for the result.
public actor SharedTask<Value: Sendable> {
    private let action: @Sendable () async throws -> Value
    private var task: Task<Value, Error>?

    public init(_ action: @escaping @Sendable () async throws -> Value) {
        self.action = action
    }

    public var value: Value {
        get async throws {
            try Task.checkCancellation()
            let request = task ?? Task(operation: action)
            task = request
            let result = await request.result
            // An old waiter must never evict a newer request after invalidation or retry.
            if case .failure = result, task == request { task = nil }
            try Task.checkCancellation()
            return try result.get()
        }
    }

    /// The next caller starts a new load. Existing callers still receive their original result.
    public func invalidate() {
        task = nil
    }
}
