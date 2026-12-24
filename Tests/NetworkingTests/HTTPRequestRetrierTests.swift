import Foundation
import Testing

@testable import Networking

@Suite struct HTTPRequestRetrierTests {
    @Test
    func `given a default retry policy, when updating a request, then the original url survives`() async throws {

        let policy: any HTTPRequestRetrier = CounterRetrier()
        let request = HTTPRequest.get(host: "example.org", path: "/")
        let updated = try await policy.updatedRequestForRetrial(request)
        #expect(try updated.url() == request.url())
        #expect(policy.retryDelay == .seconds(1))
    }
}
