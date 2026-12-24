import Foundation

public protocol FileCache<Element>: Sendable {
    associatedtype Element: Codable & Sendable
    func store(_ elements: [CacheEntry<Element>]) async throws
    func read() async throws -> [CacheEntry<Element>]
    func deleteIfExists() async throws
}

actor DefaultFileCache<Element: Codable & Sendable>: FileCache {
    private let fileManager: any AppFileManager
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()
    private let cacheDirectoryURL: URL
    private let cacheFileURL: URL

    init(
        directory: String?,
        fileName: String,
        baseDirectoryURL: URL,
        fileManager: any AppFileManager
    ) throws(FileCacheError) {
        guard baseDirectoryURL.isFileURL, fileName.isFileComponent,
            directory?.isFileComponent != false
        else {
            throw FileCacheError.invalidPath
        }
        let folder = directory.map { baseDirectoryURL.appending(component: $0) } ?? baseDirectoryURL
        self.fileManager = fileManager
        self.cacheDirectoryURL = folder
        self.cacheFileURL = folder.appending(component: fileName)
    }

    private func validatePath() throws {
        for url in [cacheDirectoryURL, cacheFileURL] {
            do {
                let values = try fileManager.resourceValues(at: url, forKeys: [.isSymbolicLinkKey, .isRegularFileKey])
                guard values.isSymbolicLink != true, url != cacheFileURL || values.isRegularFile == true else {
                    throw FileCacheError.invalidPath
                }
            } catch let error as NSError where error.isFileNotFound {
                continue
            }
        }
    }

    func store(_ elements: [CacheEntry<Element>]) throws {
        do {
            try validatePath()
            try fileManager.createDirectory(at: cacheDirectoryURL, withIntermediateDirectories: true)
            let data = try encoder.encode(elements)
            try fileManager.writeData(data, to: cacheFileURL)
        } catch {
            throw FileCacheError.couldNotStoreCache
        }
    }

    func read() throws -> [CacheEntry<Element>] {
        do {
            try validatePath()
            let data = try fileManager.readData(at: cacheFileURL)
            return try decoder.decode([CacheEntry<Element>].self, from: data)
        } catch {
            throw FileCacheError.couldNotReadCache
        }
    }

    func deleteIfExists() throws {
        do {
            try validatePath()
            try fileManager.removeFile(at: cacheFileURL)
        } catch let error as NSError {
            guard !error.isFileNotFound else {
                return
            }
            throw FileCacheError.couldNotDeleteCache
        }
    }
}

public enum FileCacheError: Error {
    case invalidPath
    case couldNotStoreCache
    case couldNotReadCache
    case couldNotDeleteCache
}

public struct CacheEntry<Element: Codable>: Codable, Identifiable {
    public let cachedElement: Element
    public let date: Date
    public private(set) var id: String = UUID().uuidString

    public init(cachedElement: Element, date: Date) {
        self.cachedElement = cachedElement
        self.date = date
    }
}

extension CacheEntry: Sendable where Element: Sendable {}

extension NSError {
    fileprivate var isFileNotFound: Bool {
        domain == NSCocoaErrorDomain && (code == NSFileNoSuchFileError || code == NSFileReadNoSuchFileError)
    }
}
