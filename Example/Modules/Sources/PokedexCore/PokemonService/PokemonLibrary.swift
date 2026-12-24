import SwiftData

@MainActor package protocol PokemonLibrary {
    func update(_ items: [PokemonBookmark], with summariesByID: [Pokemon.Identifier: Pokemon.Summary]) throws
    func toggle(_ pokemon: Pokemon.Summary) throws
}

@MainActor struct SwiftDataPokemonLibrary: PokemonLibrary {
    let database: Result<ModelContainer, any Error>

    func update(_ items: [PokemonBookmark], with summariesByID: [Pokemon.Identifier: Pokemon.Summary]) throws {
        let context = try database.get().mainContext
        try context.transaction {
            for item in items where item.modelContext === context && !item.isDeleted {
                guard let summary = summariesByID[item.identifier] else { continue }
                item.update(from: summary)
            }
        }
    }

    func toggle(_ pokemon: Pokemon.Summary) throws {
        let context = try database.get().mainContext
        let query = FetchDescriptor<PokemonBookmark>(predicate: PokemonBookmark.matching(pokemon.id))
        do {
            if let saved = try context.fetch(query).first {
                context.delete(saved)
            } else {
                context.insert(pokemon.bookmark)
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
