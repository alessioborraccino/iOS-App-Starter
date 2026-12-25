import Observation
import PokedexCore

@MainActor @Observable final class PokemonHomeViewModel {
    var observationFailed = false
    var observationAttempt = 0
    struct Lookup: Equatable {
        var ids: [Pokemon.Identifier] = []
        var attempt = 0
    }

    var bookmarks: [Pokemon.Summary] = []
    var lookup = Lookup()
    var types: [Pokemon.ElementalType] = []
    var loadFailed = false
}
