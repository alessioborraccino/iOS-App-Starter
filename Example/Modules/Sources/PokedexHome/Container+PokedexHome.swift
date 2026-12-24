import Core
import PokedexCore
import SwiftUI

extension DIContainer {
    @MainActor package static func pokemonHome(
        searchButtonTapped: @escaping () -> Void,
        pokemonSelected: @escaping (Pokemon.Summary) -> Void
    ) -> some View {
        PokemonHomeScreen(searchButtonTapped: searchButtonTapped, pokemonSelected: pokemonSelected)
    }
}
