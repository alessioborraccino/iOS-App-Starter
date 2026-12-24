import Foundation
import Security
import Synchronization
import Testing

@testable import Core

@Suite struct KeychainServiceTests {
    @Test
    func `given multiple services, when writing and deleting concurrently, then no mutation interrupts an insertion`() async throws {

        let client = KeychainSecurityClientMock()
        let pending = Mutex<String?>(nil)
        client.updateHandler = { _, attributes in
            pending.withLock { value in
                #expect(value == nil)
                value = attributes[kSecAttrComment] as? String
            }
            return errSecItemNotFound
        }
        client.addHandler = { attributes in
            pending.withLock { value in
                #expect(value == attributes[kSecAttrComment] as? String)
                value = nil
            }
            return noErr
        }
        client.deleteHandler = { _ in
            #expect(pending.withLock { $0 } == nil)
            return noErr
        }

        let item = KeychainRecord.ItemID.genericPassword(key: "shared")
        try await withThrowingTaskGroup(of: Void.self) { group in
            for index in 0..<16 {
                group.addTask {
                    let service = DefaultKeychainService(securityClient: client)
                    try service.setString(String(index), for: item, in: .comment)
                    try service.delete(item)
                }
            }
            try await group.waitForAll()
        }
        #expect(client.updateCallCount == 16)
        #expect(client.addCallCount == 16)
        #expect(client.deleteCallCount == 16)
    }

