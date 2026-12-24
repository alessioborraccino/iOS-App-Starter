import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct TypographyTests {
    @Test
    func `given system styles, when resolving fonts, then each matches its dynamic type style`() {

        for style in Typography.allCases {
            #expect(style.font == Font.system(style.textStyle))
        }
    }

    @Test
    func `given the system text styles, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
        assertAppearance(sample, usesAccessibilitySize: true)
    }
}

extension TypographyTests {
    var sample: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Typography.allCases, id: \.self) { style in
                Text(String(describing: style)).font(style.font)
            }
        }
    }
}
