import Foundation

package struct Pokemon: Decodable, Sendable {
    package let id: Identifier
    package let slug: String
    package let heightInDecimeters: Int
    package let weightInHectograms: Int
    package let baseStatistics: [BaseStatistic]
    package let types: [ElementalType]
    package let spriteURL: URL?
    package let artworkURL: URL?

    private enum CodingKeys: String, CodingKey {
        case id
        case slug = "name"
        case heightInDecimeters = "height"
        case weightInHectograms = "weight"
        case baseStatistics = "stats"
        case types
        case sprites
    }

    private enum SpriteKeys: String, CodingKey {
        case front = "front_default"
        case other
        case officialArtwork = "official-artwork"
    }

    package init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Identifier.self, forKey: .id)
        slug = try values.decode(String.self, forKey: .slug)
        heightInDecimeters = try values.decode(Int.self, forKey: .heightInDecimeters)
        weightInHectograms = try values.decode(Int.self, forKey: .weightInHectograms)
        baseStatistics = try values.decode([BaseStatistic].self, forKey: .baseStatistics)
        types = try values.decode([ElementalType].self, forKey: .types)

        let sprites = try values.nestedContainer(keyedBy: SpriteKeys.self, forKey: .sprites)
        spriteURL = try sprites.decodeIfPresent(URL.self, forKey: .front)
        var artwork = sprites
        for key in [SpriteKeys.other, .officialArtwork] {
            guard artwork.contains(key), try !artwork.decodeNil(forKey: key) else {
                artworkURL = spriteURL
                return
            }
            artwork = try artwork.nestedContainer(keyedBy: SpriteKeys.self, forKey: key)
        }
        artworkURL = try artwork.decodeIfPresent(URL.self, forKey: .front) ?? spriteURL
    }
}

extension Pokemon {
    package struct Identifier: RawRepresentable, Hashable, Codable, Sendable {
        package let rawValue: Int

        package init(rawValue: Int) { self.rawValue = rawValue }
    }
}

extension Pokemon {
    package struct BaseStatistic: Decodable, Sendable {
        package let slug: String
        package let baseValue: Int

        private enum CodingKeys: String, CodingKey {
            case statistic = "stat"
            case baseValue = "base_stat"
        }

        private enum StatisticKeys: String, CodingKey {
            case slug = "name"
        }

        package init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let statistic = try container.nestedContainer(keyedBy: StatisticKeys.self, forKey: .statistic)
            slug = try statistic.decode(String.self, forKey: .slug)
            baseValue = try container.decode(Int.self, forKey: .baseValue)
        }
    }
}

extension Pokemon {
    package var summary: Summary {
        Summary(id: id, slug: slug, types: types)
    }

    /// Lightweight list item shared by Home, Search and navigation to Detail.
    package struct Summary: Decodable, Hashable, Sendable, Identifiable {
        package let id: Identifier
        package let slug: String

        private let types: [ElementalType]
        package var displayTypes: [ElementalType] { types.filter(\.isUsable) }

        package let species: PokemonLocalizedName?
        package let forms: [PokemonLocalizedName]?

        private enum CodingKeys: String, CodingKey {
            case id, url
            case slug = "name"
            case types, species, forms
        }

        package init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            let slug = try values.decode(String.self, forKey: .slug)
            if values.contains(.url) {
                let url = try values.decode(URL.self, forKey: .url)
                guard !slug.isEmpty, let number = Int(url.lastPathComponent), number > 0 else {
                    throw URLError(.cannotParseResponse)
                }
                self.init(id: Identifier(rawValue: number), slug: slug)
            } else {
                try self.init(
                    id: values.decode(Identifier.self, forKey: .id),
                    slug: slug,
                    species: values.decodeIfPresent(PokemonLocalizedName.self, forKey: .species),
                    forms: values.decodeIfPresent([PokemonLocalizedName].self, forKey: .forms),
                    types: values.decodeIfPresent([ElementalType].self, forKey: .types) ?? []
                )
            }
        }

        /// Each access creates a new, unsaved bookmark.
        package var bookmark: PokemonBookmark {
            PokemonBookmark(summary: self)
        }

