import PokedexCore
import PokedexUI
import SwiftUI
import UI

package struct PokemonHomeScreen: View {
    typealias Context = ViewContext<PokemonHomeViewModel, any PokemonHomeInteracting>
    @State private var viewContext = PokemonHomeConfigurator.context
    let searchButtonTapped: () -> Void
    let pokemonSelected: (Pokemon.Summary) -> Void

    package var body: some View {
        let interactor = viewContext.interactor
        let viewModel = viewContext.viewModel
        ContentView(context: viewContext, searchButtonTapped: searchButtonTapped, pokemonSelected: pokemonSelected)
            .task(id: viewModel.observationAttempt) { await interactor.observeBookmarks() }
            .task(id: viewModel.bookmarks.isEmpty) {
                if !viewModel.bookmarks.isEmpty { await interactor.viewAppeared() }
            }
            .task(id: viewModel.lookup) {
                await interactor.bookmarksNeedingMetadataChanged(viewModel.lookup.ids)
            }
    }
}

extension PokemonHomeScreen {
    fileprivate struct ContentView: View {
        @Environment(\.locale) private var locale
        let context: Context
        let searchButtonTapped: () -> Void
        let pokemonSelected: (Pokemon.Summary) -> Void
        private let palette = ColorPalette()

        var body: some View {
            let viewModel = context.viewModel
            Group {
                if viewModel.observationFailed {
                    LoadFailureView { viewModel.observationAttempt += 1 }
                } else if viewModel.bookmarks.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text(.emptyCollection)
                        } icon: {
                            Image(systemName: "bookmark.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(palette.accent)
                        }
                    } description: {
                        Text(.bookmarkInstructions)
                    } actions: {
                        Button(.findPokemon, systemImage: "magnifyingglass", action: searchButtonTapped)
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    PokemonCollectionView(viewModel: .init(bookmarks: viewModel.bookmarks, types: viewModel.types, locale: locale), pokemonSelected: pokemonSelected)
                        .safeAreaInset(edge: .bottom) {
                            if viewModel.loadFailed {
                                Button(.retryTypes) { context.interactor.retryButtonTapped() }
                                    .buttonStyle(.borderedProminent)
                            }
                        }
                }
            }
            .pokedexBackground
            .pokedexNavigationTitle(.homeTitle)
        }
    }
}

#if DEBUG
    #Preview("Home") {
        NavigationStack {
            PokemonHomeScreen.ContentView(
                context: PokemonHomeConfigurator.context,
                searchButtonTapped: {},
                pokemonSelected: { _ in }
            )
        }
    }
#endif
