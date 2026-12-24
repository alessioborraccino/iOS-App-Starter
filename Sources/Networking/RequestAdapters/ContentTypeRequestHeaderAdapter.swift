import Foundation

public struct ContentTypeRequestHeaderAdapter: RequestAdapter {
    private let mimeType: MIMEType
    private let mimeSubtype: MIMEType.Subtype

    public init(mimeType: MIMEType, mimeSubtype: MIMEType.Subtype) {
        self.mimeType = mimeType
        self.mimeSubtype = mimeSubtype
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedURLRequest = urlRequest
        adaptedURLRequest.setValue("\(mimeType.rawValue)/\(mimeSubtype.rawValue)", forHTTPHeaderField: "Content-Type")
        return adaptedURLRequest
    }
}

extension RequestAdapter where Self == ContentTypeRequestHeaderAdapter {
    public static func contentTypeHeader(type: MIMEType = .application, subType: MIMEType.Subtype = .json) -> RequestAdapter {
        ContentTypeRequestHeaderAdapter(mimeType: type, mimeSubtype: subType)
    }
}