    @Test
    func `given a concurrent insertion, when adding returns duplicate, then the update retries once`() throws {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client)
        client.updateHandler = { query, attributes in
            #expect(query[kSecAttrAccount] as? String == "key")
            #expect(attributes[kSecAttrComment] as? String == "new")
            return errSecItemNotFound
        }
        client.addHandler = { [weak client] _ in
            client?.updateHandler = { query, attributes in
                #expect(query[kSecAttrAccount] as? String == "key")
                #expect(attributes[kSecAttrComment] as? String == "new")
                return noErr
            }
            return errSecDuplicateItem
        }
        try service.setString("new", for: .genericPassword(key: "key"), in: .comment)
        #expect(client.updateCallCount == 2)
        #expect(client.addCallCount == 1)
    }

    @Test
    func `given a reentrant handler, when it clears itself and calls delete, then both calls should be counted`() throws {

        let mock = KeychainServiceMock()
        mock.deleteHandler = { [weak mock] item in
            mock?.deleteHandler = nil
            try mock?.delete(item)
        }
        try mock.delete(.genericPassword(key: "example"))
        #expect(mock.deleteCallCount == 2)
    }

    @Test
    func `given an existing record, when a comment update fails, then the original data should be preserved`()
        throws
    {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client)
        let item = KeychainRecord.ItemID.genericPassword(key: "key")
        let original = KeychainRecord(account: "example", data: Data([1]))
        client.updateHandler = { _, _ in errSecItemNotFound }
        client.addHandler = { query in
            #expect(query[kSecAttrGeneric] as? Data == Data("example".utf8))
            #expect(query[kSecValueData] as? Data == original.data)
            return noErr
        }
        client.copyMatchingHandler = { _ in
            (noErr, [kSecAttrGeneric: Data("example".utf8), kSecValueData: Data([1])])
        }
        try service.set(original, for: item)
        #expect(try service.record(for: item) == original)

        client.updateHandler = { _, attributes in
            #expect(attributes[kSecAttrComment] as? String == "new")
            #expect(attributes[kSecValueData] == nil)
            return errSecInteractionNotAllowed
        }
        client.deleteHandler = { _ in noErr }
        #expect(throws: KeychainServiceError.self) {
            try service.setString("new", for: item, in: .comment)
        }
        #expect(client.updateCallCount == 2)
        #expect(client.addCallCount == 1)
        #expect(client.deleteCallCount == 0)
    }

    @Test
    func `given a named account, when deleting anonymously, then only the empty account should match`()
        throws
    {

        let client = KeychainSecurityClientMock()
        client.updateHandler = { _, _ in errSecItemNotFound }
        client.addHandler = { query in
            #expect(query[kSecAttrAccount] as? String == "test")
            return noErr
        }
        client.deleteHandler = { query in
            #expect(query[kSecAttrAccount] as? String == "")
            return noErr
        }
        let service = DefaultKeychainService(securityClient: client)
        let item = KeychainRecord.ItemID.internetPassword(server: "example.org", account: "test")
        try service.set(.init(data: Data([1])), for: item)
        try service.delete(.internetPassword(server: "example.org"))
        #expect(client.addCallCount == 1)
        #expect(client.deleteCallCount == 1)
    }

    @Test
    func `given a generic password, when reading fields, then missing and stored values are distinguished`() throws {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client)
        let item = KeychainRecord.ItemID.genericPassword(key: "key")
        client.copyMatchingHandler = { _ in (errSecItemNotFound, nil) }
        #expect(try service.data(for: item) == nil)
        client.copyMatchingHandler = { _ in
            (noErr, [kSecAttrGeneric: Data("user".utf8), kSecAttrDescription: "label", kSecAttrComment: "note", kSecValueData: Data([1])])
        }
        #expect(try service.data(for: item) == Data([1]))
        #expect(try service.string(for: item, in: .account) == "user")
        #expect(try service.string(for: item, in: .comment) == "note")
        #expect(try service.string(for: item, in: .description) == "label")
        #expect(client.copyMatchingCallCount == 5)
        client.updateHandler = { _, attributes in
            #expect(attributes.count == 2)
            #expect(attributes[kSecAttrAccessible] as? String == kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
            return noErr
        }
        try service.setString("user", for: item, in: .account)
        try service.setString("label", for: item, in: .description)
        try service.setString("note", for: item, in: .comment)
        #expect(client.updateCallCount == 3)
        #expect(client.addCallCount == 0)
    }

    @Test
    func `given a named internet account, when insertion fails, then the account remains part of subsequent queries`() throws {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client)
        let item = KeychainRecord.ItemID.internetPassword(server: "example.org", account: "user")
        client.updateHandler = { _, _ in errSecItemNotFound }
        client.addHandler = { attributes in
            #expect(attributes[kSecAttrAccount] as? String == "user")
            return errSecDuplicateItem
        }
        #expect(throws: KeychainServiceError.status(errSecItemNotFound)) {
            try service.setString("user", for: item, in: .account)
        }
        client.copyMatchingHandler = { query in
            #expect(query[kSecAttrAccount] as? String == "user")
            return (noErr, [kSecAttrComment: "existing"])
        }
        #expect(try service.record(for: item) == KeychainRecord(account: "user", comment: "existing"))
        #expect(client.updateCallCount == 2)
        #expect(client.addCallCount == 1)
        #expect(client.copyMatchingCallCount == 1)
    }

    @Test
    func `given a single field, when writing a string, then only that field is populated`() throws {

        for (field, expected) in cases {
            let service = KeychainServiceMock()
            service.setHandler = { record, _ in #expect(record == expected) }
            try service.setString("value", for: .genericPassword(key: "key"), in: field)
            #expect(service.setCallCount == 1)
        }
    }

    @Test
    func `given invalid changes, when saving, then validation fails before writing`() throws {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client)
        let item = KeychainRecord.ItemID.internetPassword(server: "example.org", account: "user")
        #expect(throws: KeychainServiceError.couldNotStoreValue) { try service.set(.init(), for: item) }
        #expect(throws: KeychainServiceError.couldNotStoreValue) { try service.setString("other", for: item, in: .account) }
        #expect(client.updateCallCount == 0)
        #expect(client.addCallCount == 0)
    }
    @Test
    func `given a locked keychain, when reading or deleting, then both operations report the status`() throws {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client)
        let item = KeychainRecord.ItemID.genericPassword(key: "key")
        client.copyMatchingHandler = { _ in (errSecInteractionNotAllowed, nil) }
        client.deleteHandler = { _ in errSecInteractionNotAllowed }
        #expect(throws: KeychainServiceError.status(errSecInteractionNotAllowed)) { try service.data(for: item) }
        #expect(throws: KeychainServiceError.status(errSecInteractionNotAllowed)) { try service.delete(item) }
        client.deleteHandler = { _ in errSecItemNotFound }
        try service.delete(item)
        #expect(client.deleteCallCount == 2)
        #expect(client.copyMatchingCallCount == 1)
    }

    @Test
    func `given a background service, when inserting, then access requires the first unlock on this device`() throws {

        let client = KeychainSecurityClientMock()
        let service = DefaultKeychainService(securityClient: client, accessibility: .afterFirstUnlockThisDeviceOnly)
        client.updateHandler = { _, _ in errSecItemNotFound }
        client.addHandler = { query in
            #expect(query[kSecAttrAccessible] as? String == kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
            return noErr
        }
        try service.set(.init(data: Data([1])), for: .genericPassword(key: "key"))
        #expect(client.addCallCount == 1)
    }
}

extension KeychainServiceTests {
    fileprivate var cases: [(KeychainRecord.Field, KeychainRecord)] {
        [(.account, .init(account: "value")), (.comment, .init(comment: "value")), (.description, .init(description: "value"))]
    }
}
