import UI

@MainActor enum PokemonSearchConfigurator {
    static var context: PokemonSearchScreen.Context {
        let viewModel = PokemonSearchViewModel()
        let presenter = PokemonSearchPresenter(viewModel: viewModel)
        let interactor = DefaultPokemonSearchInteractor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
