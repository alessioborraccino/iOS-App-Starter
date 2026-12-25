import Foundation
import Observation
import SwiftData

package struct Bookmark: Sendable {
    package let pokemon: Pokemon.Summary
    package let savedAt: Date
    package let needsMetadata: Bool

    package init(pokemon: Pokemon.Summary, savedAt: Date, needsMetadata: Bool) {
        self.pokemon = pokemon
        self.savedAt = savedAt
        self.needsMetadata = needsMetadata
    }
}

/// @mocked
@MainActor package protocol PokemonLibrary {
    func bookmarks() throws -> Observations<[Bookmark], Never>
    func savedIDs() throws -> Observations<Set<Pokemon.Identifier>, Never>
    func isSaved(_ id: Pokemon.Identifier) throws -> Observations<Bool, Never>
    func update(_ summariesByID: [Pokemon.Identifier: Pokemon.Summary]) throws
    func toggle(_ pokemon: Pokemon.Summary) throws
}

@MainActor @Observable final class SwiftDataPokemonLibrary: PokemonLibrary {
    private let database: ModelContainer
    @ObservationIgnored private var records: [Pokemon.Identifier: PokemonBookmark]?
    private var savedBookmarks: [Bookmark] = []
    private var identifiers: Set<Pokemon.Identifier> = []

    nonisolated init(database: ModelContainer) {
        self.database = database
    }

    func bookmarks() throws -> Observations<[Bookmark], Never> {
        try loadIfNeeded()
        return Observations { self.savedBookmarks }
    }

    func savedIDs() throws -> Observations<Set<Pokemon.Identifier>, Never> {
        try loadIfNeeded()
        return Observations { self.identifiers }
    }

    func isSaved(_ id: Pokemon.Identifier) throws -> Observations<Bool, Never> {
        try loadIfNeeded()
        return Observations { self.identifiers.contains(id) }
    }

    // All bookmark writes must use this shared library so snapshots stay in sync.
    private func loadIfNeeded() throws {
        guard records == nil else { return }
        let context = database.mainContext
        let query = FetchDescriptor<PokemonBookmark>(sortBy: [SortDescriptor(\.savedAt, order: .reverse)])
        let items = try context.fetch(query)
        records = Dictionary(uniqueKeysWithValues: items.map { ($0.identifier, $0) })
        savedBookmarks = items.map(Bookmark.init)
        identifiers = Set(items.map(\.identifier))
    }

    func update(_ summariesByID: [Pokemon.Identifier: Pokemon.Summary]) throws {
        try loadIfNeeded()
        let context = database.mainContext
        var changes: [Pokemon.Identifier: Bookmark] = [:]
        try context.transaction {
            for (id, summary) in summariesByID {
                guard let item = records?[id], item.needsMetadata else { continue }
                item.update(from: summary)
                changes[id] = Bookmark(item)
            }
        }
        guard !changes.isEmpty else { return }
        savedBookmarks = savedBookmarks.map { changes[$0.pokemon.id] ?? $0 }
    }

    func toggle(_ pokemon: Pokemon.Summary) throws {
        try loadIfNeeded()
        let context = database.mainContext
        let id = pokemon.id
        if let item = records?[id] {
            try context.transaction { context.delete(item) }
            records?[id] = nil
            identifiers.remove(id)
            savedBookmarks.removeAll { $0.pokemon.id == id }
        } else {
            let item = pokemon.bookmark
            try context.transaction { context.insert(item) }
            records?[id] = item
            identifiers.insert(id)
            savedBookmarks.insert(Bookmark(item), at: 0)
        }
    }
}

extension Bookmark {
    fileprivate init(_ item: PokemonBookmark) {
        self.init(pokemon: item.summary, savedAt: item.savedAt, needsMetadata: item.needsMetadata)
    }
}
