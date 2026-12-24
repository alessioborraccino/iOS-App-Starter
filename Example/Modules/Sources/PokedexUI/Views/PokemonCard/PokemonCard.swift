import PokedexCore
import SwiftUI
import UI

package struct PokemonCard<Footer: View>: View {
    @Environment(\.splitSelection) private var selection
    @Environment(\.locale) private var locale
    private let tint: Color
    private let inset: CGFloat
    private let isWide: Bool
    private let model: PokemonCardModel
    private let cornerRadius: CGFloat
    private let onSelect: (Pokemon.Summary) -> Void
    private let footer: Footer

    package init(
        model: PokemonCardModel,
        tint: Color,
        inset: CGFloat,
        cornerRadius: CGFloat,
        isWide: Bool = false,
        onSelect: @escaping (Pokemon.Summary) -> Void,
        @ViewBuilder footer: () -> Footer = { EmptyView() }
    ) {
        self.model = model
        self.tint = tint
        self.inset = inset
        self.isWide = isWide
        self.cornerRadius = cornerRadius
        self.onSelect = onSelect
        self.footer = footer()
    }

    package var body: some View {
        let isSelected = selection.contains(model.id)
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        Button {
            onSelect(model.pokemon)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                content
                footer
            }
            .padding(inset)
            .background { PokedexBackgroundView(.card(tint: tint)) }
            .clipShape(shape)
            .accessibilityElement(children: .combine)
            .overlay {
                if isSelected {
                    shape.strokeBorder(ColorPalette().accent, lineWidth: 3)
                        .allowsHitTesting(false)
                }
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var content: some View {
        if isWide {
            HStack(spacing: Spacing.small) {
                details
                artworkView.frame(width: 128)
            }
            .padding(.leading, Spacing.small)
        } else {
            details
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            number
            if !isWide { artworkView }
            name
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var number: some View {
        Text(model.number)
            .font(.caption.monospaced().weight(.semibold))
            .foregroundStyle(.primary.opacity(0.7))
    }

    private var name: some View {
        Text(model.pokemon.title(preferences: [locale.identifier]))
            .font(.title3.bold())
            .minimumScaleFactor(0.8)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var artwork: URL? {
        URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/\(model.id.rawValue).png")
    }

    private var artworkView: some View {
        Color.clear
            .aspectRatio(1.15, contentMode: .fit)
            .frame(maxHeight: 160)
            .overlay {
                PokemonArtworkView(url: artwork, fallback: model.thumbnail)
            }
            .accessibilityHidden(true)
    }
}
