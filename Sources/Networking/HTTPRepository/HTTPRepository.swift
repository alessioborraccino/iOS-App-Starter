import Foundation

/// @mocked
public protocol HTTPRepository: Sendable {
    func sendRequest<D: Decodable>(
        _ request: HTTPRequest,
        decoding type: D.Type,
        retrier: HTTPRequestRetrier?
    )
        async throws -> D
    func sendDataRequest(
        _ request: HTTPRequest,
        retrier: HTTPRequestRetrier?
    ) async throws -> (
        data: Data, response: HTTPURLResponse
    )
}

extension HTTPRepository {
    /// Runs the supplied decoder on the caller's actor after the transport completes.
    /// The closure can use actor-local state. For expensive work, prefer the standard
    /// decoding overload, which runs off the caller's actor.
    public nonisolated(nonsending) func sendRequest<Value>(
        _ request: HTTPRequest,
        retrier: HTTPRequestRetrier? = nil,
        decode: (Data) throws -> Value
    ) async throws -> Value {
        let (data, _) = try await sendDataRequest(request, retrier: retrier)
        try Task.checkCancellation()
        return try decode(data)
    }

    public func sendRequest<D: Decodable>(_ request: HTTPRequest, decoding type: D.Type = D.self) async throws -> D {
        try await sendRequest(request, decoding: type, retrier: nil)
    }

    public func sendRequest<D: Decodable>(_ request: HTTPRequest, retrier: HTTPRequestRetrier?) async throws -> D {
        try await sendRequest(request, decoding: D.self, retrier: retrier)
    }

    public func sendDataRequest(_ request: HTTPRequest) async throws -> (data: Data, response: HTTPURLResponse) {
        try await sendDataRequest(request, retrier: nil)
    }

    public func sendRequest(_ request: HTTPRequest, retrier: HTTPRequestRetrier? = nil) async throws {
        _ = try await sendDataRequest(request, retrier: retrier)
    }
}

final class DefaultHTTPRepository: HTTPRepository {
    private let loader: any URLDataLoader
    private let decoder: JSONDecoder

    init(
        loader: any URLDataLoader,
        decoder: JSONDecoder = .init()
    ) {
        self.loader = loader
        self.decoder = decoder
    }

    func sendRequest<D: Decodable>(
        _ request: HTTPRequest,
        decoding type: D.Type = D.self,
        retrier: HTTPRequestRetrier? = nil
    ) async throws -> D {
        let (data, _) = try await sendDataRequest(request, retrier: retrier)

        if D.self is String.Type {
            guard let stringResult = String(data: data, encoding: .utf8) as? D else {
                throw HTTPRepositoryError.couldNotDecodeString
            }
            return stringResult
        }

        do {
            return try decoder.decode(D.self, from: data)
        } catch {
            throw HTTPRepositoryError.couldNotDecodeData(error)
        }
    }

    /// Retries are opt-in. Custom policies may request up to three retries per operation.
    func sendDataRequest(
        _ request: HTTPRequest,
        retrier: HTTPRequestRetrier? = nil
    ) async throws -> (data: Data, response: HTTPURLResponse) {
        var current = request
        // Every operation owns its retry budget, even when callers share a policy.
        var remaining = (retrier as? CounterRetrier)?.maxRetryCount ?? 3
        while true {
            try Task.checkCancellation()
            let outgoing = try current.urlRequest()
            try Task.checkCancellation()
            let failure: Error
            do {
                let (data, response) = try await loader.data(for: outgoing)
                try Task.checkCancellation()
                guard let response = response as? HTTPURLResponse else { throw HTTPRepositoryError.invalidResponse }
                guard let error = response.error(with: data) else {
                    return (data, response)
                }
                failure = error
            } catch {
                try Task.checkCancellation()
                if error is CancellationError || (error as? URLError)?.code == .cancelled { throw error }
                failure = error
            }

            guard let retrier, remaining > 0,
                !(retrier is CounterRetrier) || outgoing.httpMethod == current.method.rawValue,
                retrier.should(loader, retry: current, with: failure) == .needsRetry
            else {
                throw failure
            }
            remaining -= 1
            let delay = retrier.retryDelay
            guard delay >= .zero else {
                throw HTTPRepositoryError.couldNotRetry
            }
            try await retrier.processRetry(for: loader, request: current, with: failure)
            try await Task.sleep(for: delay)
            current = try await retrier.updatedRequestForRetrial(current)
        }
    }
}

extension HTTPURLResponse {
    fileprivate func error(with data: Data? = nil) -> HTTPRepositoryError? {
        switch statusCode {
            case 200..<300: return nil
            case 400: return .httpBadRequest(errorData: data)
            case 401: return .httpNotAuthorized
            case 403: return .httpForbidden(errorData: data)
            case 404: return .httpNotFound(errorData: data)
            case 409: return .httpRequestConflict(errorData: data)
            default: return .serverError(code: statusCode)
        }
    }
}
