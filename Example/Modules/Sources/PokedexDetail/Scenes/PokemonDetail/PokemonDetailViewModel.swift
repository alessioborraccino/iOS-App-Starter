import Foundation
import Observation
import PokedexCore

@MainActor @Observable final class PokemonDetailViewModel {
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
    var info: Info?
    var loadFailed = false
    var saveFailed = false
}
