package struct PokemonMetadata: Sendable {
    package let types: [Pokemon.ElementalType]
    package let statistics: [PokemonLocalizedName]

    package init(types: [Pokemon.ElementalType], statistics: [PokemonLocalizedName]) {
        self.types = types
        self.statistics = statistics
    }
}
