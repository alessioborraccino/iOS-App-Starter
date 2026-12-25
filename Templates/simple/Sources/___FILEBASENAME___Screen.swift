import Core
import SwiftUI

package struct ___VARIABLE_productName___Screen: View {
    package var body: some View {
        Text("___VARIABLE_productName___")
            .font(.title)
            .padding()
    }
}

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

#Preview {
    ___VARIABLE_productName___Screen()
}
