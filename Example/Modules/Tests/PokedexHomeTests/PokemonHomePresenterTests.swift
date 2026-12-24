import PokedexCore
import Testing

@testable import PokedexHome

@MainActor @Suite struct PokemonHomePresenterTests {
    @Test
    func `given a failed lookup, when reloading metadata, then the error clears and types update`() {

        let viewModel = PokemonHomeViewModel()
        let presenter = PokemonHomePresenter(viewModel: viewModel)
        presenter.presentFailure()
        #expect(viewModel.loadFailed)
        presenter.presentLoading()
        #expect(!viewModel.loadFailed)
        presenter.presentMetadata(.init(types: [.init(slug: "grass")], statistics: []))
        #expect(viewModel.types.map(\.slug) == ["grass"])
    }
}
