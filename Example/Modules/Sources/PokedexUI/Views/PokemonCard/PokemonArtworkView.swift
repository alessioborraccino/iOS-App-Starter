import SwiftUI
import UI

package struct PokemonArtworkView: View {
    private let url: URL?
    private let fallback: URL?

    package init(url: URL?, fallback: URL?) {
        self.url = url
        self.fallback = fallback
    }

    package var body: some View {
        RemoteImageView(url: url, fallbackURL: fallback, placeholderInset: 10, imageModifier: .pokemonArtwork)
            .background {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .mask {
                        EllipticalGradient(
                            colors: [.black, .black.opacity(0.75), .clear],
                            startRadiusFraction: 0.16,
                            endRadiusFraction: 0.52
                        )
                    }
            }
    }

    fileprivate struct ArtworkStyle: ViewModifier {
        @Environment(\.colorScheme) private var scheme

        func body(content: Content) -> some View {
            let edge = Color.white.opacity(scheme == .dark ? 0.52 : 0.95)
            content
                .shadow(color: edge, radius: 0, x: 1.5)
                .shadow(color: edge, radius: 0, x: -1.5)
                .shadow(color: edge, radius: 0, y: 1.5)
                .shadow(color: edge, radius: 0, y: -1.5)
                .shadow(color: .black.opacity(0.14), radius: 4, y: 5)
        }
    }
}

private extension ViewModifier where Self == PokemonArtworkView.ArtworkStyle {
    static var pokemonArtwork: Self { Self() }
}
