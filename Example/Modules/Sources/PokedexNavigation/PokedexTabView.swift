import Core
import PokedexCore
import PokedexDetail
import PokedexHome
import PokedexSearch
import PokedexSettings
import SwiftUI
import UI

public struct PokedexTabView: View {
    @Injected(\.pokedexHomeConfigurator) private var home: any PokedexHomeConfiguring
    @Injected(\.pokedexSearchConfigurator) private var search: any PokedexSearchConfiguring
    @Injected(\.pokedexSettingsConfigurator) private var settings: any PokedexSettingsConfiguring
    @Injected(\.pokedexDetailConfigurator) private var detail: any PokedexDetailConfiguring

    @State private var model = PokedexTabViewModel()

    public init() {}

    init(model: PokedexTabViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            Tab(.homeTitle, systemImage: "house", value: PokedexTabViewModel.Tab.home) {
                splitView(
                    selection: $model.homeSelection,
                    content: home.makeScreen(searchButtonTapped: model.searchButtonTapped, pokemonSelected: model.selectHome)
                )
            }
            Tab(.searchTitle, systemImage: "magnifyingglass", value: PokedexTabViewModel.Tab.search) {
                splitView(selection: $model.searchSelection, content: search.makeScreen(pokemonSelected: model.selectSearch))
            }
            Tab(.settingsTitle, systemImage: "gearshape", value: PokedexTabViewModel.Tab.settings) {
                NavigationStack { settings.makeScreen() }
            }
        }
        .tint(ColorPalette().accent)
    }

    private func splitView<Content: View>(
        selection: Binding<PokemonDetailScreen.Context?>,
        content: Content
    ) -> some View {
        AdaptiveSplitView(
            selection: selection,
            minimumColumnWidth: 320,
            expandTitle: .expandDetail,
            collapseTitle: .showCollection,
            closeTitle: .closeDetail,
            primary: { content },
            detail: { detail.makeScreen($0) }
        )
    }
}
