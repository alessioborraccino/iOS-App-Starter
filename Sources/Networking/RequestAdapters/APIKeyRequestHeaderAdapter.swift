import Foundation

public struct APIKeyRequestHeaderAdapter: RequestAdapter {
    private static let headerField = "x-api-key"
    private let credentialProvider: @Sendable () -> String?

    init(credentialProvider: @escaping @Sendable () -> String?) {
        self.credentialProvider = credentialProvider
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedURLRequest = urlRequest
        guard let apiKey = credentialProvider(), !apiKey.isEmpty else { return adaptedURLRequest }
        adaptedURLRequest.setValue(apiKey, forHTTPHeaderField: Self.headerField)
        return adaptedURLRequest
    }
}

extension RequestAdapter where Self == APIKeyRequestHeaderAdapter {
    /// Captures the current value for all attempts. Use the provider overload for rotating credentials.
    public static func apiKeyRequestHeaderAdapter(key: String) -> APIKeyRequestHeaderAdapter {
        apiKeyRequestHeaderAdapter(credentialProvider: { key })
    }

    public static func apiKeyRequestHeaderAdapter(
        credentialProvider: @escaping @Sendable () -> String?
    ) -> APIKeyRequestHeaderAdapter {
        APIKeyRequestHeaderAdapter(credentialProvider: credentialProvider)
    }
}
