import SwiftUI
import UI

package struct PokedexBackgroundView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    package enum Style {
        case screen
        case card(tint: Color, watermarkDiameter: CGFloat? = 88)
    }

    private let style: Style

    package init(_ style: Style) {
        self.style = style
    }

    package var body: some View {
        switch style {
            case .screen:
                screen
            case .card(let tint, let diameter):
                card(tint: tint)
                    .overlay(alignment: .topTrailing) {
                        if let diameter {
                            watermark(diameter: diameter)
                        }
                    }
        }
    }

    private var screen: some View {
        let base = ColorPalette().background
        let strength = contrast == .increased ? 0.06 : (scheme == .dark ? 0.13 : 0.16)
        return MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.5], [0.58, 0.43], [1, 0.5],
                [0, 1], [0.5, 1], [1, 1],
            ],
            colors: [
                base.mix(with: .mint, by: strength), base.mix(with: .cyan, by: strength), base.mix(with: .indigo, by: strength),
                base, base, base.mix(with: .blue, by: strength * 0.45),
                base.mix(with: .indigo, by: strength), base.mix(with: .blue, by: strength * 0.5), base.mix(with: .mint, by: strength),
            ]
        )
        .ignoresSafeArea()
    }

    private func card(tint: Color) -> some View {
        let isDark = scheme == .dark
        return ColorPalette().surface
            .overlay {
                LinearGradient(
                    colors: [tint.opacity(isDark ? 0.28 : 0.12), tint.opacity(isDark ? 0.13 : 0.26)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
    }

    private func watermark(diameter: CGFloat) -> some View {
        let stroke = diameter * 0.055
        return ZStack {
            Circle().strokeBorder(lineWidth: stroke)
            HStack(spacing: 0) {
                Rectangle().frame(height: stroke)
                Circle()
                    .strokeBorder(lineWidth: stroke)
                    .frame(width: diameter * 0.32, height: diameter * 0.32)
                Rectangle().frame(height: stroke)
            }
        }
        .compositingGroup()
        .frame(width: diameter, height: diameter)
        .foregroundStyle(.white)
        .opacity(scheme == .dark ? 0.10 : 0.35)
        .offset(x: -8, y: 10)
        .accessibilityHidden(true)
    }
}

extension View {
    package var pokedexBackground: some View {
        background { PokedexBackgroundView(.screen) }
    }
}
