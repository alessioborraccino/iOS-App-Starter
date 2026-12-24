import Foundation
import Testing

@testable import Networking

@Suite struct MIMETypeSubtypeTests {
    @Test
    func `given wire names, when parsing subtypes, then malformed names are rejected`() {

        #expect(MIMEType.Subtype(rawValue: "event-stream") == .eventStream)
        #expect(MIMEType.Subtype(rawValue: "form-data") == .form)
        #expect(MIMEType.Subtype(rawValue: "unknown") == nil)
    }
}
