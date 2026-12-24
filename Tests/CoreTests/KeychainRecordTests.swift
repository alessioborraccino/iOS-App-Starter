import Foundation
import Testing

@testable import Core

@Suite struct KeychainRecordTests {
    @Test
    func `given partial fields, when comparing records, then absent fields differ from empty values`() {

        let record = KeychainRecord(comment: "note")
        #expect(record == KeychainRecord(comment: "note"))
        #expect(record != KeychainRecord(comment: "note", data: Data()))
        #expect(record.account == nil && record.description == nil)
    }
}
