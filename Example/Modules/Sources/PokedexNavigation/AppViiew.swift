import Core
import PokedexCore
import PokedexSettings
import SwiftData
import SwiftUI
import UI

public struct AppView: View {
    @AppStorage(Theme.preference.name) private var theme = Theme.preference.defaultValue
    @AppStorage(AppLanguage.preference.name) private var language = AppLanguage.preference.defaultValue
    private let storage = DIContainer.shared.pokemonDatabase()

    public init() {
        DIContainer.shared.imageCachePolicy.register { .publicImages }
    }

    public var body: some View {
        Group {
            switch storage {
                case .success(let database):
                    PokedexTabView()
                        .modifier(LaunchReveal())
                        .modifier(ThemeModifier(theme: theme))
                        .modelContainer(database)
                case .failure:
                    ContentUnavailableView(
                        .collectionUnavailable,
                        systemImage: "externaldrive.badge.exclamationmark",
                        description: Text(.storageAdvice)
                    )
            }
        }
        .modifier(LanguageModifier(locale: language.locale))
    }
}
