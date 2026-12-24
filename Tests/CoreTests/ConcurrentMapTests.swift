import Core
import Synchronization
import Testing

@Suite struct ConcurrentMapTests {
    @Test
    func `given a thousand inputs, when mapping concurrently, then at most six operations run and results stay ordered`() async throws {

        let active = Mutex(0)
        let values = try await (0..<1000)
            .concurrentMap(maxConcurrentTasks: 6) { value in
                let count = active.withLock { count in
                    count += 1
                    return count
                }
                #expect(count <= 6)
                await Task.yield()
                active.withLock { $0 -= 1 }
                return value
            }
        #expect(values == Array(0..<1000))
    }

    @Test
    func `given optional results, when mapping a short collection, then nil retains its position`() async throws {

        let values = try await [1, 2, 3].concurrentMap(maxConcurrentTasks: 6) { $0 == 2 ? nil : $0 }
        #expect(values == [1, nil, 3])
    }

    @Test
    func `given a failing operation, when mapping serially, then no further inputs start`() async {

        let started = Mutex(0)
        await #expect(throws: Failure.self) {
            try await (0..<10)
                .concurrentMap(maxConcurrentTasks: 1) { _ in
                    started.withLock { $0 += 1 }
                    throw Failure()
                }
        }
        #expect(started.withLock { $0 } == 1)
    }

    @Test
    func `given a cancelled caller, when mapping, then no operation starts`() async {

        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await [1]
                .concurrentMap(maxConcurrentTasks: 1) { value in
                    Issue.record("Unexpected operation")
                    return value
                }
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    private struct Failure: Error {}
}
