import Darwin
import Foundation

/// @mocked
public protocol AppFileManager: AnyObject, Sendable {
    func cachesDirectory() -> URL
    func createDirectory(at url: URL, withIntermediateDirectories shouldCreateIntermediates: Bool) throws
    func contentsOfDirectory(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?) throws -> [URL]
    func resourceValues(at url: URL, forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues
    func setModificationDate(_ date: Date, at url: URL) throws
    func readData(at url: URL) throws -> Data
    func writeData(_ data: Data, to url: URL) throws
    /// Removes a single file without recursively deleting directories.
    func removeFile(at url: URL) throws
}

extension FileManager: AppFileManager {
    public func cachesDirectory() -> URL {
        urls(for: .cachesDirectory, in: .userDomainMask).first ?? URL.cachesDirectory
    }

    public func createDirectory(at url: URL, withIntermediateDirectories shouldCreateIntermediates: Bool) throws {
        try createDirectory(at: url, withIntermediateDirectories: shouldCreateIntermediates, attributes: nil)
    }

    public func contentsOfDirectory(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?) throws -> [URL] {
        try contentsOfDirectory(at: url, includingPropertiesForKeys: keys, options: [])
    }

    public func resourceValues(at url: URL, forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues {
        try url.resourceValues(forKeys: keys)
    }

    public func setModificationDate(_ date: Date, at url: URL) throws {
        try setAttributes([.modificationDate: date], ofItemAtPath: url.path)
    }

    public func readData(at url: URL) throws -> Data {
        try Data(contentsOf: url)
    }

    public func writeData(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
    }

    public func removeFile(at fileURL: URL) throws {
        // unlink cannot recursively remove a directory, even if the path changes after validation.
        guard fileURL.isFileURL else { throw CocoaError(.fileWriteInvalidFileName) }
        try fileURL.withUnsafeFileSystemRepresentation { path in
            guard let path else { throw CocoaError(.fileWriteInvalidFileName) }
            guard unlink(path) == 0 else {
                let code = errno
                if code == ENOENT { throw CocoaError(.fileNoSuchFile) }
                throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
            }
        }
    }
}
