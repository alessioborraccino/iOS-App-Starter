import PokedexCore
import Testing

@testable import PokedexSearch

@Suite struct PokemonSearchCriteriaTests {
    @Test
    func `given multiple filters, when toggling types, then newest comes first and repeated taps deselect`() {

        let grass = Pokemon.ElementalType(slug: "grass")
        let water = Pokemon.ElementalType(slug: "water")
        var criteria = PokemonSearchCriteria()
        criteria.toggle(grass)
        criteria.toggle(water)
        #expect(criteria.types == [water, grass])
        criteria.toggle(grass)
        #expect(criteria.types == [water])
    }

    @Test
    func `given a query and active types, when clearing filters, then only the query remains`() {

        var criteria = PokemonSearchCriteria(query: "pi", types: [.init(slug: "grass"), .init(slug: "water")])
        criteria.toggle(nil)
        #expect(criteria.types.isEmpty)
        #expect(criteria.query == "pi")
    }
}
