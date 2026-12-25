import Core
import PokedexCore

@MainActor protocol PokemonHomeInteracting: AnyObject {
    func observeBookmarks() async
    func viewAppeared() async
    func bookmarksNeedingMetadataChanged(_ ids: [Pokemon.Identifier]) async
    func retryButtonTapped()
}

@MainActor final class PokemonHomeInteractor: PokemonHomeInteracting {
    @Injected(\.pokemonService) private var service: any PokemonService
    private let library = DIContainer.shared.pokemonLibrary
    private let presenter: PokemonHomePresenter

    init(presenter: PokemonHomePresenter) { self.presenter = presenter }

    func observeBookmarks() async {
        do {
            for await value in try library().bookmarks() {
                guard !Task.isCancelled else { return }
                presenter.presentBookmarks(value)
            }
        } catch {
            if !Task.isCancelled { presenter.presentObservationFailure() }
        }
    }

    func viewAppeared() async {
        if let metadata = try? await service.metadata, !Task.isCancelled {
            presenter.presentMetadata(metadata)
        }
    }

    func retryButtonTapped() { presenter.retryLookup() }

    func bookmarksNeedingMetadataChanged(_ ids: [Pokemon.Identifier]) async {
        guard !Task.isCancelled else { return }
        presenter.presentLoading()
        guard !ids.isEmpty else { return }
        do {
            let summariesByID = try await service.summaries(for: ids)
            try Task.checkCancellation()
            try library().update(summariesByID)
            if ids.contains(where: { summariesByID[$0] == nil }) { presenter.presentFailure() }
        } catch {
            if !Task.isCancelled { presenter.presentFailure() }
        }
    }
}
