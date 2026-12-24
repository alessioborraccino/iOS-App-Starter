import SwiftUI
import Testing

@testable import ___VARIABLE_moduleName___

@MainActor @Suite struct ___VARIABLE_productName___ScreenTests {
    @Test
    func `given a compact width, when rendering with large text, then the content fits the available width`() {

        let host = UIHostingController(rootView: ___VARIABLE_productName___Screen().dynamicTypeSize(.accessibility3))
        let size = host.sizeThatFits(in: CGSize(width: 320, height: 900))
        #expect(size.height > 0)
        #expect(size.width <= 320)
    }
}
