import Foundation
import Observation
import PokedexCore

@MainActor @Observable package final class PokemonDetailViewModel: Identifiable {
    package nonisolated let id: Pokemon.Identifier

    init(id: Pokemon.Identifier) {
        self.id = id
    }

    struct Info {
        struct BaseStatistic {
            let name: String
            var translation: PokemonLocalizedName?
            let value: String
            let progress: Double
        }
        let number: String
        let artwork: URL?
        let sprite: URL?
        let types: [Pokemon.ElementalType]
        let height: Measurement<UnitLength>
        let weight: Measurement<UnitMass>
        let baseStatistics: [BaseStatistic]
    }
    var title: (Locale) -> String = { _ in "" }
    var observationFailed = false
    var observationAttempt = 0
    var isSaved = false
    var info: Info?
    var loadFailed = false
    var saveFailed = false
}
