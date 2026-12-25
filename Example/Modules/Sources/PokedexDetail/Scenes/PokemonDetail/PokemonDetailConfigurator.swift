import PokedexCore
import UI

@MainActor package protocol PokedexDetailConfiguring {
    func makeContext(for pokemon: Pokemon.Summary) -> PokemonDetailScreen.Context
    func makeScreen(_ context: PokemonDetailScreen.Context) -> PokemonDetailScreen
}

@MainActor struct PokemonDetailConfigurator: PokedexDetailConfiguring {
    func makeScreen(_ context: PokemonDetailScreen.Context) -> PokemonDetailScreen {
        PokemonDetailScreen(viewContext: context)
    }

    func makeContext(for pokemon: Pokemon.Summary) -> PokemonDetailScreen.Context {
        let viewModel = PokemonDetailViewModel(id: pokemon.id)
        let presenter = PokemonDetailPresenter(viewModel: viewModel)
        let interactor = PokemonDetailInteractor(pokemon: pokemon, presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
