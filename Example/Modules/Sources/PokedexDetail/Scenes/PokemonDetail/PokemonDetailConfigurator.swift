import UI

@MainActor enum PokemonDetailConfigurator {
    static var context: PokemonDetailScreen.Context {
        let viewModel = PokemonDetailViewModel()
        let presenter = PokemonDetailPresenter(viewModel: viewModel)
        let interactor = PokemonDetailInteractor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
