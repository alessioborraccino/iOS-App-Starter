import Foundation

public enum HTTPRepositoryError: Error, CustomDebugStringConvertible, CustomStringConvertible {
    public var description: String { debugDescription }

    case invalidResponse
    case invalidRequest
    case invalidURL
    case invalidJsonBody(Error)
    case serverError(code: Int)
    case couldNotDecodeData(Error)
    case couldNotDecodeString
    case couldNotRetry
    case httpNotFound(errorData: Data? = nil)
    case httpNotAuthorized
    case httpForbidden(errorData: Data? = nil)
    case httpBadRequest(errorData: Data? = nil)
    case httpRequestConflict(errorData: Data? = nil)
}

extension HTTPRepositoryError {
    public var debugDescription: String {
        switch self {
            case .invalidResponse:
                "Invalid HTTP response"
            case .invalidRequest:
                "Request is invalid"
            case .invalidURL:
                "URL is invalid"
            case .invalidJsonBody:
                "Request body has invalid JSON"
            case .serverError(let code):
                "Server error, code: \(code)"
            case .couldNotDecodeData:
                "Could not decode data response"
            case .couldNotDecodeString:
                "Could not decode string response"
            case .couldNotRetry:
                "Could not retry"
            case .httpNotFound:
                "HTTP not found"
            case .httpNotAuthorized:
                "HTTP not authorized"
            case .httpForbidden:
                "HTTP forbidden"
            case .httpBadRequest:
                "HTTP bad request"
            case .httpRequestConflict:
                "HTTP request conflict"
        }
    }
}
