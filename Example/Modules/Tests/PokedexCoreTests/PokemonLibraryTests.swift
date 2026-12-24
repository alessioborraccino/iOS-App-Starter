import Foundation
import SwiftData
import Testing

@testable import PokedexCore

@MainActor @Suite struct PokemonLibraryTests {
    @Test
    func `given saved pokémon, when reopening the store, then the collection persists`() throws {

        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let configuration = ModelConfiguration(url: directory.appending(path: "test.store"))
        let schema = Schema([PokemonBookmark.self])
        do {
            let database = try ModelContainer(for: schema, configurations: [configuration])
            let library = SwiftDataPokemonLibrary(database: .success(database))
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
