import Foundation

public enum HTTPRequestRetrierResult: Sendable {
    case needsRetry
    case completed
}

/// @mocked
public protocol HTTPRequestRetrier: Sendable {
    var retryDelay: Duration { get }
    func should(
        _ urlDataLoader: URLDataLoader,
        retry request: HTTPRequest,
        with error: Error
    )
        -> HTTPRequestRetrierResult
    func processRetry(for urlDataLoader: URLDataLoader, request: HTTPRequest, with error: Error) async throws
    func updatedRequestForRetrial(_ request: HTTPRequest) async throws -> HTTPRequest
}

extension HTTPRequestRetrier {
    public var retryDelay: Duration { .seconds(1) }
    public func updatedRequestForRetrial(_ request: HTTPRequest) async throws -> HTTPRequest {
        request
    }
}
