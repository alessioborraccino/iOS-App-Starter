import UI

@MainActor enum PokemonHomeConfigurator {
    static var context: PokemonHomeScreen.Context {
        let viewModel = PokemonHomeViewModel()
        let presenter = PokemonHomePresenter(viewModel: viewModel)
        let interactor = PokemonHomeInteractor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
