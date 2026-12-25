import Foundation
import PokedexCore

@MainActor final class PokemonDetailPresenter {
    private let viewModel: PokemonDetailViewModel

    init(viewModel: PokemonDetailViewModel) { self.viewModel = viewModel }

    func presentSummary(_ pokemon: Pokemon.Summary) {
        viewModel.title = { locale in pokemon.title(preferences: [locale.identifier]) }
    }

    func presentObservationFailure() { viewModel.observationFailed = true }

    func presentBookmarks(_ isSaved: Bool) {
        viewModel.observationFailed = false
        viewModel.isSaved = isSaved
    }

    func presentSaveFailure() { viewModel.saveFailed = true }
    func presentLoading() { viewModel.loadFailed = false }
    func presentFailure() { viewModel.loadFailed = true }

    func presentPokemon(_ pokemon: Pokemon, metadata: PokemonMetadata? = nil) {
        let types = pokemon.types.filter(\.isUsable)
            .map { type in
                metadata?.types.first { $0 == type } ?? type
            }
        let height = Measurement(value: Double(pokemon.heightInDecimeters) / 10, unit: UnitLength.meters)
        let weight = Measurement(value: Double(pokemon.weightInHectograms) / 10, unit: UnitMass.kilograms)

        viewModel.loadFailed = false
        viewModel.info = .init(
            number: String(format: "#%04ld", pokemon.id.rawValue),
            artwork: pokemon.artworkURL,
            sprite: pokemon.spriteURL,
            types: types,
            height: height,
            weight: weight,
            baseStatistics: pokemon.baseStatistics.map { statistic in
                .init(
                    name: statistic.slug.replacingDashesWithSpaces,
                    translation: metadata?.statistics.first { $0.slug == statistic.slug },
                    value: String(statistic.baseValue),
                    progress: Double(statistic.baseValue) / 255
                )
            }
        )
    }
}
