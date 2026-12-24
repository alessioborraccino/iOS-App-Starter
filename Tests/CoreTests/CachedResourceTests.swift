import Core
import Testing

@Suite struct SharedTaskTests {
    @Test
    func `given a load in progress, when its caller cancels, then the shared result remains available`() async throws {

        let (events, signal) = AsyncStream<Void>.makeStream()
        let (releases, release) = AsyncStream<Void>.makeStream()
        let cache = InMemoryCacheMock<Int, Int>()
        cache.valueHandler = { _ in
            signal.yield()
            for await _ in releases { break }
            return 42
        }
        let resource = SharedTask { await cache.value(for: 1) }
        let caller = Task { try await resource.value }
        for await _ in events { break }
        caller.cancel()
        release.finish()
        await #expect(throws: CancellationError.self) { try await caller.value }
        let value = try await resource.value
        #expect(value == 42)
        #expect(cache.valueCallCount == 1)
    }

    @Test
    func `given an invalidated load, when it fails late, then the newer cached value survives`() async throws {

        let (events, signal) = AsyncStream<Void>.makeStream()
        let (releases, release) = AsyncStream<Void>.makeStream()
        let cache = InMemoryCacheMock<Int, Int>()
        cache.valueHandler = { _ in
            signal.yield()
            for await _ in releases { break }
            return nil
        }
        let resource = SharedTask {
            guard let value = await cache.value(for: 1) else { throw CancellationError() }
            return value
        }
        let first = Task { try await resource.value }
        for await _ in events { break }
        await resource.invalidate()
        cache.valueHandler = { _ in 42 }
        let second = try await resource.value
        release.finish()
        await #expect(throws: CancellationError.self) { try await first.value }
        let third = try await resource.value
        #expect(second == 42)
        #expect(third == 42)
        #expect(cache.valueCallCount == 2)
    }
}
