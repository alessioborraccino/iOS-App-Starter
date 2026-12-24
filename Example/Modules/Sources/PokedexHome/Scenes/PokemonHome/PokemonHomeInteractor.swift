import Core
import Observation
import PokedexCore

@MainActor protocol PokemonHomeInteracting: AnyObject {
    var retryCount: Int { get }
    func bookmarksNeedingMetadata(in items: [PokemonBookmark]) -> [PokemonBookmark]
    func viewAppeared() async
    func bookmarksNeedingMetadataChanged(_ items: [PokemonBookmark]) async
    func retryButtonTapped()
}

@MainActor @Observable final class PokemonHomeInteractor: PokemonHomeInteracting {
    @ObservationIgnored @Injected(\.pokemonService) private var service: any PokemonService
    @ObservationIgnored @Injected(\.pokemonLibrary) private var library: any PokemonLibrary
    private(set) var retryCount = 0
    private let presenter: PokemonHomePresenter

    init(presenter: PokemonHomePresenter) { self.presenter = presenter }

    func viewAppeared() async {
        if let metadata = try? await service.metadata, !Task.isCancelled {
            presenter.presentMetadata(metadata)
        }
    }

    func bookmarksNeedingMetadata(in items: [PokemonBookmark]) -> [PokemonBookmark] {
        items.filter(\.needsMetadata)
    }

    func retryButtonTapped() { retryCount += 1 }

    func bookmarksNeedingMetadataChanged(_ items: [PokemonBookmark]) async {
        guard !Task.isCancelled else { return }
        presenter.presentLoading()
        let ids = items.map(\.identifier)
        guard !ids.isEmpty else { return }
        do {
            let summariesByID = try await service.summaries(for: ids)
            try Task.checkCancellation()
            try library.update(items, with: summariesByID)
            if ids.contains(where: { summariesByID[$0] == nil }) { presenter.presentFailure() }
        } catch {
            if !Task.isCancelled { presenter.presentFailure() }
        }
    }
}
