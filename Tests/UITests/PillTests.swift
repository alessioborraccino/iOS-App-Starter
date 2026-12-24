import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct PillTests {
    @Test
    func `given a plain pill, when using smaller control sizes, then each badge takes less space`() {

        let pill = Pill(Text("Water"))
        let regular = measuredSize(of: pill.controlSize(.regular))
        let small = measuredSize(of: pill.controlSize(.small))
        let mini = measuredSize(of: pill.controlSize(.mini))
        #expect(mini.width < small.width && small.width < regular.width)
        #expect(mini.height < small.height && small.height < regular.height)
    }

    @Test
    func `given plain and selected pills, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
        assertAppearance(sample, usesAccessibilitySize: true)
    }
}

extension PillTests {
    var sample: some View {
        VStack {
            Pill(Text("All"), isSelected: true)
            Pill(Text("Saved"), systemImage: "bookmark", tint: .blue)
            Pill(Text("Saved"), image: Image(systemName: "bookmark.fill"), tint: .blue, isSelected: true)
            Pill(Text("Benachrichtigungen"))
        }
    }
}
