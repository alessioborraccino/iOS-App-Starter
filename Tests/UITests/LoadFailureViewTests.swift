import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct LoadFailureViewTests {
    @Test
    func `given a failed request, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension LoadFailureViewTests {
    var sample: some View {
        LoadFailureView("Could not load results", retryTitle: "Try again") {}
            .frame(height: 320)
    }
}
