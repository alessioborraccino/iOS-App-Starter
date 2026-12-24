import Foundation

public struct QueryRequestAdapter: RequestAdapter {
    private let queryItems: [URLQueryItem]

    public init(queryItems: [URLQueryItem]) {
        self.queryItems = queryItems
    }

    /// Use queryItems for repeated keys. A nil value produces a flag without an equals sign.
    public init(query: [String: String?]) {
        self.init(
            queryItems: query.sorted { $0.key < $1.key }.map { key, value in URLQueryItem(name: key, value: value) }
        )
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedRequest = urlRequest
        guard let url = adaptedRequest.url,
            var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else {
            throw HTTPRepositoryError.invalidURL
        }
        var additional = URLComponents()
        additional.queryItems = queryItems
        if let encoded = additional.percentEncodedQuery, !encoded.isEmpty {
            components.percentEncodedQuery = [components.percentEncodedQuery, encoded]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "&")
        }
        guard let updated = components.url else { throw HTTPRepositoryError.invalidURL }
        adaptedRequest.url = updated
        return adaptedRequest
    }
}

extension RequestAdapter where Self == QueryRequestAdapter {
    public static func queryItemsAdapter(items: [URLQueryItem]) -> RequestAdapter {
        QueryRequestAdapter(queryItems: items)
    }
}
