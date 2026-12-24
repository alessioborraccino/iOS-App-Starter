import Foundation
import Security

/// @mocked
protocol KeychainSecurityClient: Sendable {
    func add(query: [CFString: Any]) -> OSStatus
    func update(query: [CFString: Any], attributes: [CFString: Any]) -> OSStatus
    func copyMatching(query: [CFString: Any]) -> (status: OSStatus, result: Any?)
    func delete(query: [CFString: Any]) -> OSStatus
}

struct SystemKeychainSecurityClient: KeychainSecurityClient {
    func update(query: [CFString: Any], attributes: [CFString: Any]) -> OSStatus {
        SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
    }

    func add(query: [CFString: Any]) -> OSStatus {
        SecItemAdd(query as CFDictionary, nil)
    }

    func copyMatching(query: [CFString: Any]) -> (status: OSStatus, result: Any?) {
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return (status: status, result: result)
    }

    func delete(query: [CFString: Any]) -> OSStatus {
        SecItemDelete(query as CFDictionary)
    }
}
