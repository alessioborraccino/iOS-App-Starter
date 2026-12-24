import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct FilterScrollViewTests {
    @Test(arguments: FilterScrollViewTests.states)
    func `given optional filters, when laying out results, then only visible filters reserve space`(_ isFiltered: Bool) {

        let position = Position()
        let bar = FilterBar(filters: isFiltered ? filters : [], selectedIDs: [], isAdaptive: true)
        let view = FilterScrollView(filterBar: bar, filterLabel: Text("Filter")) {
            Text("First result")
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .scrollView).minY
                } action: {
                    position.top = $0
                }
        }
        let host = UIHostingController(rootView: view)
        mount(host)
        render(host)
        #expect(isFiltered ? position.top >= 44 : position.top == 0)
    }
}

extension FilterScrollViewTests {
    nonisolated static let states = [false, true]

    final class Position {
        var top: CGFloat = -1
    }

    var filters: [FilterOption] {
        [FilterOption(id: "a", title: Text("A"), systemImage: "star", tint: .blue) {}]
    }
}
