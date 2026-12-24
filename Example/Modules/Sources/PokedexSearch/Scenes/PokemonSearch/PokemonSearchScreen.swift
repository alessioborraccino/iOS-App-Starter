import PokedexCore
import PokedexUI
import SwiftData
import SwiftUI
import UI

struct PokemonSearchScreen: View {
    typealias Context = ViewContext<PokemonSearchViewModel, any PokemonSearchInteracting>
    @Query private var bookmarks: [PokemonBookmark]
    @State private var viewContext = PokemonSearchConfigurator.context
    let pokemonSelected: (Pokemon.Summary) -> Void

    var body: some View {
        let interactor = viewContext.interactor
        let criteria = viewContext.viewModel.criteria
        ContentView(
            viewModel: viewContext.viewModel,
            savedIDs: Set(bookmarks.map(\.identifier)),
            pokemonSelected: pokemonSelected,
            bookmarkButtonTapped: interactor.bookmarkButtonTapped,
            retryButtonTapped: interactor.retryButtonTapped,
            refreshRetryButtonTapped: interactor.refreshRetryButtonTapped,
            paginationRetryButtonTapped: interactor.paginationRetryButtonTapped,
            paginationFooterAppeared: interactor.paginationFooterAppeared
        )
        .task(id: criteria) {
            await interactor.searchCriteriaChanged(criteria)
        }
        .task { await interactor.typeFiltersRequested() }
        .refreshable {
            await interactor.pulledToRefresh()
        }
        .onDisappear {
            interactor.viewDisappeared()
        }
    }
}

extension PokemonSearchScreen {
    fileprivate struct ContentView: View {
        @Environment(\.locale) private var locale
        @Bindable var viewModel: PokemonSearchViewModel
        let savedIDs: Set<Pokemon.Identifier>
        let pokemonSelected: (Pokemon.Summary) -> Void
        let bookmarkButtonTapped: (Pokemon.Summary) -> Void
        let retryButtonTapped: @MainActor () async -> Void
        let refreshRetryButtonTapped: @MainActor () async -> Void
        let paginationRetryButtonTapped: @MainActor () async -> Void
        let paginationFooterAppeared: @MainActor () async -> Void

        var body: some View {
            let filterBar = FilterBar(filters: filters, selectedIDs: Set(viewModel.criteria.types.map(\.slug)))
            FilterScrollView(filterBar: filterBar, query: viewModel.criteria.query) {
                VStack(spacing: 12) {
                    if viewModel.status == .refreshFailed {
                        AsyncButton(.retryRefresh, action: refreshRetryButtonTapped)
                    }
                    switch viewModel.status {
                        case .failed:
                            LoadFailureView(retry: retryButtonTapped)
                        case .empty:
                            ContentUnavailableView(
                                .noMatches,
                                systemImage: "magnifyingglass",
                                description: Text(.searchAdvice)
                            )
                        default:
                            PokemonSearchGrid(
                                cards: viewModel.cards,
                                types: viewModel.types,
                                status: viewModel.status,
                                hasNext: viewModel.hasNext,
                                savedIDs: savedIDs,
                                pokemonSelected: pokemonSelected,
                                bookmarkButtonTapped: bookmarkButtonTapped,
                                paginationRetryButtonTapped: paginationRetryButtonTapped,
                                paginationFooterAppeared: paginationFooterAppeared
                            )
                    }
                }
            }
            .bookmarkFailureAlert(isPresented: $viewModel.saveFailed)
            .scrollDismissesKeyboard(.interactively)
            .pokedexBackground
            .pokedexNavigationTitle(.searchTitle)
            .safeAreaInset(edge: .top, spacing: 0) {
                SearchField(
                    query: $viewModel.criteria.query,
                    prompt: Text(.searchPrompt),
                    clearLabel: Text(.clearSearch)
                )
            }
        }

        private var filters: [FilterOption] {
            let criteria = viewModel.criteria
            let filterViewModel = PokemonTypeFilterViewModel(types: viewModel.types, locale: locale)
            var filters: [FilterOption] = []
            if !viewModel.types.isEmpty || !criteria.types.isEmpty {
                filters.append(FilterOption(title: Text(.allTypes), type: nil) { viewModel.criteria.toggle(nil) })
                filters += filterViewModel.options.map { option in
                    FilterOption(title: Text(option.title), type: option.type) { viewModel.criteria.toggle(option.type) }
                }
            }
            return filters
        }
    }
}

#if DEBUG
    @MainActor private func searchPreview(_ status: PokemonSearchViewModel.Status) -> some View {
        let viewModel = PokemonSearchViewModel()
        viewModel.status = status
        if status == .ready {
            viewModel.cards = [
                .init(pokemon: .init(id: .init(rawValue: 1), slug: "bulbasaur")),
                .init(pokemon: .init(id: .init(rawValue: 2), slug: "ivysaur")),
            ]
            viewModel.hasNext = true
        }
        return NavigationStack {
            PokemonSearchScreen.ContentView(
                viewModel: viewModel,
                savedIDs: [.init(rawValue: 1)],
                pokemonSelected: { _ in },
                bookmarkButtonTapped: { _ in },
                retryButtonTapped: {},
                refreshRetryButtonTapped: {},
                paginationRetryButtonTapped: {},
                paginationFooterAppeared: {}
            )
        }
    }

    #Preview("Initial") { searchPreview(.loading) }
    #Preview("Loaded") { searchPreview(.ready).preferredColorScheme(.light) }
    #Preview("Empty") { searchPreview(.empty) }
    #Preview("Offline") { searchPreview(.failed) }
    #Preview("Large text") { searchPreview(.ready).dynamicTypeSize(.accessibility2).preferredColorScheme(.dark) }
#endif
