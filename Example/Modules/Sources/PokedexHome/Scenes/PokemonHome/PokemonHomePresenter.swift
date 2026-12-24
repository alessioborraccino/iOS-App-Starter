import PokedexCore

@MainActor final class PokemonHomePresenter {
    private let viewModel: PokemonHomeViewModel

    init(viewModel: PokemonHomeViewModel) { self.viewModel = viewModel }

    func presentMetadata(_ metadata: PokemonMetadata) { viewModel.types = metadata.types }
    func presentLoading() { viewModel.loadFailed = false }
    func presentFailure() { viewModel.loadFailed = true }
}
