import Core
import Foundation
import Observation
import PokedexCore
import PokedexUI
import UI

@MainActor @Observable final class PokemonSettingsViewModel {
    @ObservationIgnored @Injected(\.settingsDefaults) private var defaults: UserDefaults
    @ObservationIgnored private var hasLoaded = false

    var theme = Theme.preference.defaultValue {
        didSet {
            guard theme != defaults[Theme.preference] else { return }
            defaults[Theme.preference] = theme
        }
    }

    var language = AppLanguage.preference.defaultValue {
        didSet {
            guard language != defaults[AppLanguage.preference] else { return }
            defaults[AppLanguage.preference] = language
        }
    }

    func viewLoaded() {
        guard !hasLoaded else { return }
        theme = defaults[Theme.preference]
        language = defaults[AppLanguage.preference]
        hasLoaded = true
    }
}
