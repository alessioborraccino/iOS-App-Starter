import Core
import FactoryTesting
import Foundation
import Networking
import PokedexCore
import SwiftData
import Testing

@testable import PokedexHome

@MainActor @Suite(.container) struct PokemonHomeInteractorTests {
    @Test
    func `given a failed lookup, when retrying, then the types persist`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = database.mainContext
        let saved = PokemonBookmark(id: .init(rawValue: 1), slug: "bulbasaur")
        context.insert(saved)
        try context.save()
        let loader = URLDataLoaderMock()
        let container = DIContainer.shared
        container.pokemonDatabase.register { .success(database) }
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
        await interactor.bookmarksNeedingMetadataChanged([saved])
        #expect(model.loadFailed)
        #expect(saved.typeSlugs == nil)

        loader.dataHandler = { request in
            #expect(request.url?.path == "/api/v2/pokemon/1")
            let data = Data(#"{"id":1,"name":"bulbasaur","height":7,"weight":69,"stats":[],"sprites":{},"types":[{"type":{"name":"grass"}}]}"#.utf8)
            return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        interactor.retryButtonTapped()
        #expect(interactor.retryCount == 1)
        await interactor.bookmarksNeedingMetadataChanged([saved])
        #expect(!model.loadFailed)
        #expect(loader.dataCallCount == 2)
        let reopened = ModelContext(database)
        let stored = try reopened.fetch(FetchDescriptor<PokemonBookmark>())
        #expect(stored.first?.typeSlugs == ["grass"])
    }
}
