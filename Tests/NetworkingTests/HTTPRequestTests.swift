import Foundation
import Synchronization
import Testing

@testable import Networking

@Suite struct HTTPRequestTests {
    @Test
    func `given path and query variables, when building and updating requests, then plain values are encoded once`() throws {

        let path = "/a b"
        let query = ["q": "x & y"]
        let request = HTTPRequest.get(host: "example.org", path: path, query: query)
        #expect(try request.url().absoluteString == "https://example.org/a%20b?q=x%20%26%20y")
        let updated = request.updatedWith(path: .percentEncoded("/a%2Fb"), query: query)
        #expect(try updated.url().absoluteString == "https://example.org/a%2Fb?q=x%20%26%20y")
        let encoded = updated.updatedWith(path: path, query: .percentEncoded([URLQueryItem(name: "q", value: "%2F")]))
        #expect(try encoded.url().absoluteString == "https://example.org/a%20b?q=%2F")
    }

    @Test
    func `given an encoded path, when changing its encoding, then escapes should be applied exactly once`() throws {

        let request = HTTPRequest.get(host: "example.org", path: .percentEncoded("/a%2Fb%20c"))
        #expect(try request.url().absoluteString == "https://example.org/a%2Fb%20c")
        let updated = request.updatedWith(path: .decoded("/a%2Fb c"))
        #expect(try updated.url().absoluteString == "https://example.org/a%252Fb%20c")
    }

    @Test(arguments: ["relative", "/%", "/%zz", "/a b", "/a?b", "/a#b"])
    func `given an invalid encoded path, when constructing a URL, then validation should fail`(_ value: String) {

        #expect(throws: HTTPRepositoryError.self) {
            try HTTPRequest.get(host: "example.org", path: .percentEncoded(value)).url()
        }
    }

    @Test
    func `given a query dictionary literal, when replacing it with encoded items, then only the replacement should remain`() throws {

        let request = HTTPRequest.get(
            host: "example.org",
            path: "/test",
            query: ["a": "x & y"]
        )
        #expect(try request.url().absoluteString == "https://example.org/test?a=x%20%26%20y")
        let updated = request.updatedWith(query: .percentEncoded([URLQueryItem(name: "b", value: "%2F%2B")]))
        #expect(try updated.url().absoluteString == "https://example.org/test?b=%2F%2B")
    }

    @Test
    func `given an imported URL, when updating one component, then the others should keep their encoding`() throws {

        let url = try #require(URL(string: "https://example.org:8443/a%2Fb?k=1&k=2&flag&b=%2F=="))
        let imported = try HTTPRequest(urlRequest: URLRequest(url: url))
        #expect(try imported.updatedWith(headers: ["Test": "1"]).url() == url)
        #expect(
            try imported.updatedWith(path: "/new path").url().absoluteString
                == "https://example.org:8443/new%20path?k=1&k=2&flag&b=%2F=="
        )
        let extra = QueryRequestAdapter(query: ["z": "a b"])
        #expect(
            try imported.updatedWith(requestAdapters: [extra]).url().absoluteString == url.absoluteString + "&z=a%20b"
        )
        #expect(
            try imported.updatedWith(query: ["q": "1"]).url().absoluteString
                == "https://example.org:8443/a%2Fb?q=1"
        )
    }

    @Test
    func `given reserved characters, when encoding a form, then the body and content type should match`() throws {

        let form = try HTTPRequest.post(host: "example.org", path: "/", body: ["a b": "é&=+"], bodyEncoding: .form)
        let outgoing = try form.urlRequest()
        #expect(outgoing.httpBody == Data("a+b=%C3%A9%26%3D%2B".utf8))
        #expect(outgoing.value(forHTTPHeaderField: "Content-Type") == "application/x-www-form-urlencoded")
    }

    @Test
    func `given an unsupported value, when encoding JSON, then request creation should fail`() {

        #expect(throws: HTTPRepositoryError.self) {
            try HTTPRequest.post(host: "example.org", path: "/", body: ["date": Date()])
        }
    }

    @Test
    func `given an invalid encoded query, when constructing a URL, then validation should fail`() {

        for value in Self.invalidQueries {
            #expect(throws: HTTPRepositoryError.self) {
                let query = HTTPRequest.Query.percentEncoded([URLQueryItem(name: "q", value: value)])
                _ = try HTTPRequest.get(host: "example.org", path: "/", query: query).url()
            }
        }
    }

    @Test
    func `given a json body, when encoding, then custom content type and payload survive`() throws {

        let nested = try HTTPRequest.post(host: "example.org", path: "/", body: ["ids": [1, 2]])
        #expect(nested.headers["Content-Type"] == "application/json")
        let data = try #require(nested.body)
        #expect(try JSONDecoder().decode([String: [Int]].self, from: data) == ["ids": [1, 2]])

        let request = try HTTPRequest.post(host: "example.org", path: "/", body: ["id": 7], headers: ["content-type": "custom"], timeout: 5)
        let outgoing = try request.urlRequest()
        #expect(outgoing.value(forHTTPHeaderField: "Content-Type") == "custom")
        #expect(outgoing.timeoutInterval == 5)
        let bytes = try #require(outgoing.httpBody)
        #expect(try JSONDecoder().decode([String: Int].self, from: bytes) == ["id": 7])
    }

    @Test
    func `given malformed requests, when converting, then validation rejects invalid components`() {

        #expect(throws: HTTPRepositoryError.self) { try HTTPRequest(urlRequest: URLRequest(url: .temporaryDirectory)) }
        #expect(throws: HTTPRepositoryError.self) { try HTTPRequest.get(host: "", path: "/").url() }
        #expect(throws: HTTPRepositoryError.self) { try HTTPRequest.get(host: "example.org", path: "relative").url() }
        for timeout in [0, -1, Double.infinity, Double.nan] {
            #expect(throws: HTTPRepositoryError.self) { try HTTPRequest.get(host: "example.org", path: "/", timeout: timeout).url() }
        }
        #expect(throws: HTTPRepositoryError.self) {
            try HTTPRequest.post(host: "example.org", path: "/", body: ["nested": [1]], bodyEncoding: .form)
        }
    }
}

extension HTTPRequestTests {
    static let invalidQueries = ["%", "a b", "a&b", "%zz"]
}
