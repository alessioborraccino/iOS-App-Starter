import Core
import Foundation

public enum AppLanguage: String, CaseIterable, Sendable {
    case system
    case english = "en"
    case german = "de"
    case italian = "it"

    public static let preference = UserDefaultKey("pokedex.settings.language", defaultValue: AppLanguage.system)

    public var locale: Locale? {
        self == .system ? nil : Locale(identifier: rawValue)
    }
}
