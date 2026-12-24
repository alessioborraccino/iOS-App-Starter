import Foundation
import PokedexCore

struct PokemonTypeFilterViewModel {
    struct Option {
        let type: Pokemon.ElementalType
        let title: String
    }

    let types: [Pokemon.ElementalType]
    let locale: Locale

    var options: [Option] {
        types.map { type in
            Option(type: type, title: type.title(preferences: [locale.identifier]))
        }
        .sorted {
            $0.title.compare($1.title, options: .caseInsensitive, locale: locale) == .orderedAscending
        }
    }
}
