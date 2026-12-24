import Foundation
import Testing

@testable import Networking

@Suite struct HTTPRequestMethodTests {
    @Test
    func `given wire methods, when parsing, then only supported uppercase names resolve`() {

        for method in methods {
            #expect(HTTPRequest.Method(rawValue: method.rawValue) == method)
            #expect(HTTPRequest.Method(rawValue: method.rawValue.lowercased()) == nil)
        }
    }
}

extension HTTPRequestMethodTests {
    fileprivate var methods: [HTTPRequest.Method] { [.get, .post, .put, .delete, .patch, .options, .head, .trace, .connect] }
}
