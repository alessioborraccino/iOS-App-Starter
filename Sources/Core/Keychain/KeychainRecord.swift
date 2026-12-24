import Foundation

public struct KeychainRecord: Equatable, Sendable {
    public enum ItemID: Hashable, Sendable {
        case genericPassword(key: String)
        case internetPassword(server: String, account: String = "")
    }

    public enum Field: Sendable {
        case account
        case description
        case comment
    }

    public let account: String?
    public let description: String?
    public let comment: String?
    public let data: Data?

    public init(
        account: String? = nil,
        description: String? = nil,
        comment: String? = nil,
        data: Data? = nil
    ) {
        self.account = account
        self.description = description
        self.comment = comment
        self.data = data
    }
}

public enum KeychainServiceError: Error, Equatable, Sendable {
    case couldNotStoreValue
    case status(Int32)
    case invalidResponse
}

public enum KeychainAccessibility: Sendable {
    case whenUnlockedThisDeviceOnly
    case afterFirstUnlockThisDeviceOnly
}
