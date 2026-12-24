import Core
import Foundation
import Networking
import Testing

@testable import UI

@Suite struct ImageCacheServiceTests {
    private static let image = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")!
    private let directory = FileManager.default.temporaryDirectory.appending(component: UUID().uuidString)
    private let url = URL(string: "https://example.com/image")!
    private let loader = URLDataLoaderMock()

    private func cache(size: Int = 1024, retention: TimeInterval = 60, status: Int = 200, headers: [String: String] = [:]) -> any ImageCacheService {

        loader.dataHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!
            return (Self.image, response)
        }
        return DefaultImageCacheService(
            configuration: .init(maximumSize: size, retention: retention),
            directory: directory,
            loader: loader,
            fileManager: FileManager.default
        )
    }

    @Test
    func `given an injected file manager, when directory creation fails, then the downloaded image remains available`() async throws {

        let container = DIContainer()
        let files = AppFileManagerMock()
        let root = directory
        files.cachesDirectoryHandler = { root }
        files.contentsOfDirectoryHandler = { _, _ in throw CocoaError(.fileReadNoSuchFile) }
        files.createDirectoryHandler = { _, _ in throw CocoaError(.fileWriteNoPermission) }
        let transport = loader
        transport.dataHandler = { request in
            (Self.image, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        container.fileManager.register { files }
        container.imageCachePolicy.register { .publicImages }
        container.imageDataLoader.register { transport }

        let result = try await container.imageCache().data(for: url)
        #expect(result.data == Self.image)
        #expect(!result.wasCached)
        #expect(files.cachesDirectoryCallCount == 1)
        #expect(files.contentsOfDirectoryCallCount == 1)
        #expect(files.createDirectoryCallCount == 1)
        #expect(files.writeDataCallCount == 0)
        #expect(transport.dataCallCount == 1)
    }

    @Test
    func `given two containers, when resolving image caches, then each retains its own instance`() {

        let container = DIContainer()
        let first = container.imageCache()
        #expect(first === container.imageCache())
        #expect(first !== DIContainer().imageCache())
    }

    @Test
    func `given a long URL, when another cache reads the same directory, then it reuses the downloaded bytes`() async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let longURL = url.appending(component: String(repeating: "a", count: 300))
        let first = try await cache().data(for: longURL)
        let second = try await cache().data(for: longURL)
        #expect(!first.wasCached)
        #expect(second.wasCached)
        #expect(second.data == Self.image)
        #expect(loader.dataCallCount == 1)
    }

    @Test(arguments: [0, 1])
    func `given insufficient capacity, when requested twice, then both requests download`(size: Int) async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache(size: size)
        _ = try await service.data(for: url)
        _ = try await service.data(for: url)
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given an expired file, when requested again, then it downloads again`() async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache()
        _ = try await service.data(for: url)
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        let file = try #require(files.first)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 0)], ofItemAtPath: file.path)
        _ = try await service.data(for: url)
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given a full cache, when storing another image, then only the new image remains`() async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache(size: Self.image.count)
        let other = url.appending(component: "other")
        _ = try await service.data(for: url)
        _ = try await service.data(for: other)
        let hit = try await service.data(for: other)
        let miss = try await service.data(for: url)
        #expect(hit.wasCached)
        #expect(!miss.wasCached)
        #expect(loader.dataCallCount == 3)
    }

    @Test
    func `given an invalid directory, when writing fails, then downloaded bytes remain available`() async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        try Data().write(to: directory)
        let result = try await cache().data(for: url)
        #expect(result.data == Self.image)
        #expect(!result.wasCached)
        #expect(loader.dataCallCount == 1)
    }

    @Test
    func `given an HTTP error, when retrying, then neither response is cached`() async {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache(status: 404)
        for _ in 0..<2 {
            await #expect(throws: URLError(.badServerResponse)) {
                _ = try await service.data(for: url)
            }
        }
        #expect(loader.dataCallCount == 2)
    }

    @Test(arguments: ["private", "no-store", "no-cache", "public, max-age=0"])
    func `given restricted caching, when loading twice, then no response is persisted`(control: String) async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache(headers: ["Cache-Control": control])
        _ = try await service.data(for: url)
        _ = try await service.data(for: url)
        #expect(loader.dataCallCount == 2)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test
    func `given a cached image, when clearing the cache, then the next request downloads again`() async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache()
        _ = try await service.data(for: url)
        try await service.removeAll()
        _ = try await service.data(for: url)
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given invalid image bytes, when downloading, then the cache rejects them`() async {

        let service = cache()
        loader.dataHandler = { request in
            (Data([1]), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        await #expect(throws: URLError(.cannotDecodeContentData)) { try await service.data(for: url) }
        #expect(loader.dataCallCount == 1)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test
    func `given default settings, when requesting twice, then the cache never shares bytes between requests`() async throws {

        let container = DIContainer()
        let transport = loader
        transport.dataHandler = { request in
            (Self.image, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        container.imageDataLoader.register { transport }
        let service = container.imageCache()
        _ = try await service.data(for: url)
        _ = try await service.data(for: url)
        #expect(transport.dataCallCount == 2)
    }

    @Test
    func `given an empty directory, when storing a hundred images, then the cache scans the directory once`() async throws {

        let files = AppFileManagerMock()
        files.createDirectoryHandler = { _, _ in }
        files.contentsOfDirectoryHandler = { _, _ in [] }
        files.writeDataHandler = { _, _ in }
        loader.dataHandler = { request in
            (Self.image, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let service = DefaultImageCacheService(directory: directory, loader: loader, fileManager: files)
        for index in 0..<100 {
            _ = try await service.data(for: url.appending(component: String(index)))
        }
        #expect(files.contentsOfDirectoryCallCount == 1)
        #expect(files.writeDataCallCount == 100)
        #expect(files.resourceValuesCallCount == 0)
    }

    @Test
    func `given recent reads, when capacity is exceeded, then the least recently used images are evicted first`() async throws {

        defer { try? FileManager.default.removeItem(at: directory) }
        let service = cache(size: 5 * Self.image.count)
        let urls = (0..<6).map { url.appending(component: String($0)) }
        for item in urls.prefix(5) {
            _ = try await service.data(for: item)
        }
        _ = try await service.data(for: urls[0])
        _ = try await service.data(for: urls[5])
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        #expect(files.count == 4)
        #expect(try await service.data(for: urls[0]).wasCached)
        #expect(try await !service.data(for: urls[1]).wasCached)
        #expect(loader.dataCallCount == 7)
    }
}
