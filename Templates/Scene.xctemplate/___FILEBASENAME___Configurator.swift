import Core
import UI

@MainActor package protocol ___VARIABLE_productName___Configuring {
    func makeScreen() -> ___VARIABLE_productName___Screen
}

extension DIContainer {
    package var configure___VARIABLE_productName___: MainActorDependency<any ___VARIABLE_productName___Configuring> {
        dependency { @MainActor in ___VARIABLE_productName___Configurator() }
    }
}

@MainActor struct ___VARIABLE_productName___Configurator: ___VARIABLE_productName___Configuring {
    func makeScreen() -> ___VARIABLE_productName___Screen {
        ___VARIABLE_productName___Screen()
    }

    static var context: ___VARIABLE_productName___Screen.Context {
        let viewModel = ___VARIABLE_productName___ViewModel()
        let presenter = ___VARIABLE_productName___Presenter(viewModel: viewModel)
        let interactor = ___VARIABLE_productName___Interactor(presenter: presenter)
        return ViewContext(viewModel: viewModel, interactor: interactor)
    }
}
