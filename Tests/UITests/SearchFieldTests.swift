import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct SearchFieldTests {
    @Test
    func `given a query, when clearing, then the parent binding becomes empty`() throws {

        var text = "search"
        let probe = Probe()
        let binding = Binding(get: { text }, set: { text = $0 })
        let view = SearchField(query: binding, prompt: Text("Find"), clearLabel: Text("Clear"))
            .buttonStyle(CaptureAction { probe.button = $0 })
        let host = UIHostingController(rootView: view)
        mount(host)
        defer { withExtendedLifetime(host) {} }
        try #require(probe.button).trigger()
        #expect(text.isEmpty)
    }

    @Test
    func `given an empty query, when entering text, then the clear action appears without changing field size`() {

        let probe = Probe()
        let empty = measuredSize(of: field("", probe: probe))
        #expect(probe.button == nil)
        let populated = measuredSize(of: field("Berlin", probe: probe))
        #expect(probe.button != nil)
        #expect(populated == empty)
        #expect(populated.height >= 48)
    }
}

extension SearchFieldTests {
    func field(_ query: String, probe: Probe) -> some View {

        SearchField(query: .constant(query), prompt: Text("Search places"), clearLabel: Text("Clear"))
            .buttonStyle(CaptureAction { probe.button = $0 })
    }

    @MainActor final class Probe {
        var button: PrimitiveButtonStyleConfiguration?
    }

    struct CaptureAction: PrimitiveButtonStyle {
        let capture: @MainActor (Configuration) -> Void

        func makeBody(configuration: Configuration) -> some View {

            capture(configuration)
            return configuration.label.padding(2)
        }
    }
}
