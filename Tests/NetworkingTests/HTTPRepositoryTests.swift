import Core
import Foundation
import Synchronization
import Testing

@testable import Networking

@Suite struct HTTPRepositoryTests {
    @Test
    func `given an empty response, when sending a void request, then the repository skips decoding`() async throws {

        let repository = HTTPRepositoryMock()
        repository.sendDataRequestHandler = { request, _ in
            (Data(), try response(request.urlRequest(), 204))
        }
        try await repository.sendRequest(.get(host: "example.org", path: "/"))
        #expect(repository.sendDataRequestCallCount == 1)
        #expect(repository.sendRequestCallCount == 0)
    }

    @Test
    func `given a non-http response, when loading data, then the repository should reject the response`() async throws {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { request in
            let url = try #require(request.url)
            return (Data(), URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil))
        }
        let repository = DefaultHTTPRepository(loader: loader)
        do {
            _ = try await repository.sendDataRequest(.get(host: "example.org", path: "/"))
            Issue.record("Expected an invalid response")
        } catch HTTPRepositoryError.invalidResponse {}
        #expect(loader.dataCallCount == 1)
    }

    @Test
    func `given a string response, when an integer is requested, then decoding should fail`() async throws {

        let mock = HTTPRepositoryMock()
        mock.sendRequestHandler = { _, _, _ in "response" }
        let request = HTTPRequest(method: .get, host: "example.org", path: "/")
        let result = try await mock.sendRequest(request, decoding: String.self, retrier: nil)
        #expect(result == "response")
        await #expect(throws: DecodingError.self) {
            try await mock.sendRequest(request, decoding: Int.self, retrier: nil)
        }
        #expect(mock.sendRequestCallCount == 2)
    }

    @Test @MainActor
    func `given an isolated model, when decoding on the caller, then the model stays on the main actor`() async throws {

        let mock = HTTPRepositoryMock()
        mock.sendDataRequestHandler = { request, _ in
            (Data(#"{"count":7}"#.utf8), try response(request.urlRequest(), 200))
        }
        let repository: any HTTPRepository = mock
        let request = HTTPRequest.get(host: "example.org", path: "/")
        let model = try await repository.sendRequest(request) { data in
            MainActor.assertIsolated()
            return try JSONDecoder().decode(LocalResponse.self, from: data)
        }
        #expect(model.count == 7)
        #expect(mock.sendDataRequestCallCount == 1)
    }

    @Test @MainActor
    func `given a shared request, when tasks retry concurrently, then each should get its own retry budget`()
        async throws
    {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { request in
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer example")
            return (Data(), try response(request, 503))
        }
        let repository: any HTTPRepository = DefaultHTTPRepository(loader: loader)
        let policy: any HTTPRequestRetrier = .counterRetrier(maxRetryCount: 1, retryDelay: .zero)
        let request = HTTPRequest.get(
            host: "example.org",
            path: "/",
            requestAdapters: [.bearerAuthorizationRequestAdapter { "example" }]
        )
        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<8 {
                group.addTask {
                    do {
                        _ = try await repository.sendDataRequest(request, retrier: policy)
                        Issue.record("Expected HTTP 503")
                    } catch HTTPRepositoryError.serverError(code: 503) {}
                }
            }
            try await group.waitForAll()
        }
        #expect(loader.dataCallCount == 16)
    }

    @Test
    func `given a shared policy, when requests fail, then each gets its own retry budget`()
        async throws
    {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { req in (Data(), try response(req, 503)) }
        let repository: HTTPRepository = DefaultHTTPRepository(loader: loader)
        let policy = CounterRetrier(maxRetryCount: 1, retryDelay: .zero)
        let request = HTTPRequest.get(host: "example.org", path: "/")
        for _ in 0..<2 {
            await #expect(throws: HTTPRepositoryError.self) {
                try await repository.sendDataRequest(request, retrier: policy)
            }
        }
        #expect(loader.dataCallCount == 4)
        await #expect(throws: HTTPRepositoryError.self) { try await repository.sendDataRequest(request) }
        await #expect(throws: HTTPRepositoryError.self) {
            try await repository.sendDataRequest(request.updatedWith(method: .post), retrier: policy)
        }
        loader.dataHandler = { req in (Data(), try response(req, 401)) }
        await #expect(throws: HTTPRepositoryError.self) {
            try await repository.sendDataRequest(request, retrier: policy)
        }
        #expect(loader.dataCallCount == 7)
    }

    @Test
    func `given a timeout, when retrying, then recovery succeeds and cancellation stops retries`()
        async throws
    {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { [weak loader] req in
            if loader?.dataCallCount == 1 { throw URLError(.timedOut) }
            return (Data("42".utf8), try response(req, 200))
        }
        let repository = DefaultHTTPRepository(loader: loader)
        let request = HTTPRequest.get(host: "example.org", path: "/")
        let result = try await repository.sendRequest(
            request,
            decoding: Int.self,
            retrier: .counterRetrier(retryDelay: .zero)
        )
        #expect(result == 42)
        loader.dataHandler = { _ in throw CancellationError() }
        await #expect(throws: CancellationError.self) {
            try await repository.sendDataRequest(request, retrier: .counterRetrier(retryDelay: .zero))
        }
        #expect(loader.dataCallCount == 3)
    }

    @Test
    func `given unlimited retries, when requests fail, then attempts and delays should be bounded`()
        async throws
    {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { req in (Data(), try response(req, 503)) }
        let repository = DefaultHTTPRepository(loader: loader)
        let request = HTTPRequest.get(host: "example.org", path: "/")
        let policy = HTTPRequestRetrierMock()
        policy.shouldHandler = { _, _, _ in .needsRetry }
        policy.updatedRequestForRetrialHandler = { $0 }
        policy.retryDelayHandler = { .zero }
        await #expect(throws: HTTPRepositoryError.self) {
            try await repository.sendDataRequest(request, retrier: policy)
        }
        #expect(loader.dataCallCount == 4)
        #expect(policy.processRetryCallCount == 3)
        policy.retryDelayHandler = { .seconds(-1) }
        await #expect(throws: HTTPRepositoryError.self) {
            try await repository.sendDataRequest(request, retrier: policy)
        }
        #expect(loader.dataCallCount == 5)
        #expect(policy.processRetryCallCount == 3)
    }

    @Test
    func `given a sensitive error payload, when describing the error, then the payload should remain private`()
        async throws
    {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { req in (Data("sensitive".utf8), try response(req, 400)) }
        let repository = DefaultHTTPRepository(loader: loader)
        do {
            _ = try await repository.sendDataRequest(.get(host: "example.org", path: "/"))
            Issue.record("Expected a bad request error")
        } catch let error as HTTPRepositoryError {
            guard case .httpBadRequest(let payload) = error else {
                Issue.record("Unexpected HTTP error")
                return
            }
            #expect(payload == Data("sensitive".utf8))
            #expect(!String(reflecting: error).contains("sensitive"))
            #expect(!String(describing: error).contains("sensitive"))
        }
    }

    @Test(arguments: HTTPRepositoryTests.failureStatuses)
    func `given an unsuccessful response, when loading data, then the status maps to the expected error`(_ status: Int) async {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { request in (Data([7]), try response(request, status)) }
        let repository: any HTTPRepository = DefaultHTTPRepository(loader: loader)
        do {
            _ = try await repository.sendDataRequest(.get(host: "example.org", path: "/"))
            Issue.record("Expected an HTTP error")
        } catch let error as HTTPRepositoryError {
            switch (status, error) {
                case (400, .httpBadRequest(let data)), (403, .httpForbidden(let data)),
                    (404, .httpNotFound(let data)), (409, .httpRequestConflict(let data)):
                    #expect(data == Data([7]))
                case (401, .httpNotAuthorized), (500, .serverError(code: 500)): break
                default: Issue.record("Unexpected mapping for status \(status)")
            }
        } catch {
            Issue.record(error)
        }
        #expect(loader.dataCallCount == 1)
    }

    @Test
    func `given plain text, when decoding strings, then invalid utf8 fails without retrying`() async throws {

        let loader = URLDataLoaderMock()
        let repository: any HTTPRepository = DefaultHTTPRepository(loader: loader)
        let request = HTTPRequest.get(host: "example.org", path: "/")
        loader.dataHandler = { (Data("hello".utf8), try response($0, 200)) }
        let text: String = try await repository.sendRequest(request, retrier: nil)
        #expect(text == "hello")
        loader.dataHandler = { (Data([255]), try response($0, 200)) }
        await #expect(throws: HTTPRepositoryError.self) {
            try await repository.sendRequest(request, decoding: String.self)
        }
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given malformed json, when decoding a model, then the original decoder error is preserved`() async throws {

        let loader = URLDataLoaderMock()
        loader.dataHandler = { (Data("{".utf8), try response($0, 200)) }
        let repository: any HTTPRepository = DefaultHTTPRepository(loader: loader)
        let request = HTTPRequest.get(host: "example.org", path: "/")
        do {
            _ = try await repository.sendRequest(request, decoding: Int.self)
            Issue.record("Expected decoding to fail")
        } catch HTTPRepositoryError.couldNotDecodeData(let error) {
            #expect(error is DecodingError)
        }
        await #expect(throws: DecodingError.self) {
            try await repository.sendRequest(request) { try JSONDecoder().decode(Int.self, from: $0) }
        }
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given a repository override, when resolving the default repository, then reset restores the original factory`() {

        let container = DIContainer()
        let replacement = HTTPRepositoryMock()
        let handle = container.customHTTPRepository
        handle.register { _ in replacement }
        #expect(container.httpRepository() as AnyObject === replacement)
        handle.reset()
        #expect(container.httpRepository() as AnyObject !== replacement)
    }

    @Test
    func `given a custom repository, when sending requests, then it uses the supplied loader and decoder`() async throws {

        let container = DIContainer()
        let loader = URLDataLoaderMock()
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        loader.dataHandler = { request in
            let url = try #require(request.url)
            let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
            #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
            #expect(request.value(forHTTPHeaderField: "User-Agent") == "Example")
            return (Data(#"{"item_count":7}"#.utf8), response)
        }
        let repository = container.customHTTPRepository((loader: loader, decoder: decoder))
        let request = HTTPRequest.get(
            host: "example.org",
            path: "/",
            requestAdapters: [.acceptRequestHeader(), UserAgentRequestHeaderAdapter(userAgent: "Example")]
        )
        let result: Payload = try await repository.sendRequest(request, retrier: .counterRetrier(retryDelay: .zero))
        #expect(result.itemCount == 7)
        #expect(loader.dataCallCount == 1)
    }

    @Test
    func
        `given a replacement loader, when resolving a new repository, then only new requests should use the replacement`()
        async throws
    {

        let container = DIContainer()
        let first = URLDataLoaderMock()
        let second = URLDataLoaderMock()
        for loader in [first, second] {
            loader.dataHandler = { request in
                let url = try #require(request.url)
                let response = try #require(
                    HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
                )
                return (Data(), response)
            }
        }
        container.urlDataLoader.register { first }
        let original = container.httpRepository()
        container.urlDataLoader.register { second }
        let request = HTTPRequest.get(host: "example.org", path: "/")
        _ = try await original.sendDataRequest(request)
        _ = try await container.httpRepository().sendDataRequest(request)
        #expect(first.dataCallCount == 1)
        #expect(second.dataCallCount == 1)
    }
}

extension HTTPRepositoryTests {
    struct Payload: Decodable, Sendable {
        let itemCount: Int
    }

    nonisolated static let failureStatuses = [400, 401, 403, 404, 409, 500]

    func response(_ request: URLRequest, _ status: Int) throws -> HTTPURLResponse {

        let url = try #require(request.url)
        return try #require(
            HTTPURLResponse(
                url: url,
                statusCode: status,
                httpVersion: nil,
                headerFields: ["Set-Cookie": "secret"]
            )
        )
    }

    @MainActor final class LocalResponse: @MainActor Decodable {
        let count: Int
    }
}
