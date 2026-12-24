import Foundation
import PokedexCore
import PokedexUI

struct PokemonCollectionViewModel {
    let sections: [PokemonCollectionSection]
    let allTitle: String
    var ids: [String] { sections.map(\.id) }

    init(bookmarks: [PokemonBookmark], types: [Pokemon.ElementalType], locale: Locale = .current) {
        var resource = LocalizedStringResource.allSaved(bookmarks.count)
        resource.locale = locale
        allTitle = String(localized: resource)
        var groups: [String: [PokemonCardModel]] = [:]
        for item in bookmarks {
            let summary = item.summary
            let model = PokemonCardModel(pokemon: summary)
            let slugs = Set(summary.displayTypes.map(\.slug))
            for slug in slugs.isEmpty ? [""] : slugs { groups[slug, default: []].append(model) }
        }
        sections =
            groups.map { slug, cards in
                let type = types.first { $0.slug == slug } ?? Pokemon.ElementalType(slug: slug)
                return PokemonCollectionSection(type: type, cards: cards, locale: locale)
            }
            .sorted { $0.title.compare($1.title, options: .caseInsensitive, locale: locale) == .orderedAscending }
    }

    func visibleSections(for selectedIDs: Set<String>) -> [PokemonCollectionSection] {
        guard !selectedIDs.isEmpty else { return sections }
        let matches = sections.filter { selectedIDs.contains($0.id) }
        return matches.isEmpty ? sections : matches
    }

    struct Selection {
        private(set) var selectedIDs: Set<String> = []
        private(set) var collapsedIDs: Set<String> = []

        mutating func select(_ id: String?) {
            guard let id else {
                selectedIDs.removeAll()
                return
            }
            if selectedIDs.remove(id) == nil {
                selectedIDs.insert(id)
                collapsedIDs.remove(id)
            }
        }

        subscript(expanded id: String) -> Bool {
            get { !collapsedIDs.contains(id) }
            set {
                if newValue { collapsedIDs.remove(id) } else { collapsedIDs.insert(id) }
            }
        }

        mutating func reconcile(with ids: [String]) {
            selectedIDs.formIntersection(ids)
            collapsedIDs.formIntersection(ids)
        }
    }
}
