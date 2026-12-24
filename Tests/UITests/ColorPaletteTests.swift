import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct ColorPaletteTests {
    @Test
    func `given two palettes, when overriding one accent, then the other retains its default`() {

        var palette = ColorPalette()
        let original = palette.accent
        palette.accent = .clear
        #expect(palette.accent != original)
        #expect(ColorPalette().accent == original)
    }

    @Test
    func `given semantic colors, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension ColorPaletteTests {
    var swatches: [(String, Color)] {
        let palette = ColorPalette()
        return [
            ("Accent", palette.accent), ("Secondary accent", palette.secondaryAccent),
            ("Background", palette.background), ("Surface", palette.surface),
            ("Primary text", palette.primaryText), ("Secondary text", palette.secondaryText),
            ("Tertiary text", palette.tertiaryText), ("Border", palette.border),
            ("Separator", palette.separator), ("Success", palette.success),
            ("Warning", palette.warning), ("Error", palette.error), ("Disabled", palette.disabled),
        ]
    }

    var sample: some View {
        VStack(alignment: .leading) {
            ForEach(swatches, id: \.0) { name, color in
                HStack {
                    RoundedRectangle(cornerRadius: 4).fill(color).frame(width: 64, height: 20)
                    Text(name)
                }
            }
        }
    }
}
