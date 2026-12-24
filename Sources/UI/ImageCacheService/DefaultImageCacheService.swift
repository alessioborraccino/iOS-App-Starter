import Core
import CryptoKit
import Foundation
import Networking
import UIKit

actor DefaultImageCacheService: ImageCacheService {
    struct Configuration: Sendable {
        let maximumSize: Int
        let retention: TimeInterval

        init(maximumSize: Int = 100 * 1024 * 1024, retention: TimeInterval = 7 * 24 * 60 * 60) {
            self.maximumSize = max(0, maximumSize)
            self.retention = max(0, retention)
        }
    }

    private let configuration: Configuration
    private let directory: URL
    private let loader: any URLDataLoader
    private let fileManager: any AppFileManager

    init(configuration: Configuration = .init(), directory: URL? = nil, loader: any URLDataLoader, fileManager: any AppFileManager) {
        self.fileManager = fileManager
        self.configuration = configuration
        self.directory = directory ?? fileManager.cachesDirectory().appending(component: "UIStarterImages")
        self.loader = loader
    }

    private struct Entry {
        let size: Int
        var lastAccess: Date
    }

    private var entries: [URL: Entry] = [:]
    private var totalSize = 0
    private var isIndexed = false
    private var generation = UUID()

    func removeAll() throws {
        generation = UUID()
        entries.removeAll()
        totalSize = 0
        isIndexed = false
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        for file in try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) {
            try fileManager.removeFile(at: file)
        }
    }

    func data(for url: URL) async throws -> ImageCacheResult {
        let key = SHA256.hash(data: Data(("v2:" + url.absoluteString).utf8)).map { String(format: "%02x", $0) }.joined()
        let file = directory.appendingPathComponent(key)
        let current = generation
        let isCachingEnabled = url.scheme == "https" && url.user == nil && url.password == nil && configuration.maximumSize > 0 && configuration.retention > 0
        if isCachingEnabled, let data = try? cachedData(at: file) {
            return ImageCacheResult(data: data, wasCached: true)
        }

        let (data, response) = try await loader.data(for: URLRequest(url: url))
        try Task.checkCancellation()
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        guard current == generation else { throw CancellationError() }
        guard UIImage(data: data) != nil else { throw URLError(.cannotDecodeContentData) }
        if isCachingEnabled, isIndexed, data.count <= configuration.maximumSize, let http = response as? HTTPURLResponse,
            http.statusCode == 200, http.url == url, Self.allowsStorage(http)
        {
            // Disk failures should not prevent displaying a downloaded image.
            try? store(data, at: file)
        }
        return ImageCacheResult(data: data, wasCached: false)
    }

    // Leave responses with server-defined freshness or varying representations to the origin.
    private static func allowsStorage(_ response: HTTPURLResponse) -> Bool {
        for header in ["Vary", "Set-Cookie", "Expires", "Pragma"] where response.value(forHTTPHeaderField: header) != nil {
            return false
        }
        guard let control = response.value(forHTTPHeaderField: "Cache-Control") else { return true }
        return control.trimmingCharacters(in: .whitespaces).lowercased() == "public"
    }

    private func cachedData(at file: URL) throws -> Data? {
        if !isIndexed { try indexDirectory() }
        guard entries[file] != nil else { return nil }

        // Expiration follows the write date, even when the image is read frequently.
        guard let values = try? fileManager.resourceValues(at: file, forKeys: [.contentModificationDateKey]),
            let date = values.contentModificationDate, Date().timeIntervalSince(date) <= configuration.retention,
            let data = try? fileManager.readData(at: file), UIImage(data: data) != nil
        else {
            remove(file)
            return nil
        }
        entries[file]?.lastAccess = Date()
        return data
    }

    private func indexDirectory() throws {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]
        let files: [URL]
        do {
            files = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))
        } catch CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile {
            // Create the directory only when a response is eligible for storage.
            isIndexed = true
            return
        }
        let now = Date()
        for file in files {
            guard let values = try? fileManager.resourceValues(at: file, forKeys: keys), values.isRegularFile == true,
                let date = values.contentModificationDate, let size = values.fileSize
            else { continue }
            entries[file] = Entry(size: size, lastAccess: date)
            totalSize += size
            if now.timeIntervalSince(date) > configuration.retention || size > configuration.maximumSize {
                remove(file)
            }
        }
        isIndexed = true
    }

    private func store(_ data: Data, at file: URL) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try fileManager.writeData(data, to: file)
        let previous = entries.updateValue(Entry(size: data.count, lastAccess: Date()), forKey: file)
        totalSize += data.count - (previous?.size ?? 0)
        guard totalSize > configuration.maximumSize else { return }

        // Leave headroom so the next insertion doesn't trigger another sort.
        let target = configuration.maximumSize - configuration.maximumSize / 5
        for (url, _) in entries.sorted(by: { $0.value.lastAccess < $1.value.lastAccess }) {
            if totalSize <= target { break }
            if url != file { remove(url) }
        }
    }

    private func remove(_ file: URL) {
        do {
            try fileManager.removeFile(at: file)
        } catch CocoaError.fileNoSuchFile {
            // The system can purge cached files at any time.
        } catch {
            return
        }
        totalSize -= entries.removeValue(forKey: file)?.size ?? 0
    }
}
