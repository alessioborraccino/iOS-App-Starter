import Observation
import PokedexCore

@MainActor @Observable final class PokemonHomeViewModel {
    var types: [Pokemon.ElementalType] = []
    var loadFailed = false
}
