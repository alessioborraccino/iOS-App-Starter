import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct CollapsibleCardTests {
    @Test(arguments: CollapsibleCardTests.states)
    func `given a constrained width, when laying out the collapsible card, then it fits the proposed bounds`(_ isExpanded: Bool) {

        let view = CollapsibleCard(isExpanded: .constant(isExpanded), accessibilityValue: Text("State")) {
            Text("Title")
        } content: {
            Text("Content").frame(height: 100)
        }
        let size = measuredSize(of: view)
        #expect(size.width > 0 && size.width <= 320)
        #expect(isExpanded ? size.height > 150 : size.height < 100)
    }

    @Test
    func `given collapsed and expanded cards, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension CollapsibleCardTests {
    var sample: some View {
        VStack {
            ForEach(Self.states, id: \.self) { isExpanded in
                CollapsibleCard(isExpanded: .constant(isExpanded), accessibilityValue: Text("Details")) {
                    Text("Details")
                } content: {
                    Text("Additional information")
                }
            }
        }
    }

    nonisolated static let states = [false, true]
}
