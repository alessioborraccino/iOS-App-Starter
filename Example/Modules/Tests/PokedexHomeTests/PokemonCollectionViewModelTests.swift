import PokedexCore
import Testing

@testable import PokedexHome

@MainActor @Suite struct PokemonCollectionViewModelTests {
    @Test
    func `given updated bookmarks, when rebuilding sections, then duplicate types and obsolete selection disappear`() throws {

        let saved = PokemonBookmark(id: .init(rawValue: 1), slug: "bulbasaur")
        let initial = PokemonCollectionViewModel(bookmarks: [saved.summary], types: [])
        #expect(initial.ids == [""])
        var selection = PokemonCollectionViewModel.Selection()
        selection.select("")
        selection[expanded: ""] = false

        saved.typeSlugs = ["grass", "grass", "poison"]
        let updated = PokemonCollectionViewModel(bookmarks: [saved.summary], types: [])
        selection.reconcile(with: updated.ids)
        #expect(selection.selectedIDs.isEmpty)
        #expect(selection.collapsedIDs.isEmpty)
        #expect(Set(updated.ids) == ["grass", "poison"])
        let sections = updated.visibleSections(for: ["grass"])
        #expect(sections.count == 1)
        let section = try #require(sections.first)
        #expect(section.cards.count == 1)
    }

    @Test
    func `given collapsed sections, when selecting a filter, then only its section expands`() {

        var selection = PokemonCollectionViewModel.Selection()
        selection[expanded: "grass"] = false
        selection[expanded: "fire"] = false
        selection.select("grass")
        selection.reconcile(with: ["fire", "grass"])
        #expect(selection.selectedIDs == ["grass"])
        #expect(selection.collapsedIDs == ["fire"])
    }

    @Test
    func `given multiple filters, when tapping all, then every section returns`() {

        let saved = PokemonBookmark(id: .init(rawValue: 1), slug: "bulbasaur")
        saved.typeSlugs = ["grass", "poison"]
        let other = PokemonBookmark(id: .init(rawValue: 4), slug: "charmander")
        other.typeSlugs = ["fire"]
        let model = PokemonCollectionViewModel(bookmarks: [saved.summary, other.summary], types: [])
        var selection = PokemonCollectionViewModel.Selection()
        selection.select("grass")
        selection.select("poison")
        let visibleSections = model.visibleSections(for: selection.selectedIDs)
        #expect(visibleSections.map(\.id) == model.ids.filter { $0 != "fire" })
        selection.select(nil)
        #expect(selection.selectedIDs.isEmpty)
        #expect(model.visibleSections(for: selection.selectedIDs).map(\.id) == model.ids)
    }

    @Test
    func `given multiple filters, when toggling and removing types, then only valid active filters remain`() {

        var selection = PokemonCollectionViewModel.Selection()
        selection.select("grass")
        selection.select("fire")
        selection.select("water")
        selection.select("grass")
        #expect(selection.selectedIDs == ["fire", "water"])
        selection.reconcile(with: ["grass", "water"])
        #expect(selection.selectedIDs == ["water"])
        selection.select("water")
        #expect(selection.selectedIDs.isEmpty)
    }
}
