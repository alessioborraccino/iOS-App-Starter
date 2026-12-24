import Core
import PokedexCore
import SwiftUI

extension DIContainer {
    @MainActor package static func pokemonSearch(pokemonSelected: @escaping (Pokemon.Summary) -> Void) -> some View {
        PokemonSearchScreen(pokemonSelected: pokemonSelected)
    }
}
