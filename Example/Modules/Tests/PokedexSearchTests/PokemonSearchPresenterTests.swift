import PokedexCore
import Testing

@testable import PokedexSearch

@MainActor @Suite struct PokemonSearchPresenterTests {
    @Test
    func `given existing results, when refresh and pagination fail, then cards and retry states remain available`() {

        let viewModel = PokemonSearchViewModel()
        let presenter = PokemonSearchPresenter(viewModel: viewModel)
        presenter.presentEntries([.init(id: .init(rawValue: 1), slug: "bulbasaur")], hasNext: true)
        presenter.presentLoading(.refresh)
        #expect(viewModel.status == .refreshing)
        presenter.presentFailure(.refresh)
        #expect(viewModel.status == .refreshFailed)
        presenter.presentLoading(.more)
        #expect(viewModel.status == .more)
        presenter.presentFailure(.more)
        #expect(viewModel.status == .moreFailed)
        #expect(viewModel.cards.count == 1)
        #expect(viewModel.hasNext)
    }

    @Test
    func `given existing results, when starting a new search, then cards and pagination reset`() {

        let viewModel = PokemonSearchViewModel()
        let presenter = PokemonSearchPresenter(viewModel: viewModel)
        presenter.presentEntries([.init(id: .init(rawValue: 1), slug: "bulbasaur")], hasNext: true)
        presenter.presentLoading(.search)
        #expect(viewModel.status == .loading)
        #expect(viewModel.cards.isEmpty)
        #expect(!viewModel.hasNext)
        presenter.presentFailure(.search)
        #expect(viewModel.status == .failed)
    }
}
