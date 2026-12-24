import Foundation
import Testing

@testable import Networking

@Suite struct MIMETypeTests {
    @Test
    func `given wire names, when parsing types, then unknown names are rejected`() {

        #expect(MIMEType(rawValue: "application") == .application)
        #expect(MIMEType(rawValue: "unknown") == nil)
    }
}
