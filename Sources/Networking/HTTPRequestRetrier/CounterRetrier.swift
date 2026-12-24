import Foundation

/// A reusable policy for transient failures. The count excludes the initial attempt.
public final class CounterRetrier: HTTPRequestRetrier {
    public let maxRetryCount: Int
    public let retryDelay: Duration

    public init(maxRetryCount: Int = 3, retryDelay: Duration = .seconds(1)) {
        self.maxRetryCount = max(0, maxRetryCount)
        self.retryDelay = retryDelay
    }

    public func should(
        _ urlDataLoader: URLDataLoader,
        retry request: HTTPRequest,
        with error: Error
    )
        -> HTTPRequestRetrierResult
    {
        guard maxRetryCount > 0, [.get, .head, .options, .put, .delete].contains(request.method) else {
            return .completed
        }
        if case HTTPRepositoryError.serverError(let code) = error {
            return [408, 500, 502, 503, 504].contains(code) ? .needsRetry : .completed
        }
        if let error = error as? URLError {
            return [.timedOut, .networkConnectionLost, .cannotConnectToHost].contains(error.code)
                ? .needsRetry : .completed
        }
        return .completed
    }

    public func processRetry(for urlDataLoader: URLDataLoader, request: HTTPRequest, with error: Error) async throws {}
}

extension HTTPRequestRetrier where Self == CounterRetrier {
    /// Retries transient failures on idempotent requests. The count excludes the initial attempt.
    public static func counterRetrier(maxRetryCount: Int = 3, retryDelay: Duration = .seconds(1)) -> CounterRetrier {
        CounterRetrier(maxRetryCount: maxRetryCount, retryDelay: retryDelay)
    }
}
