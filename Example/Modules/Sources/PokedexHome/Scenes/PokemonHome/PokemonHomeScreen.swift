import PokedexCore
import PokedexUI
import SwiftData
import SwiftUI
import UI

struct PokemonHomeScreen: View {
    typealias Context = ViewContext<PokemonHomeViewModel, any PokemonHomeInteracting>
    @State private var viewContext = PokemonHomeConfigurator.context
    @Query(sort: \PokemonBookmark.savedAt, order: .reverse) private var bookmarks: [PokemonBookmark]
    let searchButtonTapped: () -> Void
    let pokemonSelected: (Pokemon.Summary) -> Void

    var body: some View {
        let interactor = viewContext.interactor
        let viewModel = viewContext.viewModel
        let missingBookmarks = interactor.bookmarksNeedingMetadata(in: bookmarks)
        ContentView(
            viewModel: viewModel,
            bookmarks: bookmarks,
            searchButtonTapped: searchButtonTapped,
            pokemonSelected: pokemonSelected,
            retryButtonTapped: interactor.retryButtonTapped
        )
        .task(id: bookmarks.isEmpty) {
            if !bookmarks.isEmpty { await interactor.viewAppeared() }
        }
        .task(id: Lookup(ids: missingBookmarks.map(\.identifier), retryCount: interactor.retryCount)) {
            await interactor.bookmarksNeedingMetadataChanged(missingBookmarks)
        }
    }

    private struct Lookup: Equatable {
        let ids: [Pokemon.Identifier]
        let retryCount: Int
    }
}

extension PokemonHomeScreen {
    fileprivate struct ContentView: View {
        @Environment(\.locale) private var locale
        let viewModel: PokemonHomeViewModel
        let bookmarks: [PokemonBookmark]
        let searchButtonTapped: () -> Void
        let pokemonSelected: (Pokemon.Summary) -> Void
        let retryButtonTapped: () -> Void
        private let palette = ColorPalette()

        var body: some View {
            Group {
                if bookmarks.isEmpty {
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
                    PokemonCollectionView(viewModel: .init(bookmarks: bookmarks, types: viewModel.types, locale: locale), pokemonSelected: pokemonSelected)
                        .safeAreaInset(edge: .bottom) {
                            if viewModel.loadFailed {
                                Button(.retryTypes) { retryButtonTapped() }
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
                viewModel: PokemonHomeViewModel(),
                bookmarks: [],
                searchButtonTapped: {},
                pokemonSelected: { _ in },
                retryButtonTapped: {}
            )
        }
    }
#endif
