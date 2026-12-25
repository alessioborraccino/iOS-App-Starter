import Foundation
import Observation
import PokedexCore
import PokedexUI

@MainActor @Observable final class PokemonSearchViewModel {
    enum Status { case loading, ready, empty, failed, refreshing, more, moreFailed, refreshFailed }

    var observationFailed = false
    var observationAttempt = 0
    var saveFailed = false
    var status = Status.loading
    var cards: [PokemonCardModel] = []
    var hasNext = false
    var types: [Pokemon.ElementalType] = []
    var criteria = PokemonSearchCriteria()
}
