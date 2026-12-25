import UI

@MainActor enum AppConfigurator {
    // All windows share startup state, including a failed attempt.
    static let context: AppView.Context = {
        let viewModel = AppViewModel()
        let presenter = AppPresenter(viewModel: viewModel)
        let interactor = AppInteractor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }()
}
