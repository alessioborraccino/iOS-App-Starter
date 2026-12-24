import Foundation

public struct AuthorizationRequestHeaderAdapter: RequestAdapter {
    fileprivate enum Scheme: String {
        case basic = "Basic"
        case bearer = "Bearer"
    }

    fileprivate let authenticationType: Scheme
    fileprivate let credentialProvider: @Sendable () -> String?

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        guard let credential = credentialProvider(), !credential.isEmpty else { return urlRequest }
        var request = urlRequest
        request.setValue("\(authenticationType.rawValue) \(credential)", forHTTPHeaderField: "Authorization")
        return request
    }
}

extension RequestAdapter where Self == AuthorizationRequestHeaderAdapter {
    public static func basicAuthorizationRequestAdapter(
        credential: String,
        isBase64EncodingEnabled: Bool = true
    ) -> AuthorizationRequestHeaderAdapter {
        AuthorizationRequestHeaderAdapter(
            authenticationType: .basic,
            credentialProvider: { isBase64EncodingEnabled ? Data(credential.utf8).base64EncodedString() : credential }
        )
    }

    /// Captures the current value for all attempts. Use the provider overload for rotating credentials.
    public static func bearerAuthorizationRequestAdapter(token: String) -> AuthorizationRequestHeaderAdapter {
        bearerAuthorizationRequestAdapter(credentialProvider: { token })
    }

    public static func bearerAuthorizationRequestAdapter(
        credentialProvider: @escaping @Sendable () -> String?
    ) -> AuthorizationRequestHeaderAdapter {
        AuthorizationRequestHeaderAdapter(authenticationType: .bearer, credentialProvider: credentialProvider)
    }
}
