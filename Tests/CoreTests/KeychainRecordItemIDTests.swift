import Foundation
import Testing

@testable import Core

@Suite struct KeychainRecordItemIDTests {
    @Test
    func `given an omitted account, when identifying a password, then it matches only the empty account`() {

        let anonymous = KeychainRecord.ItemID.internetPassword(server: "example.org")
        let named = KeychainRecord.ItemID.internetPassword(server: "example.org", account: "user")
        #expect(anonymous == .internetPassword(server: "example.org", account: ""))
        #expect(anonymous != named)
    }
}
