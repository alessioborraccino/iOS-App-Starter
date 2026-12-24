import Foundation
import PokedexCore
import PokedexUI

@MainActor final class PokemonSearchPresenter {
    private let viewModel: PokemonSearchViewModel

    init(viewModel: PokemonSearchViewModel) { self.viewModel = viewModel }

    func presentSaveFailure() { viewModel.saveFailed = true }

    func presentTypes(_ types: [Pokemon.ElementalType]) {
        viewModel.types = types
    }

    func presentLoading(_ intent: PokemonSearchIntent) {
        switch intent {
            case .initial:
                viewModel.status = .loading
            case .search:
                viewModel.cards = []
                viewModel.hasNext = false
                viewModel.status = .loading
            case .refresh:
                viewModel.status = viewModel.cards.isEmpty ? .loading : .refreshing
            case .more:
                viewModel.status = .more
        }
    }

    func presentFailure(_ intent: PokemonSearchIntent) {
        if viewModel.cards.isEmpty {
            viewModel.status = .failed
        } else {
            viewModel.status = intent == .more ? .moreFailed : .refreshFailed
        }
    }

    func presentEntries(_ entries: [Pokemon.Summary], hasNext: Bool) {
        viewModel.hasNext = hasNext
        viewModel.status = entries.isEmpty ? .empty : .ready
        viewModel.cards = entries.map { .init(pokemon: $0) }
    }
}
