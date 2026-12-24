import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct FilterBarTests {
    @Test
    func `given scrolling and adaptive filters, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension FilterBarTests {
    var sample: some View {
        VStack(spacing: 16) {
            FilterBar(filters: filters, selectedIDs: [])
            FilterBar(filters: Array(filters.prefix(4)), selectedIDs: ["a"], isAdaptive: true)
        }
    }

    var filters: [FilterOption] {
        [FilterOption(all: Text("All"), clearTitle: { Text(String($0)) }, action: {})]
            + (0..<8)
            .map { index in
                FilterOption(id: index == 0 ? "a" : String(index), title: Text("Option \(index)"), systemImage: "star", tint: .blue) {}
            }
    }
}
