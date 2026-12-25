import Core
import Foundation
import PokedexCore

enum PokemonSearchIntent { case initial, search, refresh, more }

@MainActor protocol PokemonSearchInteracting: AnyObject {
    func observeBookmarks() async
    func viewAppeared() async
    func viewDisappeared()
    func bookmarkButtonTapped(_ pokemon: Pokemon.Summary)
    func typeFiltersRequested() async
    func retryButtonTapped() async
    func searchCriteriaChanged(_ criteria: PokemonSearchCriteria) async
    func pulledToRefresh() async
    func paginationFooterAppeared() async
    func refreshRetryButtonTapped() async
    func paginationRetryButtonTapped() async
}

@MainActor final class DefaultPokemonSearchInteractor: PokemonSearchInteracting {
    private var hasTypes = false
    @Injected(\.pokemonService) private var service: any PokemonService
    private let library = DIContainer.shared.pokemonLibrary
    private let presenter: PokemonSearchPresenter
    private var entries: [Pokemon.Summary] = []
    private var next: Int?
    private var criteria = PokemonSearchCriteria()
    private var hasLoaded = false
    private var request: Task<Pokemon.SearchPage, Error>?

    init(presenter: PokemonSearchPresenter) { self.presenter = presenter }

    func observeBookmarks() async {
        do {
            for await value in try library().savedIDs() {
                guard !Task.isCancelled else { return }
                presenter.presentBookmarks(value)
            }
        } catch {
            if !Task.isCancelled { presenter.presentObservationFailure() }
        }
    }

    func bookmarkButtonTapped(_ pokemon: Pokemon.Summary) {
        do {
            try library().toggle(pokemon)
        } catch {
            presenter.presentSaveFailure()
        }
    }

    func typeFiltersRequested() async {
        guard let metadata = try? await service.metadata, !Task.isCancelled else { return }
        hasTypes = !metadata.types.isEmpty
        presenter.presentTypes(metadata.types)
    }

    func viewAppeared() async { await load(.initial) }
    func retryButtonTapped() async { await load(.initial) }
    func pulledToRefresh() async {
        await load(.refresh)
        if !hasTypes { await typeFiltersRequested() }
    }

    func refreshRetryButtonTapped() async { await load(.refresh) }
    func paginationFooterAppeared() async { await load(.more) }
    func paginationRetryButtonTapped() async { await load(.more) }
    func searchCriteriaChanged(_ criteria: PokemonSearchCriteria) async {
        guard !Task.isCancelled else { return }
        guard criteria != self.criteria else {
            await viewAppeared()
            return
        }
        self.criteria = criteria
        await load(.search)
    }

    private func load(_ intent: PokemonSearchIntent) async {
        guard !Task.isCancelled else { return }
        let offset: Int
        switch intent {
            case .search:
                request?.cancel()
                entries.removeAll()
                hasLoaded = false
                next = nil
                offset = 0
            case .initial:
                guard !hasLoaded, request?.isCancelled != false else { return }
                offset = 0
            case .refresh:
                request?.cancel()
                offset = 0
            case .more:
                guard request == nil, let next else { return }
                offset = next
        }

        presenter.presentLoading(intent)
        let task = Task { [service, criteria] in
            if intent == .search { try await Task.sleep(for: .milliseconds(350)) }
            try Task.checkCancellation()
            return try await service.search(criteria.query, types: Set(criteria.types), offset: offset)
        }
        request = task
        let result = await withTaskCancellationHandler {
            await task.result
        } onCancel: {
            task.cancel()
        }
        guard request == task else { return }
        request = nil
        if task.isCancelled || Task.isCancelled {
            if hasLoaded { presenter.presentEntries(entries, hasNext: next != nil) }
            return
        }
        switch result {
            case .success(let page):
                if intent != .more { entries.removeAll() }
                var seenIDs = Set(entries.map(\.id))
                entries.append(contentsOf: page.results.filter { seenIDs.insert($0.id).inserted })
                next = page.next
                hasLoaded = true
                presenter.presentEntries(entries, hasNext: next != nil)
            case .failure:
                if entries.isEmpty { hasLoaded = false }
                presenter.presentFailure(intent)
        }
    }

    func viewDisappeared() {
        guard request != nil else { return }
        request?.cancel()
        request = nil
        if hasLoaded { presenter.presentEntries(entries, hasNext: next != nil) }
    }
}
