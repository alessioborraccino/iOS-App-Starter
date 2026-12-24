import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct ShimmerLineTests {
    @Test
    func `given loading text at two sizes, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension ShimmerLineTests {
    var sample: some View {
        VStack(alignment: .leading) {
            ShimmerLine(width: 200, font: .title)
            ShimmerLine(width: 120)
        }
    }
}
