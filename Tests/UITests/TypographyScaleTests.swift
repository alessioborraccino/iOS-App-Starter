import SwiftUI
import Testing

@testable import UI

@MainActor @Suite struct TypographyScaleTests {
    @Test
    func `given a partial override, when resolving styles, then missing styles retain system fonts`() {

        var scale = Typography.Scale(overrides: [.body: .caption])
        #expect(scale[.body] == .caption)
        #expect(scale[.headline] == .headline)
        scale.overrides.removeAll()
        #expect(scale[.body] == .body)
    }
}
