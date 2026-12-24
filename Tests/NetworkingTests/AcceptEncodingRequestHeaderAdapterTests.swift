import Foundation
import Testing

@testable import Networking

@Suite struct AcceptEncodingRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .acceptEncodingRequestHeaderAdapter
        var original = request
        original.setValue("old", forHTTPHeaderField: "Accept-Encoding")
        let adapted = try adapter.adapt(original)
        let expected = "gzip;q=1.0, compress;q=0.5"
        #expect(adapted.value(forHTTPHeaderField: "Accept-Encoding") == expected)
        #expect(original.value(forHTTPHeaderField: "Accept-Encoding") == "old")
    }
}

extension AcceptEncodingRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
