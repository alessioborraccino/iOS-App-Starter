import Core
import FactoryTesting
import Foundation
import Networking
import Observation
import PokedexCore
import SwiftData
import Testing

@testable import PokedexSearch

private func fixture(_ name: String) throws -> Data {

    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json"))
    return try Data(contentsOf: url)
}

@MainActor @Suite(.container, .timeLimit(.minutes(1))) struct PokemonSearchInteractorTests {
    private let loader = URLDataLoaderMock()
    private let model = PokemonSearchViewModel()

    private func makeInteractor() -> any PokemonSearchInteracting {

        let container = DIContainer.shared
        container.urlDataLoader.register { [loader] in loader }
        return DefaultPokemonSearchInteractor(
            presenter: PokemonSearchPresenter(viewModel: model)
        )
    }

    private func respond(_ data: Data) {

        loader.dataHandler = { request in
            let payload: Data
            switch request.url?.path {
                case "/api/v2/type" where !data.isEmpty:
                    payload = Data(#"{"results":[{"name":"unknown"},{"name":"grass"}]}"#.utf8)
                case "/api/v2/type/grass":
                    payload = Data(
                        """
                        {"name":"grass","names":[{"language":{"name":"it"},"name":"Erba"}],"pokemon":[
                            {"slot":1,"pokemon":{"name":"bulbasaur","url":"https://pokeapi.co/api/v2/pokemon/1/"}},
                            {"slot":1,"pokemon":{"name":"ivysaur","url":"https://pokeapi.co/api/v2/pokemon/2/"}}
                        ]}
                        """
                        .utf8
                    )
                case "/api/v2/type/fire":
                    payload = Data(#"{"pokemon":[]}"#.utf8)
                case let path? where path.hasPrefix("/api/v2/pokemon/"):
                    let id = request.url!.lastPathComponent
                    let name = id == "1" ? "bulbasaur" : "ivysaur"
                    payload = Data(
                        """
                        {"id":\(id),"name":"\(name)","height":7,"weight":69,"stats":[],"sprites":{},"types":[{"type":{"name":"grass"}}]}
                        """
                        .utf8
                    )
                default: payload = data
            }
            return (payload, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
    }

    @Test
    func `given a search result, when tapping its bookmark twice, then the shared collection saves and removes it`() throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        DIContainer.shared.pokemonDatabase.register { database }
        let interactor = makeInteractor()
        let pokemon = Pokemon.Summary(id: .init(rawValue: 25), slug: "pikachu")
        let descriptor = FetchDescriptor<PokemonBookmark>(predicate: PokemonBookmark.matching(pokemon.id))
        interactor.bookmarkButtonTapped(pokemon)
        let context = ModelContext(database)
        let bookmarks = try context.fetch(descriptor)
        #expect(bookmarks.count == 1)
        let saved = try #require(bookmarks.first)
        #expect(saved.typeSlugs == nil)
        #expect(saved.needsMetadata)
        interactor.bookmarkButtonTapped(pokemon)
        #expect(try ModelContext(database).fetchCount(descriptor) == 0)
        #expect(!model.saveFailed)
        #expect(loader.dataCallCount == 0)
    }

    @Test
    func `given an unavailable collection, when tapping a bookmark, then search reports the save failure`() {

        let library = PokemonLibraryMock()
        library.toggleHandler = { _ in throw URLError(.cannotWriteToFile) }
        DIContainer.shared.pokemonLibrary.register { library }
        let interactor = makeInteractor()
        interactor.bookmarkButtonTapped(.init(id: .init(rawValue: 25), slug: "pikachu"))
        #expect(library.toggleCallCount == 1)
        #expect(model.saveFailed)
        #expect(loader.dataCallCount == 0)
    }

    @Test
    func `given unavailable type filters, when pulling to refresh, then the filters are retried`() async throws {

        let interactor = makeInteractor()
        respond(Data())
        await interactor.typeFiltersRequested()
        #expect(model.types.isEmpty)

        respond(try fixture("page"))
        await interactor.pulledToRefresh()
        #expect(model.types == [Pokemon.ElementalType(slug: "grass")])
        #expect(loader.dataCallCount == 5)
    }

    @Test
    func `given unavailable types, when retrying, then usable backend types appear and stay cached`() async {

        let interactor = makeInteractor()
        respond(Data())
        await interactor.typeFiltersRequested()
        #expect(model.types.isEmpty)

        respond(Data("{}".utf8))
        await interactor.typeFiltersRequested()
        await interactor.typeFiltersRequested()
        #expect(model.types == [Pokemon.ElementalType(slug: "grass")])
        #expect(model.types.first?.title(preferences: ["it"]) == "Erba")
        #expect(loader.dataCallCount == 2)
    }

    @Test
    func `given rapid edits, when the final query settles, then only its results appear`() async throws {

        let interactor = makeInteractor()
        respond(try fixture("page"))
        model.status = .ready
        let pending = Task.immediate { @MainActor in await interactor.searchCriteriaChanged(.init(query: "b")) }
        #expect(model.status == .loading)
        await interactor.searchCriteriaChanged(.init(query: "saur", types: [.init(slug: "grass")]))
        await pending.value
        #expect(loader.dataCallCount == 3)
        #expect(model.cards.map(\.id.rawValue) == [1, 2])
        respond(Data(#"{"count":0,"next":null,"results":[]}"#.utf8))
        await interactor.searchCriteriaChanged(.init(query: "saur", types: [.init(slug: "fire")]))
        #expect(loader.dataCallCount == 4)
        #expect(model.status == .empty)
        #expect(model.cards.isEmpty)
    }

    private var firstPage: Data {
        get throws {

            try JSONSerialization.data(withJSONObject: [
                "count": 21,
                "next": "https://pokeapi.co/api/v2/pokemon/?limit=20&offset=20",
                "results": (1...20).map { ["url": "https://pokeapi.co/api/v2/pokemon/\($0)/", "name": "pokemon-\($0)"] },
            ])
        }
    }

    @Test
    func `given a pending debounce, when the view task is cancelled, then no request starts`() async {

        let interactor = makeInteractor()
        model.status = .ready
        let pending = Task.immediate { @MainActor in await interactor.searchCriteriaChanged(.init(query: "b")) }
        #expect(model.status == .loading)
        pending.cancel()
        await pending.value

        #expect(loader.dataCallCount == 0)
    }

    @Test
    func `given two loaded pages, when returning from detail, then all cards remain without another request`() async throws {

        let interactor = makeInteractor()
        respond(try firstPage)
        await interactor.searchCriteriaChanged(model.criteria)
        respond(Data(#"{"count":21,"next":null,"results":[{"url":"https://pokeapi.co/api/v2/pokemon/21/","name":"pokemon-21"}]}"#.utf8))
        await interactor.paginationFooterAppeared()

        interactor.viewDisappeared()
        await interactor.searchCriteriaChanged(model.criteria)

        #expect(model.status == .ready)
        #expect(model.cards.map(\.id.rawValue) == Array(1...21))
        #expect(loader.dataCallCount == 23)
    }

    @Test
    func `given a loaded page, when pagination fails and retries, then cards stay unique`() async throws {

        let interactor = makeInteractor()
        respond(try firstPage)
        await interactor.viewAppeared()
        #expect(model.cards.count == 20)
        loader.dataHandler = { _ in throw URLError(.notConnectedToInternet) }
        await interactor.paginationFooterAppeared()
        #expect(model.status == .moreFailed)
        #expect(model.cards.count == 20)
        loader.dataHandler = { request in
            if request.url?.path == "/api/v2/pokemon/21" { throw URLError(.notConnectedToInternet) }
            #expect(request.url?.query?.contains("offset=20") == true)
            #expect(request.url?.query?.contains("limit=20") == true)
            return (
                Data(#"{"count":22,"next":null,"results":[{"url":"/pokemon/20/","name":"old"},{"url":"/pokemon/21/","name":"new"}]}"#.utf8),
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            )
        }
        await interactor.paginationRetryButtonTapped()
        await interactor.paginationFooterAppeared()
        #expect(model.cards.map(\.id.rawValue) == Array(1...21))
        #expect(!model.hasNext)
        #expect(loader.dataCallCount == 24)
    }

    @Test
    func `given pending pagination, when refreshing, then duplicate and stale loads cannot replace the result`()
        async throws
    {

        let interactor = makeInteractor()
        let data = try firstPage
        respond(data)
        await interactor.viewAppeared()
        let (started, signal) = AsyncStream<Void>.makeStream()
        let (gate, release) = AsyncStream<Void>.makeStream()
        loader.dataHandler = { request in
            if request.url?.query?.contains("offset=20") == true {
                signal.finish()
                await Task { for await _ in gate {} }.value
                return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
            }
            return (
                Data(#"{"count":0,"next":null,"results":[]}"#.utf8),
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            )
        }
        let pending = Task { await interactor.paginationFooterAppeared() }
        for await _ in started {}
        #expect(model.status == .more)
        await interactor.paginationFooterAppeared()
        await interactor.pulledToRefresh()
        release.finish()
        await pending.value
        #expect(model.status == .empty)
        #expect(model.cards.isEmpty)
        #expect(loader.dataCallCount == 24)
    }

    @Test
    func `given pending initial load, when cancelling and retrying, then only retry publishes content`() async throws {

        let interactor = makeInteractor()
        let (started, signal) = AsyncStream<Void>.makeStream()
        let (waiting, finish) = AsyncStream<Void>.makeStream()
        defer { finish.finish() }
        loader.dataHandler = { _ in
            signal.finish()
            for await _ in waiting {}
            throw CancellationError()
        }
        let pending = Task { await interactor.viewAppeared() }
        for await _ in started {}
        interactor.viewDisappeared()
        await pending.value
        #expect(model.status == .loading)
        respond(try fixture("page"))
        await interactor.viewAppeared()
        #expect(model.status == .ready)
        respond(Data())
        await interactor.pulledToRefresh()
        #expect(model.status == .refreshFailed)
        #expect(model.cards.count == 2)
        respond(Data(#"{"count":0,"next":null,"results":[]}"#.utf8))
        await interactor.refreshRetryButtonTapped()
        #expect(model.status == .empty)
        #expect(model.cards.isEmpty)
        #expect(loader.dataCallCount == 7)
    }

    @Test
    func `given malformed data, when retrying the first page, then only valid cards appear`() async throws {

        let interactor = makeInteractor()
        respond(Data(#"{"results":[{"name":"bad","url":"https://pokeapi.co/api/v2/pokemon/bad/"}]}"#.utf8))
        await interactor.viewAppeared()
        #expect(model.status == .failed)
        #expect(model.cards.isEmpty)
        respond(try fixture("page"))
        await interactor.retryButtonTapped()
        #expect(model.status == .ready)
        #expect(model.cards.first?.number == "#0001")
        #expect(loader.dataCallCount == 4)
    }

    @Test
    func `given a library subscription, when bookmarks arrive, then the search model reflects the saved pokemon`() async {

        let library = PokemonLibraryMock()
        DIContainer.shared.pokemonLibrary.register { library }
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        let presenter = PokemonSearchPresenter(viewModel: model)
        let interactor = DefaultPokemonSearchInteractor(presenter: presenter)
        presenter.presentEntries([pokemon], hasNext: true)
        model.status = .moreFailed
        library.savedIDsHandler = { [model] in
            .untilFinished {
                model.cards.first?.isSaved == true ? .finish : .next([pokemon.id])
            }
        }
        await interactor.observeBookmarks()
        #expect(model.cards.first?.isSaved == true)
        #expect(model.status == .moreFailed)
        #expect(model.hasNext)
        presenter.presentEntries([pokemon], hasNext: false)
        #expect(model.cards.first?.isSaved == true)
        #expect(library.savedIDsCallCount == 1)
    }
}
