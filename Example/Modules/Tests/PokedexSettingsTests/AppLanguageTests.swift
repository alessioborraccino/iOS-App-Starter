import PokedexCore
import PokedexUI
import Testing
import UI

@Suite struct AppLanguageTests {
    @Test
    func `given all languages, when reading locales, then system follows the device and overrides use their language codes`() {

        #expect(AppLanguage.allCases == [.system, .english, .german, .italian])
        #expect(AppLanguage.allCases.map { $0.locale?.identifier } == [nil, "en", "de", "it"])
        #expect(AppLanguage.preference.name == "pokedex.settings.language")
        #expect(AppLanguage.preference.defaultValue == .system)
        #expect(Theme.preference.name == "pokedex.settings.theme")
        #expect(Theme.preference.defaultValue == .system)
    }
}
