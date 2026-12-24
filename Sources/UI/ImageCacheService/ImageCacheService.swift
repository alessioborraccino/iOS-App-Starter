import Foundation

/// @mocked
public protocol ImageCacheService: AnyObject, Sendable {
    func removeAll() async throws
    func data(for url: URL) async throws -> ImageCacheResult
}

public struct ImageCacheResult: Sendable {
    public let data: Data
    public let wasCached: Bool

    public init(data: Data, wasCached: Bool) {
        self.data = data
        self.wasCached = wasCached
    }
}

/// Only opt in for anonymous, publicly accessible images shared by all users.
public enum ImageCachePolicy: Sendable {
    case disabled
    case publicImages
}
