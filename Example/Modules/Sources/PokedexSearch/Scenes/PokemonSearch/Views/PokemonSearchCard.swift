import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonSearchCard: View {
    @Environment(\.locale) private var locale
    let model: PokemonCardModel
    let availableTypes: [Pokemon.ElementalType]
    let pokemonSelected: (Pokemon.Summary) -> Void

    var body: some View {
        let types = model.pokemon.displayTypes.map { type in availableTypes.first { $0 == type } ?? type }
        PokemonCard(
            model: model,
            tint: types.first?.tint ?? ColorPalette().accent,
            inset: 14,
            cornerRadius: 26,
            onSelect: pokemonSelected
        ) {
            if !types.isEmpty {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 5) { badges(types) }.fixedSize()
                    VStack(alignment: .leading, spacing: 4) { badges(types) }
                }
            }
        }
    }

    private func badges(_ types: [Pokemon.ElementalType]) -> some View {
        ForEach(types, id: \.self) { type in
            Pill(Text(type.title(preferences: [locale.identifier])))
                .controlSize(.mini)
        }
    }
}
