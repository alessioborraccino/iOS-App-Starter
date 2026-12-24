import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonCollectionGrid: View {
    @Environment(\.dynamicTypeSize) private var size
    let section: PokemonCollectionSection
    let pokemonSelected: (Pokemon.Summary) -> Void

    var body: some View {
        let columns = section.columns(for: size)
        LazyVGrid(columns: columns, spacing: Spacing.small) {
            ForEach(section.cards) { model in
                PokemonCard(
                    model: model,
                    tint: section.type.tint,
                    inset: 12,
                    cornerRadius: 20,
                    isWide: section.cards.count == 1 && !size.isAccessibilitySize,
                    onSelect: pokemonSelected
                )
            }
        }
    }
}
