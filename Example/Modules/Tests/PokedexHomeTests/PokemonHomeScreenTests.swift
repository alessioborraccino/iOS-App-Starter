import Core
import FactoryTesting
import PokedexCore
import PokedexHome
import SwiftData
import SwiftUI
import Testing

@MainActor @Suite(.container) struct PokemonHomeScreenTests {
    @Test
    func `given an empty database, when rendering the home screen, then it lays out without updating storage`() throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        DIContainer.shared.pokemonDatabase.register { database }
        let service = PokemonServiceMock()
        service.metadataHandler = { _ in PokemonMetadata(types: [], statistics: []) }
        service.searchHandler = { _, _, _ in .init(next: nil, results: []) }
        service.pokemonHandler = { _ in throw URLError(.notConnectedToInternet) }
        DIContainer.shared.pokemonService.register { service }
        let screen = DIContainer.shared.pokedexHomeConfigurator().makeScreen(searchButtonTapped: {}, pokemonSelected: { _ in })
            .modelContainer(database)
        let host = UIHostingController(rootView: screen)
        let size = host.sizeThatFits(in: CGSize(width: 390, height: 844))
        #expect(size.width > 0)
        #expect(size.height > 0)
        #expect(!database.mainContext.hasChanges)
    }
}
