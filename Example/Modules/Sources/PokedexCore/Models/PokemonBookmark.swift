import Foundation
import SwiftData

@Model package final class PokemonBookmark {
    @Attribute(.unique) private var pokemonID: Int
    package var identifier: Pokemon.Identifier { .init(rawValue: pokemonID) }

    package static func matching(_ id: Pokemon.Identifier) -> Predicate<PokemonBookmark> {
        let value = id.rawValue
        return #Predicate { $0.pokemonID == value }
    }

    package var slug: String
    private var speciesData: Data?
    package var species: PokemonLocalizedName? {
        get { speciesData.flatMap { try? JSONDecoder().decode(PokemonLocalizedName.self, from: $0) } }
        set { speciesData = newValue.flatMap { try? JSONEncoder().encode($0) } }
    }
    private var formsData: Data?
    package var forms: [PokemonLocalizedName]? {
        get { formsData.flatMap { try? JSONDecoder().decode([PokemonLocalizedName].self, from: $0) } }
        set { formsData = newValue.flatMap { try? JSONEncoder().encode($0) } }
    }

    package var summary: Pokemon.Summary {
        let types = (typeSlugs ?? []).map(Pokemon.ElementalType.init(slug:))
        return .init(id: identifier, slug: slug, species: species, forms: forms, types: types)
    }

    package var needsMetadata: Bool {
        guard let species else { return true }
        return typeSlugs == nil || (slug != species.slug && formsData == nil)
    }

    package var typeSlugs: [String]?
    package var savedAt: Date

    package init(id: Pokemon.Identifier, slug: String) {
        pokemonID = id.rawValue
        self.slug = slug
        savedAt = .now
    }

    convenience init(summary: Pokemon.Summary) {
        self.init(id: summary.id, slug: summary.slug)
        update(from: summary)
    }

    func update(from summary: Pokemon.Summary) {
        species = summary.species
        forms = summary.forms
        let slugs = summary.displayTypes.map(\.slug)
        typeSlugs = slugs.isEmpty ? nil : slugs
    }
}
