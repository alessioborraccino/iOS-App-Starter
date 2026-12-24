import PokedexCore
import PokedexUI
import SwiftUI
import Testing

@MainActor @Suite struct PokemonCardTests {
    @Test
    func `given a summary, when building a card model, then the number and sprite use the same identifier`() {

        let pokemon = Pokemon.Summary(id: .init(rawValue: 25), slug: "pikachu")
        let model = PokemonCardModel(pokemon: pokemon)
        #expect(model.id == pokemon.id)
        #expect(model.number == "#0025")
        #expect(model.thumbnail?.lastPathComponent == "25.png")
    }

    @Test
    func `given a card, when rendering both layouts, then the compact layout stacks artwork above the name`() {

        let model = PokemonCardModel(pokemon: .init(id: .init(rawValue: 1), slug: "bulbasaur"))
        func height(isWide: Bool) -> CGFloat {

            let card = PokemonCard(model: model, tint: .green, inset: 14, cornerRadius: 26, isWide: isWide, onSelect: { _ in })
            return UIHostingController(rootView: card).sizeThatFits(in: CGSize(width: 240, height: 500)).height
        }

        #expect(height(isWide: false) > height(isWide: true))
    }

    @Test
    func `given known and new types, when resolving styles, then symbols and fallback colors stay consistent`() {

        #expect(Pokemon.ElementalType(slug: "grass").symbol == "leaf.fill")
        let type = Pokemon.ElementalType(slug: "future")
        #expect(type.symbol == "circle.hexagongrid.fill")
        #expect(type.tint == Pokemon.ElementalType(slug: "future").tint)
    }
}
