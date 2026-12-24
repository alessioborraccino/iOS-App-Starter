import Foundation
import Testing

@testable import Networking

@Suite struct HTTPRequestSchemeTests {
    @Test
    func `given url schemes, when importing requests, then only http and https are accepted`() throws {

        for scheme in [HTTPRequest.Scheme.http, .https] {
            let url = try #require(URL(string: scheme.rawValue + "://example.org"))
            #expect(try HTTPRequest(urlRequest: URLRequest(url: url)).scheme == scheme)
        }
        let url = try #require(URL(string: "ftp://example.org"))
        #expect(throws: HTTPRepositoryError.self) { try HTTPRequest(urlRequest: URLRequest(url: url)) }
    }
}
