import Foundation

extension HTTPRequest.BodyEncoding {
    var contentType: String {
        switch self {
            case .json: "application/json"
            case .form: "application/x-www-form-urlencoded"
        }
    }

    func encode(_ body: [String: Any]) throws -> Data? {
        guard !body.isEmpty else { return nil }

        switch self {
            case .json:
                guard JSONSerialization.isValidJSONObject(body) else {
                    throw HTTPRepositoryError.invalidJsonBody(CocoaError(.propertyListWriteInvalid))
                }
                do {
                    return try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
                } catch {
                    throw HTTPRepositoryError.invalidJsonBody(error)
                }
            case .form:
                let pairs = try body.sorted { $0.key < $1.key }
                    .map { key, value in
                        guard value is String || value is NSNumber else { throw HTTPRepositoryError.invalidRequest }
                        return "\(Self.formComponent(key))=\(Self.formComponent(String(describing: value)))"
                    }
                return Data(pairs.joined(separator: "&").utf8)
        }
    }

    private static func formComponent(_ value: String) -> String {
        value.utf8
            .map { byte in
                switch byte {
                    case 65...90, 97...122, 48...57, 42, 45, 46, 95: String(UnicodeScalar(byte))
                    case 32: "+"
                    default: String(format: "%%%02X", byte)
                }
            }
            .joined()
    }
}
