import Core
import FactoryTesting
import Foundation
import Networking
import Observation
import PokedexCore
import SwiftData
import Testing

@testable import PokedexHome

@MainActor @Suite(.container, .timeLimit(.minutes(1))) struct PokemonHomeInteractorTests {
    @Test
    func `given a failed lookup, when retrying, then the types persist`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = database.mainContext
        let saved = PokemonBookmark(id: .init(rawValue: 1), slug: "bulbasaur")
        context.insert(saved)
        try context.save()
        let loader = URLDataLoaderMock()
        let container = DIContainer.shared
        container.pokemonDatabase.register { database }
        container.urlDataLoader.register { loader }
        let model = PokemonHomeViewModel()
        let interactor: any PokemonHomeInteracting = PokemonHomeInteractor(
            presenter: PokemonHomePresenter(viewModel: model)
        )
        await interactor.bookmarksNeedingMetadataChanged([])
        #expect(loader.dataCallCount == 0)
        loader.dataHandler = { request in
            (Data(), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        await interactor.bookmarksNeedingMetadataChanged([saved.identifier])
        #expect(model.loadFailed)
        #expect(saved.typeSlugs == nil)

        loader.dataHandler = { request in
            #expect(request.url?.path == "/api/v2/pokemon/1")
            let data = Data(#"{"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[],"sprites":{},"types":[{"type":{"name":"grass"}}]}"#.utf8)
            return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        interactor.retryButtonTapped()
        #expect(model.lookup.attempt == 1)
        await interactor.bookmarksNeedingMetadataChanged([saved.identifier])
        #expect(!model.loadFailed)
        #expect(loader.dataCallCount == 2)
        let reopened = ModelContext(database)
        let stored = try reopened.fetch(FetchDescriptor<PokemonBookmark>())
        #expect(stored.first?.typeSlugs == ["grass"])
    }

    @Test
    func `given a library subscription, when bookmarks arrive, then the home model reflects the saved pokemon`() async {

        let library = PokemonLibraryMock()
        DIContainer.shared.pokemonLibrary.register { library }
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        let model = PokemonHomeViewModel()
        let interactor = PokemonHomeInteractor(presenter: PokemonHomePresenter(viewModel: model))
        library.bookmarksHandler = {
            .untilFinished {
                !model.bookmarks.isEmpty ? .finish : .next([Bookmark(pokemon: pokemon, savedAt: .now, needsMetadata: true)])
            }
        }
        await interactor.observeBookmarks()
        #expect(model.bookmarks == [pokemon])
        #expect(model.lookup.ids == [pokemon.id])
        #expect(library.bookmarksCallCount == 1)
    }

    @Test
    func `given failed initial loading, when subscribing again, then home recovers and shows the collection`() async {

        let library = PokemonLibraryMock()
        DIContainer.shared.pokemonLibrary.register { library }
        let model = PokemonHomeViewModel()
        let interactor = PokemonHomeInteractor(presenter: PokemonHomePresenter(viewModel: model))
        library.bookmarksHandler = { throw URLError(.cannotOpenFile) }
        await interactor.observeBookmarks()
        #expect(model.observationFailed)

        library.bookmarksHandler = {
            .untilFinished {
                model.observationFailed ? .next([]) : .finish
            }
        }
        await interactor.observeBookmarks()
        #expect(!model.observationFailed)
        #expect(model.bookmarks.isEmpty)
        #expect(library.bookmarksCallCount == 2)
    }
}
