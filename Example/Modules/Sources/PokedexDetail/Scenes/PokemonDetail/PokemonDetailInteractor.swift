import Core
import Foundation
import PokedexCore

@MainActor package protocol PokemonDetailInteracting: AnyObject {
    func observeBookmark() async
    func viewAppeared() async
    func viewDisappeared()
    func retryButtonTapped() async
    func bookmarkButtonTapped()
}

@MainActor final class PokemonDetailInteractor: PokemonDetailInteracting {
    @Injected(\.pokemonService) private var service: any PokemonService
    private let pokemon: Pokemon.Summary
    private let presenter: PokemonDetailPresenter
    private let library = DIContainer.shared.pokemonLibrary
    private var request: Task<Void, Never>?

    init(pokemon: Pokemon.Summary, presenter: PokemonDetailPresenter) {
        self.pokemon = pokemon
        self.presenter = presenter
    }

    func observeBookmark() async {
        do {
            for await value in try library().isSaved(pokemon.id) {
                guard !Task.isCancelled else { return }
                presenter.presentBookmarks(value)
            }
        } catch {
            if !Task.isCancelled { presenter.presentObservationFailure() }
        }
    }

    func viewAppeared() async {
        presenter.presentSummary(pokemon)
        await load()
    }

    func retryButtonTapped() async { await load() }

    func bookmarkButtonTapped() {
        do {
            try library().toggle(pokemon)
        } catch {
            presenter.presentSaveFailure()
        }
    }

    private func load() async {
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
