import Foundation
import Testing

@testable import Networking

@Suite struct QueryRequestAdapterTests {
    @Test
    func `given flags and values, when adapting, then query order is stable and missing urls fail`() throws {

        var request = URLRequest(url: try #require(URL(string: "https://example.org/?q=a%20b")))
        let adapter = QueryRequestAdapter(query: ["z": "a&b", "flag": nil])
        #expect(try adapter.adapt(request).url?.query == "q=a%20b&flag&z=a%26b")
        let empty: any RequestAdapter = .queryItemsAdapter(items: [])
        #expect(try empty.adapt(request) == request)
        request.url = nil
        #expect(throws: HTTPRepositoryError.self) { try adapter.adapt(request) }
    }
}
