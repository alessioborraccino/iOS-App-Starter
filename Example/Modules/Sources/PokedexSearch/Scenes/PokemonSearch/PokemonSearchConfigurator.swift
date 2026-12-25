import PokedexCore
import UI

@MainActor package protocol PokedexSearchConfiguring {
    func makeScreen(pokemonSelected: @escaping (Pokemon.Summary) -> Void) -> PokemonSearchScreen
}

@MainActor struct PokemonSearchConfigurator: PokedexSearchConfiguring {
    func makeScreen(pokemonSelected: @escaping (Pokemon.Summary) -> Void) -> PokemonSearchScreen {
        PokemonSearchScreen(pokemonSelected: pokemonSelected)
    }

    static var context: PokemonSearchScreen.Context {
        let viewModel = PokemonSearchViewModel()
        let presenter = PokemonSearchPresenter(viewModel: viewModel)
        let interactor = DefaultPokemonSearchInteractor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
