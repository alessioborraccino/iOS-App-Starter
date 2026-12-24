import Foundation

extension DIContainer {
    public var fileManager: Dependency<any AppFileManager> {
        dependency { FileManager.default }
    }

    public var notificationCenter: Dependency<any AppNotificationCenter> {
        dependency(scope: .cached) { NotificationCenter() }
    }

    public var keychainAccessibility: Dependency<KeychainAccessibility> {
        dependency { .whenUnlockedThisDeviceOnly }
    }

    public var keychain: Dependency<any KeychainService> {
        dependency { DefaultKeychainService(securityClient: SystemKeychainSecurityClient(), accessibility: self.keychainAccessibility()) }
    }

    /// Each resolution creates a cache. Retain one instance per file to serialize access.
    public func fileCache<Element: Codable & Sendable>(
        for _: Element.Type
    ) -> ThrowingParameterizedDependency<
        (directory: String?, fileName: String, baseDirectoryURL: URL),
        any FileCache<Element>, FileCacheError
    > {
        parameterizedDependency { parameters throws(FileCacheError) in
            try DefaultFileCache<Element>(
                directory: parameters.directory,
                fileName: parameters.fileName,
                baseDirectoryURL: parameters.baseDirectoryURL,
                fileManager: self.fileManager()
            )
        }
    }
}
