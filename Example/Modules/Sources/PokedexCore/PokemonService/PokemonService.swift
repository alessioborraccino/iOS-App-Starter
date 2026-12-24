import Core
import Foundation

/// @mocked
package protocol PokemonService: AnyObject, Sendable {
    func summaries(for ids: [Pokemon.Identifier]) async throws -> [Pokemon.Identifier: Pokemon.Summary]
    func metadata(shouldIncludeStatistics: Bool) async throws -> PokemonMetadata
    func search(_ text: String, types: Set<Pokemon.ElementalType>, offset: Int) async throws -> Pokemon.SearchPage
    func pokemon(_ id: Pokemon.Identifier) async throws -> Pokemon
}

extension PokemonService {
    package var metadata: PokemonMetadata {
        get async throws { try await metadata(shouldIncludeStatistics: false) }
    }
}

actor DefaultPokemonService: PokemonService {
    private let repository: any PokemonRepository
    private let details: any InMemoryCache<Pokemon.Identifier, Pokemon>
    private let types: SharedTask<[Pokemon.ElementalType]>
    private let statistics: SharedTask<[PokemonLocalizedName]>

    init(repository: any PokemonRepository, details: any InMemoryCache<Pokemon.Identifier, Pokemon>) {
        self.repository = repository
        self.details = details
        types = SharedTask { try await repository.types }
        statistics = SharedTask { try await repository.statistics }
    }

    func metadata(shouldIncludeStatistics: Bool) async throws -> PokemonMetadata {
        try Task.checkCancellation()
        let types = try await types.value
        try Task.checkCancellation()
        guard shouldIncludeStatistics else { return PokemonMetadata(types: types, statistics: []) }
        let statistics = (try? await statistics.value) ?? []
        try Task.checkCancellation()
        return PokemonMetadata(types: types, statistics: statistics)
    }

    func summaries(for ids: [Pokemon.Identifier]) async throws -> [Pokemon.Identifier: Pokemon.Summary] {
        let loadedSummaries = try await Set(ids)
            .concurrentMap(maxConcurrentTasks: 6) { id in
                try? await self.pokemon(id).summary
            }
        var summaries: [Pokemon.Identifier: Pokemon.Summary] = [:]
        for case let summary? in loadedSummaries {
            summaries[summary.id] = summary
        }
        return summaries
    }

    func search(_ text: String, types: Set<Pokemon.ElementalType>, offset: Int) async throws -> Pokemon.SearchPage {
        try Task.checkCancellation()
        guard offset >= 0 else { throw URLError(.badURL) }
        let term = text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let size = 20
        let page: Pokemon.SearchPage
        if term.isEmpty && types.isEmpty {
            page = try await repository.page(offset: offset, size: size)
        } else {
            let matches = try await matches(term, types: types)
            let results = matches.dropFirst(offset).prefix(size)
            let next = results.endIndex < matches.endIndex ? results.endIndex : nil
            page = Pokemon.SearchPage(next: next, results: Array(results))
        }

        try Task.checkCancellation()
        let details = try await summaries(for: page.results.map(\.id))
        return Pokemon.SearchPage(next: page.next, results: page.results.map { details[$0.id] ?? $0 })
    }

    private func matches(_ term: String, types: Set<Pokemon.ElementalType>) async throws -> [Pokemon.Summary] {
        let matches: [Pokemon.Summary]
        if types.isEmpty {
            matches = Pokemon.Summary.matchingNames(term)
        } else {
            let groups = try await types.concurrentMap(maxConcurrentTasks: 6) { [repository] type in
                try await repository.members(of: type)
            }
            var seenIDs = Set<Pokemon.Identifier>()
            matches = groups.joined().filter { seenIDs.insert($0.id).inserted && $0.matches(term) }
        }
        return matches.sorted { $0.id.rawValue < $1.id.rawValue }
    }

    func pokemon(_ id: Pokemon.Identifier) async throws -> Pokemon {
        try Task.checkCancellation()
        if let cached = await details.value(for: id) { return cached }
        let value = try await repository.pokemon(id)
        try Task.checkCancellation()
        await details.insert(value, for: id)
        return value
    }
}
