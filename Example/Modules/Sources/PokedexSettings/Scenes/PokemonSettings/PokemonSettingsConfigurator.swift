@MainActor package protocol PokedexSettingsConfiguring {
    func makeScreen() -> PokemonSettingsScreen
}

@MainActor struct PokemonSettingsConfigurator: PokedexSettingsConfiguring {
    func makeScreen() -> PokemonSettingsScreen {
        PokemonSettingsScreen()
    }
}
