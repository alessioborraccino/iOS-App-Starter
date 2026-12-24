import Foundation

public struct AcceptLanguageRequestHeaderAdapter: RequestAdapter {
    private let language: String

    public init(language: String) {
        self.language = language
    }

    public func adapt(_ urlRequest: URLRequest) throws -> URLRequest {
        var adaptedURLRequest = urlRequest
        adaptedURLRequest.setValue(language, forHTTPHeaderField: "Accept-Language")
        return adaptedURLRequest
    }
}

extension RequestAdapter where Self == AcceptLanguageRequestHeaderAdapter {
    public static var acceptLanguageHeaderAdapter: RequestAdapter {
        AcceptLanguageRequestHeaderAdapter(
            language: Locale.preferredLanguages.first ?? Locale.current.identifier(.bcp47)
        )
    }

    public static var acceptLanguageWithQualityHeaderAdapter: RequestAdapter {
        let acceptLanguage = Locale.preferredLanguages.prefix(6).enumerated()
            .map { index, languageCode in
                let quality = 1.0 - (Double(index) * 0.1)
                return "\(languageCode);q=\(quality)"
            }
            .joined(separator: ", ")

        return AcceptLanguageRequestHeaderAdapter(language: acceptLanguage)
    }
}
