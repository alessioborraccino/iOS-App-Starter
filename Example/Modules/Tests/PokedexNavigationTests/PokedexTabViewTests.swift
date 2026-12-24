import Core
import FactoryTesting
import PokedexCore
import SwiftData
import SwiftUI
import Testing
import UITesting

@testable import PokedexNavigation

@MainActor @Suite(.container) struct PokedexTabViewTests {
    private func renderTabs(_ tabs: PokedexTabView, width: CGFloat) throws -> Int {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        DIContainer.shared.pokemonDatabase.register { .success(database) }
        let service = PokemonServiceMock()
        service.metadataHandler = { _ in PokemonMetadata(types: [], statistics: []) }
        service.searchHandler = { _, _, _ in .init(next: nil, results: []) }
        service.pokemonHandler = { _ in throw URLError(.notConnectedToInternet) }
        DIContainer.shared.pokemonService.register { service }
        var libraryCount = 0
        let library = DIContainer.shared.pokemonLibrary()
        DIContainer.shared.pokemonLibrary.register {
            libraryCount += 1
            return library
        }
        let host = UIHostingController(rootView: tabs.modelContainer(database).frame(width: width, height: 768))
        mount(host)
        #expect(service.searchCallCount == 0)
        #expect(service.summariesCallCount == 0)
        return libraryCount
    }

    @Test
    func `given a new tab view, when rendering, then the home screen resolves its library without fetching data`() throws {

        #expect(try renderTabs(PokedexTabView(), width: 390) == 1)
    }

    @Test
    func `given a home selection, when rendering a wide layout, then both collection and detail resolve their libraries`() throws {

        let model = PokedexTabViewModel()
        model.selectHome(.init(id: .init(rawValue: 1), slug: "bulbasaur"))
        #expect(try renderTabs(PokedexTabView(model: model), width: 1024) == 2)
        #expect(model.homeSelection?.id.rawValue == 1)
    }

    @Test
    func `given independent detail selections, when home requests search, then only the search selection clears`() {

        let model = PokedexTabViewModel()
        #expect(model.selectedTab == .home)
        let home = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        model.selectHome(home)
        model.selectSearch(.init(id: .init(rawValue: 4), slug: "charmander"))
        model.selectedTab = .settings
        #expect(model.searchSelection?.id.rawValue == 4)
        model.selectedTab = .home
        model.searchButtonTapped()
        #expect(model.selectedTab == .search)
        #expect(model.homeSelection == home)
        #expect(model.searchSelection == nil)
    }
}
