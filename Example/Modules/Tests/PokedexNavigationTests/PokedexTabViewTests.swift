import Core
import FactoryTesting
import Observation
import PokedexCore
import SwiftUI
import Testing
import UITesting

@testable import PokedexNavigation

@MainActor @Suite(.container) struct PokedexTabViewTests {
    private func renderTabs(width: CGFloat, model: PokedexTabViewModel, selection: Pokemon.Summary? = nil) throws {

        let service = PokemonServiceMock()
        service.metadataHandler = { _ in PokemonMetadata(types: [], statistics: []) }
        service.searchHandler = { _, _, _ in .init(next: nil, results: []) }
        service.pokemonHandler = { _ in throw URLError(.notConnectedToInternet) }
        DIContainer.shared.pokemonService.register { service }
        let library = PokemonLibraryMock()
        library.bookmarksHandler = { .untilFinished { .finish } }
        library.isSavedHandler = { _ in .untilFinished { .finish } }
        DIContainer.shared.pokemonLibrary.register { library }
        if let selection { model.selectHome(selection) }
        let original = model.homeSelection
        let tabs = PokedexTabView(model: model)
        let host = UIHostingController(rootView: tabs.environment(\.verticalSizeClass, .regular))
        host.safeAreaRegions = []
        host.view.frame = CGRect(x: 0, y: 0, width: width, height: 768)
        render(host)
        if let original {
            let current = try #require(model.homeSelection)
            #expect(current.viewModel === original.viewModel)
            #expect(current.interactor === original.interactor)
        }
        #expect(service.pokemonCallCount == 0)
        #expect(service.searchCallCount == 0)
        #expect(service.summariesCallCount == 0)
    }

    @Test
    func `given a new tab view, when rendering, then home opens without fetching data`() throws {

        let model = PokedexTabViewModel()
        try renderTabs(width: 390, model: model)
        #expect(model.selectedTab == .home)
        #expect(model.homeSelection == nil)
    }

    @Test
    func `given a home selection, when rendering a wide layout, then the existing detail context is retained`() throws {

        let model = PokedexTabViewModel()
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        try renderTabs(width: 1024, model: model, selection: pokemon)
        #expect(model.homeSelection?.id == pokemon.id)
    }

    @Test
    func `given independent detail selections, when home requests search, then only the search selection clears`() {

        let model = PokedexTabViewModel()
        #expect(model.selectedTab == .home)
        let home = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        model.selectHome(home)
        let homeModel = model.homeSelection?.viewModel
        model.selectSearch(.init(id: .init(rawValue: 4), slug: "charmander"))
        model.selectedTab = .settings
        #expect(model.searchSelection?.id.rawValue == 4)
        model.selectedTab = .home
        model.searchButtonTapped()
        #expect(model.selectedTab == .search)
        #expect(model.homeSelection?.id == home.id)
        #expect(model.homeSelection?.viewModel === homeModel)
        #expect(model.searchSelection == nil)
    }
}
