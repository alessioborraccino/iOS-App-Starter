import PokedexCore
import Testing

@testable import PokedexSearch

@Suite struct PokemonTypeFilterViewModelTests {
    @Test
    func `given unsorted types, when deriving options, then titles are alphabetical`() {

        let types = ["grass", "water", "fire"].map { Pokemon.ElementalType(slug: $0) }
        let filters = PokemonTypeFilterViewModel(types: types, locale: .init(identifier: "en"))
        #expect(filters.options.map(\.type.slug) == ["fire", "grass", "water"])
    }
}