        package func title(preferences: [String] = Locale.preferredLanguages) -> String {
            guard let species else { return slug.replacingDashesWithSpaces }
            let title = species.title(preferences: preferences)
            if slug == species.slug { return title }
            if let translation = forms?.first?.translation(preferences: preferences) {
                if let fullName = translation.fullName, !fullName.isEmpty, fullName != title { return fullName }
                if translation.text.isEmpty { return title }
                if translation.text.localizedCaseInsensitiveContains(title) { return translation.text }
                return "\(title) (\(translation.text))"
            }
            guard slug.hasPrefix(species.slug + "-") else {
                return slug.replacingDashesWithSpaces
            }
            let form = slug.dropFirst(species.slug.count + 1).replacingOccurrences(of: "-", with: " ").capitalized
            return "\(title) (\(form))"
        }

        func matches(_ term: String) -> Bool {
            term.isEmpty || slug.contains(term.replacingOccurrences(of: " ", with: "-"))
                || species?.matches(term) == true || forms?.contains { $0.matches(term) } == true
        }

        static func matchingNames(_ term: String) -> [Summary] {
            labels.compactMap { slug, label in
                let summary = Summary(id: Identifier(rawValue: label.id), slug: slug, species: label.species, forms: label.forms)
                return summary.matches(term) ? summary : nil
            }
        }

        private struct Label: Decodable {
            let id: Int
            let species: PokemonLocalizedName
            let forms: [PokemonLocalizedName]?
        }

        private static let labels: [String: Label] = {
            guard let url = Bundle.module.url(forResource: "Names", withExtension: "json"),
                let data = try? Data(contentsOf: url)
            else { return [:] }
            return (try? JSONDecoder().decode([String: Label].self, from: data)) ?? [:]
        }()

        package init(id: Identifier, slug: String, types: [ElementalType] = []) {
            let label = Self.labels[slug]
            self.init(id: id, slug: slug, species: label?.species, forms: label?.forms, types: types)
        }

        package init(id: Identifier, slug: String, species: PokemonLocalizedName?, forms: [PokemonLocalizedName]? = nil, types: [ElementalType] = []) {
            self.forms = forms
            self.species = species
            self.types = types
            self.id = id
            self.slug = slug
        }
    }
}

extension Pokemon {
    package struct ElementalType: Decodable, Hashable, Sendable {
        private static let names: [String: PokemonLocalizedName] = {
            guard let url = Bundle.module.url(forResource: "TypeNames", withExtension: "json"),
                let data = try? Data(contentsOf: url)
            else { return [:] }
            return (try? JSONDecoder().decode([String: PokemonLocalizedName].self, from: data)) ?? [:]
        }()

        private let localizedName: PokemonLocalizedName
        package var slug: String { localizedName.slug }

        package init(slug: String) {
            localizedName = PokemonLocalizedName(slug: slug)
        }

        private enum CodingKeys: CodingKey { case type }

        package init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            // Pokémon details wrap the type in a slot. Type resources provide the name directly.
            if container.contains(.type) {
                localizedName = try container.decode(PokemonLocalizedName.self, forKey: .type)
            } else {
                localizedName = try PokemonLocalizedName(from: decoder)
            }
        }

        package var isUsable: Bool {
            !slug.isEmpty && slug != "unknown" && slug != "???"
        }

        package func title(preferences: [String] = Locale.preferredLanguages) -> String {
            (Self.names[slug] ?? localizedName).title(preferences: preferences)
        }

        package static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.slug == rhs.slug
        }

        package func hash(into hasher: inout Hasher) {
            hasher.combine(slug)
        }
    }
}

extension Pokemon {
    package struct SearchPage: Decodable, Sendable {
        package let next: Int?
        package let results: [Summary]

        private enum CodingKeys: CodingKey { case next, results }

        package init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            results = try values.decode([Summary].self, forKey: .results)
            guard let link = try values.decodeIfPresent(String.self, forKey: .next) else {
                next = nil
                return
            }
            guard let query = URLComponents(string: link)?.queryItems,
                let value = query.first(where: { $0.name == "offset" })?.value,
                let offset = Int(value), offset > 0
            else {
                throw DecodingError.dataCorruptedError(forKey: .next, in: values, debugDescription: "Expected a positive pagination offset.")
            }
            next = offset
        }

        package init(next: Int?, results: [Summary]) {
            self.next = next
            self.results = results
        }
    }
}
