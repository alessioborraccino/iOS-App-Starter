import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct CardTests {
    @Test
    func `given a constrained width, when laying out the card, then it fits the proposed bounds`() {

        let view = Card(inset: 10) { Color.blue.frame(width: 60, height: 40) }
        let size = measuredSize(of: view)
        #expect(size == CGSize(width: 80, height: 60))
    }

    @Test
    func `given default and tinted cards, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension CardTests {
    var sample: some View {
        VStack {
            Card { Text("Recent activity").frame(maxWidth: .infinity, alignment: .leading) }
            Card(tint: .blue) { Label("Saved", systemImage: "bookmark.fill") }
        }
    }
}
