import Foundation
import Synchronization
import Testing

@testable import Networking

@Suite struct RequestAdapterTests {
    @Test
    func `given a rotating credential, when adapting the same request twice, then both headers use the latest value`() throws {

        let credential = Mutex("first")
        let request = HTTPRequest.get(
            host: "example.org",
            path: "/",
            requestAdapters: [
                .bearerAuthorizationRequestAdapter { credential.withLock { $0 } },
                .apiKeyRequestHeaderAdapter { credential.withLock { $0 } },
            ]
        )
        let first = try request.urlRequest()
        credential.withLock { $0 = "second" }
        let second = try request.urlRequest()
        #expect(first.value(forHTTPHeaderField: "Authorization") == "Bearer first")
        #expect(first.value(forHTTPHeaderField: "x-api-key") == "first")
        #expect(second.value(forHTTPHeaderField: "Authorization") == "Bearer second")
        #expect(second.value(forHTTPHeaderField: "x-api-key") == "second")
    }

    @Test @MainActor
    func `given fixed credentials, when a request is adapted, then the original values should be used`() throws {

        var token = "first"
        let request = HTTPRequest.get(
            host: "example.org",
            path: "/",
            requestAdapters: [
                .bearerAuthorizationRequestAdapter(token: token), .apiKeyRequestHeaderAdapter(key: token),
            ]
        )
        token = "second"
        let adapted = try request.urlRequest()
        #expect(adapted.value(forHTTPHeaderField: "Authorization") == "Bearer first")
        #expect(adapted.value(forHTTPHeaderField: "x-api-key") == "first")
    }
}
