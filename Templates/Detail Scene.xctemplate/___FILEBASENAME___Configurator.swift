import Core
import UI

@MainActor package protocol ___VARIABLE_productName___Configuring {
    func makeContext(for id: Int) -> ___VARIABLE_productName___Screen.Context
    func makeScreen(_ context: ___VARIABLE_productName___Screen.Context) -> ___VARIABLE_productName___Screen
}

extension DIContainer {
    package var configure___VARIABLE_productName___: MainActorDependency<any ___VARIABLE_productName___Configuring> {
        dependency { @MainActor in ___VARIABLE_productName___Configurator() }
    }
}

@MainActor struct ___VARIABLE_productName___Configurator: ___VARIABLE_productName___Configuring {
    func makeContext(for id: Int) -> ___VARIABLE_productName___Screen.Context {
        let viewModel = ___VARIABLE_productName___ViewModel(id: id)
        let presenter = ___VARIABLE_productName___Presenter(viewModel: viewModel)
        let interactor = ___VARIABLE_productName___Interactor(id: id, presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }

    func makeScreen(_ context: ___VARIABLE_productName___Screen.Context) -> ___VARIABLE_productName___Screen {
        ___VARIABLE_productName___Screen(viewContext: context)
    }
}
