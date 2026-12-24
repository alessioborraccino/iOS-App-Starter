import Core
import Foundation
import Testing

@testable import PokedexCore

@Suite struct PokemonServiceTests {
    private var configuredRepository: PokemonRepositoryMock {

        let repository = PokemonRepositoryMock()
        repository.typesHandler = { [.init(slug: "fairy"), .init(slug: "psychic")] }
        repository.membersHandler = { type in
            type.slug == "fire" ? [] : [.init(id: .init(rawValue: 122), slug: "mr-mime")]
        }
        repository.pokemonHandler = { id in
            let payload = """
                {"id":\(id.rawValue),"name":"\(id.rawValue == 10168 ? "mr-mime-galar" : "mr-mime")","height":13,"weight":545,"stats":[],"sprites":{},
                "types":[{"type":{"name":"psychic"}},{"type":{"name":"fairy"}}]}
                """
            return try JSONDecoder().decode(Pokemon.self, from: Data(payload.utf8))
        }
        repository.statisticsHandler = { [PokemonLocalizedName(slug: "special-attack")] }
        return repository
    }

    @Test
    func `given concurrent metadata requests, when loading types and statistics, then each resource loads once`() async throws {

        let repository = configuredRepository
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 100>())
        try await withThrowingTaskGroup(of: PokemonMetadata.self) { group in
            for _ in 0..<8 {
                group.addTask { try await service.metadata(shouldIncludeStatistics: true) }
            }
            for try await metadata in group {
                #expect(metadata.types.map(\.slug) == ["fairy", "psychic"])
                #expect(metadata.statistics.map(\.slug) == ["special-attack"])
            }
        }
        #expect(repository.statisticsCallCount == 1)
        #expect(repository.typesCallCount == 1)
        #expect(repository.membersCallCount == 0)
    }

    @Test
    func `given unavailable details, when browsing, then summaries retain their identifiers and localized names`() async throws {

        let repository = PokemonRepositoryMock()
        repository.pokemonHandler = { _ in throw URLError(.notConnectedToInternet) }
        repository.pageHandler = { offset, size in
            #expect(offset == 0)
            #expect(size == 20)
            return Pokemon.SearchPage(next: 20, results: [.init(id: .init(rawValue: 1), slug: "bulbasaur")])
        }
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 100>())
        let page = try await service.search("", types: [], offset: 0)
        #expect(repository.pageCallCount == 1)
        #expect(page.next == 20)
        let summary = try #require(page.results.first)
        #expect(summary.id.rawValue == 1)
        #expect(summary.title(preferences: ["de"]) == "Bisasam")
        #expect(summary.displayTypes.isEmpty)
        #expect(repository.pokemonCallCount == 1)
    }

    @Test
    func `given multiple selected types, when searching, then either slot matches and dual matches appear once`() async throws {

        let repository = configuredRepository
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 100>())
        let fairy = Pokemon.ElementalType(slug: "fairy")
        let psychic = Pokemon.ElementalType(slug: "psychic")
        let fire = Pokemon.ElementalType(slug: "fire")
        for types in [[fire, fairy], [psychic, fire], [psychic, fairy]] {
            let page = try await service.search("", types: Set(types), offset: 0)
            #expect(page.results.map(\.id.rawValue) == [122])
        }
        #expect(repository.membersCallCount == 6)
        #expect(repository.pokemonCallCount == 1)
    }

    @Test
    func `given twenty one matching entries, when paging a filtered search, then only the current page requests details`() async throws {

        let repository = PokemonRepositoryMock()
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 100>())
        let type = Pokemon.ElementalType(slug: "water")
        repository.pokemonHandler = { _ in throw URLError(.notConnectedToInternet) }
        repository.membersHandler = { _ in
            let entries = (1...21).reversed()
                .map { id in
                    Pokemon.Summary(id: .init(rawValue: id), slug: "sample-\(id)", types: [type])
                }
            return entries
        }
        let first = try await service.search("sample", types: [type], offset: 0)
        #expect(repository.pokemonCallCount == 20)
        #expect(first.results.map(\.id.rawValue) == Array(1...20))
        let offset = try #require(first.next)
        let last = try await service.search("sample", types: [type], offset: offset)
        #expect(last.results.map(\.id.rawValue) == [21])
        #expect(last.next == nil)
        #expect(repository.pokemonCallCount == 21)
    }

    @Test
    func `given a saved pokemon, when resolving its types, then both slots appear in order without placeholder types`() async throws {

        let repository = configuredRepository
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 100>())
        let id = Pokemon.Identifier(rawValue: 122)
        let summariesByID = try await service.summaries(for: [id])
        #expect(summariesByID[id]?.displayTypes.map(\.slug) == ["psychic", "fairy"])
        #expect(summariesByID[id]?.species?.title(preferences: ["de"]) == "Pantimos")
        #expect(repository.pokemonCallCount == 1)
    }

    @Test
    func `given bundled names, when searching by slug and translation, then both use the same cached details`() async throws {

        let repository = configuredRepository
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 100>())
        for query in [" Mr Mime ", "Pantimos", "Mr. Mime"] {
            let page = try await service.search(query, types: [], offset: 0)
            #expect(page.results.map(\.id.rawValue) == [122, 10168])
            #expect(page.results.last?.title(preferences: ["de"]) == "Galar Pantimos")
            let result = try #require(page.results.first)
            #expect(result.title(preferences: ["de-DE"]) == "Pantimos")
            #expect(result.title(preferences: ["it-IT"]) == "Mr. Mime")
            #expect(result.displayTypes.map(\.slug) == ["psychic", "fairy"])
            #expect(page.next == nil)
            #expect(repository.membersCallCount == 0)
        }
        #expect(repository.pokemonCallCount == 2)
    }

    @Test
    func `given a cache miss, when fetching details, then the service inserts the response`() async throws {

        let repository = configuredRepository
        let cache = InMemoryCacheMock<Pokemon.Identifier, Pokemon>()
        let id = Pokemon.Identifier(rawValue: 122)
        cache.valueHandler = { key in
            #expect(key == id)
            return nil
        }
        cache.insertHandler = { value, key in
            #expect(key == id)
            #expect(value.id == id)
        }
        let service = DefaultPokemonService(repository: repository, details: cache)
        _ = try await service.pokemon(id)
        #expect(cache.valueCallCount == 1)
        #expect(cache.insertCallCount == 1)
        #expect(repository.pokemonCallCount == 1)
    }

    @Test
    func `given cached details, when fetching the same pokemon, then the service skips the repository`() async throws {

        let repository = PokemonRepositoryMock()
        let cache = InMemoryCacheMock<Pokemon.Identifier, Pokemon>()
        let id = Pokemon.Identifier(rawValue: 1)
        let payload = #"{"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[],"types":[],"sprites":{}}"#
        let cached = try JSONDecoder().decode(Pokemon.self, from: Data(payload.utf8))
        cache.valueHandler = { _ in cached }
        let service = DefaultPokemonService(repository: repository, details: cache)
        let result = try await service.pokemon(id)
        #expect(result.id == id)
        #expect(cache.valueCallCount == 1)
        #expect(cache.insertCallCount == 0)
        #expect(repository.pokemonCallCount == 0)
    }

    @Test
    func `given a container service, when loading more than one hundred details, then the least recently used entry is fetched again`() async throws {

        let container = DIContainer()
        let repository = configuredRepository
        container.pokemonRepository.register { repository }
        let service = container.pokemonService()
        for id in 1...100 {
            _ = try await service.pokemon(.init(rawValue: id))
        }
        for id in [1, 101, 1, 2] {
            _ = try await service.pokemon(.init(rawValue: id))
        }
        #expect(repository.pokemonCallCount == 102)
    }

    @Test
    func `given failed metadata getters, when retrying, then only failed resources reload`() async throws {

        let repository = configuredRepository
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 10>())
        repository.typesHandler = { throw URLError(.timedOut) }
        await #expect(throws: URLError(.timedOut)) { try await service.metadata }
        #expect(repository.statisticsCallCount == 0)

        repository.typesHandler = { [.init(slug: "grass")] }
        repository.statisticsHandler = { throw URLError(.timedOut) }
        let partial = try await service.metadata(shouldIncludeStatistics: true)
        #expect(partial.types.map(\.slug) == ["grass"])
        #expect(partial.statistics.isEmpty)

        repository.statisticsHandler = { [.init(slug: "speed")] }
        let complete = try await service.metadata(shouldIncludeStatistics: true)
        #expect(complete.statistics.map(\.slug) == ["speed"])
        #expect(repository.typesCallCount == 2)
        #expect(repository.statisticsCallCount == 2)
    }

    @Test
    func `given a negative offset, when searching, then the service rejects it before loading a page`() async {

        let repository = configuredRepository
        let service = DefaultPokemonService(repository: repository, details: LRUCache<Pokemon.Identifier, Pokemon, 10>())
        await #expect(throws: URLError(.badURL)) { try await service.search("", types: [], offset: -1) }
        #expect(repository.pageCallCount == 0)
    }
}
