extension Collection where Element: Sendable {
    /// Preserves input order and limits simultaneous operations within this call.
    public func concurrentMap<Output: Sendable>(
        maxConcurrentTasks: Int,
        _ transform: @escaping @Sendable (Element) async throws -> Output
    ) async throws -> [Output] {
        precondition(maxConcurrentTasks > 0)
        return try await withThrowingTaskGroup(of: (Int, Output).self) { group in
            var results = [Output?](repeating: nil, count: count)
            for (index, element) in enumerated() {
                // Once all slots are occupied, wait for one to become available.
                if index >= maxConcurrentTasks, let (finished, value) = try await group.next() {
                    results[finished] = value
                }
                try Task.checkCancellation()
                group.addTask {
                    try Task.checkCancellation()
                    return (index, try await transform(element))
                }
            }
            for try await (index, value) in group {
                results[index] = value
            }
            try Task.checkCancellation()
            return results.compactMap { $0 }
        }
    }
}
