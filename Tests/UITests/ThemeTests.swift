import SwiftUI
import Testing

@testable import UI

@MainActor @Suite struct ThemeTests {
    @Test
    func `given a theme, when resolving its scheme, then system follows the environment and explicit choices win`() {

        #expect(Theme.system.scheme == nil)
        #expect(Theme.light.scheme == .light)
        #expect(Theme.dark.scheme == .dark)
        #expect(Theme(rawValue: "unknown") == nil)
    }
}
