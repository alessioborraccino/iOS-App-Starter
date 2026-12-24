import Foundation

/// @mocked
public protocol RequestAdapter: Sendable {
    func adapt(_ urlRequest: URLRequest) throws -> URLRequest
}
