import Core
import Foundation
import Testing

@Suite struct TimeoutTests {
    @Test(.timeLimit(.minutes(1)))
    func `given an immediate result, when raced against a deadline, then each call should return the result`()
        async throws
    {

        for _ in 0..<100 {
            let value = try await withTimeout(.seconds(1)) { 42 }
            #expect(value == 42)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `given a slow task, when its deadline expires, then it should throw a timeout error`() async throws {

        let error = await #expect(throws: TimeoutError.self) {
            try await withTimeout(.milliseconds(10)) { try await Task.sleep(for: .seconds(10)) }
        }
        #expect(error?.localizedDescription == "Task timed out before completion")
    }

    @Test(.timeLimit(.minutes(1)))
    func `given a pending timeout, when the caller cancels, then cancellation should propagate`() async throws {

        let (started, source) = AsyncStream<Void>.makeStream()
        let task = Task {
            try await withTimeout(.seconds(10)) {
                source.yield(())
                source.finish()
                try await Task.sleep(for: .seconds(10))
            }
        }
        var iterator = started.makeAsyncIterator()
        _ = await iterator.next()
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test(arguments: TimeoutTests.deadlines)
    func `given a failing job, when racing a deadline, then the original error propagates`(_ duration: Duration) async {

        await #expect(throws: CancellationError.self) {
            try await withTimeout(duration) { throw CancellationError() }
        }
    }
}

extension TimeoutTests {
    nonisolated static let deadlines = [Duration.zero, .seconds(-1), .seconds(1)]
}
