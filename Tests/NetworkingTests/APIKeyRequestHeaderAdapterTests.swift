import Foundation
import Testing

@testable import Networking

@Suite struct APIKeyRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .apiKeyRequestHeaderAdapter(key: "key")
        var original = request
        original.setValue("old", forHTTPHeaderField: "x-api-key")
        let adapted = try adapter.adapt(original)
        let expected = "key"
        #expect(adapted.value(forHTTPHeaderField: "x-api-key") == expected)
        #expect(original.value(forHTTPHeaderField: "x-api-key") == "old")
        for value in [nil, ""] {
            let missing: any RequestAdapter = .apiKeyRequestHeaderAdapter { value }
            #expect(try missing.adapt(original) == original)
        }
    }
}

extension APIKeyRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
