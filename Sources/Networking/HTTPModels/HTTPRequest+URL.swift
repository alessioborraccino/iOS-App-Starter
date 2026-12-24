import Foundation

extension HTTPRequest {
    public enum Query: QueryConvertible, ExpressibleByDictionaryLiteral {
        case items(values: [String: String])
        /// Names and values must already be percent-encoded. Order and repeated keys are preserved.
        case percentEncoded(items: [URLQueryItem])

        public var httpRequestQuery: Query { self }

        /// Dictionary literals contain decoded items. The last value wins for repeated keys.
        public init(dictionaryLiteral elements: (String, String)...) {
            self = .items(Dictionary(elements, uniquingKeysWith: { _, last in last }))
        }
    }

    public enum Path: PathConvertible, ExpressibleByStringInterpolation {
        case decoded(value: String)
        case percentEncoded(value: String)

        public var httpRequestPath: Path { self }

        /// String literals and interpolated strings are decoded paths.
        public init(stringLiteral value: String) {
            self = .decoded(value)
        }
    }
}

extension HTTPRequest {
    public protocol PathConvertible: Sendable {
        var httpRequestPath: Path { get }
    }

    public protocol QueryConvertible: Sendable {
        var httpRequestQuery: Query { get }
    }
}

extension String: HTTPRequest.PathConvertible {
    public var httpRequestPath: HTTPRequest.Path { .decoded(value: self) }
}

extension Dictionary: HTTPRequest.QueryConvertible where Key == String, Value == String {
    public var httpRequestQuery: HTTPRequest.Query { .items(values: self) }
}

extension HTTPRequest.PathConvertible where Self == HTTPRequest.Path {
    public static func decoded(_ value: String) -> Self { .decoded(value: value) }
    public static func percentEncoded(_ value: String) -> Self { .percentEncoded(value: value) }
}

extension HTTPRequest.QueryConvertible where Self == HTTPRequest.Query {
    public static func items(_ values: [String: String]) -> Self { .items(values: values) }
    public static func percentEncoded(_ items: [URLQueryItem]) -> Self { .percentEncoded(items: items) }
}

extension HTTPRequest {
    func urlRequest() throws -> URLRequest {
        guard !host.isEmpty else { throw HTTPRepositoryError.invalidURL }
        if let timeout, !timeout.isFinite || timeout <= 0 { throw HTTPRepositoryError.invalidRequest }
        var urlRequest = URLRequest(url: try baseURL())
        urlRequest.allHTTPHeaderFields = headers
        urlRequest.httpMethod = method.rawValue
        urlRequest.httpBody = body

        if let timeout {
            urlRequest.timeoutInterval = timeout
        }

        let adapted = try requestAdapters.reduce(urlRequest) { try $1.adapt($0) }
        guard let url = adapted.url, let host = url.host, !host.isEmpty,
            ["http", "https"].contains(url.scheme?.lowercased())
        else { throw HTTPRepositoryError.invalidURL }
        return adapted
    }

    private func baseURL() throws -> URL {
        var components = URLComponents()
        components.scheme = scheme.rawValue
        components.host = host
        components.port = port
        switch path {
            case .decoded(let value):
                guard value.isEmpty || value.hasPrefix("/") else { throw HTTPRepositoryError.invalidURL }
                components.path = value
            case .percentEncoded(let value):
                // Parse as a relative path so leading double slashes cannot become an authority.
                guard value.isEmpty || value.hasPrefix("/"),
                    let parsed = URLComponents(string: "." + value, encodingInvalidCharacters: false),
                    parsed.percentEncodedPath == "." + value
                else { throw HTTPRepositoryError.invalidURL }
                components.percentEncodedPath = value
        }
        switch query {
            case .items(let items):
                if !items.isEmpty {
                    components.queryItems = items.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
                }
            case .percentEncoded(let items):
                let encoded =
                    items.map { item in
                        item.name + (item.value.map { "=" + $0 } ?? "")
                    }
                    .joined(separator: "&")
                // Validate escapes and item boundaries before using Foundation's trapping setter.
                guard let parsed = URLComponents(string: "?" + encoded, encodingInvalidCharacters: false),
                    parsed.fragment == nil, parsed.percentEncodedQueryItems == items
                else { throw HTTPRepositoryError.invalidURL }
                components.percentEncodedQuery = encoded
        }
        guard let url = components.url, url.host != nil else { throw HTTPRepositoryError.invalidURL }
        return url
    }
}

extension HTTPRequest {
    /// Builds the URL after applying all request adapters.
    public func url() throws -> URL {
        guard let url = try urlRequest().url else {
            throw HTTPRepositoryError.invalidURL
        }
        return url
    }
}
