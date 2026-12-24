import Foundation

public struct HTTPRequest: Sendable {
    public enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
        case delete = "DELETE"
        case patch = "PATCH"
        case options = "OPTIONS"
        case head = "HEAD"
        case put = "PUT"
        case trace = "TRACE"
        case connect = "CONNECT"
    }

    public enum Scheme: String, Sendable {
        case http
        case https
    }

    public enum BodyEncoding: Sendable {
        case json
        case form
    }

    public let path: Path
    public private(set) var port: Int?
    public let method: Method
    public let scheme: Scheme
    public let host: String
    public let query: Query
    public let headers: [String: String]
    public let requestAdapters: [RequestAdapter]
    public let body: Data?
    public let timeout: TimeInterval?

    public init(
        method: Method,
        scheme: Scheme = .https,
        host: String,
        path: any PathConvertible,
        query: any QueryConvertible = [:],
        headers: [String: String] = [:],
        requestAdapters: [RequestAdapter] = [],
        body: Data? = nil,
        timeout: TimeInterval? = nil
    ) {
        self.method = method
        self.scheme = scheme
        self.host = host
        self.path = path.httpRequestPath
        self.query = query.httpRequestQuery
        self.headers = headers
        self.requestAdapters = requestAdapters
        self.body = body
        self.timeout = timeout
    }

    public init(
        method: Method,
        scheme: Scheme = .https,
        host: String,
        path: any PathConvertible,
        query: any QueryConvertible = [:],
        headers: [String: String] = [:],
        requestAdapters: [RequestAdapter] = [],
        body: [String: Any],
        bodyEncoding: BodyEncoding = .json,
        timeout: TimeInterval? = nil
    ) throws {
        var headers = headers
        let data = try bodyEncoding.encode(body)
        if data != nil, !headers.keys.contains(where: { $0.lowercased() == "content-type" }) {
            headers["Content-Type"] = bodyEncoding.contentType
        }
        self.init(
            method: method,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headers: headers,
            requestAdapters: requestAdapters,
            body: data,
            timeout: timeout
        )
    }

    public init(urlRequest: URLRequest, adapters: [RequestAdapter] = []) throws {
        guard let url = urlRequest.url,
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let method = urlRequest.httpMethod.flatMap({ Method(rawValue: $0) }),
            let scheme = components.scheme.flatMap({ Scheme(rawValue: $0) }),
            let host = components.host, !host.isEmpty, urlRequest.httpBodyStream == nil
        else {
            throw HTTPRepositoryError.invalidRequest
        }

        path = .percentEncoded(components.percentEncodedPath)
        query = components.percentEncodedQueryItems.map(Query.percentEncoded(items:)) ?? .items([:])
        port = components.port
        self.method = method
        self.scheme = scheme
        self.host = host
        self.headers = urlRequest.allHTTPHeaderFields ?? [:]
        self.requestAdapters = adapters
        self.body = urlRequest.httpBody
        self.timeout = urlRequest.timeoutInterval
    }
}

extension HTTPRequest {
    public static func `get`(
        host: String,
        path: any PathConvertible,
        query: any QueryConvertible = [:],
        headers: [String: String] = [:],
        requestAdapters: [RequestAdapter] = [],
        timeout: TimeInterval? = nil
    ) -> HTTPRequest {
        HTTPRequest(
            method: .get,
            host: host,
            path: path,
            query: query,
            headers: headers,
            requestAdapters: requestAdapters,
            timeout: timeout
        )
    }

    public static func post(
        host: String,
        path: any PathConvertible,
        body: [String: Any] = [:],
        bodyEncoding: BodyEncoding = .json,
        headers: [String: String] = [:],
        requestAdapters: [RequestAdapter] = [],
        timeout: TimeInterval? = nil
    ) throws -> HTTPRequest {
        try HTTPRequest(
            method: .post,
            host: host,
            path: path,
            headers: headers,
            requestAdapters: requestAdapters,
            body: body,
            bodyEncoding: bodyEncoding,
            timeout: timeout
        )
    }
}

extension HTTPRequest {
    public func updatedWith(
        method: Method? = nil,
        scheme: Scheme? = nil,
        host: String? = nil,
        path: (any PathConvertible)? = nil,
        query: (any QueryConvertible)? = nil,
        headers: [String: String]? = nil,
        requestAdapters: [RequestAdapter]? = nil,
        body: Data? = nil
    ) -> HTTPRequest {
        var result = HTTPRequest(
            method: method ?? self.method,
            scheme: scheme ?? self.scheme,
            host: host ?? self.host,
            path: path ?? self.path,
            query: query ?? self.query,
            headers: headers ?? self.headers,
            requestAdapters: requestAdapters ?? self.requestAdapters,
            body: body ?? self.body,
            timeout: timeout
        )

        if host == nil { result.port = port }
        return result
    }
}
