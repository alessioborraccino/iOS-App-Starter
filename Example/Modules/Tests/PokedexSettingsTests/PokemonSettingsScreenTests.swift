import Core
import FactoryTesting
import SwiftUI
import Testing
import UITesting

@testable import PokedexSettings

@MainActor @Suite(.container) struct PokemonSettingsScreenTests {
    @Test
    func `given default settings, when rendering the screen, then both appearances match their references`() throws {

        let domain = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        DIContainer.shared.settingsDefaults.register { defaults }
        assertAppearance(DIContainer.shared.pokedexSettingsConfigurator().makeScreen(), configuration: .screen)
    }
}
