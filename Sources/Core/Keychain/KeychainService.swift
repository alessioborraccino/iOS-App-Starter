import Foundation
import Security

/// @mocked
public protocol KeychainService: Sendable {
    func record(for item: KeychainRecord.ItemID) throws -> KeychainRecord?
    func data(for item: KeychainRecord.ItemID) throws -> Data?
    func string(for item: KeychainRecord.ItemID, in field: KeychainRecord.Field) throws -> String?
    /// Updates supplied fields only. Nil fields preserve existing values.
    func set(_ record: KeychainRecord, for item: KeychainRecord.ItemID) throws
    func delete(_ item: KeychainRecord.ItemID) throws
}

extension KeychainService {
    public func setString(_ value: String, for item: KeychainRecord.ItemID, in field: KeychainRecord.Field) throws {
        let record: KeychainRecord =
            switch field {
                case .account:
                    .init(account: value)
                case .description:
                    .init(description: value)
                case .comment:
                    .init(comment: value)
            }

        try set(record, for: item)
    }
}

final class DefaultKeychainService {
    // Separate DI resolutions still write to the same process-wide Keychain.
    private static let mutationLock = NSLock()
    private let securityClient: KeychainSecurityClient

    private let accessibility: KeychainAccessibility

    init(securityClient: KeychainSecurityClient, accessibility: KeychainAccessibility = .whenUnlockedThisDeviceOnly) {
        self.accessibility = accessibility
        self.securityClient = securityClient
    }
}

extension DefaultKeychainService: KeychainService {
    func record(for item: KeychainRecord.ItemID) throws -> KeychainRecord? {
        let response = securityClient.copyMatching(query: attributesAndDataQuery(for: item))

        if response.status == errSecItemNotFound { return nil }
        guard response.status == noErr else { throw KeychainServiceError.status(response.status) }
        guard let values = response.result as? [CFString: Any] else {
            throw KeychainServiceError.invalidResponse
        }

        let account: String?
        switch item {
            case .genericPassword:
                account = (values[kSecAttrGeneric] as? Data).flatMap { String(data: $0, encoding: .utf8) }
            case .internetPassword(_, let name):
                account = name.isEmpty ? nil : name
        }
        return KeychainRecord(
            account: account,
            description: values[kSecAttrDescription] as? String,
            comment: values[kSecAttrComment] as? String,
            data: values[kSecValueData] as? Data
        )
    }

    func data(for item: KeychainRecord.ItemID) throws -> Data? {
        try record(for: item)?.data
    }

    func string(for item: KeychainRecord.ItemID, in field: KeychainRecord.Field) throws -> String? {
        switch field {
            case .account:
                return try record(for: item)?.account
            case .description:
                return try record(for: item)?.description
            case .comment:
                return try record(for: item)?.comment
        }
    }

    func set(_ record: KeychainRecord, for item: KeychainRecord.ItemID) throws {
        let query = baseQuery(for: item)
        var attributes: [CFString: Any] = [:]
        if let account = record.account {
            switch item {
                case .genericPassword:
                    attributes[kSecAttrGeneric] = Data(account.utf8)
                case .internetPassword(_, let name):
                    guard account == name else { throw KeychainServiceError.couldNotStoreValue }
                    attributes[kSecAttrAccount] = account
            }
        }
        attributes[kSecAttrDescription] = record.description
        attributes[kSecAttrComment] = record.comment
        attributes[kSecValueData] = record.data
        guard !attributes.isEmpty else { throw KeychainServiceError.couldNotStoreValue }

        attributes[kSecAttrAccessible] =
            switch accessibility {
                case .whenUnlockedThisDeviceOnly: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
                case .afterFirstUnlockThisDeviceOnly: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            }
        Self.mutationLock.lock()
        defer { Self.mutationLock.unlock() }

        var status = securityClient.update(query: query, attributes: attributes)
        if status == errSecItemNotFound {
            status = securityClient.add(query: query.merging(attributes) { _, value in value })
            // Another process sharing the access group can still insert the item.
            if status == errSecDuplicateItem {
                status = securityClient.update(query: query, attributes: attributes)
            }
        }

        guard status == noErr else {
            throw KeychainServiceError.status(status)
        }
    }

    func delete(_ item: KeychainRecord.ItemID) throws {
        let status = Self.mutationLock.withLock {
            securityClient.delete(query: baseQuery(for: item))
        }
        guard status == noErr || status == errSecItemNotFound else {
            throw KeychainServiceError.status(status)
        }
    }
}

extension DefaultKeychainService {
    private func baseQuery(for item: KeychainRecord.ItemID) -> [CFString: Any] {
        switch item {
            case .genericPassword(let key):
                return [
                    kSecClass: kSecClassGenericPassword,
                    kSecAttrService: (Bundle.main.bundleIdentifier ?? "Core") + ".genericPassword",
                    kSecAttrAccount: key,
                ]
            case .internetPassword(let server, let account):
                // A missing account must never match every account on the server.
                return [
                    kSecClass: kSecClassInternetPassword,
                    kSecAttrServer: server,
                    kSecAttrAccount: account,
                    kSecAttrPort: 0,
                    kSecAttrPath: "",
                    kSecAttrSecurityDomain: "",
                    kSecAttrProtocol: kSecAttrProtocolHTTPS,
                    kSecAttrAuthenticationType: kSecAttrAuthenticationTypeDefault,
                ]
        }
    }

    private func attributesAndDataQuery(for item: KeychainRecord.ItemID) -> [CFString: Any] {
        var query = baseQuery(for: item)
        query[kSecMatchLimit] = kSecMatchLimitOne
        query[kSecReturnAttributes] = true
        query[kSecReturnData] = true
        return query
    }
}
