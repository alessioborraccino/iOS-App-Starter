import Foundation
import Testing

@testable import Networking

@Suite struct URLDataLoaderTests {
    @Test
    func `given an ephemeral session, when downloading inline data and an unsupported url, then only valid data succeeds`() async throws {

        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let loader: any URLDataLoader = session
        let valid = try #require(URL(string: "data:text/plain,hello"))
        let (file, _) = try await loader.download(for: URLRequest(url: valid))
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(try Data(contentsOf: file) == Data("hello".utf8))
        let invalid = try #require(URL(string: "unsupported://example.org"))
        await #expect(throws: URLError.self) { try await loader.download(for: URLRequest(url: invalid)) }
    }
}
