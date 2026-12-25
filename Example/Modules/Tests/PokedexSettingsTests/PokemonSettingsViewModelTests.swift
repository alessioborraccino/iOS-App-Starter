import Core
import FactoryTesting
import Foundation
import PokedexCore
import PokedexUI
import Testing
import UI

@testable import PokedexSettings

@MainActor @Suite(.container) struct PokemonSettingsViewModelTests {
    @Test
    func `given fresh settings, when changing both preferences, then a new model restores both selections`() throws {

        let domain = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        DIContainer.shared.settingsDefaults.register { defaults }

        let model = PokemonSettingsViewModel()
        model.viewLoaded()
        #expect(model.theme == .system)
        #expect(model.language == .system)
        #expect(defaults.object(forKey: Theme.preference.name) == nil)
        #expect(defaults.object(forKey: AppLanguage.preference.name) == nil)

        model.theme = .dark
        model.language = .italian
        #expect(defaults[Theme.preference] == .dark)
        #expect(defaults[AppLanguage.preference] == .italian)

        let restored = PokemonSettingsViewModel()
        #expect(restored.theme == .system)
        #expect(restored.language == .system)
        restored.viewLoaded()
        #expect(restored.theme == .dark)
        #expect(restored.language == .italian)
    }
}
