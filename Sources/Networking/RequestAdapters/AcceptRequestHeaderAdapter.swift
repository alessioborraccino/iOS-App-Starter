import Foundation

public struct AcceptRequestHeaderAdapter: RequestAdapter {
    private let mimeType: MIMEType
    private let mimeSubtype: MIMEType.Subtype

    public init(type: MIMEType = .application, subType: MIMEType.Subtype = .json) {
        self.mimeType = type
        self.mimeSubtype = subType
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedURLRequest = urlRequest
        adaptedURLRequest.setValue("\(mimeType.rawValue)/\(mimeSubtype.rawValue)", forHTTPHeaderField: "Accept")
        return adaptedURLRequest
    }
}

extension RequestAdapter where Self == AcceptRequestHeaderAdapter {
    public static func acceptRequestHeader(type: MIMEType = .application, subType: MIMEType.Subtype = .json) -> RequestAdapter {
        AcceptRequestHeaderAdapter(type: type, subType: subType)
    }
}
