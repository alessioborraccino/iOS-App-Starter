import Core
import FactoryTesting
import Foundation
import Networking
import Observation
import PokedexCore
import SwiftData
import Testing

@testable import PokedexDetail

private func fixture(_ name: String) throws -> Data {

    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json"))
    return try Data(contentsOf: url)
}

@MainActor @Suite(.container, .timeLimit(.minutes(1))) struct PokemonDetailInteractorTests {
    private let loader = URLDataLoaderMock()

    @Test
    func `given a detail fixture, when retrying and reopening, then formatted data comes from cache`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let container = DIContainer.shared
        container.pokemonDatabase.register { database }
        container.urlDataLoader.register { [loader] in loader }
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        let detail = PokemonDetailViewModel(id: pokemon.id)
        let interactor: any PokemonDetailInteracting = PokemonDetailInteractor(
            pokemon: pokemon,
            presenter: PokemonDetailPresenter(viewModel: detail)
        )
        let locale = Locale(identifier: "de")
        #expect(detail.title(locale).isEmpty)
        interactor.bookmarkButtonTapped()
        let initial = try database.mainContext.fetch(FetchDescriptor<PokemonBookmark>())
        #expect(initial.map(\.slug) == ["bulbasaur"])
        #expect(loader.dataCallCount == 0)

        loader.dataHandler = { request in
            (Data(), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        await interactor.viewAppeared()
        #expect(detail.loadFailed)
        #expect(detail.title(locale) == "Bisasam")
        interactor.bookmarkButtonTapped()
        #expect(try database.mainContext.fetchCount(FetchDescriptor<PokemonBookmark>()) == 0)
        let data = try fixture("bulbasaur")
        let summary = try JSONDecoder().decode(Pokemon.self, from: data).summary
        #expect(summary.id == pokemon.id)
        #expect(summary.slug == "bulbasaur")
        #expect(summary.title(preferences: ["de"]) == "Bisasam")
        #expect(summary.displayTypes.map(\.slug) == ["grass", "poison"])
        respond(with: data)
        await interactor.retryButtonTapped()
        interactor.viewDisappeared()
        await interactor.viewAppeared()
        let info = try #require(detail.info)
        #expect(!detail.loadFailed)
        #expect(info.number == "#0001")
        #expect(info.types.map(\.slug) == ["grass", "poison"])
        #expect(info.types.map { $0.title(preferences: ["en"]) } == ["Grass", "Poison"])
        #expect(info.height == Measurement(value: 0.7, unit: UnitLength.meters))
        #expect(info.weight == Measurement(value: 6.9, unit: UnitMass.kilograms))
        #expect(info.baseStatistics.first?.value == "45")
        #expect(info.artwork?.path.contains("official-artwork") == true)
        #expect(info.baseStatistics.first?.translation?.title(preferences: ["en"]) == "HP")
        #expect(loader.dataCallCount == 5)

        interactor.bookmarkButtonTapped()
        let savedBookmarks = try database.mainContext.fetch(FetchDescriptor<PokemonBookmark>())
        #expect(savedBookmarks.map(\.slug) == ["bulbasaur"])
        interactor.bookmarkButtonTapped()
        #expect(try database.mainContext.fetchCount(FetchDescriptor<PokemonBookmark>()) == 0)
    }

    @Test
    func `given a retry loading metadata, when detail disappears, then statistics are skipped and basic details remain`() async throws {

        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let container = DIContainer.shared
        container.pokemonDatabase.register { database }
        container.urlDataLoader.register { [loader] in loader }
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        let detail = PokemonDetailViewModel(id: pokemon.id)
        let interactor = PokemonDetailInteractor(pokemon: pokemon, presenter: PokemonDetailPresenter(viewModel: detail))
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        respond(with: try fixture("bulbasaur")) {
            started.continuation.finish()
            for await _ in resume.stream {}
        }

        let retry = Task { await interactor.retryButtonTapped() }
        for await _ in started.stream {}
        interactor.viewDisappeared()
        resume.continuation.finish()
        await retry.value

        let info = try #require(detail.info)
        #expect(info.number == "#0001")
        #expect(info.baseStatistics.first?.translation == nil)
        #expect(!detail.loadFailed)
        #expect(loader.dataCallCount == 2)
    }

    private func respond(with data: Data, onTypes: @escaping @Sendable () async -> Void = {}) {

        loader.dataHandler = { request in
            if request.url?.path == "/api/v2/type" { await onTypes() }
            let payload: Data
            switch request.url?.path {
                case "/api/v2/type": payload = Data(#"{"results":[{"name":"grass"}]}"#.utf8)
                case "/api/v2/stat": payload = Data(#"{"results":[{"name":"hp"}]}"#.utf8)
                case "/api/v2/stat/hp":
                    payload = Data(#"{"name":"hp","names":[{"language":{"name":"en"},"name":"HP"}]}"#.utf8)
                case "/api/v2/pokemon/1": payload = data
                default: throw URLError(.badURL)
            }
            return (payload, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
    }

    @Test
    func `given a library subscription, when bookmarks arrive, then the detail model reflects the saved pokemon`() async {

        let library = PokemonLibraryMock()
        DIContainer.shared.pokemonLibrary.register { library }
        let pokemon = Pokemon.Summary(id: .init(rawValue: 1), slug: "bulbasaur")
        let model = PokemonDetailViewModel(id: pokemon.id)
        let interactor = PokemonDetailInteractor(pokemon: pokemon, presenter: PokemonDetailPresenter(viewModel: model))
        library.isSavedHandler = { id in
            #expect(id == pokemon.id)
            return .untilFinished {
                model.isSaved ? .finish : .next(true)
            }
        }
        await interactor.observeBookmark()
        #expect(model.isSaved)
        #expect(library.isSavedCallCount == 1)
    }
}
