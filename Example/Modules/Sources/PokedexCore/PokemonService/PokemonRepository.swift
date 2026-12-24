import Core
import Foundation
import Networking

/// @mocked
protocol PokemonRepository: Sendable {
    func page(offset: Int, size: Int) async throws -> Pokemon.SearchPage
    func pokemon(_ id: Pokemon.Identifier) async throws -> Pokemon
    var statistics: [PokemonLocalizedName] { get async throws }
    var types: [Pokemon.ElementalType] { get async throws }
    func members(of type: Pokemon.ElementalType) async throws -> [Pokemon.Summary]
}

struct RemotePokemonRepository: PokemonRepository {
    private let http: any HTTPRepository

    init(http: any HTTPRepository) { self.http = http }

    func page(offset: Int, size: Int) async throws -> Pokemon.SearchPage {
        let request = HTTPRequest.get(
            host: "pokeapi.co",
            path: "/api/v2/pokemon/",
            query: ["offset": String(offset), "limit": String(size)]
        )
        let page: Pokemon.SearchPage = try await http.sendRequest(request)
        if let next = page.next, next <= offset { throw URLError(.cannotParseResponse) }
        return page
    }

    func pokemon(_ id: Pokemon.Identifier) async throws -> Pokemon {
        let pokemon: Pokemon = try await http.sendRequest(.get(host: "pokeapi.co", path: "/api/v2/pokemon/\(id.rawValue)/"))
        try Task.checkCancellation()
        guard pokemon.id == id else { throw URLError(.badServerResponse) }
        return pokemon
    }

    var types: [Pokemon.ElementalType] {
        get async throws {
            let directory = try await directory("type")
            return directory.map { Pokemon.ElementalType(slug: $0.slug) }.filter(\.isUsable).sorted { $0.slug < $1.slug }
        }
    }

    func members(of type: Pokemon.ElementalType) async throws -> [Pokemon.Summary] {
        struct Resource: Decodable {
            struct Member: Decodable {
                let pokemon: Pokemon.Summary
            }
            let pokemon: [Member]
        }
        let resource: Resource = try await http.sendRequest(.get(host: "pokeapi.co", path: "/api/v2/type/\(type.slug)/"))
        return resource.pokemon.map(\.pokemon)
    }

    var statistics: [PokemonLocalizedName] {
        get async throws {
            let stats = try await directory("stat")
            return try await stats.concurrentMap(maxConcurrentTasks: 6) { stat in
                let request = HTTPRequest.get(host: "pokeapi.co", path: "/api/v2/stat/\(stat.slug)/")
                return try await http.sendRequest(request)
            }
        }
    }

    private func directory(_ endpoint: String) async throws -> [PokemonLocalizedName] {
        struct Directory: Decodable {
            let results: [PokemonLocalizedName]
        }
        let directory: Directory = try await http.sendRequest(
            .get(host: "pokeapi.co", path: "/api/v2/\(endpoint)/", query: ["limit": "100"])
        )
        guard !directory.results.isEmpty else { throw URLError(.cannotParseResponse) }
        return directory.results
    }
}
