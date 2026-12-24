import Foundation

public struct AcceptEncodingRequestHeaderAdapter: RequestAdapter {
    private let encoding: String

    public init(encoding: String = "gzip;q=1.0, compress;q=0.5") {
        self.encoding = encoding
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedURLRequest = urlRequest
        adaptedURLRequest.setValue(encoding, forHTTPHeaderField: "Accept-Encoding")
        return adaptedURLRequest
    }
}

extension RequestAdapter where Self == AcceptEncodingRequestHeaderAdapter {
    public static var acceptEncodingRequestHeaderAdapter: RequestAdapter {
        AcceptEncodingRequestHeaderAdapter()
    }
}
