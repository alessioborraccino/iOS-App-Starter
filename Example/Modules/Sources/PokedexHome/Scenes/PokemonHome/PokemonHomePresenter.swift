import PokedexCore

@MainActor final class PokemonHomePresenter {
    private let viewModel: PokemonHomeViewModel

    init(viewModel: PokemonHomeViewModel) { self.viewModel = viewModel }

    func presentObservationFailure() { viewModel.observationFailed = true }

    func presentBookmarks(_ bookmarks: [Bookmark]) {
        viewModel.observationFailed = false
        viewModel.bookmarks = bookmarks.map(\.pokemon)
        viewModel.lookup.ids = bookmarks.filter(\.needsMetadata).map(\.pokemon.id)
    }

    func retryLookup() { viewModel.lookup.attempt += 1 }

    func presentMetadata(_ metadata: PokemonMetadata) { viewModel.types = metadata.types }
    func presentLoading() { viewModel.loadFailed = false }
    func presentFailure() { viewModel.loadFailed = true }
}
