import Core
import Networking
import SwiftData
import Synchronization
import Testing

@testable import PokedexCore

@Suite struct PokedexContainerTests {
    @Test
    func `given two containers, when resolving both services, then each uses its own cached service`() {

        let first = DIContainer()
        let second = DIContainer()
        let creations = Mutex(0)
        for container in [first, second] {
            container.httpRepository.register {
                creations.withLock { $0 += 1 }
                return HTTPRepositoryMock()
            }
        }

        _ = first.pokemonService()
        #expect(creations.withLock { $0 } == 1)
        _ = second.pokemonService()
        #expect(creations.withLock { $0 } == 2)
        first.pokemonService.resetCache()
        _ = first.pokemonService()
        #expect(creations.withLock { $0 } == 3)
        _ = first.pokemonService()
        #expect(creations.withLock { $0 } == 3)
        #expect(first.pokemonService() !== second.pokemonService())
    }

    @MainActor @Test
    func `given an in memory store, when resolving the database twice, then both calls share saved bookmarks`() throws {

        let container = DIContainer()
        #expect(!container.pokemonStoreConfiguration().isStoredInMemoryOnly)
        container.pokemonStoreConfiguration.register { ModelConfiguration(isStoredInMemoryOnly: true) }
        let first = try container.pokemonDatabase().get()
        first.mainContext.insert(PokemonBookmark(id: .init(rawValue: 1), slug: "bulbasaur"))
        try first.mainContext.save()
        let second = try container.pokemonDatabase().get()
        #expect(first === second)
        #expect(try second.mainContext.fetchCount(FetchDescriptor<PokemonBookmark>()) == 1)
    }
}
