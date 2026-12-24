import Foundation
import Testing

@testable import Networking

@Suite struct UserAgentRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .userAgentHeaderAdapter
        var original = request
        original.setValue("old", forHTTPHeaderField: "User-Agent")
        let adapted = try adapter.adapt(original)
        let expected = UserAgent().asURLHeaderValue
        #expect(adapted.value(forHTTPHeaderField: "User-Agent") == expected)
        #expect(original.value(forHTTPHeaderField: "User-Agent") == "old")
    }
}

extension UserAgentRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
