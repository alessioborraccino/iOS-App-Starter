import Core
import Foundation
import Networking

extension DIContainer {
    public var imageCachePolicy: Dependency<ImageCachePolicy> {
        dependency { .disabled }
    }

    public var imageDataLoader: Dependency<any URLDataLoader> {
        dependency(scope: .cached) {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.urlCache = nil
            configuration.httpCookieStorage = nil
            configuration.urlCredentialStorage = nil
            return URLSession(configuration: configuration)
        }
    }

    public var imageCache: Dependency<any ImageCacheService> {
        dependency(scope: .cached) {
            DefaultImageCacheService(
                configuration: .init(maximumSize: self.imageCachePolicy() == .publicImages ? 100 * 1024 * 1024 : 0),
                loader: self.imageDataLoader(),
                fileManager: self.fileManager()
            )
        }
    }
}
