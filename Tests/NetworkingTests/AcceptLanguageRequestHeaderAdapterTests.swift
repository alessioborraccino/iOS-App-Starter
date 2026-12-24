import Foundation
import Testing

@testable import Networking

@Suite struct AcceptLanguageRequestHeaderAdapterTests {
    @Test
    func `given an existing header, when adapting, then only the copy receives the new value`() throws {

        let adapter: any RequestAdapter = .acceptLanguageHeaderAdapter
        var original = request
        original.setValue("old", forHTTPHeaderField: "Accept-Language")
        let adapted = try adapter.adapt(original)
        let expected = Locale.preferredLanguages.first ?? Locale.current.identifier(.bcp47)
        #expect(adapted.value(forHTTPHeaderField: "Accept-Language") == expected)
        #expect(original.value(forHTTPHeaderField: "Accept-Language") == "old")
        let quality: any RequestAdapter = .acceptLanguageWithQualityHeaderAdapter
        let value = try quality.adapt(original).value(forHTTPHeaderField: "Accept-Language")
        #expect(value?.contains(";q=1.0") == true || Locale.preferredLanguages.isEmpty)
    }
}

extension AcceptLanguageRequestHeaderAdapterTests {
    var request: URLRequest {
        URLRequest(url: URL(fileURLWithPath: "/sample"))
    }
}
