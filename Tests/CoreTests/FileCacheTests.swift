import Core
import Foundation
import Testing

@Suite struct FileCacheTests {
    @Test
    func `given a file manager override, when storing entries, then the injected manager writes the cache file`() async throws {

        let container = DIContainer()
        let files = AppFileManagerMock()
        let root = URL.temporaryDirectory
        files.resourceValuesHandler = { _, _ in throw CocoaError(.fileNoSuchFile) }
        files.createDirectoryHandler = { _, _ in }
        files.writeDataHandler = { data, url in
            #expect(url == root.appending(component: "items"))
            let entries = try JSONDecoder().decode([CacheEntry<Int>].self, from: data)
            #expect(entries.map(\.cachedElement) == [42])
        }
        container.fileManager.register { files }
        let cache = try container.fileCache(for: Int.self)((nil, "items", root))

        try await cache.store([CacheEntry(cachedElement: 42, date: Date())])
        #expect(files.createDirectoryCallCount == 1)
        #expect(files.writeDataCallCount == 1)
    }

    @Test
    func `given a cache override, when resolving different element types, then only the matching type uses it until reset`() throws {

        let container = DIContainer()
        let integers = container.fileCache(for: Int.self)
        let parameters = (directory: "test", fileName: "values", baseDirectoryURL: URL.temporaryDirectory)
        integers.register { input throws(FileCacheError) in
            #expect(input == parameters)
            throw FileCacheError.invalidPath
        }

        #expect(throws: FileCacheError.invalidPath) { try container.fileCache(for: Int.self)(parameters) }
        _ = try container.fileCache(for: String.self)(parameters)
        integers.reset()
        _ = try integers(parameters)
    }

    @Test
    func `given two files, when one cache is deleted twice, then the sibling should remain`() async throws {

        let root = URL.temporaryDirectory.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = try DIContainer().fileCache(for: Int.self)((directory: nil, fileName: "values", baseDirectoryURL: root))
        try await cache.store([CacheEntry(cachedElement: 42, date: .now)])
        let entries = try await cache.read()
        #expect(entries.first?.cachedElement == 42)
        let sibling = root.appending(component: "other")
        try Data([1]).write(to: sibling)
        try await cache.deleteIfExists()
        try await cache.deleteIfExists()
        #expect(try Data(contentsOf: sibling) == Data([1]))
        #expect(!FileManager.default.fileExists(atPath: root.appending(component: "values").path))
    }

    @Test
    func `given a directory and a symbolic link, when used as cache paths, then unsafe operations should fail`()
        async throws
    {

        let root = URL.temporaryDirectory.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appending(component: "folder")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let cache = try DIContainer().fileCache(for: Int.self)((directory: nil, fileName: "folder", baseDirectoryURL: root))
        await #expect(throws: FileCacheError.self) { try await cache.deleteIfExists() }
        let link = root.appending(component: "link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
        let linked = try DIContainer().fileCache(for: Int.self)((directory: "link", fileName: "file", baseDirectoryURL: root))
        await #expect(throws: FileCacheError.self) { try await linked.store([]) }
        #expect(FileManager.default.fileExists(atPath: folder.path))
    }

    @Test
    func `given invalid file names, when creating a cache, then initialization should fail`() {

        for name in Self.invalidNames {
            #expect(throws: FileCacheError.self) { try DIContainer().fileCache(for: Int.self)((directory: nil, fileName: name, baseDirectoryURL: .cachesDirectory)) }
        }
    }

    @MainActor
    @Test
    func `given a stored resource, when another actor reads it, then its identity and value should match`() async throws {

        let directory = URL.temporaryDirectory.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = try DIContainer().fileCache(for: String.self)((directory: nil, fileName: "resources", baseDirectoryURL: directory))
        let entry = CacheEntry(cachedElement: "example", date: .now)
        try await cache.store([entry])
        let entries = try await CacheReader().read(cache)
        #expect(entries.first?.cachedElement == entry.cachedElement)
        #expect(entries.first?.id == entry.id)
    }

    @Test
    func `given a corrupt cache, when replacing unreadable contents, then the cache recovers`() async throws {

        let root = URL.temporaryDirectory.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = try DIContainer().fileCache(for: Int.self)((nil, "items", root))
        try await cache.store([])
        try Data([255]).write(to: root.appending(component: "items"))
        await #expect(throws: FileCacheError.couldNotReadCache) { try await cache.read() }
        try await cache.store([])
        #expect(try await cache.read().isEmpty)
    }
}

extension FileCacheTests {
    static let invalidNames = ["", ".", "..", "../file", "/file", "a\0b"]

    actor CacheReader {
        func read(_ cache: any FileCache<String>) async throws -> [CacheEntry<String>] {

            try await cache.read()
        }
    }
}
