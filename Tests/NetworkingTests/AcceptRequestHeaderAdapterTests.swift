import Foundation
import Testing

@testable import Networking

@Suite struct AcceptRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .acceptRequestHeader(type: .text, subType: .plain)
        var original = request
        original.setValue("old", forHTTPHeaderField: "Accept")
        let adapted = try adapter.adapt(original)
        let expected = "text/plain"
        #expect(adapted.value(forHTTPHeaderField: "Accept") == expected)
        #expect(original.value(forHTTPHeaderField: "Accept") == "old")
    }
}

extension AcceptRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
