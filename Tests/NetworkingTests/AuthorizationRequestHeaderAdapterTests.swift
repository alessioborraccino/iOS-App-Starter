import Foundation
import Testing

@testable import Networking

@Suite struct AuthorizationRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .basicAuthorizationRequestAdapter(credential: "a:b")
        var original = request
        original.setValue("old", forHTTPHeaderField: "Authorization")
        let adapted = try adapter.adapt(original)
        let expected = "Basic YTpi"
        #expect(adapted.value(forHTTPHeaderField: "Authorization") == expected)
        #expect(original.value(forHTTPHeaderField: "Authorization") == "old")
        for value in [nil, ""] {
            let missing: any RequestAdapter = .bearerAuthorizationRequestAdapter { value }
            #expect(try missing.adapt(original) == original)
        }
    }
}

extension AuthorizationRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
