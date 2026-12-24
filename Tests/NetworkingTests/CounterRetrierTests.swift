import Foundation
import Testing

@testable import Networking

@Suite struct CounterRetrierTests {
    @Test
    func `given transient and permanent errors, when evaluating retries, then only safe transient requests qualify`() throws {

        let policy = CounterRetrier.counterRetrier()
        let loader = URLDataLoaderMock()
        let transient = URLError(.cannotConnectToHost)
        #expect(policy.should(loader, retry: request, with: transient) == .needsRetry)
        #expect(policy.should(loader, retry: request, with: URLError(.badURL)) == .completed)
        #expect(policy.should(loader, retry: request, with: HTTPRepositoryError.invalidURL) == .completed)
        #expect(policy.should(loader, retry: request, with: HTTPRepositoryError.serverError(code: 501)) == .completed)
        #expect(policy.should(loader, retry: request, with: HTTPRepositoryError.serverError(code: 503)) == .needsRetry)
        #expect(policy.should(loader, retry: request, with: HTTPRepositoryError.httpNotAuthorized) == .completed)
        let post = try HTTPRequest.post(host: "example.org", path: "/")
        #expect(policy.should(loader, retry: post, with: transient) == .completed)
        let disabled = CounterRetrier(maxRetryCount: -1)
        #expect(disabled.maxRetryCount == 0)
        #expect(disabled.should(loader, retry: request, with: transient) == .completed)
        #expect(loader.dataCallCount == 0)
    }
}

extension CounterRetrierTests {
    var request: HTTPRequest { .get(host: "example.org", path: "/") }
}
