import Core
import Foundation

extension DIContainer {
    var settingsDefaults: MainActorDependency<UserDefaults> {
        dependency { @MainActor in .standard }
    }

    package var pokedexSettingsConfigurator: MainActorDependency<any PokedexSettingsConfiguring> {
        dependency { @MainActor in PokemonSettingsConfigurator() }
    }
}
