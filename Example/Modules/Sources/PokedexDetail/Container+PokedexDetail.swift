import Core
import PokedexCore
import SwiftUI

extension DIContainer {
    @MainActor package static func pokemonDetail(_ pokemon: Pokemon.Summary) -> some View {
        PokemonDetailScreen(pokemon: pokemon)
            .id(pokemon.id)
    }
}
