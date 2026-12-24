import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct ShimmerPlaceholderTests {
    @Test
    func `given a loading surface, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension ShimmerPlaceholderTests {
    var sample: some View {
        ShimmerPlaceholder().frame(width: 240, height: 64)
    }
}
