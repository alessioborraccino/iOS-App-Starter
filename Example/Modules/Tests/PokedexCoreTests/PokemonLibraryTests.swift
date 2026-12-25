import Core
import Foundation
import SwiftData
import Testing

@testable import PokedexCore

@MainActor @Suite(.timeLimit(.minutes(1))) struct PokemonLibraryTests {
    @Test
    func `given simultaneous subscribers, when detail toggles a bookmark, then all receive inserts and deletions`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let container = DIContainer()
        container.pokemonDatabase.register { database }
        let homeLibrary = try container.pokemonLibrary()
        let searchLibrary = try container.pokemonLibrary()
        let detailLibrary = try container.pokemonLibrary()
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        var home = try homeLibrary.bookmarks().makeAsyncIterator()
        var search = try searchLibrary.savedIDs().makeAsyncIterator()
        var detail = try detailLibrary.isSaved(pokemon.id).makeAsyncIterator()
        for (index, expected) in [false, true, false].enumerated() {
            if index > 0 { try detailLibrary.toggle(pokemon) }
            let saved = await home.next()
            let ids = await search.next()
            let flag = await detail.next()
            #expect(saved?.contains { $0.pokemon.id == pokemon.id } == expected)
            #expect(ids?.contains(pokemon.id) == expected)
            #expect(flag == expected)
        }
    }

    @Test
    func `given two containers, when search saves before observation, then only its own screens see the bookmark`() async throws {

        let first = DIContainer()
        let second = DIContainer()
        for container in [first, second] {
            container.pokemonStoreConfiguration.register { ModelConfiguration(isStoredInMemoryOnly: true) }
        }
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        try first.pokemonLibrary().toggle(pokemon)
        var home = try first.pokemonLibrary().bookmarks().makeAsyncIterator()
        var detail = try first.pokemonLibrary().isSaved(pokemon.id).makeAsyncIterator()
        var independent = try second.pokemonLibrary().savedIDs().makeAsyncIterator()
        let saved = await home.next()
        let flag = await detail.next()
        let otherIDs = await independent.next()
        #expect(saved?.first?.pokemon.id == pokemon.id)
        #expect(flag == true)
        #expect(otherIDs == [])
        try first.pokemonLibrary().toggle(pokemon)
        let removed = await home.next()
        let cleared = await detail.next()
        #expect(removed?.isEmpty == true)
        #expect(cleared == false)
    }

    @Test
    func `given existing bookmarks, when metadata changes, then snapshots stay ordered and deleted records stay deleted`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let library = SwiftDataPokemonLibrary(database: database)
        let older = PokemonBookmark(id: .init(rawValue: 4), slug: "charmander")
        older.savedAt = .distantPast
        database.mainContext.insert(older)
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur", types: [.init(slug: "grass")])
        database.mainContext.insert(PokemonBookmark(id: pokemon.id, slug: pokemon.slug))
        try database.mainContext.save()
        var observer = try library.bookmarks().makeAsyncIterator()
        let initial = await observer.next()
        #expect(initial?.map(\.pokemon.id) == [pokemon.id, older.identifier])
        try library.update([pokemon.id: pokemon])
        let updated = await observer.next()
        #expect(updated?.first?.pokemon.displayTypes.first?.slug == "grass")
        try library.toggle(pokemon)
        try library.update([pokemon.id: pokemon])
        var resumed = try library.isSaved(pokemon.id).makeAsyncIterator()
        let flag = await resumed.next()
        #expect(flag == false)
    }

    @Test
    func `given a cancelled observer, when subscribing again, then the current saved state is delivered`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let library = SwiftDataPokemonLibrary(database: database)
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        let ready = AsyncStream<Void>.makeStream()
        let task = Task {
            for await _ in try library.savedIDs() {
                ready.continuation.finish()
            }
        }
        for await _ in ready.stream {}
        task.cancel()
        try await task.value
        try library.toggle(pokemon)
        var resumed = try library.savedIDs().makeAsyncIterator()
        let ids = await resumed.next()
        #expect(ids == [pokemon.id])
    }

    @Test
    func `given unavailable storage, when resolving the library, then it reports the database error`() {

        let container = DIContainer()
        container.pokemonDatabase.register { throw URLError(.cannotOpenFile) }
        do {
            _ = try container.pokemonLibrary()
            Issue.record("Expected a storage error")
        } catch {
            #expect((error as? URLError)?.code == .cannotOpenFile)
        }
    }

    @Test
    func `given saved pokémon, when reopening the store, then the collection persists`() throws {

        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let configuration = ModelConfiguration(url: directory.appending(path: "test.store"))
        let schema = Schema([PokemonBookmark.self])
        do {
            let database = try ModelContainer(for: schema, configurations: [configuration])
            let library = SwiftDataPokemonLibrary(database: database)
            let species = #"{"name":"urshifu","names":[{"language":{"name":"de"},"name":"Wulaosu"}]}"#
            let forms = #"[{"name":"urshifu-single-strike","names":[{"language":{"name":"it"},"name":"Stile Singolcolpo"}]}]"#
            let urshifu = Pokemon.Summary(
                id: .init(rawValue: 892),
                slug: "urshifu-single-strike",
                species: try JSONDecoder().decode(PokemonLocalizedName.self, from: Data(species.utf8)),
                forms: try JSONDecoder().decode([PokemonLocalizedName].self, from: Data(forms.utf8)),
                types: [.init(slug: "fighting")]
            )
            try library.toggle(urshifu)
        }
        let reopened = try ModelContainer(for: schema, configurations: [configuration])
        let context = reopened.mainContext
        let savedBookmarks = try context.fetch(FetchDescriptor<PokemonBookmark>())
        #expect(savedBookmarks.first?.species?.title(preferences: ["de"]) == "Wulaosu")
        #expect(savedBookmarks.first?.forms?.first?.title(preferences: ["it"]) == "Stile Singolcolpo")
        #expect(savedBookmarks.first?.needsMetadata == false)
        #expect(savedBookmarks.first?.typeSlugs == ["fighting"])
        #expect(savedBookmarks.map(\.identifier) == [.init(rawValue: 892)])
    }
}
