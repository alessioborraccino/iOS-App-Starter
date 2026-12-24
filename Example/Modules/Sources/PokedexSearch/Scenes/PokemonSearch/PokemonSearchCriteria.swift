import PokedexCore

struct PokemonSearchCriteria: Equatable {
    var query = ""
    var types: [Pokemon.ElementalType] = []

    mutating func toggle(_ type: Pokemon.ElementalType?) {
        guard let type else {
            types.removeAll()
            return
        }
        if let index = types.firstIndex(of: type) {
            types.remove(at: index)
        } else {
            types.insert(type, at: 0)
        }
    }
}
