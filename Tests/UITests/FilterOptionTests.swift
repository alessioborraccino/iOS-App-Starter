import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct FilterOptionTests {
    @Test
    func `given a narrow proposal, when measuring a filter pill, then the label keeps its single line width`() {

        let option = FilterOption(id: "poison", title: Text("Poison"), systemImage: "drop", tint: .purple) {}
        let label = Pill(filter: option, selectedIDs: []).dynamicTypeSize(.large)
        let ideal = measuredSize(of: label.fixedSize())
        let host = UIHostingController(rootView: label)
        mount(host)
        let narrow = host.sizeThatFits(in: CGSize(width: 75, height: 200))
        #expect(narrow.height == ideal.height)
        #expect(narrow.width == ideal.width)
    }

    @Test
    func `given option and reset filters, when activated, then each dispatches its own action`() {

        var selection: String?
        let option = FilterOption(id: "a", title: Text("A"), systemImage: "star", tint: .blue) { selection = "a" }
        let reset = FilterOption(all: Text("All"), clearTitle: { Text(String($0)) }, action: { selection = nil })
        option.action()
        #expect(selection == option.id)
        reset.action()
        #expect(reset.id == nil)
        #expect(selection == nil)
    }
}
