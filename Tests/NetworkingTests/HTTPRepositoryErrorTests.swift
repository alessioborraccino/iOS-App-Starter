import Foundation
import Testing

@testable import Networking

@Suite struct HTTPRepositoryErrorTests {
    @Test
    func `given sensitive underlying errors, when formatting, then descriptions expose only safe context`() {

        for (error, expected) in cases {
            #expect(error.description == expected)
            #expect(error.debugDescription == expected)
        }
    }
}

extension HTTPRepositoryErrorTests {
    var cases: [(HTTPRepositoryError, String)] {
        [
            (.invalidResponse, "Invalid HTTP response"),
            (.invalidRequest, "Request is invalid"),
            (.invalidURL, "URL is invalid"),
            (.invalidJsonBody(URLError(.badURL)), "Request body has invalid JSON"),
            (.serverError(code: 500), "Server error, code: 500"),
            (.couldNotDecodeData(URLError(.badURL)), "Could not decode data response"),
            (.couldNotDecodeString, "Could not decode string response"),
            (.couldNotRetry, "Could not retry"),
            (.httpNotFound(), "HTTP not found"),
            (.httpNotAuthorized, "HTTP not authorized"),
            (.httpForbidden(), "HTTP forbidden"),
            (.httpBadRequest(), "HTTP bad request"),
            (.httpRequestConflict(), "HTTP request conflict"),
        ]
    }
}
