import Core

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
}
