import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct LanguageModifierTests {
    @Test
    func `given an inherited locale, when the language override changes, then descendants receive the resolved locale`() {

        var identifier = ""
        let probe = LocaleProbe { identifier = $0 }
        let host = UIHostingController(rootView: probe.modifier(LanguageModifier(locale: nil)).environment(\.locale, Locale(identifier: "de")))
        mount(host)
        #expect(identifier == "de")
        host.rootView = probe.modifier(LanguageModifier(locale: Locale(identifier: "it"))).environment(\.locale, Locale(identifier: "de"))
        render(host)
        #expect(identifier == "it")
    }
}

extension LanguageModifierTests {
    struct LocaleProbe: View {
        @Environment(\.locale) var locale
        let report: (String) -> Void

        var body: some View {
            report(locale.identifier)
            return Text(locale.identifier)
        }
    }
}
