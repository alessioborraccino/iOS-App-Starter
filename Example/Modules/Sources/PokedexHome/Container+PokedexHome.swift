import Core

extension DIContainer {
    package var pokedexHomeConfigurator: MainActorDependency<any PokedexHomeConfiguring> {
        dependency { @MainActor in PokemonHomeConfigurator() }
    }
}
