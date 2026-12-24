import Core
import Foundation
import SwiftUI

extension DIContainer {
    var settingsDefaults: MainActorDependency<UserDefaults> {
        dependency { @MainActor in .standard }
    }

    @MainActor package static var pokemonSettings: some View {
        PokemonSettingsScreen().defaultAppStorage(shared.settingsDefaults())
    }
}
