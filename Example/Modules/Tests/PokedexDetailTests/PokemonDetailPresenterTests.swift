import Foundation
import PokedexCore
import Testing

@testable import PokedexDetail

@MainActor @Suite struct PokemonDetailPresenterTests {
    @Test
    func `given a failed load, when presenting a pokemon, then measurements and number are formatted`() throws {

        let viewModel = PokemonDetailViewModel(id: .init(rawValue: 1))
        let presenter = PokemonDetailPresenter(viewModel: viewModel)
        let url = try #require(Bundle.module.url(forResource: "bulbasaur", withExtension: "json"))
        let pokemon = try JSONDecoder().decode(Pokemon.self, from: Data(contentsOf: url))
        presenter.presentFailure()
        presenter.presentSaveFailure()
        presenter.presentPokemon(pokemon)
        let info = try #require(viewModel.info)
        #expect(!viewModel.loadFailed)
        #expect(viewModel.saveFailed)
        #expect(info.number == "#0001")
        #expect(info.height == Measurement(value: 0.7, unit: UnitLength.meters))
        #expect(info.weight == Measurement(value: 6.9, unit: UnitMass.kilograms))
    }
}
