import PokedexCore
import PokedexUI
import SwiftUI
import UI

package struct PokemonSearchScreen: View {
    typealias Context = ViewContext<PokemonSearchViewModel, any PokemonSearchInteracting>
    @State private var viewContext = PokemonSearchConfigurator.context
    let pokemonSelected: (Pokemon.Summary) -> Void

    package var body: some View {
        let interactor = viewContext.interactor
        let criteria = viewContext.viewModel.criteria
        ContentView(context: viewContext, pokemonSelected: pokemonSelected)
            .task(id: viewContext.viewModel.observationAttempt) { await interactor.observeBookmarks() }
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
        let context: Context
        let pokemonSelected: (Pokemon.Summary) -> Void

        var body: some View {
            @Bindable var viewModel = context.viewModel
            let interactor = context.interactor
            let filterBar = FilterBar(filters: filters, selectedIDs: Set(viewModel.criteria.types.map(\.slug)))
            FilterScrollView(filterBar: filterBar, query: viewModel.criteria.query) {
                VStack(spacing: 12) {
                    if viewModel.observationFailed {
                        LoadFailureView { viewModel.observationAttempt += 1 }
                    }
                    if viewModel.status == .refreshFailed {
                        AsyncButton(.retryRefresh, action: interactor.refreshRetryButtonTapped)
                    }
                    switch viewModel.status {
                        case .failed:
                            LoadFailureView(retry: interactor.retryButtonTapped)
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
                                interactor: interactor,
                                pokemonSelected: pokemonSelected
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
            let viewModel = context.viewModel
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
        let context = PokemonSearchConfigurator.context
        let viewModel = context.viewModel
        viewModel.status = status
        if status == .ready {
            viewModel.cards = [
                .init(pokemon: .init(id: .init(rawValue: 1), slug: "bulbasaur"), isSaved: true),
                .init(pokemon: .init(id: .init(rawValue: 2), slug: "ivysaur")),
            ]
            viewModel.hasNext = true
        }
        return NavigationStack {
            PokemonSearchScreen.ContentView(
                context: context,
                pokemonSelected: { _ in }
            )
        }
    }

    #Preview("Initial") { searchPreview(.loading) }
    #Preview("Loaded") { searchPreview(.ready).preferredColorScheme(.light) }
    #Preview("Empty") { searchPreview(.empty) }
    #Preview("Offline") { searchPreview(.failed) }
    #Preview("Large text") { searchPreview(.ready).dynamicTypeSize(.accessibility2).preferredColorScheme(.dark) }
#endif
