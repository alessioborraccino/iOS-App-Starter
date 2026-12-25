import Core

extension DIContainer {
    package var pokedexDetailConfigurator: MainActorDependency<any PokedexDetailConfiguring> {
        dependency { @MainActor in PokemonDetailConfigurator() }
    }
}
