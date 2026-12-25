import Core
import FactoryTesting
import PokedexCore
import PokedexDetail
import SwiftData
import SwiftUI
import Testing

@MainActor @Suite(.container) struct PokemonDetailScreenTests {
    @Test
    func `given an empty database, when rendering the detail screen, then it lays out without updating storage`() throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        DIContainer.shared.pokemonDatabase.register { database }
        let service = PokemonServiceMock()
        service.metadataHandler = { _ in PokemonMetadata(types: [], statistics: []) }
        service.searchHandler = { _, _, _ in .init(next: nil, results: []) }
        service.pokemonHandler = { _ in throw URLError(.notConnectedToInternet) }
        DIContainer.shared.pokemonService.register { service }
        let configurator = DIContainer.shared.pokedexDetailConfigurator()
        let context = configurator.makeContext(for: .init(id: .init(rawValue: 1), slug: "bulbasaur"))
        let screen = configurator.makeScreen(context)
            .modelContainer(database)
        let host = UIHostingController(rootView: screen)
        let size = host.sizeThatFits(in: CGSize(width: 390, height: 844))
        #expect(size.width > 0)
        #expect(size.height > 0)
        #expect(!database.mainContext.hasChanges)
    }
}
