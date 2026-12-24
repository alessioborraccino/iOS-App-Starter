import Foundation
import Synchronization

/// Races a job against a deadline. Nonpositive intervals disable the deadline.
/// The losing task receives cancellation but may continue if it ignores cancellation.
public func withTimeout<R: Sendable>(
    _ timeout: Duration,
    job: @escaping @Sendable @isolated(any) () async throws -> R
) async throws -> R {
    try Task.checkCancellation()
    guard timeout > .zero else { return try await job() }

    // Install the continuation before either child can finish. The group drains
    // independently so an uncooperative child cannot hold up the caller.
    let worker = Mutex<Task<Void, Never>?>(nil)
    return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { continuation in
            let task = Task {
                await withThrowingTaskGroup(of: R.self) { group in
                    group.addTask {
                        try Task.checkCancellation()
                        return try await job()
                    }
                    group.addTask {
                        try await Task.sleep(for: timeout)
                        throw TimeoutError()
                    }
                    defer { group.cancelAll() }
                    do {
                        guard let result = try await group.next() else { throw CancellationError() }
                        try Task.checkCancellation()
                        continuation.resume(returning: result)
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
            worker.withLock { $0 = task }
            if Task.isCancelled { task.cancel() }
        }
    } onCancel: {
        let task = worker.withLock { $0 }
        task?.cancel()
    }
}

/// Thrown when a task exceeds its timeout duration.
public struct TimeoutError: LocalizedError, Equatable {
    fileprivate init() {}

    public var errorDescription: String? { "Task timed out before completion" }
}
