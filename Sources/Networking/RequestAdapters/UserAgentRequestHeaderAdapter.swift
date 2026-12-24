import Foundation

public struct UserAgentRequestHeaderAdapter: RequestAdapter {
    private let userAgent: String

    public init(userAgent: String) {
        self.userAgent = userAgent
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedURLRequest = urlRequest
        adaptedURLRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        return adaptedURLRequest
    }
}

extension RequestAdapter where Self == UserAgentRequestHeaderAdapter {
    public static var userAgentHeaderAdapter: UserAgentRequestHeaderAdapter {
        UserAgentRequestHeaderAdapter(userAgent: UserAgent().asURLHeaderValue)
    }
}
