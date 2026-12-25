import PokedexCore
import UI

@MainActor package protocol PokedexHomeConfiguring {
    func makeScreen(
        searchButtonTapped: @escaping () -> Void,
        pokemonSelected: @escaping (Pokemon.Summary) -> Void
    ) -> PokemonHomeScreen
}

@MainActor struct PokemonHomeConfigurator: PokedexHomeConfiguring {
    func makeScreen(
        searchButtonTapped: @escaping () -> Void,
        pokemonSelected: @escaping (Pokemon.Summary) -> Void
    ) -> PokemonHomeScreen {
        PokemonHomeScreen(searchButtonTapped: searchButtonTapped, pokemonSelected: pokemonSelected)
    }

    static var context: PokemonHomeScreen.Context {
        let viewModel = PokemonHomeViewModel()
        let presenter = PokemonHomePresenter(viewModel: viewModel)
        let interactor = PokemonHomeInteractor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
