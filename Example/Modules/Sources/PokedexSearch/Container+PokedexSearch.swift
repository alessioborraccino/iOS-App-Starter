import Core

extension DIContainer {
    package var pokedexSearchConfigurator: MainActorDependency<any PokedexSearchConfiguring> {
        dependency { @MainActor in PokemonSearchConfigurator() }
    }
}
