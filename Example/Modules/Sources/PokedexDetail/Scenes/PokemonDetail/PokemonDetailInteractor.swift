import Core
import Foundation
import PokedexCore

@MainActor protocol PokemonDetailInteracting: AnyObject {
    func viewAppeared(_ pokemon: Pokemon.Summary) async
    func viewDisappeared()
    func retryButtonTapped(_ pokemon: Pokemon.Summary) async
    func bookmarkButtonTapped(_ pokemon: Pokemon.Summary)
}

@MainActor final class PokemonDetailInteractor: PokemonDetailInteracting {
    @Injected(\.pokemonService) private var service: any PokemonService
    private let presenter: PokemonDetailPresenter
    @Injected(\.pokemonLibrary) private var library: any PokemonLibrary
    private var request: Task<Void, Never>?

    init(presenter: PokemonDetailPresenter) { self.presenter = presenter }

    func viewAppeared(_ pokemon: Pokemon.Summary) async { await load(pokemon) }
    func retryButtonTapped(_ pokemon: Pokemon.Summary) async { await load(pokemon) }

    func bookmarkButtonTapped(_ pokemon: Pokemon.Summary) {
        do {
            try library.toggle(pokemon)
        } catch {
            presenter.presentSaveFailure()
        }
    }

    private func load(_ pokemon: Pokemon.Summary) async {
        guard request == nil, !Task.isCancelled else { return }
        presenter.presentLoading()
        let task = Task { [service, presenter, id = pokemon.id] in
            guard !Task.isCancelled else { return }
            do {
                let pokemon = try await service.pokemon(id)
                guard !Task.isCancelled else { return }
                presenter.presentPokemon(pokemon)
                if let metadata = try? await service.metadata(shouldIncludeStatistics: true), !Task.isCancelled {
                    presenter.presentPokemon(pokemon, metadata: metadata)
                }
            } catch {
                if !Task.isCancelled { presenter.presentFailure() }
            }
        }
        request = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
        if request == task { request = nil }
    }

    func viewDisappeared() {
        request?.cancel()
        request = nil
    }
}
