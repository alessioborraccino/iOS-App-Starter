import SwiftUI
import Synchronization
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct ThemeModifierTests {
    @Test
    func `given a dark theme, when switching back to system, then the presentation releases its override`() {

        let scheme = Mutex<ColorScheme?>(nil)
        func content(_ theme: Theme) -> some View {

            Text("Title")
                .modifier(ThemeModifier(theme: theme))
                .onPreferenceChange(PreferredColorSchemeKey.self) { value in
                    scheme.withLock { $0 = value }
                }
        }

        let host = UIHostingController(rootView: content(.dark))
        mount(host)
        #expect(scheme.withLock { $0 } == .dark)
        host.rootView = content(.system)
        render(host)
        #expect(scheme.withLock { $0 } == nil)
    }
}
