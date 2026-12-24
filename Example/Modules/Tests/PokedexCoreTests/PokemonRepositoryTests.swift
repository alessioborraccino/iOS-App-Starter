import Core
import Foundation
import Networking
import Testing

@testable import PokedexCore

@Suite struct PokemonRepositoryTests {
    private func repository(_ loader: URLDataLoaderMock) -> any PokemonRepository {

        loader.dataHandler = { request in
            let url = try #require(request.url)
            #expect(url.host == "pokeapi.co")
            #expect(request.httpMethod == "GET")
            let payload: String
            switch url.path {
                case "/api/v2/pokemon/1":
                    payload = #"{"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[],"types":[],"sprites":{}}"#
                case "/api/v2/type":
                    payload = #"{"results":[{"name":"unknown"},{"name":"psychic"},{"name":"fairy"}]}"#
                case "/api/v2/type/psychic", "/api/v2/type/fairy":
                    let slug = url.lastPathComponent
                    let slot = slug == "psychic" ? 1 : 2
                    payload = """
                        {"name":"\(slug)","names":[{"language":{"name":"en"},"name":"\(slug.capitalized)"},
                        {"language":{"name":"it"},"name":"\(slug == "psychic" ? "Psico" : "Folletto")"}],
                        "pokemon":[{"slot":\(slot),"pokemon":{"name":"mr-mime","url":"https://pokeapi.co/api/v2/pokemon/122/"}}]}
                        """
                case "/api/v2/stat":
                    payload = #"{"results":[{"name":"special-attack"}]}"#
                case "/api/v2/stat/special-attack":
                    payload = #"{"name":"special-attack","names":[]}"#
                default: throw URLError(.badURL)
            }
            let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
            return (Data(payload.utf8), response)
        }
        let container = DIContainer()
        container.urlDataLoader.register { [loader] in loader }
        return container.pokemonRepository()
    }

    @Test
    func `given the same identifier, when fetching twice, then both requests reach the loader`() async throws {

        let loader = URLDataLoaderMock()
        let repository = repository(loader)
        let id = Pokemon.Identifier(rawValue: 1)
        _ = try await repository.pokemon(id)
        _ = try await repository.pokemon(id)
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given a type directory, when selecting one type, then only its members are fetched`() async throws {

        let loader = URLDataLoaderMock()
        let repository = repository(loader)
        let types = try await repository.types
        #expect(types.map(\.slug) == ["fairy", "psychic"])
        #expect(loader.dataCallCount == 1)
        let members = try await repository.members(of: .init(slug: "psychic"))
        #expect(members.map(\.id.rawValue) == [122])
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given translated names, when matching language preferences, then labels use regional and english fallbacks`() async throws {

        let loader = URLDataLoaderMock()
        let repository = repository(loader)
        let types = try await repository.types
        let statistics = try await repository.statistics
        let type = try #require(types.first { $0.slug == "psychic" })
        let wrapped = Data(#"{"slot":1,"type":{"name":"psychic"}}"#.utf8)
        let detailType = try JSONDecoder().decode(Pokemon.ElementalType.self, from: wrapped)
        #expect(detailType == type)
        #expect(type.title(preferences: ["it-IT"]) == "Psico")
        #expect(type.title(preferences: ["de-DE"]) == "Psycho")
        #expect(statistics.first?.title() == "Special Attack")
        #expect(loader.dataCallCount == 3)
    }
}
