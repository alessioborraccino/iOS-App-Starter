import Foundation
import PokedexCore

package struct PokemonCardModel: Identifiable {
    package let pokemon: Pokemon.Summary
    package var id: Pokemon.Identifier { pokemon.id }
    package var isSaved: Bool
    package let number: String
    package let thumbnail: URL?
}

extension PokemonCardModel {
    package init(pokemon: Pokemon.Summary, isSaved: Bool = false) {
        let id = pokemon.id
        self.init(
            pokemon: pokemon,
            isSaved: isSaved,
            number: String(format: "#%04ld", id.rawValue),
            thumbnail: URL(string: "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/\(id.rawValue).png")
        )
    }
}
