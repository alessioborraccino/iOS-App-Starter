import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonCollectionSection: Identifiable {
    let type: Pokemon.ElementalType
    let cards: [PokemonCardModel]
    let title: String
    var id: String { type.slug }

    init(type: Pokemon.ElementalType, cards: [PokemonCardModel], locale: Locale) {
        self.type = type
        self.cards = cards
        var resource = LocalizedStringResource.unclassified
        resource.locale = locale
        title = type.slug.isEmpty ? String(localized: resource) : type.title(preferences: [locale.identifier])
    }

    func columns(for size: DynamicTypeSize) -> [GridItem] {
        if cards.count == 1 || size >= .xxLarge { return [GridItem(.flexible())] }
        return [GridItem(.adaptive(minimum: 140), spacing: Spacing.small)]
    }
}
