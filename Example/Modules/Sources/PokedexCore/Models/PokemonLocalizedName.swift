import Foundation

/// A species, form, type or statistic name and its available translations.
package struct PokemonLocalizedName: Codable, Hashable, Sendable {
    struct Translation: Codable, Hashable {
        struct Language: Codable, Hashable {
            let code: String

            private enum CodingKeys: String, CodingKey {
                case code = "name"
            }
        }

        let language: Language
        let text: String
        let fullName: String?

        private enum CodingKeys: String, CodingKey {
            case language
            case text = "name"
            case fullName
        }
    }

    package let slug: String
    private let translations: [Translation]

    private enum CodingKeys: String, CodingKey {
        case slug = "name"
        case translations = "names"
    }

    init(slug: String) {
        self.slug = slug
        translations = []
    }

    package init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        slug = try values.decode(String.self, forKey: .slug)
        translations = try values.decodeIfPresent([Translation].self, forKey: .translations) ?? []
    }

    func matches(_ term: String) -> Bool {
        translations.contains { $0.text.lowercased().contains(term) || $0.fullName?.lowercased().contains(term) == true }
    }

    func translation(preferences: [String]) -> Translation? {
        let availableTranslations = translations.filter { !$0.text.isEmpty || $0.fullName?.isEmpty == false }
        let languages = availableTranslations.map { $0.language.code }
        let preferred = Bundle.preferredLocalizations(from: languages + ["en"], forPreferences: preferences + ["en"]).first
        return availableTranslations.first { $0.language.code == preferred }
    }

    package func title(preferences: [String] = Locale.preferredLanguages) -> String {
        translation(preferences: preferences)?.text
            ?? slug.replacingDashesWithSpaces
    }
}
