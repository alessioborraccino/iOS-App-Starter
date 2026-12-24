import Foundation
import Testing

@testable import Networking

@Suite struct ContentTypeRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .contentTypeHeader()
        var original = request
        original.setValue("old", forHTTPHeaderField: "Content-Type")
        let adapted = try adapter.adapt(original)
        let expected = "application/json"
        #expect(adapted.value(forHTTPHeaderField: "Content-Type") == expected)
        #expect(original.value(forHTTPHeaderField: "Content-Type") == "old")
    }
}

extension ContentTypeRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
