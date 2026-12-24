import UI

@MainActor enum ___VARIABLE_productName___Configurator {
    static var context: ___VARIABLE_productName___Screen.Context {
        let viewModel = ___VARIABLE_productName___ViewModel()
        let presenter = ___VARIABLE_productName___Presenter(viewModel: viewModel)
        let interactor = Default___VARIABLE_productName___Interactor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
