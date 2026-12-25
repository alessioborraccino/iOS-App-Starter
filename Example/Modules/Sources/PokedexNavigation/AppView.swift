import PokedexCore
import PokedexSettings
import SwiftUI
import UI

public struct AppView: View {
    @AppStorage(Theme.preference.name) private var theme = Theme.preference.defaultValue
    @AppStorage(AppLanguage.preference.name) private var language = AppLanguage.preference.defaultValue
    typealias Context = ViewContext<AppViewModel, any AppInteracting>
    private let viewContext = AppConfigurator.context

    public init() {}

    public var body: some View {
        Group {
            switch viewContext.viewModel.state {
                case .loading:
                    Color("LaunchBackground", bundle: .main)
                        .ignoresSafeArea()
                        .overlay { Image("LaunchMark", bundle: .main).accessibilityHidden(true) }
                case .ready:
                    PokedexTabView()
                        .withPokeballReveal()
                        .observingTheme(theme)
                case .storageFailure:
                    ContentUnavailableView(
                        .collectionUnavailable,
                        systemImage: "externaldrive.badge.exclamationmark",
                        description: Text(.storageAdvice)
                    )
            }
        }
        .onAppear { viewContext.interactor.viewLoaded() }
        .observingLanguage(language.locale)
    }
}
